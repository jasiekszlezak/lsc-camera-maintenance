#!/bin/sh
# Wygodny skrot do sprawdzenia FTP.
SD=/tmp/sd
[ -d "$SD" ] || SD=/mnt
exec /bin/sh "$SD/FTP_SERWIS.sh" status
