#!/bin/sh
# Replacement for /usr/sbin/anyka_ipc.sh, bind-mounted from SD.
# /usr/bin/anyka_ipc is already bind-mounted to the v4 binary in /tmp.

MODE="$1"
LOG=/tmp/LSC_RTSP_RUNTIME.log
PATH="$PATH:/bin:/sbin:/usr/bin:/usr/sbin"

start_app() {
    if pidof anyka_ipc >/dev/null 2>&1; then
        echo "anyka_ipc already running"
        return 0
    fi
    echo "[START] launching LSC/Tuya + RTSP v4" >> "$LOG"
    cd /usr/bin 2>/dev/null || cd /
    /usr/bin/anyka_ipc >>"$LOG" 2>&1 &
    return 0
}

stop_app() {
    killall anyka_ipc >/dev/null 2>&1 || true
    sleep 1
    killall -9 anyka_ipc >/dev/null 2>&1 || true
}

case "$MODE" in
    start) start_app ;;
    stop) stop_app ;;
    restart) stop_app; start_app ;;
    *) echo "Usage: $0 start|stop|restart"; exit 3 ;;
esac
exit 0
