#!/bin/sh
# Shared network configuration. Never execute configuration as shell code.
network_config() {
    IF=wlan0
    MAC=
    ADDR=
    FTP_BIND=auto
    [ -e "$1" ] || return 0
    [ -f "$1" ] && [ ! -L "$1" ] || return 1
    parsed=$(awk '
      { sub(/\r$/, "") }
      /^[[:space:]]*(#|$)/ {next}
      { n=index($0,"="); if(!n){bad=1; next}; k=substr($0,1,n-1); v=substr($0,n+1);
        if(k !~ /^(INTERFACE|CAMERA_MAC|SERVICE_IP|FTP_BIND)$/ || seen[k]++ || v !~ /^[A-Za-z0-9_.:-]*$/){bad=1;next}
        val[k]=v }
      END {if(bad) exit 1; print ("INTERFACE" in val ? val["INTERFACE"] : "wlan0"); print val["CAMERA_MAC"]; print val["SERVICE_IP"]; print ("FTP_BIND" in val ? val["FTP_BIND"] : "auto"); print "END"}' "$1") || return 1
    IF=$(printf '%s\n' "$parsed" | sed -n '1p')
    MAC=$(printf '%s\n' "$parsed" | sed -n '2p' | awk '{print tolower($0)}')
    ADDR=$(printf '%s\n' "$parsed" | sed -n '3p')
    FTP_BIND=$(printf '%s\n' "$parsed" | sed -n '4p')
    case "$IF" in ''|*[!a-zA-Z0-9_.-]*|.*|-*) return 1;; esac
    [ -z "$MAC" ] || printf '%s\n' "$MAC" | grep -Eq '^([0-9a-f]{2}:){5}[0-9a-f]{2}$' || return 1
    [ -z "$ADDR" ] || ipv4_valid "$ADDR" || return 1
    case "$FTP_BIND" in auto|service) ;; *) ipv4_valid "$FTP_BIND" || return 1;; esac
}
ipv4_valid() {
    awk -v a="$1" 'BEGIN {n=split(a,b,"."); if(n!=4) exit 1; for(i=1;i<=4;i++) if(b[i]!~/^(0|[1-9][0-9]?[0-9]?)$/ || b[i]>255) exit 1; if(b[1]<1 || b[1]==127 || b[1]>=224) exit 1; exit 0}'
}
# Require exactly one primary global IPv4 address; ambiguous interfaces fail closed.
primary_cidr() {
    ip addr show "$IF" 2>/dev/null | awk '$1=="inet" && $0 ~ / scope global([[:space:]]|$)/ && $0 !~ / secondary([[:space:]]|$)/ {a=$2;n++} END{if(n==1) print a; else exit 1}'
}
local_address() {
    ip addr show "$IF" 2>/dev/null | awk -v a="$1" '$1=="inet" && $0 ~ / scope global([[:space:]]|$)/ {split($2,b,"/");if(b[1]==a)ok=1} END{exit !ok}'
}
# Return target CIDR if distinct, usable and in same IPv4 subnet as primary.
service_cidr() {
    ipv4_valid "$1" || return 1
    ipv4_valid "${2%/*}" || return 1
    awk -v a="$1" -v p="$2" 'function num(s, b,i,v){split(s,b,".");v=0;for(i=1;i<=4;i++)v=v*256+b[i];return v} BEGIN{if(split(p,c,"/")!=2 || c[2]!~/^[0-9]+$/ || c[2]<1 || c[2]>30)exit 1; size=1;for(i=c[2];i<32;i++)size*=2; x=num(a); y=num(c[1]); net=int(y/size)*size; if(x==y || x<=net || x>=net+size-1)exit 1; print a "/" c[2]}'
}
# Resolve FTP bind without changing the interface; no wildcard fallback.
ftp_bind_address() {
    case "$FTP_BIND" in
      auto) p_cidr=$(primary_cidr) || return 1; bind=${p_cidr%/*} ;;
      service) bind=$ADDR; [ -n "$bind" ] || return 1 ;;
      *) bind=$FTP_BIND ;;
    esac
    ipv4_valid "$bind" && local_address "$bind" || return 1
    printf '%s\n' "$bind"
}
