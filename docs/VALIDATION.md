# Packaging validation

76 syntax checks passed across 38 scripts (POSIX sh and local BusyBox ash). No service was executed and no camera access was attempted. This is not a new on-device test. Historical HF1/HF2 are syntactically valid but incompatible with target runtime.

Local BusyBox: BusyBox v1.37.0 (Debian 1:1.37.0-6+b8) multi-call binary.

## 2026-11-29 portable network update

78 syntax checks across 39 shell scripts passed. 42 fixture assertions passed under POSIX sh and 42 under local BusyBox ash with BusyBox awk, grep and sed. Tests cover config parsing, invalid values, CRLF, subnet arithmetic (/23 and /30), primary selection and FTP bind selection, not actual network changes or service lifecycle. No physical camera test or remote repository update performed.
