#!/bin/sh
# RC5 Storage Manager - read-only, on-demand, BusyBox compatible.
SD=/tmp/sd
PROC=/proc
export LC_ALL=C

mount_report() {
    awk -v sd="$SD" '$2==sd {n++; print "Mount:", $1,$2,$3,$4; if ($4 ~ /(^|,)ro(,|$)/) ro=1; if ($1!="/dev/mmcblk0p1" || $3!="vfat") other=1} END {if(n!=1 || other){print "[WARN] Nieoczekiwane montowanie SD"; exit 1} if(ro) print "[WARN] SD tylko do odczytu"; else print "[OK] SD zamontowana rw (nie jest to test zapisu)"}' "$PROC/mounts"
}
space_report() {
    df -k "$SD" | awk 'NR>1 && $1=="/dev/mmcblk0p1" && $2>0 {n++; printf "Pojemnosc: %.0f KiB; wolne: %.0f KiB (%.2f%%); zajete: %.2f%%\n",$2,$4,100*$4/$2,100*$3/$2; if ($4<65536) print "[CRITICAL] Wolne ponizej 64 MiB"; else if ($4<524288) print "[WARN] Wolne ponizej 512 MiB"; else print "[OK] Wolne co najmniej 512 MiB"} END {if(n!=1){print "[WARN] Brak wiarygodnego df"; exit 1}}'
}
log_report() {
    for name in autostart.log services_status.txt watchdog.log watchdog_before_v4_2_fix.log; do
        f="$SD/logs/$name"
        if [ -f "$f" ] && [ ! -L "$f" ]; then
            n=$(wc -c < "$f") || continue
            printf '%s: %s B\n' "$name" "$n"
            if [ "$n" -gt 262144 ]; then echo '[INFO] Ponad 256 KiB; rozwazyc archiwizacje offline'; fi
        fi
    done
}
errors_report() {
    dmesg 2>/dev/null | awk '
        {s=tolower($0)}
        s ~ /volume was not properly unmounted/ {dirty++; next}
        s ~ /i\/o error|buffer i\/o|blk_update_request.*error|fat-fs.*(error|corrupt|read-only)|mmc.*(timeout|timed out|error -[0-9]+|crc error)/ {err++; if(err<=12) print $0}
        END {printf "Nieprawidlowe odmontowanie FAT (wpisy): %d; podejrzane bledy I/O/FAT (wpisy): %d\n",dirty,err; if(dirty) print "[WARN] Kopia danych i kontrola FAT offline"; if(err) print "[WARN] Sprawdz nosnik; nie naprawiaj online"; print "Uwaga: tylko aktualny bufor dmesg; brak wpisow nie dowodzi sprawnosci."}'
}
read_io() {
    awk '$3=="mmcblk0p1" && NF>=14 {print $6,$10,$4,$8; n++} END{if(n!=1)exit 1}' "$PROC/diskstats"
}
case "${1:-status}" in
status)
    echo '=== LSC RC5 STORAGE STATUS (READ ONLY) ==='; date
    mount_report || exit 1
    space_report || exit 1
    echo '=== ACTIVE BINARY MOUNT ==='
    awk '$2=="/usr/bin/anyka_ipc" {print $1,$2,$3,$4}' "$PROC/mounts"
    echo '=== JNL LOGS ==='; log_report
    echo '=== KERNEL ==='; errors_report
    echo '=== IO COUNTERS SINCE BOOT ==='
    awk '$3=="mmcblk0p1" && NF>=14 {printf "Read sectors: %s; write sectors: %s; read IO: %s; write IO: %s\n",$6,$10,$4,$8}' "$PROC/diskstats"
    echo '=== WATCHDOG ==='; cat /tmp/lsc_watchdog_state/status 2>/dev/null || true
    ;;
sample)
    mount_report || exit 1
    a=$(read_io) || exit 1
    t1=$(awk '{print $1}' "$PROC/uptime") || exit 1
    echo '=== SD IO: pomiar 10 s, bez dodatkowych operacji zapisu ==='
    sleep 10
    b=$(read_io) || exit 1
    t2=$(awk '{print $1}' "$PROC/uptime") || exit 1
    awk -v a="$a" -v b="$b" -v t1="$t1" -v t2="$t2" 'BEGIN {split(a,x," "); split(b,y," "); dt=t2-t1; if(dt<=0)exit 1; for(i=1;i<=4;i++)if(y[i]<x[i]){print "[WARN] Licznik zresetowany";exit 1} printf "Czas: %.2f s; odczyt: %.2f KiB/s; zapis: %.2f KiB/s; odczyty: %.2f IO/s; zapisy: %.2f IO/s\n",dt,(y[1]-x[1])/2/dt,(y[2]-x[2])/2/dt,(y[3]-x[3])/dt,(y[4]-x[4])/dt}'
    ;;
*) echo "Uzycie: sh $0 status|sample"; exit 2;;
esac
