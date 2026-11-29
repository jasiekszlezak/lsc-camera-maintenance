#!/bin/sh
# LSC Outdoor AK3918EV330 - FTP Maintenance v4.5 (SD-only)
# Bez zmian w hack.sh, services.sh, anyka_ipc_v4 i watchdog.
# Uzycie: sh /tmp/sd/FTP_SERWIS.sh on [minuty] | off | status

SD=/tmp/sd
[ -d "$SD" ] || SD=/mnt
PIDFILE=/tmp/lsc_ftp_service.pid
TOKENFILE=/tmp/lsc_ftp_token
DEADLINEFILE=/tmp/lsc_ftp_deadline
LOG="$SD/logs/ftp_maintenance.log"
SELF="$SD/FTP_SERWIS.sh"

log_event() {
    [ -d "$SD/logs" ] || mkdir -p "$SD/logs" 2>/dev/null
    echo "$(date 2>/dev/null || echo no-date) $*" >> "$LOG" 2>/dev/null || true
}

numeric_pid() {
    case "$1" in
        ''|*[!0-9]*) return 1 ;;
        *) [ "$1" -gt 1 ] 2>/dev/null ;;
    esac
}

get_pid() {
    [ -r "$PIDFILE" ] || return 1
    IFS= read -r FTP_PID < "$PIDFILE" || true
    numeric_pid "$FTP_PID"
}

is_managed() {
    get_pid || return 1
    kill -0 "$FTP_PID" 2>/dev/null || return 1
    [ -r "/proc/$FTP_PID/cmdline" ] || return 1
    # Sprawdzamy nazwe programu, aby nie zabic obcego procesu przy ponownym uzyciu PID.
    tr '\000' ' ' < "/proc/$FTP_PID/cmdline" | grep -q 'tcpsvd' || return 1
    tr '\000' ' ' < "/proc/$FTP_PID/cmdline" | grep -q 'ftpd' || return 1
    return 0
}

port_open() {
    netstat -lnt 2>/dev/null | grep -Eq ':21[[:space:]]'
}

cleanup_state() {
    rm -f "$TOKENFILE" "$DEADLINEFILE" "$PIDFILE"
}

stop_managed() {
    if is_managed; then
        localpid="$FTP_PID"
        # Token usuwamy przed kill: opozniony timer nie zatrzyma nowej sesji.
        rm -f "$TOKENFILE" "$DEADLINEFILE"
        kill "$localpid" 2>/dev/null || true
        rm -f "$PIDFILE"
        log_event "FTP OFF: stopped tcpsvd pid=$localpid"
        echo "[OK] FTP port 21: wylaczono proces nasluchujacy (PID $localpid)."
        echo "     Istniejace polaczenia FTP moga pozostac do zakonczenia transferu."
    else
        cleanup_state
        if port_open; then
            echo "[UWAGA] Port 21 jest zajety przez inna usluge; niczego nie zatrzymano."
            echo "        Sprawdz 'ps' i czy nie istnieje ENABLE_FTP."
            return 1
        fi
        echo "[OK] Brak zarzadzanego FTP; niczego nie trzeba zatrzymywac."
    fi
}

show_status() {
    if is_managed; then
        echo "[OK] FTP aktywny, PID tcpsvd: $FTP_PID, katalog: $SD"
        if [ -r "$DEADLINEFILE" ]; then
            deadline=$(cat "$DEADLINEFILE" 2>/dev/null)
            now=$(awk '{print int($1)}' /proc/uptime 2>/dev/null)
            case "$deadline:$now" in
                *[!0-9:]*|'':*) echo "     Automatyczne wylaczenie: zaplanowane" ;;
                *) left=$((deadline - now)); [ "$left" -gt 0 ] || left=0
                   echo "     Do automatycznego wylaczenia: ok. ${left} s" ;;
            esac
        else
            echo "     [UWAGA] Nie ustawiono czasu wylaczenia (tryb instalacyjny)."
        fi
    elif port_open; then
        echo "[UWAGA] Port 21 jest otwarty, ale nie jest zarzadzany przez v4.5."
    else
        echo "[OK] FTP nie jest uruchomiony."
    fi
    if [ -e "$SD/ENABLE_FTP" ]; then
        echo "[UWAGA] ENABLE_FTP istnieje: stary mechanizm moze wlaczyc FTP po restarcie!"
    fi
}

