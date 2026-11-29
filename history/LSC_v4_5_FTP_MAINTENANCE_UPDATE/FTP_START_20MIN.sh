#!/bin/sh
# Wygodny skrot do uruchomienia FTP na 20 minut.
SD=/tmp/sd
[ -d "$SD" ] || SD=/mnt
exec /bin/sh "$SD/FTP_SERWIS.sh" on 20
