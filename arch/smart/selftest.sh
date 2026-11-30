#!/bin/sh
# Starts a SMART self-test on every disk. Usage: smart-selftest.sh short|long
# Installed as /usr/local/bin/smart-selftest.sh and run by the smart-selftest-*.timer units.
# Starting a test returns at once; the drive runs the test itself.
# smartd (-l selftest) reports the result when a test fails.
set -u

TYPE="${1:-}"
case "$TYPE" in
    short | long) ;;
    *)
        echo "usage: smart-selftest.sh short|long" >&2
        exit 2
        ;;
esac

status=0
for name in $(lsblk -dno NAME,TYPE | awk '$2 == "disk" { print $1 }'); do
    dev="/dev/$name"
    if smartctl -d auto -t "$TYPE" "$dev" >/dev/null 2>&1; then
        logger -t smart-selftest -- "$TYPE self-test started on $dev"
    else
        logger -t smart-selftest -p daemon.err -- "$TYPE self-test could not start on $dev"
        status=1
    fi
done

exit "$status"
