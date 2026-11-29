#!/bin/sh
# RC3 - optional secondary IPv4 address, no gateway/DNS or primary changes.
SD=/tmp/sd
IF=wlan0
MAC=02:00:00:00:00:01
CONF="$SD/network_rc3/NETWORK.conf"
MARK="$SD/ENABLE_NETWORK_RC3"
[ "$(id -u)" = 0 ] || { echo '[ERROR] root required'; exit 1; }
[ -f "$CONF" ] && [ ! -L "$CONF" ] || { echo '[ERROR] missing config'; exit 1; }
ADDR=$(sed -n 's/^SERVICE_IP=//p' "$CONF")
case "$ADDR" in 192.168.50.*) ;; *) echo '[ERROR] invalid subnet'; exit 1;; esac
OCT=${ADDR##*.}
case "$OCT" in ''|*[!0-9]*|0*|????*) echo '[ERROR] invalid host'; exit 1;; esac
[ "$OCT" -ge 2 ] && [ "$OCT" -le 254 ] && [ "$ADDR" = "192.168.50.$OCT" ] || { echo '[ERROR] invalid address'; exit 1; }
CIDR="$ADDR/24"
identity() { [ "$(cat /sys/class/net/$IF/address 2>/dev/null)" = "$MAC" ]; }
ready() {
    identity || return 1
    ip addr show "$IF" 2>/dev/null | awk -v target="$CIDR" '$1=="inet" && $2 ~ /^192\.168\.50\.[0-9]+\/24$/ && $2 != target && $0 !~ / secondary([[:space:]]|$)/ {ok=1} END{exit !ok}' || return 1
    ip route show 2>/dev/null | awk '$1=="default" && $2=="via" && $3=="192.168.50.1" && $4=="dev" && $5=="wlan0" {ok=1} END{exit !ok}'
}
exists() { ip addr show "$IF" 2>/dev/null | awk -v target="$CIDR" '$1=="inet" && $2==target {ok=1} END{exit !ok}'; }
secondary() { ip addr show "$IF" 2>/dev/null | awk -v target="$CIDR" '$1=="inet" && $2==target && $0 ~ / secondary([[:space:]]|$)/ {ok=1} END{exit !ok}'; }
apply() {
    ready || { echo '[SKIP] primary address, route or MAC not ready'; return 1; }
    if exists; then
        secondary || { echo '[SKIP] target is not a secondary address'; return 1; }
        echo "[OK] $CIDR already present"; return 0
    fi
    echo "[CHECK] ARP duplicate detection $ADDR"
    arping -D -I "$IF" -c 3 -w 5 "$ADDR" || { echo '[SKIP] ARP conflict or probe error'; return 1; }
    ready || { echo '[SKIP] network changed during probe'; return 1; }
    ip addr add "$CIDR" dev "$IF" || return 1
    secondary || { echo '[WARN] added address not reported as secondary; inspect manually'; return 1; }
    echo "[OK] $CIDR added; primary, gateway and DNS unchanged"
}
case "${1:-}" in
apply) apply ;;
boot)
    [ -f "$MARK" ] || { echo '[SKIP] disabled'; exit 0; }
    n=0
    while [ "$n" -lt 12 ]; do
        [ -f "$MARK" ] || exit 0
        if ready; then apply; exit $?; fi
        n=$((n+1)); sleep 10
    done
    echo '[SKIP] network not ready within boot window'; exit 1 ;;
status)
    echo "Service IP: $CIDR"
    if [ -f "$MARK" ]; then echo 'Autostart: enabled'; else echo 'Autostart: disabled'; fi
    ip addr show "$IF"; ip route show
    [ ! -f /tmp/lsc-network-rc3.log ] || cat /tmp/lsc-network-rc3.log ;;
remove)
    identity || exit 1
    if secondary; then ip addr del "$CIDR" dev "$IF"; elif exists; then echo '[SKIP] refusing to remove primary address'; exit 1; else echo '[OK] address absent'; fi ;;
*) echo 'Usage: NETWORK_RC3.sh apply|boot|status|remove'; exit 2;;
esac
