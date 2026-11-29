#!/bin/sh
SD=/tmp/sd
[ -d "$SD" ] || SD=/mnt
rm -f "$SD/DISABLE_WATCHDOG"
echo "Watchdog zostal wlaczony. Restart kamery..."
sync
reboot
