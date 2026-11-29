# LSC Camera Maintenance Toolkit – v4.6 RC5

Eksperymentalne narzędzia JNL Software do diagnostyki i utrzymania własnej kamery LSC/Anyka. Repozytorium zawiera skrypty źródłowe, historię zmian i dokumentację, nie firmware ani gotowy instalator. Wersja publiczna nie zawiera binarki producenta, profilu sprzętowego, danych prywatnych ani znaczników włączających usługi.

W `sd-overlay/` znajduje się aktualny zestaw, w `history/` wcześniejsze wersje (również nieudane HF1/HF2), w `docs/` opis i pochodzenie. Nie kopiuj katalogu w całości na działającą kamerę.

## Konfiguracja adresu IP – od tego zacznij

**Nie trzeba edytować kodu skryptów Network Managera ani aktualnego FTP.** Skopiuj [`sd-overlay/network_rc3/NETWORK.conf.example`](sd-overlay/network_rc3/NETWORK.conf.example) jako `NETWORK.conf` w tym samym katalogu na karcie SD (`/tmp/sd/network_rc3/NETWORK.conf` w kamerze).

```ini
INTERFACE=wlan0
FTP_BIND=auto
CAMERA_MAC=
SERVICE_IP=
```

`FTP_BIND=auto` wykrywa bieżący główny adres IPv4. Aby dodać stały adres serwisowy, wpisz rzeczywisty MAC i wolny adres poza pulą DHCP lub z rezerwacją. Maska jest pobierana z obecnej konfiguracji. `FTP_BIND=service` wybiera już przypisany adres serwisowy. RTSP: `rtsp://<IP-kamery>:88/videoMain`. Zainstaluj razem aktualne `NETWORK_COMMON.sh`, `NETWORK_RC3.sh` i `maintenance_v45/FTP_RC2.sh`. Nie kopiuj skryptów z `history/`.

[Szczegółowa instrukcja konfiguracji po polsku](docs/NETWORK_CONFIGURATION_PL.md) · [English](docs/NETWORK_CONFIGURATION.md).

FTP jest anonimowy i nieszyfrowany; stare znaczniki mogą uruchamiać FTP 21 z dostępem do całego systemu lub Telnet 24 bez hasła. Tylko izolowana sieć i krótkie prace serwisowe. Nie nadpisuj aktywnej binarki, nie uruchamiaj fsck online. Wymagany własny zgodny bootstrap i lokalnie pozyskana binarka.

Wyniki RC4: 7384 KiB dostępnego RAM po 113 min, względem 2708 KiB w RC2; PID 561, zero błędów watchdoga. Test 24 h niepotwierdzony. RC5 raportuje stan FAT i I/O bez zapisu testowego. Szczegóły w README.md i docs/. Przed publikacją zweryfikuj prawa do kodu i wybierz licencję.
