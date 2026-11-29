#!/bin/sh
# LSC v4.6 RC2: conservative memory and health monitoring.
SD=/tmp/sd
[ -d "$SD" ] || SD=/mnt
LOG="$SD/logs/watchdog.log"
STATE=/tmp/lsc_watchdog_state
PIDFILE=/tmp/lsc-watchdog.pid
RUNTIME_LOG=/tmp/LSC_RTSP_RUNTIME.log
MEMFILE=/proc/meminfo
TCPFILE=/proc/net/tcp
CHECK_INTERVAL=60
START_GRACE=300
FAIL_LIMIT=5
MAX_UPTIME=129600
MAX_RTSP_CONNECTIONS=20
HEARTBEAT_EVERY=3600

number() { case "$1" in ''|*[!0-9]*) return 1;; *) return 0;; esac; }
read_uptime() { awk '{print int($1); exit}' /proc/uptime 2>/dev/null; }
available_kb() {
    awk '/^MemAvailable:/ {print $2; found=1; exit} END {if(!found) exit 1}' "$MEMFILE" 2>/dev/null
}
# One IPv4 socket snapshot; exact local ports, only ESTABLISHED for clients.
read_sockets() {
    awk 'NR==1 {if ($1!="sl") exit 1; header=1; next}
        NF>=4 {split($2,a,":"); p=toupper(a[2]); s=$4;
        if(s=="0A") {if(p=="0058") m=1; if(p=="0059") subp=1;
          if(p=="1A0C" || p=="1F4C" || p=="223D") t=1}
        if(s=="01" && (p=="0058" || p=="0059")) c++}
        END {if(!header) exit 1; print m+0,subp+0,t+0,c+0}' "$TCPFILE" 2>/dev/null
}
cap_runtime_log() {
    [ -f "$RUNTIME_LOG" ] && [ ! -L "$RUNTIME_LOG" ] || return 0
    bytes=$(wc -c < "$RUNTIME_LOG" 2>/dev/null) || return 0
    number "$bytes" || return 0
    limit=262144
    if number "$1" && [ "$1" -lt 2048 ]; then limit=65536; fi
    [ "$bytes" -ge "$limit" ] || return 0
    : > "$RUNTIME_LOG" || return 0
    # Count without constant writes to the SD card.
    CAPS=$((CAPS+1))
}
log_event() {
    # Limit watchdog history without holding the entire log in RAM.
    if [ -f "$LOG" ] && [ ! -L "$LOG" ]; then
        n=$(wc -c < "$LOG" 2>/dev/null)
        if number "$n" && [ "$n" -gt 131072 ]; then
            tail -c 65536 "$LOG" > "$LOG.rc2new" && mv "$LOG.rc2new" "$LOG"
        fi
    fi
    printf '%s %s\n' "$(date 2>/dev/null)" "$*" >> "$LOG"
}
set_status() { printf '%s\n' "$*" > "$STATE/status"; }
read_oom_counter() { awk '$1=="oom_kill" {print $2; exit}' /proc/vmstat 2>/dev/null; }
# Capture selected recent lines, not a huge dump. May include earlier events.
record_oom_evidence() {
    for f in /var/log/messages /var/log/messages.0 /var/log/messages.1; do
        [ -f "$f" ] || continue
        grep -Ei 'invoked oom-killer|out of memory:|killed process|oom_reaper' "$f" 2>/dev/null | tail -8 | while IFS= read -r line; do
            log_event "OOM_EVIDENCE $f $line"
        done
    done
    dmesg 2>/dev/null | grep -Ei 'invoked oom-killer|out of memory:|killed process|oom_reaper' | tail -8 | while IFS= read -r line; do
        log_event "OOM_EVIDENCE dmesg $line"
    done
}
app_rss() { awk '/^VmRSS:/ {print $2; exit}' "/proc/$1/status" 2>/dev/null; }
safe_reboot() {
    log_event "REBOOT reason=$* mem_available=${MEM}KB pid=${APP_PID:-none} rss=${RSS:-unknown}KB caps=$CAPS"
    set_status "REBOOT: $*"
    sync
    sleep 3
    reboot
    sleep 300
}
# MAIN
mkdir -p "$SD/logs" "$STATE" || exit 1
printf '%s\n' "$$" > "$PIDFILE"
CAPS=0; FAILS=0; RTSP_FAILS=0; LAST_HEARTBEAT=0
LAST_PID=; LAST_MEM_STATE=; LAST_OOM=$(read_oom_counter)
log_event "START watchdog v4.6 RC2 grace=${START_GRACE}s interval=${CHECK_INTERVAL}s fail_limit=$FAIL_LIMIT max_uptime=$MAX_UPTIME"
set_status "GRACE ${START_GRACE}s"
# Start log limiting during grace; do not make health decisions yet.
i=0
while [ "$i" -lt "$START_GRACE" ]; do
    MEM=$(available_kb) || MEM=unknown
    cap_runtime_log "$MEM"
    sleep 30
    i=$((i+30))
