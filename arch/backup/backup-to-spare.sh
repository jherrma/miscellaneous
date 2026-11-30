#!/bin/bash
# Keeps a bootable spare drive up to date with btrfs snapshots and btrfs send.
#
#   sudo ./backup-to-spare.sh               # spare found by its label (ROOT-SPARE)
#   sudo ./backup-to-spare.sh /dev/sdX2     # or name the spare's btrfs partition
#
# Run it on the booted system with the spare connected. It needs no reboot.
# Nothing is hard-coded: every UUID is read at run time, so the spare keeps its
# own UUIDs and both drives can be connected at the same time.
# See README.md in this folder for setup, the first run and how to use the backup.
set -euo pipefail
# shellcheck source=../lib.sh
source "$(dirname "${BASH_SOURCE[0]}")/../lib.sh"
require_root

TARGET_LABEL="${TARGET_LABEL:-ROOT-SPARE}"
KEEP_SNAPSHOTS="${KEEP_SNAPSHOTS:-10}"
STAMP="$(date +%Y-%m-%d_%H%M%S)"

WORK="$(mktemp -d)"
SRC_TOP="$WORK/src-top"
DST_TOP="$WORK/dst-top"
DST_ROOT="$WORK/dst-root"

cleanup() {
    set +e
    for m in "$DST_ROOT" "$DST_TOP" "$SRC_TOP"; do
        mountpoint -q "$m" && umount -R "$m"
    done
    rmdir "$WORK"
}
trap cleanup EXIT

# latest DIR PREFIX: the newest entry named PREFIX-<date> in DIR, or nothing
latest() {
    ls -1 "$1" | grep -E "^$2-[0-9]{4}-" | sort | tail -n1 || true
}

# --- The running system (source) ----------------------------------------------
[ "$(findmnt -no FSROOT /)" = "/@" ] || die "/ is not the @ subvolume"
[ "$(findmnt -no FSROOT /home)" = "/@home" ] || die "/home is not the @home subvolume"
SRC_UUID="$(findmnt -no UUID /)"
[ "$(findmnt -no UUID /home)" = "$SRC_UUID" ] || die "/home is not on the same filesystem as /"
SRC_EFI_UUID="$(findmnt -no UUID /boot/efi)" || die "/boot/efi is not mounted"

# --- The spare (target) -------------------------------------------------------
DST_DEV="${1:-$(blkid -L "$TARGET_LABEL" || true)}"
[ -n "$DST_DEV" ] || die "no spare found. Connect it, or pass its btrfs partition (label $TARGET_LABEL)."
[ "$(blkid -s TYPE -o value "$DST_DEV")" = btrfs ] || die "$DST_DEV is not btrfs"
DST_UUID="$(blkid -s UUID -o value "$DST_DEV")"
[ "$DST_UUID" != "$SRC_UUID" ] || die "$DST_DEV is the running system's own filesystem"

# The spare's EFI partition is the FAT partition on the same disk.
DST_DISK="$(lsblk -no PKNAME "$DST_DEV" | head -n1)"
[ -n "$DST_DISK" ] || die "$DST_DEV is not a partition; pass the btrfs partition, not the disk"
DST_EFI_NAME="$(lsblk -lno NAME,FSTYPE "/dev/$DST_DISK" | awk '$2 == "vfat" { print $1; exit }')"
[ -n "$DST_EFI_NAME" ] || die "no FAT (EFI) partition on /dev/$DST_DISK"
DST_EFI_DEV="/dev/$DST_EFI_NAME"
DST_EFI_UUID="$(blkid -s UUID -o value "$DST_EFI_DEV")"
[ "$DST_EFI_UUID" != "$SRC_EFI_UUID" ] || die "the spare's EFI partition is the running system's"

echo "Source: running system (UUID $SRC_UUID)"
echo "Spare:  $DST_DEV (UUID $DST_UUID), EFI $DST_EFI_DEV (UUID $DST_EFI_UUID)"

# --- Mount the top level of both filesystems ----------------------------------
mkdir -p "$SRC_TOP" "$DST_TOP" "$DST_ROOT"
mount -o subvolid=5 "UUID=$SRC_UUID" "$SRC_TOP"
mount -o subvolid=5 "UUID=$DST_UUID" "$DST_TOP"

mkdir -p "$DST_TOP/snapshots"
for sub in @cache @log; do
    [ -d "$DST_TOP/$sub" ] || btrfs subvolume create "$DST_TOP/$sub" >/dev/null
done

