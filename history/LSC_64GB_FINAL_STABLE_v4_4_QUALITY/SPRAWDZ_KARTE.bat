@echo off
setlocal
cd /d "%~dp0"
echo Sprawdzanie plikow LSC 64GB FINAL STABLE v4.2...
set ERR=0
for %%F in (_ht_ap_mode.conf hostapd hack.sh anyka_ipc.sh services.sh watchdog.sh anyka_ipc_v4 STATUS.sh ENABLE_TELNET WYLACZ_WATCHDOG.sh WLACZ_WATCHDOG_I_RESTARTUJ.sh) do (
  if not exist "%%F" (
    echo [BRAK] %%F
    set ERR=1
  ) else (
    echo [OK]   %%F
  )
)
if exist "_ak39_factory.ini" (
  echo [BLAD] Usun _ak39_factory.ini - uruchamia tryb fabryczny i wylacza LSC/Tuya.
  set ERR=1
)
if exist "_ht_av_tuning.conf" (
  echo [BLAD] Usun _ht_av_tuning.conf z wersji docelowej.
  set ERR=1
)
if "%ERR%"=="0" (
  echo.
  echo Karta wyglada poprawnie - wersja FINAL STABLE v4.2.
) else (
  echo.
  echo Popraw zawartosc przed wlozeniem karty do kamery.
)
pause
