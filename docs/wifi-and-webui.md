# WiFi / WebUI / загрузка прошивок в OrangeFox davinci

Цель: в рекавери — браузерный UI (WebUI), интернет по WiFi, скачивание
прошивок прямо в恢复模式 и установка.

## 1. WiFi и интернет (фаза 1)

OrangeFox умеет использовать интернет в恢复模式. Нужно:

### 1.1. RAM-диск (ramdisk)

В `device/xiaomi/davinci/recovery/root/`:

- `system/bin/wpa_supplicant` — бинарник из `external/wpa_supplicant`
  (или `vendor/wifi/wpa_supplicant`), поможет `FOX_INCLUDE_WIFI`;
- `system/etc/wifi/WCNSS_qcom_cfg.ini` — конфиг WiFi для SM7150 (WCN39xx).
  Берётся из LineageOS `vendor/qcom/common/wlan/` или
  `proprietary_vendor_xiaomi_sm6150-common`;
- скрипт подъёма интерфейса, например `system/bin/wifi.sh`:

  ```sh
  #!/system/bin/sh
  rfkill unblock wifi 2>/dev/null
  ifconfig wlan0 up
  # либо: ip link set wlan0 up
  ```

- В `init.recovery.qcom.rc` добавить запуск:

  ```
  service wpa_supplicant /system/bin/wpa_supplicant -Dnl80211 -c/data/misc/wifi/wpa_supplicant.conf -iwlan0
      class main
      user system
      group system
      seclabel u:r:wpa_supplicant:s0
      disabled
      oneshot
      writepid /dev/cpuset/cgroup/init/wpa_supplicant/pid
      start
  ```

### 1.2. BoardConfig.mk

После появления ramdisk-блобов включить:

```make
FOX_INCLUDE_WIFI := true
TARGET_USES_WLAN := true
```

(Ключи зависят от версии OrangeFox; в fox_16.0/R12 могут быть
`OF_USE_WIFI` / `FOX_INCLUDE_WIFI` — проверьте в ядре OrangeFox
`bootable/recovery/recovery.cpp` и device-дереве новых устройств.)

### 1.3. Проверка

1. Собрать, `fastboot boot recovery.img`.
2. В恢复 → Settings → Internet → включить WiFi → выбрать сеть → ввести пароль.
3. Проверить, что появился IP и доступ в интернет (загрузить страницу
   через встроенный загрузчик или WebUI).

## 2. WebUI (фаза 2)

OrangeFox WebUI — recovery отдаёт UI по HTTP, телефон/компьютер открывает его
в браузере.

### 2.1. Включение

В `device.mk` / `BoardConfig.mk`:

```make
FOX_INCLUDE_WEBUI := true
FOX_INCLUDE_WEBSERVER := true
```

(Актуальные ключи — в ядре OrangeFox: `FOX_USE_WEBUI` / `OF_USE_WEBUI` в
новых версиях; проверьте `grep -r WEBUI bootable/recovery/`.)

### 2.2. Запуск

- WebUI-сервер использует WiFi-интерфейс.
- IP recovery узнать в恢复 (Settings → About / Network).
- Открыть в браузере: `http://<ip>:2022` (порт зависит от версии).

### 2.3. Проверка

- UI открывается, видно устройство;
- кнопки: Install, Backup, Restore, Mount, Wipe;
- установка ZIP через браузер.

## 3. Загрузка и установка прошивок (фаза 3)

OrangeFox имеет встроенные возможности:

- **Downloads** — скачивание файла по URL в恢复;
- **Install** — установка скачанного ZIP.

Если фичи в текущем фоксе не сконфигурированы:

1. Проверить menu: `Downloads` → ввести URL → скачать.
2. `Install` → выбрать скачанный ZIP → подтвердить.
3. Добавить при необходимости:
   - меню «ROM Manager / Download ROM» (кастомный UI или OpenRecoveryScript);
   - список прошивок (URL-лента);
   - проверка SHA256 при загрузке (`FOX_USE_...` / скрипт `checksum`);
4. Проверить ребоот и сохранение恢复 после установки
   (`FOX_USE_TWRP_RECOVERY_IMAGE_BUILDER=1` — установщик-ZIP).

## 4. Питание и размер恢复

- Partition recovery = 64 MiB. WebUI + интернет + LZMA-компрессия
  ramdisk (`OF_USE_LZMA_COMPRESSION := 1`) помогают уложиться.
- Если не укладывается — сократить языки/шрифты (убрать CJK), использовать
  extreme compression.

## 5. Риски

- WiFi bring-up — самое сложное (WCNSS, rfkill, ключевые прошивки).
  Референс — дерева raphael/other SM7150 в OrangeFox.
- WebUI без GPU-ускорения может быть медленной.
- Никогда не флешить恢复 без проверки `fastboot boot`.

## Ссылки

- OrangeFox Manifest: https://gitlab.com/OrangeFox/Manifest
- Device tree davinci: https://github.com/OrangeFoxRecovery/device_xiaomi_davinci
- Фокс R12 davinci: https://github.com/20032773/ofox_device_xiaomi_davinci
- LineageOS sm6150 wlan config: https://wiki.lineageos.org/devices/davinci/
