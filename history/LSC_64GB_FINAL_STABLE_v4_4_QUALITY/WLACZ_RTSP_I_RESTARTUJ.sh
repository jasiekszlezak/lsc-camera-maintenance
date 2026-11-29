#!/bin/sh
SD=/tmp/sd
[ -d "$SD" ] || SD=/mnt
rm -f "$SD/DISABLE_RTSP"
sync
echo "RTSP zostal wlaczony na kolejne uruchomienia. Restart..."
reboot
