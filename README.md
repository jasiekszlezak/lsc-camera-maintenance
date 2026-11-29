# LSC Camera Maintenance Toolkit

**Unlocking RTSP. Optimizing resources. Extending hardware capabilities.**

![Platform](https://img.shields.io/badge/Platform-Embedded%20Linux-blue)
![Architecture](https://img.shields.io/badge/Architecture-ARM-blue)
![SoC](https://img.shields.io/badge/SoC-Anyka%20AK3918EV330-555555)
![BusyBox](https://img.shields.io/badge/BusyBox-1.30.1-555555)
![Streaming](https://img.shields.io/badge/Streaming-RTSP-green)
![Version](https://img.shields.io/badge/Version-v4.6%20RC5.1-orange)
![Status](https://img.shields.io/badge/Status-Experimental-orange)

Developed by [**JNL Software**](https://www.jnlsoftware.pl) · [Polska wersja dokumentacji](README_PL.md)

> An experimental, device-specific Embedded Linux toolkit for restoring local RTSP access and improving the maintainability of an LSC Smart Connect outdoor IP camera based on the Anyka AK3918EV330 platform.

**Current snapshot:** v4.6 RC5 with the portable network configuration update (RC5.1), 2026-11-29. This is an independent project, not an official LSC, Anyka or Tuya product.

## Project motivation — unlocking local RTSP

The project began with a practical limitation: local RTSP streaming was disabled by default on the tested LSC Smart Connect camera. Video was available through the manufacturer's mobile application, but direct RTSP access from third-party software such as VLC was not available in its original configuration.

The initial objective was to restore local RTSP access while preserving the original LSC/Tuya integration and Full HD video quality. Through device analysis, reverse engineering and incremental testing, the project evolved into a broader maintenance, diagnostics and resource-optimization toolkit for severely resource-constrained hardware.

The goal is to give device owners greater control over their own hardware, improve interoperability and extend the useful life of existing IoT devices without rewriting internal firmware partitions.

**Important:** RTSP restoration was demonstrated on the test device using a compatible patched application. The public repository contains maintenance scripts and technical documentation, not the patched executable or a universal RTSP unlocking utility.

## Key features

| Component | Purpose |
| --- | --- |
| RTSP restoration | Local main and secondary streams on the tested, modified device; Full HD quality profile and VLC playback. |
| Adaptive watchdog (RC2) | Low-memory monitoring, runtime log size control, PID changes, OOM evidence and hourly heartbeat. |
| Network Manager (RC3) | Optional secondary IPv4 service address while preserving the primary configuration. |
| Portable networking (RC5.1) | Configurable interface, MAC and service IP; automatic primary IPv4 detection for FTP. |
| Direct SD (RC4) | Optional executable bind mount directly from microSD, with RAM-mode fallback on mount failure. |
| Storage Manager (RC5) | Manual, read-only storage health reports, FAT warnings and kernel I/O statistics. |
| FTP Maintenance (HF3 lineage) | Manually started temporary FTP, 256 KiB staging tmpfs and listener ownership checks. |

## Scope and requirements

Tested on one owner-operated LSC Smart Connect outdoor camera with:

- Anyka AK3918EV330, ARM Embedded Linux and BusyBox 1.30.1.
- Approximately 35 MiB of usable RAM and a 64 GB microSD card.
- An existing compatible SD bootstrap and a compatible, locally obtained patched application.

**This is a source snapshot, not an installer or a firmware image.** No manufacturer firmware, patched executable, hardware INI, private MAC, active service markers, credentials or recordings are distributed. No generic patch generator is available in this repository. Do not copy the whole overlay over a running system. Compatibility with other models or firmware revisions is not guaranteed.

## Architecture — Direct SD memory optimization

The earlier implementation copied the modified executable into RAM-backed tmpfs before bind-mounting it over the original executable path. On a device with approximately 35 MiB of usable RAM, this created substantial memory pressure.

```text
Previous mode (RAM)
  microSD -> executable copy in tmpfs -> bind mount -> camera application

Optional RC4 mode (Direct SD)
  microSD ---------------------------> bind mount -> camera application
```

Direct SD removes the additional tmpfs copy and allows Linux to reclaim eligible file-backed code pages. The application still needs RAM to execute, and the SD card remains essential during operation. The original RAM mode is retained; the automatic fallback handles mount failure, not every subsequent application or storage failure. Never overwrite the active SD executable.

## Network configuration — start here

**No hardcoded camera IP in the current Network Manager or FTP Maintenance scripts.**

Copy [`sd-overlay/network_rc3/NETWORK.conf.example`](sd-overlay/network_rc3/NETWORK.conf.example) to `NETWORK.conf` in the same directory on your own SD card (`/tmp/sd/network_rc3/NETWORK.conf` on the camera). Install the matching `NETWORK_COMMON.sh`, `NETWORK_RC3.sh` and `maintenance_v45/FTP_RC2.sh` together, not individually.

```ini
INTERFACE=wlan0
FTP_BIND=auto
CAMERA_MAC=
SERVICE_IP=
```

This default uses the current primary IPv4 address for manually started FTP, without altering DHCP, gateway or DNS. The optional fixed secondary address is disabled until you configure `CAMERA_MAC` and `SERVICE_IP`; its prefix is inferred from the current primary address. Use `FTP_BIND=service` for that assigned secondary address, or an explicit local IPv4 address. FTP never falls back to a wildcard bind in the updated script. If DHCP changes while FTP is running, stop and start it again.

| Setting | Meaning |
| --- | --- |
| `INTERFACE` | Camera network interface (default: `wlan0`). |
| `FTP_BIND` | `auto`, `service`, or an explicit local IPv4 address. |
| `CAMERA_MAC` | Your camera's MAC address, required for the optional secondary IP. |
| `SERVICE_IP` | Optional secondary IPv4 maintenance address, outside the dynamic DHCP pool or appropriately reserved. |

See the [step-by-step network guide](docs/NETWORK_CONFIGURATION.md) ([Polish](docs/NETWORK_CONFIGURATION_PL.md)). Never enable a secondary IP without verifying DHCP exclusion/reservation; an ARP probe is not a reservation. Historical scripts contain old example constants and are not for deployment. The portable network update has passed local tests but still requires physical-device validation.

### Local RTSP playback

On an existing compatible installation with RTSP already restored, open VLC and select **Media > Open Network Stream**. Replace `<camera-ip>` with your camera's actual IPv4 address:

```text
rtsp://<camera-ip>:88/videoMain
rtsp://<camera-ip>:89/videoSub
```

These are the main and secondary stream endpoints used on the test device. The public scripts alone do not enable these endpoints on unmodified stock firmware. Do not expose RTSP or maintenance ports to the Internet.

## Experimental results

| Metric | RC2 — RAM mode | RC4 — Direct SD |
| --- | ---: | ---: |
| Available RAM (near two hours) | 2708 KiB (2.64 MiB) | 7384 KiB (7.21 MiB) |
| Additional available RAM | — | 4676 KiB (4.57 MiB) |
| Relative increase in available RAM | — | +172.7% |
| Configured video quality profile | Full HD | Full HD |

RC4 memory observations:

| Time after startup | Available RAM |
| --- | ---: |
| 10 min | 7580 KiB |
| 28 min | 7692 KiB |
| 113 min | 7384 KiB |

RC4's boot log and mount table confirmed direct SD mode. The same application PID and zero watchdog failures were observed during the reported RC4 run. These are individual field measurements, not controlled benchmarks; the 24-hour test is not yet documented. The percentage describes an increase in **available RAM**, not a reduction in total RAM usage or a guaranteed result on other devices.

RC2 still has a preventive reboot after 129600 s (36 h), and five consecutive failed health checks can trigger a reboot.

## Repository structure

| Path | Description |
| --- | --- |
| `sd-overlay/` | Latest reviewed source snapshot. |
| `sd-overlay/network_rc3/NETWORK.conf.example` | User-editable network configuration template. |
| `reference/` | Historical bootstrap reference only. |
| `history/` | Older scripts, including failed HF1/HF2 revisions; not recommended for deployment. |
| `docs/` | Network guides, release notes and provenance. |
| `tests/` | Local network configuration tests. |
| [`CHANGELOG.md`](CHANGELOG.md) | Development history. |
| [`NOTICE.md`](NOTICE.md) | Publication and ownership information. |
| [`SHA256SUMS.txt`](SHA256SUMS.txt) | Snapshot integrity manifest. |

The original boot mechanism depends on device-specific stock firmware behavior; no universal compatibility is claimed.

## On-device checks (existing installation only)

```sh
cat /tmp/lsc_watchdog_state/status
sh /tmp/sd/maintenance_v45/STORAGE_RC5.sh status
sh /tmp/sd/maintenance_v45/STORAGE_RC5.sh sample
```

The RC5 `sample` command observes kernel counters over 10 seconds, with no synthetic writes. A warning about improper FAT unmount requires offline backup and inspection, not online repair. RC2 rotates its own watchdog history above 128 KiB to 64 KiB; RC5 does not rotate or delete files.

## Security and safety

Use only on equipment you own or administer with permission. The historical services script can enable passwordless root Telnet and unrestricted legacy FTP using markers; **these are not secure**. No marker enabling them is shipped in this public archive. Existing stock services may still be open.

- Do not expose camera or maintenance ports to the Internet. Isolate the device and disable legacy services when safe.
- Use temporary maintenance FTP only during supervised transfers. FTP is anonymous and plaintext; stopping its listener may leave sessions active for up to 120 seconds.
- Verify file integrity before executing uploaded scripts.
- Never overwrite the active SD executable or run filesystem repair on a mounted card.
- Back up the card and retain physical access before making changes.

## Development roadmap

- [x] Device-specific RTSP restoration (tested with a locally obtained patched application).
- [x] Runtime log control and adaptive watchdog.
- [x] Secondary service IP and maintenance FTP compatibility fixes.
- [x] Direct SD memory optimization — initial physical-device testing.
- [x] Read-only storage diagnostics — physical-device testing.
- [x] Portable network configuration — local testing.
- [ ] Physical-device validation of the portable network update and extended network persistence.
- [ ] Documented long-duration stability testing.
- [ ] Security hardening of legacy maintenance services.
- [ ] CPU and RTSP performance optimization.
- [ ] Advanced backup and recovery toolkit.
- [ ] JNL LSC Device Manager for Windows.

## Publication and licensing

No license grant is asserted for third-party code or firmware. Review ownership and choose a license for the original scripts before offering redistribution rights. See [`NOTICE.md`](NOTICE.md). Historical code is retained for review, not recommended for deployment. No warranty or support for other hardware is implied.

## About JNL Software

[JNL Software](https://www.jnlsoftware.pl) develops software solutions, IT automation tools and system integration utilities. This project explores Embedded Linux engineering, IoT interoperability and resource optimization on existing hardware.

**Embedded Linux Engineering · IoT · System Diagnostics · Resource Optimization**

---

Independent research and development project. Not affiliated with or endorsed by LSC Smart Connect, Anyka or Tuya.