start_managed() {
    minutes=${1:-20}
    case "$minutes" in
        ''|*[!0-9]*) echo "[BLAD] Czas podaj w minutach: 1-120."; return 2 ;;
    esac
    [ "$minutes" -ge 1 ] 2>/dev/null && [ "$minutes" -le 120 ] 2>/dev/null || {
        echo "[BLAD] Dozwolony czas: 1-120 minut."; return 2;
    }
    if [ -e "$SD/ENABLE_FTP" ]; then
        echo "[BLAD] Istnieje ENABLE_FTP (stary, trwaly sposob startu)."
        echo "       Najpierw zmien nazwe na ENABLE_FTP.disabled; bez restartu."
        return 1
    fi
    if [ ! -f "$SELF" ]; then
        echo "[BLAD] Brak $SELF. Skopiuj plik do katalogu glownego karty SD."
        return 1
    fi
    if is_managed && [ -s "$TOKENFILE" ]; then
        echo "[INFO] FTP jest juz aktywny z limitem czasu."
        show_status
        echo "       Aby zmienic czas: najpierw 'off', potem 'on MINUTY'."
        return 0
    fi
    if ! is_managed; then
        if port_open; then
            echo "[BLAD] Port 21 juz nasluchuje. Nie uruchamiam drugiego FTP."
            echo "       Nie wylaczam cudzej uslugi automatycznie."
            return 1
        fi
        # Dzieki SD jako katalogowi bazowemu FTP nie wystawiamy calego /.
        (trap '' HUP; exec tcpsvd 0 21 ftpd -w "$SD" -t 1800) </dev/null >/dev/null 2>&1 &
        echo $! > "$PIDFILE"
        sleep 1
        if ! is_managed || ! port_open; then
            echo "[BLAD] tcpsvd nie uruchomil sie; sprawdz dostepnosc tcpsvd i ftpd."
            cleanup_state
            return 1
        fi
    fi
    # Token zabezpiecza nowa sesje przed starym, opoznionym timerem.
    now=$(awk '{print int($1)}' /proc/uptime 2>/dev/null)
    [ -n "$now" ] || now=0
    seconds=$((minutes * 60))
    token="$$-$now-$FTP_PID"
    echo "$token" > "$TOKENFILE"
    echo $((now + seconds)) > "$DEADLINEFILE"
    # Proces w tle dziala niezaleznie od sesji Telnet; nie zapisuje ciagle na SD.
    (trap '' HUP; sleep "$seconds"; exec /bin/sh "$SELF" timeout "$token") </dev/null >/dev/null 2>&1 &
    log_event "FTP ON: pid=$FTP_PID duration=${minutes}m root=$SD"
    echo "[OK] FTP dziala na porcie 21 przez maksymalnie $minutes minut."
    echo "     Katalog FTP: $SD (karta SD), bez restartu kamery."
    echo "     Po pracy: sh $SELF off"
}

case "${1:-}" in
    on|start) start_managed "${2:-20}" ;;
    off|stop) stop_managed ;;
    status) show_status ;;
    timeout)
        if [ -n "${2:-}" ] && [ -r "$TOKENFILE" ] && \
           [ "$(cat "$TOKENFILE" 2>/dev/null)" = "$2" ]; then
            log_event "FTP TIMEOUT: automatic stop"
            stop_managed
        fi
        ;;
    *)
        echo "LSC v4.5 FTP MAINTENANCE"
        echo "  sh $SELF on 20  # wlacz FTP na 20 minut"
        echo "  sh $SELF status # sprawdz stan i limit czasu"
        echo "  sh $SELF off    # wylacz FTP od razu"
        exit 2 ;;
esac
