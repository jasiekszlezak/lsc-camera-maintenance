#!/bin/sh
# LSC Outdoor AK39EV330 - watchdog v4.6 RC1 (log cap only)
# Nie restartuje procesu podczas rozruchu. Po trwałej awarii wykonuje pełny reboot.

SD=/tmp/sd
[ -d "$SD" ] || SD=/mnt
LOG="$SD/logs/watchdog.log"
STATE=/tmp/lsc_watchdog_state
PIDFILE=/tmp/lsc-watchdog.pid

CHECK_INTERVAL=60
START_GRACE=300          # 5 minut na pełną inicjalizację Wi-Fi, Tuya i enkoderów
FAIL_LIMIT=5             # 5 kolejnych błędów = ok. 5 minut trwałej awarii
MAX_UPTIME=129600        # 36 godzin - restart prewencyjny przed obserwowanym zawieszeniem
LOW_MEM_KB=2500          # MemFree + Buffers + Cached
MAX_RTSP_CONNECTIONS=20
HEARTBEAT_EVERY=21600    # wpis stanu co 6 godzin

# v4.6 RC1: bound the app log in tmpfs, preserving the open inode.
RUNTIME_LOG=/tmp/LSC_RTSP_RUNTIME.log
RUNTIME_LOG_LIMIT=524288

cap_runtime_log() {
    [ -f "$RUNTIME_LOG" ] && [ ! -L "$RUNTIME_LOG" ] || return 0
    bytes=$(wc -c < "$RUNTIME_LOG" 2>/dev/null) || return 0
    case "$bytes" in ''|*[!0-9]*) return 0 ;; esac
    [ "$bytes" -ge "$RUNTIME_LOG_LIMIT" ] || return 0
    : > "$RUNTIME_LOG" || return 0
}

mkdir -p "$SD/logs" "$STATE"
echo $$ > "$PIDFILE"

log_event() {
    echo "$(date 2>/dev/null || echo no-date) $*" >> "$LOG"
    sync
}

set_status() {
    echo "$*" > "$STATE/status"
}

read_uptime() {
    awk '{print int($1)}' /proc/uptime 2>/dev/null
}

available_kb() {
    awk '
        /^MemFree:/ {f=$2}
        /^Buffers:/ {b=$2}
        /^Cached:/ {c=$2}
        END {print f+b+c}
    ' /proc/meminfo 2>/dev/null
}

port_listen() {
    netstat -lnt 2>/dev/null | grep -q ":$1 "
}

app_pid_ok() {
    pidof anyka_ipc >/dev/null 2>&1
}

tuya_ok() {
    port_listen 6668 || port_listen 8012 || port_listen 8765
}

health_ok() {
    app_pid_ok && port_listen 88 && tuya_ok
}

safe_reboot() {
    REASON="$1"
    log_event "REBOOT reason=$REASON"
    set_status "REBOOT: $REASON"
    sync
    sleep 3
    reboot
    sleep 300
}

log_event "START watchdog v4.6 RC1 grace=${START_GRACE}s interval=${CHECK_INTERVAL}s fail_limit=${FAIL_LIMIT} max_uptime=${MAX_UPTIME}s"
set_status "GRACE ${START_GRACE}s"
sleep "$START_GRACE"

FAILS=0
LOWMEM_FAILS=0
RTSP_FAILS=0
LAST_HEARTBEAT=0
set_status "ACTIVE"
log_event "ACTIVE grace period completed"

while true; do
    cap_runtime_log
    UPTIME=$(read_uptime)
    [ -n "$UPTIME" ] || UPTIME=0
    MEM=$(available_kb)
    [ -n "$MEM" ] || MEM=999999
    RTSP_CONN=$(netstat -ant 2>/dev/null | grep -E ':(88|89)[[:space:]]' | grep -v LISTEN | wc -l)

    if [ "$UPTIME" -ge "$MAX_UPTIME" ]; then
        safe_reboot "preventive uptime=${UPTIME}s mem=${MEM}KB rtsp_conn=${RTSP_CONN}"
    fi

    if health_ok; then
        if [ "$FAILS" -gt 0 ]; then
            log_event "OK health recovered after ${FAILS} failed checks"
        fi
        FAILS=0
    else
        FAILS=$((FAILS + 1))
        PROC=0; P88=0; PTUYA=0
        app_pid_ok && PROC=1
        port_listen 88 && P88=1
        tuya_ok && PTUYA=1
        log_event "WARN health ${FAILS}/${FAIL_LIMIT} process=${PROC} rtsp88=${P88} tuya=${PTUYA} mem=${MEM}KB"
        if [ "$FAILS" -ge "$FAIL_LIMIT" ]; then
            safe_reboot "persistent health failure process=${PROC} rtsp88=${P88} tuya=${PTUYA}"
        fi
    fi

    if [ "$MEM" -lt "$LOW_MEM_KB" ]; then
        LOWMEM_FAILS=$((LOWMEM_FAILS + 1))
        log_event "WARN low memory ${LOWMEM_FAILS}/${FAIL_LIMIT} mem=${MEM}KB"
        if [ "$LOWMEM_FAILS" -ge "$FAIL_LIMIT" ]; then
            safe_reboot "low memory mem=${MEM}KB"
        fi
    else
        LOWMEM_FAILS=0
    fi

    if [ "$RTSP_CONN" -gt "$MAX_RTSP_CONNECTIONS" ]; then
        RTSP_FAILS=$((RTSP_FAILS + 1))
        log_event "WARN excessive RTSP connections ${RTSP_FAILS}/${FAIL_LIMIT} count=${RTSP_CONN}"
        if [ "$RTSP_FAILS" -ge "$FAIL_LIMIT" ]; then
            safe_reboot "excessive RTSP connections count=${RTSP_CONN}"
        fi
    else
        RTSP_FAILS=0
    fi

    if [ $((UPTIME - LAST_HEARTBEAT)) -ge "$HEARTBEAT_EVERY" ]; then
        log_event "HEALTH uptime=${UPTIME}s mem=${MEM}KB rtsp_conn=${RTSP_CONN} fails=${FAILS}"
        LAST_HEARTBEAT=$UPTIME
    fi

    set_status "ACTIVE uptime=${UPTIME}s mem=${MEM}KB rtsp_conn=${RTSP_CONN} fails=${FAILS}"
    sleep "$CHECK_INTERVAL"
done
