#!/bin/sh
# RC3 FTP HF3: binary cmp of argv; no tr or read -d.
BASE=/tmp/lsc-ftp-rc2
PIDFILE=/tmp/lsc-ftp-rc2.pid
SD=/tmp/sd
[ -f "$SD/network_rc3/NETWORK_COMMON.sh" ] || { echo '[ERROR] missing NETWORK_COMMON.sh'; exit 1; }
. "$SD/network_rc3/NETWORK_COMMON.sh"
# stop/status recover the actual listener IP even if DHCP or config changed.
resolve_bind() {
    network_config "$SD/network_rc3/NETWORK.conf" || return 1
    IP=$(ftp_bind_address) || return 1
}
PORT=2121
# Recover ownership from the actual listener; PID file is only a cache.
owned_pid() {
    netstat -lntp 2>/dev/null | awk -v port="$PORT" '
        $1=="tcp" && $4 ~ (":" port "$") && $6=="LISTEN" && $7 ~ /^[0-9]+\/tcpsvd$/ {
            split($7,a,"/"); p=a[1]; split($4,b,":"); ip=b[1]; n++
        } END {if(n==1) print p,ip; else exit 1}'
}
# Compare the exact NUL-terminated argv directly with /proc using cmp.
match_process() {
    case "$1" in ''|*[!0-9]*) return 1;; esac
    [ -r "/proc/$1/cmdline" ] || return 1
    proc="/proc/$1/cmdline"
    for first in tcpsvd /bin/tcpsvd /sbin/tcpsvd /usr/bin/tcpsvd /usr/sbin/tcpsvd; do
        if printf '%s\000' "$first" -c 2 "$IP" "$PORT" ftpd -w -a nobody -t 60 -T 120 "$BASE" | busybox cmp -s "$proc" -; then return 0; fi
    done
    for first in busybox /bin/busybox /sbin/busybox /usr/bin/busybox; do
        if printf '%s\000' "$first" tcpsvd -c 2 "$IP" "$PORT" ftpd -w -a nobody -t 60 -T 120 "$BASE" | busybox cmp -s "$proc" -; then return 0; fi
    done
    return 1
}
running() {
    listener=$(owned_pid) || return 1
    p=${listener%% *}; IP=${listener#* }
    ipv4_valid "$IP" && match_process "$p"
}
mounted() { awk -v b="$BASE" '$2==b && $3=="tmpfs" {ok=1} END{exit !ok}' /proc/mounts; }
port_busy() { awk '$2 ~ /:0849$/ && $4=="0A" {ok=1} END {exit !ok}' /proc/net/tcp; }
[ "$(id -u)" = 0 ] || exit 1
# Verify that this BusyBox can compare binary data from stdin.
if ! (printf '%s\000' LSC probe | busybox cmp -s - /dev/null; [ "$?" = 1 ]) 2>/dev/null; then
    echo '[BLAD] Brak zgodnego cmp; nie zmieniono uslug.'; exit 1
fi
case "${1:-}" in
on)
    resolve_bind || { echo '[ERROR] no valid local IPv4 / invalid configuration'; exit 1; }
    requested=$IP
    if running; then
        [ "$IP" = "$requested" ] || { echo '[ERROR] FTP on old IP; run off then on'; exit 1; }
        echo "$p" > "$PIDFILE"; echo "[OK] FTP juz dziala $IP:$PORT PID=$p"; exit 0
    fi
    IP=$requested
    if port_busy; then echo '[BLAD] Port 2121 zajety; zamknij poprzednia sesje.'; exit 1; fi
    if [ -L "$BASE" ]; then exit 1; fi
    if ! mounted; then
        [ ! -e "$BASE" ] || { echo '[BLAD] Katalog istnieje bez oczekiwanego tmpfs.'; exit 1; }
        mkdir "$BASE" || exit 1
        mount -t tmpfs -o size=256k,mode=755,nosuid,nodev,noexec tmpfs "$BASE" || { rmdir "$BASE"; exit 1; }
    fi
    [ ! -L "$BASE/upload" ] || exit 1
    mkdir -p "$BASE/upload" && chown nobody "$BASE/upload" && chmod 755 "$BASE/upload" || exit 1
    (trap '' HUP; exec tcpsvd -c 2 "$IP" "$PORT" ftpd -w -a nobody -t 60 -T 120 "$BASE") </dev/null >/dev/null 2>&1 &
    started=$!; echo "$started" > "$PIDFILE"
    sleep 1
    if running && [ "$p" = "$started" ] && port_busy; then
        echo "[OK] FTP $IP:$PORT PID=$p; staging 256 KiB; do off lub reboot."
        echo '[UWAGA] Anonimowy FTP bez szyfrowania; tylko izolowana siec. Nie uruchamiaj plikow z upload.'
    else
        if match_process "$started"; then kill "$started" 2>/dev/null || true; fi
        echo '[BLAD] Brak potwierdzenia nasluchu.'; exit 1
    fi ;;
off)
    if running; then
        target=$p
        # Recheck both ownership and command line immediately before signalling.
        running && [ "$p" = "$target" ] || { echo '[BLAD] Zmienil sie wlasciciel portu.'; exit 1; }
        kill -TERM "$target" || exit 1
        n=0
        while port_busy && [ "$n" -lt 5 ]; do sleep 1; n=$((n+1)); done
    fi
    if port_busy; then echo '[BLAD] Port nadal zajety lub obcy proces; brak dalszych sygnalow.'; exit 1; fi
    rm -f "$PIDFILE"
    echo '[STOP] Nasluch wylaczony. Zamknij klienta FTP; pozostale sesje do 120 s. Pliki pozostaja w RAM.' ;;
status)
    rc=0
    if running; then echo "[OK] FTP $IP:$PORT PID=$p"; elif port_busy; then echo '[BLAD] Port zajety; nie rozpoznano wlasciciela.'; rc=1; else echo '[INFO] FTP 2121 nie nasluchuje.'; fi
    netstat -lntp 2>/dev/null | grep -E ':(21|2121)[[:space:]]' || true
    if mounted; then df -k "$BASE"; fi
    exit "$rc" ;;
*) echo "Uzycie: sh $0 on|off|status"; exit 2;;
esac
