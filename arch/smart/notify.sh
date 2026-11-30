#!/bin/sh
# smartd hook (-M exec): desktop notification for SMART warnings.
# Installed as /usr/local/bin/smartd-notify.sh by smart-monitoring.sh, which
# replaces @USER@ with the desktop user. smartd runs this as root and sets
# SMARTD_SUBJECT, SMARTD_MESSAGE, SMARTD_DEVICE and SMARTD_FAILTYPE.

DESKTOP_USER="@USER@"

SUBJECT="${SMARTD_SUBJECT:-smartd warning}"
DEVICE="${SMARTD_DEVICE:-unknown device}"
BODY="$(printf 'Device: %s\nFailure type: %s\n\n%s\n\nDetails: sudo smartctl -a %s\n' \
    "$DEVICE" "${SMARTD_FAILTYPE:-unknown}" "${SMARTD_MESSAGE:-}" "$DEVICE")"

logger -t smartd-notify -p daemon.warning -- "$SUBJECT"

# Desktop notification in the logged-in session of DESKTOP_USER
USER_ID="$(id -u "$DESKTOP_USER")"
runuser -u "$DESKTOP_USER" -- env \
    DBUS_SESSION_BUS_ADDRESS="unix:path=/run/user/$USER_ID/bus" \
    notify-send -u critical -a smartd "$SUBJECT" "$BODY" ||
    logger -t smartd-notify -p daemon.err "notify-send failed (no desktop session?)"

exit 0
