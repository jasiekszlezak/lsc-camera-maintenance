#!/bin/sh
# LSC v4.5 RC1 - foreground maintenance session; no boot hooks.
PORT=2121
BASE=/tmp/lsc-maintenance
LOCK=/tmp/lsc-ftp-v45.lock
PID=

port_open() {
    netstat -lnt 2>/dev/null | awk '$4 ~ /:2121$/ && $NF == "LISTEN" {found=1} END {exit !found}'
}
now() { awk '{print int($1)}' /proc/uptime; }
cleanup() {
    if [ -n "$PID" ]; then
        kill "$PID" 2>/dev/null || true
        wait "$PID" 2>/dev/null || true
    fi
    rmdir "$LOCK" 2>/dev/null || true
    echo '[STOP] Nasluch FTP zakonczony. Zamknij klienta FTP; katalog RAM pozostaje do weryfikacji.'
}
case "${1:-}" in
    status)
        netstat -lntp 2>/dev/null | awk '$4 ~ /:(21|2121)$/ && $6 == "LISTEN"'
        [ ! -e /tmp/sd/ENABLE_FTP ] || echo '[UWAGA] Stary FTP ma aktywny znacznik autostartu.'
        ls -ld "$BASE" "$BASE/upload" 2>/dev/null || true
        exit 0 ;;
    on) ;;
    *) echo "Uzycie: sh $0 on [1-20 minut] | status"; exit 2 ;;
esac
MIN=${2:-20}
case "$MIN" in 1|2|3|4|5|6|7|8|9|10|11|12|13|14|15|16|17|18|19|20) ;; *) echo '[BLAD] Podaj 1-20 minut.'; exit 2 ;; esac
[ "$(id -u)" = 0 ] || { echo '[BLAD] Wymagana lokalna konsola administratora.'; exit 1; }
for cmd in tcpsvd ftpd netstat awk chown chmod; do
    command -v "$cmd" >/dev/null 2>&1 || { echo "[BLAD] Brak $cmd"; exit 1; }
done
netstat -lnt >/dev/null 2>&1 || { echo '[BLAD] Nie mozna sprawdzic portow.'; exit 1; }
if port_open; then echo '[BLAD] Port 2121 zajety. Zamknij poprzedni test.'; exit 1; fi
mkdir "$LOCK" 2>/dev/null || { echo '[BLAD] Inna sesja lub pozostala blokada. Sprawdz procesy.'; exit 1; }
trap cleanup EXIT
trap 'exit 130' INT
trap 'exit 143' TERM HUP
umask 022
# Parent cannot be altered by the FTP user. Do not serve the SD card or /.
if [ -L "$BASE" ] || [ -L "$BASE/upload" ]; then echo '[BLAD] Dowiazanie w katalogu roboczym.'; exit 1; fi
mkdir -p "$BASE" "$BASE/upload" || exit 1
chown 0:0 "$BASE" || exit 1
chmod 755 "$BASE" || exit 1
chown nobody "$BASE/upload" || exit 1
chmod 755 "$BASE/upload" || exit 1
printf 'LSC v4.5 maintenance - staging only\n' > "$BASE/README.txt" || exit 1
chmod 644 "$BASE/README.txt" || exit 1
START=$(now)
case "$START" in ''|*[!0-9]*) echo '[BLAD] Brak poprawnego uptime.'; exit 1 ;; esac
END=$((START + MIN * 60))
tcpsvd 0 "$PORT" ftpd -w -a nobody -t 60 -T 120 "$BASE" &
PID=$!
sleep 1
if ! kill -0 "$PID" 2>/dev/null || ! port_open; then echo '[BLAD] FTP nie uruchomil nasluchu.'; exit 1; fi
echo "[OK] FTP :$PORT, maksymalnie $MIN min, katalog $BASE/upload. Ctrl+C konczy nasluch."
echo '[UWAGA] FTP anonimowy, bez szyfrowania. Tylko izolowana siec. Nie uruchamiaj plikow z upload.'
while kill -0 "$PID" 2>/dev/null; do
    CURRENT=$(now)
    case "$CURRENT" in ''|*[!0-9]*) echo '[BLAD] Brak uptime; zamykam nasluch.'; exit 1 ;; esac
    [ "$CURRENT" -lt "$END" ] || break
    sleep 1
done
