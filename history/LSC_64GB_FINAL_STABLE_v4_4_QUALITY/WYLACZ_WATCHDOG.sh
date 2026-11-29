#!/bin/sh
SD=/tmp/sd
[ -d "$SD" ] || SD=/mnt
: > "$SD/DISABLE_WATCHDOG"
if [ -f /tmp/lsc-watchdog.pid ]; then
    kill "$(cat /tmp/lsc-watchdog.pid 2>/dev/null)" 2>/dev/null || true
fi
rm -f /tmp/lsc-watchdog.pid
echo "Watchdog wylaczony. Marker DISABLE_WATCHDOG pozostanie po restarcie."
sync