done
log_event 'ACTIVE grace period completed'
while true; do
    UPTIME=$(read_uptime)
    MEM=$(available_kb) || MEM=unknown
    cap_runtime_log "$MEM"
    MEM_STATE=unknown
    if number "$MEM"; then
        MEM_STATE=normal
        [ "$MEM" -ge 2048 ] || MEM_STATE=low
        [ "$MEM" -ge 1024 ] || MEM_STATE=critical
    fi
    if [ "$MEM_STATE" != "$LAST_MEM_STATE" ]; then
        log_event "MEMORY state=$MEM_STATE available=${MEM}KB caps=$CAPS"
        LAST_MEM_STATE=$MEM_STATE
    fi
    APP_PIDS=$(pidof anyka_ipc 2>/dev/null); pid_rc=$?
    APP_PID=; RSS=unknown; PROC=unknown
    if [ "$pid_rc" -eq 0 ]; then
        for p in $APP_PIDS; do
            if number "$p" && [ -r "/proc/$p/status" ]; then APP_PID=$p; PROC=1; break; fi
        done
    elif [ "$pid_rc" -eq 1 ]; then PROC=0; fi
    if [ -n "$APP_PID" ]; then
        RSS=$(app_rss "$APP_PID"); number "$RSS" || RSS=unknown
        if [ -n "$LAST_PID" ] && [ "$APP_PID" != "$LAST_PID" ]; then
            log_event "APP_PID_CHANGE old=$LAST_PID new=$APP_PID rss=${RSS}KB mem_available=${MEM}KB"
            record_oom_evidence
        fi
        LAST_PID=$APP_PID
    fi
    OOM=$(read_oom_counter)
    if number "$OOM"; then
        if number "$LAST_OOM" && [ "$OOM" -gt "$LAST_OOM" ]; then
            log_event "OOM_COUNTER old=$LAST_OOM new=$OOM"
            record_oom_evidence
        fi
        LAST_OOM=$OOM
    fi
    P88=unknown; P89=unknown; PTUYA=unknown; RTSP_CONN=unknown
    if sockets=$(read_sockets); then
        set -- $sockets
        if [ "$#" -eq 4 ]; then P88=$1; P89=$2; PTUYA=$3; RTSP_CONN=$4; fi
    fi
    # Unknown observations never count toward reboot. Memory is advisory.
    if [ "$PROC" = unknown ] || [ "$P88" = unknown ] || [ "$PTUYA" = unknown ]; then
        [ "$FAILS" -eq 0 ] || log_event 'HEALTH unknown; resetting consecutive failure count'
        FAILS=0
    elif [ "$PROC" = 1 ] && [ "$P88" = 1 ] && [ "$PTUYA" = 1 ]; then
        [ "$FAILS" -eq 0 ] || log_event "OK health recovered after $FAILS failed checks"
        FAILS=0
    else
        FAILS=$((FAILS+1))
        log_event "WARN health $FAILS/$FAIL_LIMIT process=$PROC rtsp88=$P88 tuya=$PTUYA mem_available=${MEM}KB"
        [ "$FAILS" -lt "$FAIL_LIMIT" ] || safe_reboot "persistent health failure process=$PROC rtsp88=$P88 tuya=$PTUYA"
    fi
    if number "$RTSP_CONN" && [ "$RTSP_CONN" -gt "$MAX_RTSP_CONNECTIONS" ]; then
        RTSP_FAILS=$((RTSP_FAILS+1))
        log_event "WARN excessive RTSP connections $RTSP_FAILS/$FAIL_LIMIT count=$RTSP_CONN"
        [ "$RTSP_FAILS" -lt "$FAIL_LIMIT" ] || safe_reboot "excessive RTSP connections count=$RTSP_CONN"
    else RTSP_FAILS=0; fi
    if number "$UPTIME"; then
        [ "$UPTIME" -lt "$MAX_UPTIME" ] || safe_reboot "preventive uptime=${UPTIME}s"
        if [ $((UPTIME-LAST_HEARTBEAT)) -ge "$HEARTBEAT_EVERY" ]; then
            FREE_SD=$(df -k "$SD" 2>/dev/null | awk 'NR==2 {print $4}')
            log_event "HEALTH uptime=${UPTIME}s mem_available=${MEM}KB pid=${APP_PID:-none} rss=${RSS}KB rtsp_conn=$RTSP_CONN fails=$FAILS log_caps=$CAPS sd_free_kb=${FREE_SD:-unknown}"
            LAST_HEARTBEAT=$UPTIME
        fi
    fi
    set_status "ACTIVE uptime=${UPTIME:-unknown}s mem_available=${MEM}KB pid=${APP_PID:-none} rss=${RSS}KB rtsp_conn=$RTSP_CONN fails=$FAILS log_caps=$CAPS memory=$MEM_STATE"
    sleep 30
    MEM=$(available_kb) || MEM=unknown
    cap_runtime_log "$MEM"
    sleep 30
done
