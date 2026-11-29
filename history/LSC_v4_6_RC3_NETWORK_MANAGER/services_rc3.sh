#!/bin/sh
SD=/tmp/sd
[ -d "$SD" ] || SD=/mnt
STATUS="$SD/logs/services_status.txt"

# Sieć i usługi kamery potrzebują czasu po starcie.
sleep 20
: > "$STATUS"
echo "start: $(date 2>/dev/null || echo brak-daty)" >> "$STATUS"

if [ -e "$SD/ENABLE_TELNET" ]; then
    if ! netstat -lnt 2>/dev/null | grep -q ':24 '; then
        telnetd -p 24 -l /bin/sh >/dev/null 2>&1 &
        echo "telnet: port 24 enabled (no password)" >> "$STATUS"
    else
        echo "telnet: port 24 already active" >> "$STATUS"
    fi
else
    echo "telnet: disabled" >> "$STATUS"
fi

if [ -e "$SD/ENABLE_FTP" ]; then
    if ! netstat -lnt 2>/dev/null | grep -q ':21 '; then
        tcpsvd 0 21 ftpd -w / -t 1800 >/dev/null 2>&1 &
        echo "ftp: port 21 enabled" >> "$STATUS"
    else
        echo "ftp: port 21 already active" >> "$STATUS"
    fi
else
    echo "ftp: disabled" >> "$STATUS"
fi

if [ -e "$SD/DISABLE_WATCHDOG" ]; then
    echo "watchdog: disabled by marker DISABLE_WATCHDOG" >> "$STATUS"
elif [ -x "$SD/watchdog.sh" ]; then
    if [ -f /tmp/lsc-watchdog.pid ] && kill -0 "$(cat /tmp/lsc-watchdog.pid 2>/dev/null)" 2>/dev/null; then
        echo "watchdog: already active" >> "$STATUS"
    else
        rm -f /tmp/lsc-watchdog.pid
        cp "$SD/watchdog.sh" /tmp/lsc-watchdog
        chmod 755 /tmp/lsc-watchdog
        /tmp/lsc-watchdog >/tmp/lsc_watchdog_console.log 2>&1 &
        echo "watchdog: v4.3 enabled; 300s startup grace (package v4.4 Quality)" >> "$STATUS"
    fi
else
    echo "watchdog: missing" >> "$STATUS"
fi

# Status usług po początkowej fazie startu; nie wpływa na watchdog.
sleep 30
netstat -lntp 2>/dev/null | grep -E ':21|:23|:24|:(88|89)[[:space:]]|:6668|:8012|:8765' >> "$STATUS" 2>/dev/null || true
# RC3: optional, bounded one-shot secondary IP restoration.
if [ -f "$SD/ENABLE_NETWORK_RC3" ] && [ -f "$SD/network_rc3/NETWORK_RC3.sh" ]; then
    /bin/sh "$SD/network_rc3/NETWORK_RC3.sh" boot >/tmp/lsc-network-rc3.log 2>&1 &
fi
exit 0
