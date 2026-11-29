#!/bin/sh
# RC3 - optional secondary IPv4 address, no gateway/DNS or primary changes.
SD=/tmp/sd
CONF="$SD/network_rc3/NETWORK.conf"
MARK="$SD/ENABLE_NETWORK_RC3"
[ "$(id -u)" = 0 ] || { echo '[ERROR] root required'; exit 1; }
[ -f "$SD/network_rc3/NETWORK_COMMON.sh" ] || exit 1
. "$SD/network_rc3/NETWORK_COMMON.sh"
network_config "$CONF" || { echo '[ERROR] invalid NETWORK.conf'; exit 1; }
[ -n "$ADDR" ] && [ -n "$MAC" ] || { echo '[SKIP] configure SERVICE_IP and CAMERA_MAC first'; exit 1; }
identity() { [ "$(cat /sys/class/net/$IF/address 2>/dev/null)" = "$MAC" ]; }
ready() {
    identity || return 1
    primary=$(primary_cidr) || return 1
    CIDR=$(service_cidr "$ADDR" "$primary") || return 1
    ip route show 2>/dev/null | awk -v iface="$IF" -v target="$ADDR" '$1=="default" && $2=="via" && $3!=target && $4=="dev" && $5==iface {ok=1} $1=="default" && $2=="via" && $3==target {bad=1} END{exit (!ok || bad)}'
}
exists() { ip addr show "$IF" 2>/dev/null | awk -v target="$CIDR" '$1=="inet" && $2==target {ok=1} END{exit !ok}'; }
secondary() { ip addr show "$IF" 2>/dev/null | awk -v target="$CIDR" '$1=="inet" && $2==target && $0 ~ / secondary([[:space:]]|$)/ {ok=1} END{exit !ok}'; }
apply() {
    ready || { echo '[SKIP] primary address, route or MAC not ready'; return 1; }
    if exists; then
        secondary || { echo '[SKIP] target is not a secondary address'; return 1; }
        echo "[OK] $CIDR already present"; return 0
    fi
    if local_address "$ADDR"; then echo '[SKIP] target already assigned with different prefix'; return 1; fi
    echo "[CHECK] ARP duplicate detection $ADDR"
    arping -D -I "$IF" -c 3 -w 5 "$ADDR" || { echo '[SKIP] ARP conflict or probe error'; return 1; }
    before="$CIDR"; before_primary="$primary"
    ready && [ "$CIDR" = "$before" ] && [ "$primary" = "$before_primary" ] || { echo '[SKIP] network changed during probe'; return 1; }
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
    echo "Service IP: $ADDR"
    if ready; then echo "Resolved CIDR: $CIDR"; else echo "Network not ready or configuration invalid"; fi
    if [ -f "$MARK" ]; then echo 'Autostart: enabled'; else echo 'Autostart: disabled'; fi
    ip addr show "$IF"; ip route show
    [ ! -f /tmp/lsc-network-rc3.log ] || cat /tmp/lsc-network-rc3.log ;;
remove)
    identity || exit 1
    CIDR=$(ip addr show "$IF" 2>/dev/null | awk -v a="$ADDR" '$1=="inet" {split($2,b,"/");if(b[1]==a){n++;v=$2}} END{if(n==1)print v;else if(n>1)exit 1}') || exit 1
    [ -n "$CIDR" ] || { echo '[OK] address absent'; exit 0; }
    if secondary; then ip addr del "$CIDR" dev "$IF"; elif exists; then echo '[SKIP] refusing to remove primary address'; exit 1; else echo '[OK] address absent'; fi ;;
*) echo 'Usage: NETWORK_RC3.sh apply|boot|status|remove'; exit 2;;
esac
