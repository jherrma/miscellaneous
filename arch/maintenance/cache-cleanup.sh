#!/bin/bash
# Stage 5: keep the package cache trimmed. Run as your normal user on the booted system (uses sudo).
#
# pacman's cache (/var/cache/pacman/pkg) grows without limit unless something cleans it.
# paccache.timer (from pacman-contrib) runs weekly and keeps the 3 newest versions of
# each installed package and of each uninstalled one. That keeps the downgrade option
# and keeps the cache at a few GB.
#
# Not automated: the AUR build cache (~/.cache/paru). `paru -Sc` asks before it deletes,
# so run it by hand from time to time. Don't use `paru -Scc` unless you want everything gone.
# Idempotent.
set -euo pipefail
# shellcheck source=lib.sh
source "$(dirname "${BASH_SOURCE[0]}")/../lib.sh"
require_user

echo "Installing pacman-contrib (provides paccache)"
sudo pacman -S --needed --noconfirm pacman-contrib

echo "Enabling the weekly paccache timer"
sudo systemctl enable --now paccache.timer

echo "Trimming the package cache now (an empty cache is not an error)"
sudo paccache -r || true

echo
systemctl --no-pager list-timers paccache.timer || true
du -sh /var/cache/pacman/pkg 2>/dev/null || true
