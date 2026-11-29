#!/bin/sh
# No network changes: ip is mocked and all configuration is temporary.
set -eu
cd "$(dirname "$0")/.."
. ./sd-overlay/network_rc3/NETWORK_COMMON.sh
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
n=0
ok() { "$@" || { echo "FAIL: $*"; exit 1; }; n=$((n+1)); }
reject() { if "$@"; then echo "UNEXPECTED ACCEPT: $*"; exit 1; fi; n=$((n+1)); }
eq() { [ "$1" = "$2" ]; }
ok network_config "$work/missing"
ok eq "$FTP_BIND" auto
ok eq "$IF" wlan0
ok eq "$ADDR" ''
ok network_config ./sd-overlay/network_rc3/NETWORK.conf.example
ok eq "$FTP_BIND" auto
printf 'INTERFACE=wlan0\r\nCAMERA_MAC=AA:BB:CC:DD:EE:FF\r\nSERVICE_IP=10.12.3.150\r\nFTP_BIND=service\r\n' > "$work/conf"
ok network_config "$work/conf"
ok eq "$MAC" aa:bb:cc:dd:ee:ff
ok eq "$ADDR" 10.12.3.150
ok eq "$FTP_BIND" service
for a in 10.0.0.1 172.16.0.15 192.168.9.4; do ok ipv4_valid "$a"; done
for a in 0.0.0.0 127.0.0.1 224.1.1.1 10.0.0.256 10.0.00.1 1.2.3 1.2.3.4.5; do reject ipv4_valid "$a"; done
ok eq "$(service_cidr 10.12.3.150 10.12.2.2/23)" 10.12.3.150/23
ok eq "$(service_cidr 172.16.9.5 172.16.9.6/30)" 172.16.9.5/30
for a in 10.12.2.0 10.12.3.255 10.12.2.2 10.12.4.1; do reject service_cidr "$a" 10.12.2.2/23; done
reject service_cidr 10.12.3.150 10.12.2.2/32
for line in 'FTP_BIND=0.0.0.0' 'INTERFACE=../../tmp' 'UNKNOWN=1' 'SERVICE_IP=$(id)' 'CAMERA_MAC=notamac'; do printf '%s\n' "$line" > "$work/conf"; reject network_config "$work/conf"; done
printf 'FTP_BIND=auto\nFTP_BIND=service\n' > "$work/conf"; reject network_config "$work/conf"
# Mock BusyBox ip output, including secondary address.
ip() { printf '%s\n' '    inet 10.12.2.2/23 brd 10.12.3.255 scope global wlan0' '    inet 10.12.3.150/23 scope global secondary wlan0'; }
IF=wlan0
ok eq "$(primary_cidr)" 10.12.2.2/23
ok local_address 10.12.3.150
reject local_address 10.12.3.151
FTP_BIND=auto; ok eq "$(ftp_bind_address)" 10.12.2.2
FTP_BIND=service; ADDR=10.12.3.150; ok eq "$(ftp_bind_address)" 10.12.3.150
ADDR=; reject ftp_bind_address
FTP_BIND=10.12.3.151; reject ftp_bind_address
FTP_BIND=10.12.3.150; ok eq "$(ftp_bind_address)" 10.12.3.150
ip() { printf '%s\n' '    inet 10.12.2.2/23 scope global wlan0' '    inet 172.16.1.2/24 scope global wlan0'; }
reject primary_cidr
printf 'PASS: %s checks\n' "$n"
