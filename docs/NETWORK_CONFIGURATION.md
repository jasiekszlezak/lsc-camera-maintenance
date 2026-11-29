# Configure the camera IP for your own network

This guide applies to the **RC5 portable network configuration update**, not scripts under `history/`. Existing compatible installation required. Back up files and keep physical access. Do not copy the full overlay to a running camera.

1. On the camera, inspect the interface: `ip addr show wlan0`, `ip route show`, `cat /sys/class/net/wlan0/address`. The primary address may come from DHCP or static configuration. Prefer a DHCP reservation in your router for a persistent primary IP.
2. Copy `sd-overlay/network_rc3/NETWORK.conf.example` as `NETWORK.conf` in that directory on your SD card. The camera path is `/tmp/sd/network_rc3/NETWORK.conf`. Use plain `KEY=value`, no quotes or inline comments; LF and CRLF accepted. The real configuration is ignored by Git.
3. For ordinary maintenance leave `INTERFACE=wlan0`, `FTP_BIND=auto`, `CAMERA_MAC=` and `SERVICE_IP=`. No secondary address will be added. If there is no config file at all, FTP also defaults to auto on wlan0. Invalid config prevents new FTP startup.
4. To use an optional secondary address, set the actual MAC and a free IP in the primary subnet (example below). Verify the IP is excluded from DHCP or reserved and not in use. The prefix is inferred from the primary IPv4 (/1–/30); gateway and DNS are not changed. The Network Manager requires a matching MAC, one primary global address and a default route on the interface. An ARP probe checks immediate duplicates only.

Example ONLY (replace every device-specific value):

```ini
INTERFACE=wlan0
FTP_BIND=service
CAMERA_MAC=02:00:00:00:00:01
SERVICE_IP=192.168.50.250
```

`FTP_BIND=auto` selects the current primary address; `service` selects the secondary address only if already assigned; an explicit IPv4 selects that local address only if assigned to the configured interface. FTP does not bind to `0.0.0.0` in the updated script. Multiple primary addresses make auto selection fail instead of guessing. If the IP changes during an FTP session, reconnect to the new address after `off` and `on`.

## Existing installations: update and check

Stop the old FTP listener and close clients before replacing scripts. Compare checksums, syntax-check and back up the existing files. Install these three matching files from `sd-overlay/`: `network_rc3/NETWORK_COMMON.sh`, `network_rc3/NETWORK_RC3.sh`, `maintenance_v45/FTP_RC2.sh`. Do not replace private configuration with an example if you already have one; migrate its values. A legacy config containing only SERVICE_IP needs the actual CAMERA_MAC added for alias use.

From the camera console, after setting the optional secondary address:

```sh
sh /tmp/sd/network_rc3/NETWORK_RC3.sh status
sh /tmp/sd/network_rc3/NETWORK_RC3.sh apply
```

Check real RTSP streaming and the mobile application. Only after the DHCP check and manual test, optional boot restoration: `touch /tmp/sd/ENABLE_NETWORK_RC3; sync`. It is one-shot, not reconnect persistence. To undo, remove the marker and call `NETWORK_RC3.sh remove` from the primary address console; the script refuses primary-address removal. Remove an old alias before changing SERVICE_IP. Do not change the main address from these scripts.

Temporary FTP: `sh /tmp/sd/maintenance_v45/FTP_RC2.sh on`, `status`, `off`. Connect to the reported IP on port 2121, anonymous FTP only on isolated LAN during supervised work. No Internet exposure. Close client sessions before stopping. Legacy port 21/24 and historical FTP scripts are not changed and may be insecure. For RTSP use `rtsp://<camera-ip>:88/videoMain` and `rtsp://<camera-ip>:89/videoSub`.

Rollback: stop FTP, remove optional alias while its matching configuration is still present, disable the boot marker, restore backed-up scripts and configuration. No flash changes. The portable revision is locally tested, not yet tested on the physical Anyka camera.
