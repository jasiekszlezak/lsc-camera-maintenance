# Jak ustawić adres IP kamery we własnej sieci

Instrukcja dotyczy RC5 Portable Network Configuration, a nie starych skryptów w `history/`. Wymaga zgodnej, już działającej instalacji. Wykonaj kopię plików i zapewnij fizyczny dostęp do karty SD.

1. Sprawdź kamerę: `ip addr show wlan0`, `ip route show`, `cat /sys/class/net/wlan0/address`. Jeśli router umożliwia rezerwację DHCP, jest to zalecana metoda utrwalenia głównego IP.
2. Skopiuj `sd-overlay/network_rc3/NETWORK.conf.example` jako `NETWORK.conf` w tym samym katalogu na karcie SD. W kamerze ścieżka to `/tmp/sd/network_rc3/NETWORK.conf`. Format `KLUCZ=wartość`, bez cudzysłowów i komentarzy na końcu wiersza; LF/CRLF są obsługiwane. Własny plik jest ignorowany przez Git.
3. Jeżeli potrzebujesz wyłącznie FTP na aktualnym IP, pozostaw konfigurację domyślną:

```ini
INTERFACE=wlan0
FTP_BIND=auto
CAMERA_MAC=
SERVICE_IP=
```

FTP wybierze główny adres IPv4, niezależnie od tego, czy pochodzi z DHCP czy z konfiguracji statycznej. Brak pliku również oznacza auto na wlan0. Niepoprawny plik blokuje uruchomienie FTP. Głównego IP, maski, bramy i DNS skrypt nie zmienia.

4. Jeśli potrzebujesz dodatkowego stałego adresu serwisowego, ustaw rzeczywisty MAC oraz wolny adres w tej samej podsieci. Poniżej wyłącznie przykład:

```ini
INTERFACE=wlan0
FTP_BIND=service
CAMERA_MAC=02:00:00:00:00:01
SERVICE_IP=192.168.50.250
```

Zastąp MAC i IP własnymi wartościami. Adres musi być wyłączony z puli DHCP lub odpowiednio zarezerwowany i nieużywany przez inne urządzenie. Sam ARP nie gwarantuje rezerwacji. Maska jest automatycznie pobierana z głównego IP (prefiks /1–/30). Network Manager wymaga zgodnego MAC, jednego głównego adresu globalnego IPv4 i trasy domyślnej na interfejsie.

`FTP_BIND=auto` – główny adres; `FTP_BIND=service` – przypisany adres serwisowy; `FTP_BIND=192.168.50.111` – przykład konkretnego już przypisanego adresu lokalnego. Nowy FTP nie nasłuchuje na wszystkich interfejsach. Jeśli DHCP zmieni IP w czasie pracy FTP, wykonaj `off`, następnie `on` i połącz się na nowy adres.

## Aktualizacja istniejącej instalacji

Zamknij klienta i poprzedni FTP, zweryfikuj sumy, wykonaj kopię i sprawdź składnię. Z `sd-overlay/` skopiuj razem: `network_rc3/NETWORK_COMMON.sh`, `network_rc3/NETWORK_RC3.sh`, `maintenance_v45/FTP_RC2.sh`. Nie nadpisuj prywatnego pliku przykładowym. W starszym NETWORK.conf zawierającym tylko SERVICE_IP dopisz rzeczywisty CAMERA_MAC, jeśli chcesz używać aliasu.

Test opcjonalnego adresu z konsoli kamery:

```sh
sh /tmp/sd/network_rc3/NETWORK_RC3.sh status
sh /tmp/sd/network_rc3/NETWORK_RC3.sh apply
```

Sprawdź RTSP i aplikację mobilną. Po potwierdzeniu zakresu DHCP i udanym teście ręcznym można włączyć jednorazowe przywracanie przy starcie: `touch /tmp/sd/ENABLE_NETWORK_RC3; sync`. Nie obsługuje jeszcze automatycznego odzyskiwania po rozłączeniu Wi-Fi. Aby wycofać alias, usuń znacznik i wykonaj `NETWORK_RC3.sh remove` z konsoli na głównym adresie. Przed zmianą SERVICE_IP usuń poprzedni alias. Skrypt nie usuwa głównego IP.

FTP na żądanie: `sh /tmp/sd/maintenance_v45/FTP_RC2.sh on`, `status`, `off`. Połącz się z wypisanym IP na porcie 2121. FTP anonimowy i nieszyfrowany – tylko podczas kontrolowanych prac w izolowanej sieci. Zamknij klienta przed zatrzymaniem. Starsze usługi 21/24 nie zostały zmienione i mogą być niebezpieczne. VLC: `rtsp://<IP-kamery>:88/videoMain` lub `rtsp://<IP-kamery>:89/videoSub`.

Rollback: zatrzymaj FTP, usuń opcjonalny alias jeszcze przy odpowiadającej mu konfiguracji, wyłącz znacznik autostartu, przywróć kopie skryptów i konfiguracji. Nie zmieniamy flash. Ta przenośna wersja jest przetestowana lokalnie, ale nie na fizycznej kamerze Anyka.
