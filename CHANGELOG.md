# Changelog

- RC5 portable network configuration (2026-11-29): shared declarative configuration, automatic primary IPv4 selection for FTP, optional secondary IP with inferred subnet, no hardcoded device MAC/gateway in current scripts. Local fixture tests only; pending device validation.

- v4.6 RC5 (2026-11-27): read-only storage status and 10-second I/O sampling; warnings below 512/64 MiB; field tested.
- RC4: optional direct SD bind mount, fallback on mount failure; field boot and ~113-minute test confirmed.
- RC3 FTP HF3: listener identification with binary `cmp`; actual stop confirmed. HF1 (`tr` missing) and HF2 (`read -d` unsupported) superseded.
- RC3: optional secondary IP, MAC/route validation and ARP DAD, bounded boot attempt. Manual application confirmed; autostart not enabled.
- RC2: MemAvailable, adaptive 256/64 KiB log cap, PID and OOM evidence, socket parser and heartbeat.
- RC1: periodic 512 KiB runtime log cap, 6.5-hour system run with an application OOM/recovery.
- v4.5: maintenance FTP and stability snapshot; 20-minute foreground FTP.
- v4.4: existing Full HD quality profile, SD-only bind mount, RAM-mode application.

Planned, not released: RC6 reconnect persistence, v4.7 Security Core, v4.8 Performance Core, v5.0 Windows device manager.
