# Source provenance

Public historical network values were substituted. In the 2026-11-29 portable configuration update, the current network and FTP scripts were revised and a shared helper added; other current scripts are unchanged. Checksums in this repository refer to public files, not private deployment files.

| Public path | Source archive/member | Change |
|---|---|---|
| `sd-overlay/hack.sh` | `LSC_v4_6_RC4_DIRECT_SD_FTP_HF3.zip` / `hack_rc4.sh` | Unchanged |
| `sd-overlay/anyka_ipc.sh` | `LSC_64GB_FINAL_STABLE_v4_4_QUALITY.zip` / `lscv44/anyka_ipc.sh` | Unchanged |
| `sd-overlay/services.sh` | `LSC_v4_6_RC3_NETWORK_MANAGER.zip` / `services_rc3.sh` | Unchanged |
| `sd-overlay/watchdog.sh` | `LSC_v4_6_RC2_MEMORY_WATCHDOG.zip` / `watchdog_v46_rc2.sh` | Unchanged |
| `sd-overlay/STATUS.sh` | `LSC_64GB_FINAL_STABLE_v4_4_QUALITY.zip` / `lscv44/STATUS.sh` | Unchanged |
| `sd-overlay/maintenance_v45/FTP_RC2.sh` | `LSC_v4_6_RC4_DIRECT_SD_FTP_HF3.zip` / `FTP_RC2_HOTFIX3.sh` | Portable configuration revision, 2026-11-29 |
| `sd-overlay/maintenance_v45/FTP_SERWIS.sh` | `LSC_v4_5_STABILITY_MAINTENANCE_RC1.zip` / `FTP_SERWIS.sh` | Unchanged |
| `sd-overlay/maintenance_v45/STABILITY_DIAG.sh` | `LSC_v4_5_STABILITY_MAINTENANCE_RC1.zip` / `STABILITY_DIAG.sh` | Unchanged |
| `sd-overlay/maintenance_v45/STORAGE_RC5.sh` | `LSC_v4_6_RC5_STORAGE_MANAGER.zip` / `STORAGE_RC5.sh` | Unchanged |
| `sd-overlay/network_rc3/NETWORK_RC3.sh` | `LSC_v4_6_RC3_NETWORK_MANAGER.zip` / `NETWORK_RC3.sh` | Portable configuration revision, 2026-11-29 |
| `sd-overlay/network_rc3/NETWORK.conf.example` | `LSC_v4_6_RC3_NETWORK_MANAGER.zip` / `NETWORK.conf` | Portable configuration revision, 2026-11-29 |
| `reference/boot-hook/hostapd` | `LSC_64GB_FINAL_STABLE_v4_4_QUALITY.zip` / `lscv44/hostapd` | Unchanged |

`sd-overlay/network_rc3/NETWORK_COMMON.sh` and `tests/network_config_test.sh` are new for this update. The historical scripts retain their prior sanitized example values.
