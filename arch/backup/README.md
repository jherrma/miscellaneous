# Bootable spare drive backup

`backup-to-spare.sh` keeps a spare drive up to date with btrfs snapshots and
`btrfs send`. The spare is a complete, bootable copy of the system (`@`) and your
home directory (`@home`). If the main drive fails, you boot the spare instead of
reinstalling.

Run it while the system is booted and the spare is connected. No reboot is needed.

## What it does on each run

1. Takes a read-only snapshot of `@` and of `@home` on the main drive.
2. Sends each one to the spare. After the first run, only the changes since the
   last run are sent.
3. Keeps the newest 10 snapshots on the spare (change with `KEEP_SNAPSHOTS`).
4. Makes the spare's `@` and `@home` writable copies of the newest snapshots. These
   are what the spare boots and uses.
5. Gives the spare its own UUIDs in `/etc/fstab`, and installs GRUB on its EFI
   partition. The main drive's UUIDs are never changed.

Nothing is hard-coded. Every UUID is read at run time, so the spare keeps its own
UUIDs and both drives can be connected at the same time.

## Setting up the spare (once)

The spare needs a GPT disk with two partitions, at least as large as the main
drive's used space (about 250 GB) plus room for history. A 1 TB drive is plenty.

**This wipes the spare.** Check the device name with `lsblk` and the serial number
before you run these:

```
sudo sgdisk --zap-all /dev/sdX
sudo sgdisk -n1:0:+1G -t1:ef00 -c1:EFI-SPARE /dev/sdX
sudo sgdisk -n2:0:0   -t2:8300 -c2:ROOT-SPARE /dev/sdX
sudo mkfs.vfat -F32 -n EFI-SPARE /dev/sdX1
sudo mkfs.btrfs -f -L ROOT-SPARE /dev/sdX2
```

The script creates the subvolumes (`@`, `@home`, `@cache`, `@log`) itself, so you
don't need to create them here.

## Running it

```
cd ~/miscellaneous/arch/backup
sudo ./backup-to-spare.sh                 # finds the spare by its label ROOT-SPARE
sudo ./backup-to-spare.sh /dev/sdX2       # or name the spare's btrfs partition
sudo env KEEP_SNAPSHOTS=20 ./backup-to-spare.sh
```

Use `sudo env ...` to change a setting, because plain `sudo` drops variables.

- **First run:** a full send of the whole system. This takes a long time, often
  well over an hour. The screen shows what it is doing.
- **Later runs:** incremental, usually a few minutes.
- **Missing spare:** the script stops before it changes anything.

Run it after big updates, and at least once a month. Your file manager may mount
the spare automatically. That's fine. The script mounts it again separately.

## Checking the result

```
sudo btrfs subvolume list /run/media/$USER/ROOT-SPARE   # path depends on your desktop
```

Better: boot the spare once (see below) and check that it works.

## Using the backup

### A file was deleted or broken

Every run keeps the snapshots under `snapshots/`. Mount the spare's top level and
copy the file out:

```
sudo mkdir -p /mnt/spare
sudo mount -o subvolid=5 LABEL=ROOT-SPARE /mnt/spare
ls /mnt/spare/snapshots                       # pick a date
sudo cp -a /mnt/spare/snapshots/backup-home-<date>/<user>/<path> ~/restored/
sudo umount /mnt/spare
```

`backup-home-<date>` holds the contents of `/home`, so the user's folder is at the top.

### The main drive has failed: boot the spare

1. Power off. Connect the spare. The main drive can stay connected, because the
   two have different UUIDs.
2. Open the firmware boot menu (the key depends on the board, often F8, F11 or F12).
   Choose the spare. Its boot entry is named GRUB, under the spare's model name.
3. The system starts as it was at the last run. Anything changed since then is lost.
4. After logging in, check:
   ```
   findmnt /
   findmnt /home
   ```
   `/` should be on the spare's UUID, which is shown by `sudo blkid -s UUID -o value /dev/sdX2`.

### Changes made while booted from the spare

The spare's `@` and `@home` are now the live system. The next run replaces them with
a fresh copy of the newest snapshot. The old copy is kept once, as `previous-@` and
`previous-@home`, but it is removed at the run after that.

Before you run the script again on the main drive, copy anything you need from the
spare's `@` and `@home` to safe storage.

### Restore to a new main drive

1. Boot the spare, as described above.
2. Connect the new drive and partition it like the spare. Find the new drive's
   btrfs partition with `lsblk`.
3. From the booted spare, run the script with the new drive as the target:
   ```
   cd ~/miscellaneous/arch/backup
   sudo ./backup-to-spare.sh /dev/sdY2
   ```
   The first run to a new drive is a full send.
4. Boot the new drive from the firmware boot menu. Once it works, the spare can go back
   to being a backup.

The script works from either side: it copies whatever system is running to the drive
you name.

## Limits and things to know

- **Docker data:** `@` includes `/var/lib/docker` if you use Docker. It's copied with
  everything else.
- **Nested subvolumes:** a subvolume inside `@` is not part of the snapshot. Only
  `@`, `@home`, `@cache` and `@log` are used.
- **Cache and logs:** `@cache` and `@log` on the spare are created empty.
- **Running snapshots:** a snapshot is consistent at the moment it is taken, but
  programs writing at that moment can leave their own files half-written. This is
  rare and usually harmless.
- **Errors:** if a run fails, the script stops, and the spare keeps the last good
  snapshot. Look at the output, fix the cause, and run it again.
- **Not yet tested:** this script was written without being run. Test it on the real
  spare first, and check that the spare boots before you rely on it.

## Related

- The package and config files are also in the `arch` repository, so you can
  reinstall from them if the spare is lost too.
- `maintenance/cache-cleanup.sh` and `maintenance/smart-monitoring.sh` are the other maintenance stages in the
  repository.
