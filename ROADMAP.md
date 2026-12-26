# План порта OrangeFox Recovery на davinci с WebUI и интернетом

Цель: соблю OrangeFox Recovery для Xiaomi Mi 9T (davinci), включить **WebUI**,
**WiFi/интернет** и **загрузку прошивок прямо в рекавери** с установкой.

## Фаза 0. Базовый порт (без фишек)

1. Подготовить машину со сборкой (как в гайдах OrangeFox): Ubuntu, ≥250 ГБ,
   16 ГБ ОЗУ, `repo`, OpenJDK 17.
2. Синхронизировать минимальные источники:

   ```bash
   repo init --depth=1 -u https://gitlab.com/OrangeFox/Manifest.git -b fox_16.0
   repo sync -j8 --force-sync
   ```

3. Добавить в `.repo/manifest.xml` дерево устройства
   (`OrangeFoxRecovery/device_xiaomi_davinci`, revision `fox_16.0`) или использовать
   локальный `device/xiaomi/davinci` из этого репозитория.
4. Собрать и проверить базовую загрузку:

   ```bash
   source build/envsetup.sh
   export ALLOW_MISSING_DEPENDENCIES=true
   export FOX_USE_TWRP_RECOVERY_IMAGE_BUILDER=1
   lunch twrp_davinci-eng
   mka recoveryimage
   fastboot boot out/target/product/davinci/recovery.img   # проверить без записи
   ```

   Проверить: загрузка, тач, яркость, расшифровка /data, MTP, ADB, вибрацию.

## Фаза 1. WiFi и интернет в рекавери

Нужно для WebUI и скачивания прошивок (функция OrangeFox «Internet»).

1. **RAM-диск**: добавить into ramdisk:
   - `wpa_supplicant` (или дерево уже содержит `FOX_INCLUDE_WIFI`);
   - `WCNSS_qcom_cfg.ini` (config WiFi для SM7150 — взять из LineageOS
     `vendor/qcom/common/wlan` или из `proprietary_vendor_xiaomi_sm6150`);
   - скрипты подъёма интерфейса (`init.recovery.qcom.rc` + `wifi.sh`/`rfkill`).
2. **BoardConfig.mk**: включить
   `FOX_INCLUDE_WIFI := true` (название переменной зависит от версии OrangeFox;
   в новом фоксе это `OF_USE_WIFI` / `FOX_INCLUDE_WIFI`), при необходимости
   `TARGET_USES_WLAN := true`.
3. **Manifest/vintf**: включить нужные HIDL/AIDL-манифесты.
4. Тест: зайти в恢复 → Settings → Internet, подключиться к WiFi,
   проверить `ping`/загрузку страницы через встроенный загрузчик.

## Фаза 2. WebUI (браузерный интерфейс)

OrangeFox имеет WebUI — recovery отдаёт UI по HTTP, телефон открывается в браузере
(с компьютера или с телефона через встроенный «browser»).

1. Включить в `device.mk`/`BoardConfig.mk`:
   - `FOX_INCLUDE_WEBUI := true` (ключ зависит от версии; в новейших —
     `OF_USE_WEBUI`);
   - если требуется — запустить `webserver` (`FOX_INCLUDE_WEBSERVER`).
2. Включить интернет-функции WebUI: download, install, backup.
3. Тест: подключиться к WiFi, узнать IP recovery, открыть в браузере
   `http://<ip-реcovery>:2022` (порт зависит от настроек), проверить UI,
   установку ZIP через браузер.

## Фаза 3. Загрузка прошивок в рекавери

OrangeFox умеет скачивать ZIP по HTTP и устанавливать:

1. Проверить функцию **Download** (Downloads → ввести URL → скачать).
2. Проверить **Install** из загруженных файлов.
3. Добавить если нет:
   - меню «ROM Manager / Download ROM» (кастомный);
   - список прошивок (URL-лента) или поддержка `updater-script`;
   - проверка SHA256 при загрузке.
4. Тест: скачать тестовый ZIP, установить, убедиться в реботе и сохранении
   рекавери (`FOX_USE_TWRP_RECOVERY_IMAGE_BUILDER` / установка через ZIP).

## Фаза 4. Доводка и publish

1. Ремонт по апгрейдам OrangeFox (bumps версий).
2. Сборка в GitHub Actions (`.github/workflows/build-orangefox.yml`),
   артефакты: recovery.img + install-ZIP + SHA256SUMS.
3. Стартовая проверка на телефоне: `fastboot boot` → загрузка, WiFi, WebUI,
   установка прошивки → `fastboot flash recovery` → установка ZIP (закрепление).
4. Фикс известных багов davinci: retrofit dynamic partitions (mapper), EROFS,
   FBEv2 decryption, brightness, vibration.

## Риски / что может не работать

- **WiFi в恢复** — самое сложное (WCNSS, rfkill, ключевые прошивки); готовый
  референс — дерево raphael/other Xiaomi на SM7150.
- **Размер恢复分区 64 MiB** — WebUI/интернет могут не уложиться; возможно
  нужно сократить языки/шрифты или использовать LZMA-компрессию ramdisk.
- **Задержки** — recovery без GPU-ускорения может быть медленным при WebUI.
- **Не ставить на телефон** без проверки `fastboot boot`.

## Ссылки по теме

- OrangeFox Manifest: https://gitlab.com/OrangeFox/Manifest
- Device tree davinci: https://github.com/OrangeFoxRecovery/device_xiaomi_davinci
- Расширяемый форк fox_16.0: https://github.com/20032773/ofox_device_xiaomi_davinci
- Прошивка/rom-архив для davinci: PixelOS, LineageOS (wiki.lineageos.org/devices/davinci)
