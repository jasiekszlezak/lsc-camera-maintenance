#!/bin/sh
# Read-only diagnostic snapshot. No service modifications or reboots.
echo '=== LSC v4.5 RC1 - STABILITY SNAPSHOT ==='
date
cat /proc/uptime
echo '=== MEMORY ==='
grep -E '^(MemTotal|MemFree|MemAvailable|Buffers|Cached|SReclaimable|Shmem|SwapFree):' /proc/meminfo
cat /proc/loadavg
echo '=== APP PID (pidof) ==='
pidof anyka_ipc || true
echo '=== APP STATUS ==='
for p in $(pidof anyka_ipc 2>/dev/null); do
    echo "PID $p"
    grep -E '^(Name|State|VmSize|VmRSS|Threads):' "/proc/$p/status" 2>/dev/null || true
done
echo '=== NETSTAT LISTENERS ==='
netstat -lntp 2>/dev/null | grep -E ':(21|23|24|88|89|2121|6668|8012|8765)[[:space:]]' || true
echo '=== PROC TCP LISTENERS (independent of netstat) ==='
for f in /proc/net/tcp /proc/net/tcp6; do
    [ -r "$f" ] || continue
    echo "$f"
    awk '$4 == "0A" && $2 ~ /:(0058|0059|1A0C|1F4C|223D)$/ {print $2, "state=" $4, "inode=" $10}' "$f"
done
echo '=== WATCHDOG ==='
cat /tmp/lsc_watchdog_state/status 2>/dev/null || true
tail -25 /tmp/sd/logs/watchdog.log 2>/dev/null || true
echo '=== KERNEL WARNINGS ==='
dmesg 2>/dev/null | grep -Ei 'out of memory|oom|killed process|segfault|mmc.*error|I/O error' | tail -25
