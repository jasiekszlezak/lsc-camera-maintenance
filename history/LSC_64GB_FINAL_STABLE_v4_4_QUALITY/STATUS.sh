#!/bin/sh
SD=/tmp/sd
[ -d "$SD" ] || SD=/mnt

echo "=== PROCESY ==="
ps w | grep -E '[a]nyka_ipc|[d]aemon|[t]elnetd|[f]tpd|[l]sc-watchdog'
echo
echo "=== BINARKA ==="
PID=$(pidof anyka_ipc 2>/dev/null | awk '{print $1}')
if [ -n "$PID" ]; then
    echo "PID: $PID"
    ls -l "/proc/$PID/exe" 2>/dev/null || true
    md5sum "/proc/$PID/exe" 2>/dev/null || true
else
    echo "Brak procesu anyka_ipc"
fi

echo
echo "=== PROFIL JAKOSCI ==="
if grep -q 'main_target_kbps *= *1536' /etc/config/_ht_hw_settings.ini 2>/dev/null; then
    echo "Profil: v4.4 QUALITY aktywny"
elif [ -e "$SD/DISABLE_QUALITY" ]; then
    echo "Profil: fabryczny (DISABLE_QUALITY)"
else
    echo "Profil: fabryczny lub profil QUALITY nie zostal zamontowany"
fi
grep -E 'main_(width|height|fps|goplen|target_kbps|max_kbps|minqp|maxqp|br_mode)' /etc/config/_ht_hw_settings.ini 2>/dev/null || true
mount 2>/dev/null | grep '_ht_hw_settings' || true

echo
echo "=== PAMIEC ==="
grep -E 'MemTotal|MemFree|Buffers|Cached' /proc/meminfo 2>/dev/null

echo
echo "=== UPTIME ==="
cat /proc/uptime 2>/dev/null

echo
echo "=== POLACZENIA RTSP ==="
netstat -ant 2>/dev/null | grep -E ':(88|89)[[:space:]]' || true

echo
echo "=== PORTY ==="
netstat -lntp 2>/dev/null | grep -E ':21|:23|:24|:(88|89|554)[[:space:]]|:6668|:8012|:8765' || true

echo
echo "=== WATCHDOG STATUS ==="
if [ -f /tmp/lsc-watchdog.pid ]; then
    WDPID=$(cat /tmp/lsc-watchdog.pid 2>/dev/null)
    echo "PID: $WDPID"
    kill -0 "$WDPID" 2>/dev/null && echo "Proces: aktywny" || echo "Proces: nieaktywny"
else
    echo "Brak PID file"
fi
cat /tmp/lsc_watchdog_state/status 2>/dev/null || true

echo
echo "=== WATCHDOG LOG ==="
tail -80 "$SD/logs/watchdog.log" 2>/dev/null || echo "Brak logu watchdoga"

echo
echo "=== AUTOSTART ==="
cat "$SD/logs/autostart.log" 2>/dev/null || true

echo
echo "=== USLUGI ==="
cat "$SD/logs/services_status.txt" 2>/dev/null || true

echo
echo "=== KONIEC LOGU APLIKACJI ==="
tail -80 /tmp/LSC_RTSP_RUNTIME.log 2>/dev/null || true
