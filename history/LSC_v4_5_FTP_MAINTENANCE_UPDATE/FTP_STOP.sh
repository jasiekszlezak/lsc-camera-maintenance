#!/bin/sh
# Wygodny skrot do zatrzymania FTP.
SD=/tmp/sd
[ -d "$SD" ] || SD=/mnt
exec /bin/sh "$SD/FTP_SERWIS.sh" off
