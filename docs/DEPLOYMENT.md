# Existing-device deployment notes

The overlay is a reference layout, not a bulk install. On a compatible, already modified camera, use an individual update only after comparing source checksums, checking shell syntax and saving the previous file. Keep the manufacturer binary and hardware profile local. `hack.sh` checks exact original and modified MD5 values and requires the device-specific early bootstrap. Do not execute it interactively on a running camera. To try Direct SD on the original supported device, the `ENABLE_DIRECT_SD_RC4` marker is opt-in; remove it from the card and reboot to recover RAM mode. The automatic fallback handles mount failure only.

`NETWORK_RC3.sh apply|status|remove` is manual; `boot` is a bounded one-shot called by services only with `ENABLE_NETWORK_RC3`. It does not repair Wi-Fi reconnects. Never enable without checking the DHCP pool.

`FTP_RC2.sh on|status|off` is temporary staging; uses the current primary IPv4 by default; see [network configuration](NETWORK_CONFIGURATION.md). Install the matching common helper and both updated scripts as a set. Stop old FTP before replacing scripts. After stopping, confirm no remaining sessions; staged files remain in RAM until reboot. Use full paths for installation.

`STORAGE_RC5.sh status|sample` is read-only and assumes `/dev/mmcblk0p1` mounted at `/tmp/sd`. The 512/64 MiB thresholds are advisory. A nearly full recording card may be normal for loop recording, but this was not confirmed.

Check after any change: RTSP actual image, mobile app, watchdog status, PID, available RAM, mounts, kernel warnings. A watchdog port check alone is not proof of streaming.
