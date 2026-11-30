#!/bin/bash
# Stage 4: SMART monitoring. Run as your normal user on the booted system (uses sudo).
#
# smartd checks every drive it finds (DEVICESCAN). It warns on the bad-block
# counters even while the overall verdict still says PASSED, and shows a
# desktop notification. There is no email.
#
#   The smartd options live in maintenance/smart/smartd.conf (the -R, -C, -U warnings).
#   Self-tests run from systemd timers in maintenance/smart/systemd/: short daily at 02:00,
#   long on Sundays at 03:00. Persistent=true runs a missed one at the next boot.
#
# Attribute IDs 5, 187, 197 and 198 are the usual ones on SATA SSDs and HDDs.
# Drives that don't report an ID simply skip that check.
# Idempotent: re-running rewrites the same config and hook.
set -euo pipefail
# shellcheck source=lib.sh
source "$(dirname "${BASH_SOURCE[0]}")/../lib.sh"
require_user

echo "Installing smartmontools and libnotify"
sudo pacman -S --needed --noconfirm smartmontools libnotify

echo "Installing the desktop notification hook for $USER"
tmp="$(mktemp)"
sed "s/@USER@/$USER/" "$ARCH_DIR/maintenance/smart/notify.sh" >"$tmp"
sudo install -m 755 "$tmp" /usr/local/bin/smartd-notify.sh
rm -f "$tmp"

echo "Writing /etc/smartd.conf (original kept as /etc/smartd.conf.orig)"
if [ -e /etc/smartd.conf ] && [ ! -e /etc/smartd.conf.orig ]; then
  sudo cp /etc/smartd.conf /etc/smartd.conf.orig
fi
sudo install -m 644 "$ARCH_DIR/maintenance/smart/smartd.conf" /etc/smartd.conf

echo "Installing the self-test script and timers"
sudo install -m 755 "$ARCH_DIR/maintenance/smart/selftest.sh" /usr/local/bin/smart-selftest.sh
for unit in smart-selftest-short.service smart-selftest-short.timer \
            smart-selftest-long.service smart-selftest-long.timer; do
  sudo install -m 644 "$ARCH_DIR/maintenance/smart/systemd/$unit" "/etc/systemd/system/$unit"
done
sudo systemctl daemon-reload

echo "Enabling smartd and the self-test timers"
# restart, not just enable --now: a running smartd keeps its old config until restarted
sudo systemctl enable smartd.service
sudo systemctl restart smartd.service
sudo systemctl enable --now smart-selftest-short.timer smart-selftest-long.timer
systemctl --no-pager --lines=0 status smartd.service || true
systemctl --no-pager list-timers 'smart-selftest-*' || true

echo
echo "smartd is running. Test the desktop popup with:"
echo "  sudo env SMARTD_SUBJECT='smartd test' SMARTD_MESSAGE='test message' SMARTD_DEVICE=/dev/sda SMARTD_FAILTYPE=Test /usr/local/bin/smartd-notify.sh"
