#!/bin/sh
SD=/tmp/sd
[ -d "$SD" ] || SD=/mnt
touch "$SD/DISABLE_QUALITY"
sync
echo "Profil QUALITY wylaczony. Restart kamery..."
reboot