# replicate PREFIX SUBVOL: snapshot SUBVOL on the source and send it to the spare.
replicate() {
    local prefix="$1" subvol="$2" prev new old
    prev="$(latest "$SRC_TOP" "$prefix")"
    new="$prefix-$STAMP"

    btrfs subvolume snapshot -r "$SRC_TOP/$subvol" "$SRC_TOP/$new" >/dev/null
    if [ -n "$prev" ] && [ -d "$DST_TOP/snapshots/$prev" ]; then
        echo "$new: incremental from $prev"
        btrfs send -p "$SRC_TOP/$prev" "$SRC_TOP/$new" | btrfs receive "$DST_TOP/snapshots"
    else
        echo "$new: full send (the spare has no snapshot in common with the source)"
        btrfs send "$SRC_TOP/$new" | btrfs receive "$DST_TOP/snapshots"
    fi
    [ -d "$DST_TOP/snapshots/$new" ] || die "receiving $new did not produce a snapshot"

    # The source keeps only the newest snapshot: it is the parent for the next run.
    ls -1 "$SRC_TOP" | grep -E "^$prefix-" | grep -vx "$new" | while read -r old; do
        btrfs subvolume delete "$SRC_TOP/$old" >/dev/null
    done || true
}

# prune_target PREFIX: keep only the newest KEEP_SNAPSHOTS received snapshots
prune_target() {
    ls -1 "$DST_TOP/snapshots" | grep -E "^$1-" | sort | head -n "-$KEEP_SNAPSHOTS" | while read -r old; do
        btrfs subvolume delete "$DST_TOP/snapshots/$old" >/dev/null
    done || true
}

# refresh_live NAME PREFIX: make the spare's NAME (@ or @home) a writable copy of its
# newest snapshot. The copy from the previous run is kept once, as previous-NAME.
refresh_live() {
    local name="$1" newest
    newest="$(latest "$DST_TOP/snapshots" "$2")"
    [ -n "$newest" ] || die "no $2 snapshot on the spare"

    if [ -e "$DST_TOP/previous-$name" ]; then
        btrfs subvolume delete "$DST_TOP/previous-$name" >/dev/null
    fi
    if [ -e "$DST_TOP/$name" ]; then
        mv "$DST_TOP/$name" "$DST_TOP/previous-$name"
    fi
    btrfs subvolume snapshot "$DST_TOP/snapshots/$newest" "$DST_TOP/$name" >/dev/null
    echo "$name on the spare is now a copy of $newest"
}

echo "Sending snapshots"
replicate backup-root @
replicate backup-home @home
prune_target backup-root
prune_target backup-home

echo "Updating the spare's live system"
refresh_live @ backup-root
refresh_live @home backup-home

# --- Make the spare boot with its own UUIDs -----------------------------------
echo "Setting the spare's UUIDs in fstab and installing its bootloader"
mount -o subvol=@ "UUID=$DST_UUID" "$DST_ROOT"
mkdir -p "$DST_ROOT/boot/efi"
mount "UUID=$DST_EFI_UUID" "$DST_ROOT/boot/efi"

sed -i -e "s|UUID=$SRC_UUID|UUID=$DST_UUID|g" \
       -e "s|UUID=$SRC_EFI_UUID|UUID=$DST_EFI_UUID|g" \
       "$DST_ROOT/etc/fstab"
! grep -qE "UUID=($SRC_UUID|$SRC_EFI_UUID)" "$DST_ROOT/etc/fstab" ||
    die "fstab on the spare still refers to the running system's disks"

for fs in dev proc sys; do
    mount --rbind "/$fs" "$DST_ROOT/$fs"
    mount --make-rslave "$DST_ROOT/$fs"
done
chroot "$DST_ROOT" grub-install --target=x86_64-efi --efi-directory=/boot/efi \
    --bootloader-id=GRUB --removable --no-nvram
chroot "$DST_ROOT" grub-mkconfig -o /boot/grub/grub.cfg

grep -q "$DST_UUID" "$DST_ROOT/boot/grub/grub.cfg" ||
    die "grub.cfg on the spare does not refer to the spare's filesystem"
! grep -q "$SRC_UUID" "$DST_ROOT/boot/grub/grub.cfg" ||
    die "grub.cfg on the spare still refers to the running system's disk"

sync
echo
echo "Done. Boot the spare by choosing it in the firmware boot menu."
echo "Snapshots on the spare: $(ls -1 "$DST_TOP/snapshots" | wc -l)"
