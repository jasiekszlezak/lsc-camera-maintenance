#!/bin/sh
SD=/tmp/sd
[ -d "$SD" ] || SD=/mnt
touch "$SD/DISABLE_RTSP"
sync
echo "RTSP zostal wylaczony na kolejne uruchomienia. Restart..."
reboot
