#!/bin/sh
# Manual maintenance listener, no autostart. Keep isolated from executable files.
BASE=/tmp/lsc-ftp-rc2
PIDFILE=/tmp/lsc-ftp-rc2.pid
IP=192.168.50.111
PORT=2121
running() {
    [ -f "$PIDFILE" ] || return 1
    p=$(cat "$PIDFILE")
    case "$p" in ''|*[!0-9]*) return 1;; esac
    [ -r "/proc/$p/cmdline" ] || return 1
    args=$(tr '\000' ' ' < "/proc/$p/cmdline")
    case "$args" in *"tcpsvd -c 2 $IP $PORT ftpd -w -a nobody -t 60 -T 120 $BASE " ) return 0;; *) return 1;; esac
}
mounted() { awk -v b="$BASE" '$2==b && $3=="tmpfs" {ok=1} END{exit !ok}' /proc/mounts; }
port_busy() { awk '$2 ~ /:0849$/ && $4=="0A" {ok=1} END {exit !ok}' /proc/net/tcp; }
[ "$(id -u)" = 0 ] || exit 1
case "${1:-}" in
on)
    if running; then echo "[OK] FTP juz dziala PID=$p"; exit 0; fi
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
    p=$!; echo "$p" > "$PIDFILE"
    sleep 1
    if running && port_busy; then
        echo "[OK] FTP $IP:$PORT PID=$p; staging 256 KiB; do off lub reboot."
        echo '[UWAGA] Anonimowy FTP bez szyfrowania; tylko izolowana siec. Nie uruchamiaj plikow z upload.'
    else
        if running; then kill "$p"; fi
        rm -f "$PIDFILE"; echo '[BLAD] Brak potwierdzenia nasluchu.'; exit 1
    fi ;;
off)
    if running; then kill "$p" || exit 1; sleep 1; fi
    if running || port_busy; then echo '[BLAD] Port nadal zajety; sprawdz nasluch.'; exit 1; fi
    rm -f "$PIDFILE"
    echo '[STOP] Nasluch wylaczony. Zamknij klienta FTP; pozostale sesje do 120 s. Pliki pozostaja w RAM.' ;;
status)
    if running; then echo "[OK] FTP PID=$p"; else echo '[INFO] Brak zarzadzanego nasluchu.'; fi
    netstat -lntp 2>/dev/null | grep -E ':(21|2121)[[:space:]]' || true
    if mounted; then df -k "$BASE"; fi ;;
*) echo "Uzycie: sh $0 on|off|status"; exit 2;;
esac
