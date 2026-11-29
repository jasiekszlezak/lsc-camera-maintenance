# LSC Camera Maintenance Toolkit

Experimental SD-card maintenance and diagnostics for an LSC Smart Connect outdoor camera based on Anyka AK3918EV330. Developed as a device-specific project under JNL Software. **Snapshot: v4.6 RC5 – portable network configuration update, 2026-11-29.** Not an official LSC, Anyka or Tuya product.

## What it does
- Low-memory watchdog with bounded runtime log, application PID and OOM evidence, hourly heartbeat.
- Optional secondary IPv4 service address, preserving the primary configuration.
- Optional Direct SD executable bind mount, with fallback on mount failure.
- Manual, read-only storage health and I/O reports.
- Optional, manually started maintenance FTP with a 256 KiB staging tmpfs and listener ownership checks.

## Scope and requirements
Tested on one owner-operated camera with BusyBox 1.30.1, Linux, approximately 35 MiB RAM and a 64 GB microSD. These scripts assume an existing compatible SD bootstrap and a compatible locally obtained patched application. **This is a source snapshot, not an installer or a firmware image.** No manufacturer firmware, patched executable, hardware INI, private MAC, active service markers, credentials, or recordings are distributed. No generic patch generator is available in this repository. Do not copy the whole overlay over a running system.

## Network configuration — start here

**No hardcoded camera IP in the current Network Manager or FTP Maintenance scripts.** Copy [`sd-overlay/network_rc3/NETWORK.conf.example`](sd-overlay/network_rc3/NETWORK.conf.example) to `NETWORK.conf` in the same directory on your own SD card (`/tmp/sd/network_rc3/NETWORK.conf` on the camera). Install the matching `NETWORK_COMMON.sh`, `NETWORK_RC3.sh` and `maintenance_v45/FTP_RC2.sh` together, not individually.

```ini
INTERFACE=wlan0
FTP_BIND=auto
CAMERA_MAC=
SERVICE_IP=
```

This default uses the current primary IPv4 address for manually started FTP, without altering DHCP, gateway or DNS. The optional fixed secondary address is disabled until you configure `CAMERA_MAC` and `SERVICE_IP`; its prefix is inferred from the current primary address. Use `FTP_BIND=service` for that assigned secondary address, or an explicit local IPv4 address. FTP never falls back to a wildcard bind in the updated script. If DHCP changes while FTP is running, stop and start it again. For RTSP, use your camera's actual IP: `rtsp://<camera-ip>:88/videoMain`.

See the [step-by-step network guide](docs/NETWORK_CONFIGURATION.md) ([Polish](docs/NETWORK_CONFIGURATION_PL.md)). Never enable a secondary IP without verifying DHCP exclusion/reservation; an ARP probe is not a reservation. Historical scripts contain old example constants and are not for deployment.

## Security and safety
Use on equipment you own or administer with permission. The historical services script can enable passwordless root Telnet and unrestricted legacy FTP using markers; these are **not secure**. No marker enabling them is shipped in this public archive. Existing stock services may still be open. Do not expose ports to the Internet; isolate the device, disable legacy services when safe, and use temporary maintenance FTP only during supervised transfers. FTP is anonymous and plaintext, and stopping its listener may leave sessions active for up to 120 seconds. Do not run uploaded files without integrity checks. Never overwrite the active SD executable. Never run filesystem repair on a mounted card. Back up the card and keep physical access before changes.

## Files
`sd-overlay/` contains the latest reviewed source snapshot, `reference/` historical bootstrap reference only, `history/` older scripts (including failed HF1/HF2, not recommended), `docs/` release notes and provenance. The original boot mechanism depends on a device-specific stock firmware behavior; no universal compatibility is claimed.

## On-device checks (existing installation only)
```sh
cat /tmp/lsc_watchdog_state/status
sh /tmp/sd/maintenance_v45/STORAGE_RC5.sh status
sh /tmp/sd/maintenance_v45/STORAGE_RC5.sh sample
```
The RC5 `sample` command observes kernel counters over 10 seconds, with no synthetic writes. A warning about improper FAT unmount requires offline backup and inspection, not online repair. RC2 rotates its own watchdog history above 128 KiB to 64 KiB; RC5 does not rotate or delete files.

## Results
On the test camera, RC2 available RAM was 2708 KiB at ~2 h; RC4 measured 7580 KiB at 10 min, 7692 KiB at 28 min and 7384 KiB at 113 min (same PID during the observed RC4 run, zero watchdog failures). RC4's boot log and mount table confirmed direct SD mode. These are individual field measurements, not controlled benchmarks; the 24-hour test is not yet documented. RC2 still has a preventive reboot after 129600 s (36 h), and five consecutive failed health checks can trigger a reboot.

## Publication and licensing
No license grant is asserted for third-party code or firmware. Review ownership and choose a license for the original scripts before offering redistribution rights. See `NOTICE.md`. Historical code is retained for review, not recommended for deployment. No warranty or support for other hardware is implied.
