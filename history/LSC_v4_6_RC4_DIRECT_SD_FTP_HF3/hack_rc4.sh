#!/bin/sh
# LSC Outdoor AK39EV330 - SD-only autostart for LSC/Tuya + RTSP v4.4 Quality
# RC4: optional direct SD bind; default RAM mode retained. No flash writes.

SD=/tmp/sd
PATCH_NAME=anyka_ipc_v4
PATCH="$SD/$PATCH_NAME"
RAM_APP=/tmp/anyka_ipc
ORIG=/usr/bin/anyka_ipc
START_SCRIPT="$SD/anyka_ipc.sh"
SYSTEM_START=/usr/sbin/anyka_ipc.sh
QUALITY_CFG="$SD/_ht_hw_settings_quality_v4_4.ini"
QUALITY_RAM=/tmp/_ht_hw_settings_quality_v4_4.ini
QUALITY_TARGET=/etc/config/_ht_hw_settings.ini
EXPECTED_QUALITY=2f57bd6f84511660cc477e9b2199e607
LOG="$SD/logs/autostart.log"
EXPECTED_ORIG=c05ea3bd828f58ce48094b7aa5db63fc
EXPECTED_PATCH=83d02f6a7fafbf97f9e30d1d18ca8245

mkdir -p "$SD"
mount /dev/mmcblk0p1 "$SD" 2>/dev/null || \
mount /dev/mmcblk0 "$SD" 2>/dev/null || \
mount --bind /mnt "$SD" 2>/dev/null || true
mkdir -p "$SD/logs"

: > "$LOG"
exec >>"$LOG" 2>&1

echo "[AUTOSTART] start: $(date 2>/dev/null || echo brak-daty)"
echo "[AUTOSTART] karta: $SD"

# The marker is needed only to enter this early boot hook. Remove the RAM copy
# so anyka_ipc chooses normal LSC/Tuya mode instead of AP mode.
rm -f /tmp/_ht_ap_mode.conf
rm -f /tmp/_ak39_factory.ini

# Stop the temporary AP DHCP server. The stock boot continues with station mode
# using the Wi-Fi credentials already stored by LSC/Tuya.
killall udhcpd 2>/dev/null || true
ifconfig wlan0 0.0.0.0 2>/dev/null || true

# Start optional local maintenance services after the network comes back.
/bin/sh "$SD/services.sh" >/tmp/lsc_services.log 2>&1 &

# DISABLE_RTSP allows booting the original application while keeping the card.
if [ -e "$SD/DISABLE_RTSP" ]; then
    echo "[AUTOSTART] DISABLE_RTSP present - stock anyka_ipc remains active."
    exit 0
fi

[ -f "$PATCH" ] || { echo "[AUTOSTART] ERROR: missing $PATCH"; exit 1; }
[ -f "$START_SCRIPT" ] || { echo "[AUTOSTART] ERROR: missing $START_SCRIPT"; exit 1; }

ORIG_MD5=$(md5sum "$ORIG" 2>/dev/null | awk '{print $1}')
PATCH_MD5=$(md5sum "$PATCH" 2>/dev/null | awk '{print $1}')
echo "[AUTOSTART] original MD5: $ORIG_MD5"
echo "[AUTOSTART] patch MD5:    $PATCH_MD5"

if [ "$ORIG_MD5" != "$EXPECTED_ORIG" ]; then
    echo "[AUTOSTART] ERROR: firmware version differs; patch not started."
    exit 1
fi
if [ "$PATCH_MD5" != "$EXPECTED_PATCH" ]; then
    echo "[AUTOSTART] ERROR: invalid v4 binary; patch not started."
    exit 1
fi

# Optional quality profile. It is copied to RAM and bind-mounted over the
# stock configuration. DISABLE_QUALITY restores factory video parameters.
if [ -e "$SD/DISABLE_QUALITY" ]; then
    echo "[QUALITY] disabled by marker DISABLE_QUALITY; factory profile remains active."
elif [ -f "$QUALITY_CFG" ]; then
    QUALITY_MD5=$(md5sum "$QUALITY_CFG" 2>/dev/null | awk '{print $1}')
    echo "[QUALITY] profile MD5: $QUALITY_MD5"
    if [ "$QUALITY_MD5" = "$EXPECTED_QUALITY" ]; then
        cp "$QUALITY_CFG" "$QUALITY_RAM" && chmod 644 "$QUALITY_RAM"
        if mount --bind "$QUALITY_RAM" "$QUALITY_TARGET"; then
            echo "[QUALITY] v4.4 profile mounted: 1536/2048 kbps, QP 22-40."
        else
            echo "[QUALITY] WARNING: bind mount failed; factory profile remains active."
            rm -f "$QUALITY_RAM"
        fi
    else
        echo "[QUALITY] WARNING: invalid profile checksum; factory profile remains active."
    fi
else
    echo "[QUALITY] profile missing; factory profile remains active."
fi

# Direct SD is opt-in. Removing the marker restores original RAM mode.
DIRECT=0
if [ -e "$SD/ENABLE_DIRECT_SD_RC4" ]; then
    echo "[RC4] direct SD requested."
    if [ -x "$PATCH" ] && awk -v sd="$SD" '$2==sd && $3=="vfat" && $4 !~ /(^|,)noexec(,|$)/ {ok=1} END{exit !ok}' /proc/mounts; then
        if mount --bind "$PATCH" "$ORIG"; then
            if awk -v dst="$ORIG" '$2==dst && $3=="vfat" && $4 !~ /(^|,)noexec(,|$)/ {ok=1} END{exit !ok}' /proc/mounts && [ -x "$ORIG" ]; then
                DIRECT=1
                echo "[RC4] MODE=direct_sd"
            else
                echo "[RC4] direct mount verification failed; undoing mount."
                umount "$ORIG" || { echo "[RC4] ERROR: cannot undo mount"; exit 1; }
            fi
        fi
    fi
    [ "$DIRECT" = 1 ] || echo "[RC4] direct unavailable; falling back to RAM."
fi
if [ "$DIRECT" = 0 ]; then
    cp "$PATCH" "$RAM_APP" || { echo "[AUTOSTART] ERROR: copy to RAM failed"; exit 1; }
    chmod 755 "$RAM_APP"
    mount --bind "$RAM_APP" "$ORIG" || { echo "[AUTOSTART] ERROR: bind anyka_ipc failed"; exit 1; }
    echo "[RC4] MODE=ram"
fi
chmod 755 "$START_SCRIPT"

mount --bind "$START_SCRIPT" "$SYSTEM_START" || { echo "[AUTOSTART] ERROR: bind anyka_ipc.sh failed"; exit 1; }

echo "[AUTOSTART] v4 mounted over stock application."

# If stock anyka_ipc raced us and is already running, restart through the
# patched launch script. Otherwise the normal boot sequence starts it later.
if pidof anyka_ipc >/dev/null 2>&1; then
    echo "[AUTOSTART] restarting already running stock process."
    /bin/sh "$SYSTEM_START" restart
else
    echo "[AUTOSTART] anyka_ipc not running yet; stock boot will start v4."
fi

echo "[AUTOSTART] hook complete."
sync
exit 0
