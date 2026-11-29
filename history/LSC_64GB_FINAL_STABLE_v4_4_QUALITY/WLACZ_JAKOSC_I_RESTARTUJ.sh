#!/bin/sh
SD=/tmp/sd
[ -d "$SD" ] || SD=/mnt
rm -f "$SD/DISABLE_QUALITY"
sync
echo "Profil QUALITY wlaczony. Restart kamery..."
reboot
