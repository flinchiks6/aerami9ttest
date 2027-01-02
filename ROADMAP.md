# План порта Recovery на davinci: OrangeFox → AERA

## 🎯 Актуальная цель: AERA Recovery (Android 16)

Порт **AERA Recovery** для Xiaomi Mi 9T (`davinci`). AERA — recovery-платформа
на Android 16 с LVGL UI, браузером/WebUI, WiFi-стеком, терминалом. Манифест
`AERA-Recovery/android_manifest` (ветка `aera-16.0`). Деревьев davinci для AERA
публично нет — порт создан вручную по конвенциям AERA (референс — дерево
sapphire-AERA, тоже WCN39xx).

**Сделано:**

- Дерево устройства переведено из OrangeFox-конвенций в AERA:
  `aera_davinci.mk` (переменные `AERA_*`), `twrp_davinci.mk`, `vendorsetup.sh`
  (`AERA_*` экспорты, `AERA_AB_DEVICE=0` для A-only), `device.mk`, `BoardConfig.mk`.
- **A-only**: `AB_OTA_UPDATER := false`, нет наследования virtual_ab.
- **Prebuilt-ядро LineageOS** (4.14, header v2), **LZMA**-компрессия рамдиска
  (`OF_USE_LZMA_COMPRESSION`), FBE v2 + wrappedkey_v0, Keymaster 4.1.
- **AERA WLAN-стек**: `aera-rmtfs-ro`, `aera-cnss-daemon`, `aera-pd-mapper`,
  `aera-tftp-server`, `aera-pm-service`/`-proxy`, `aera-wlan` libs +
  `init.recovery.wifi.rc` + `load-wifi-davinci.sh`/`load-gpu-davinci.sh`.
  Модули/фирма WCN39xx грузятся в рантайме из `/vendor/lib/modules`.
- **Workflow** `.github/workflows/build-aera.yml`: sync AERA-manifest, размещение
  дерева, `lunch twrp_davinci-bp2a-eng`, `mka adbd recoveryimage`, anti-EDL gate,
  artifacts + Release. Использует проверенный hosted-раннер рецепт (slimhub,
  динамический swap, Soong-sandbox, forwarding GOMEMLIMIT/GOGC).

**Осталось:** запустить сборку в CI, исправить ошибки сборки, проверить артефакты.

---

## ✅ Прошлый этап: OrangeFox Recovery (завершён, заменён AERA)

## ✅ Статус: сборка получена (CI)

- **Сборка проходит в GitHub Actions** (run #16, `conclusion: success`):
  `.github/workflows/build-orangefox.yml` на `ubuntu-22.04` (4 vCPU / 16 ГБ ОЗУ).
- Артефакт `orangefox-davinci-winter-<run_id>`: `recovery.img` (≤64 MiB),
  flashable ZIP (проверен: `unzip -t`, содержит `update-binary` + `recovery.img`),
  `SHA256SUMS`.
- **Фикс «OOM»**: на hosted-раннерах 16 ГБ ОЗУ; реальная причина краха на ~86%
  была в отсутствии Soong sandbox workaround (`sed` на `sandbox_linux.go`) —
  без него soong_build падает без ошибки. Применён проверенный рецепт:
  sandbox workaround + forwarding `GOMEMLIMIT`/`GOGC` в soong_build +
  `GOGC=50`/`GOMEMLIMIT=80% RAM` + динамический swap.
- WiFi + WebUI: `fox_16.0_wifidev` (`OF_ENABLE_WLAN := 1`), зимняя тема
  (градиент красный→белый→синий) включены в сборку.
- Доступно для скачивания: страница прогона
  `https://github.com/flinchiks6/aerami9ttest/actions/runs/53278093659`
  → «Download artifact».

## ✅ Статус: сборка получена (CI)

- **Сборка проходит в GitHub Actions** (run #16, `conclusion: success`):
  `.github/workflows/build-orangefox.yml` на `ubuntu-22.04` (4 vCPU / 16 ГБ ОЗУ).
- Артефакт `orangefox-davinci-winter-<run_id>`: `recovery.img` (≤64 MiB),
  flashable ZIP (проверен: `unzip -t`, содержит `update-binary` + `recovery.img`),
  `SHA256SUMS`.
- **Фикс «OOM»**: на hosted-раннерах 16 ГБ ОЗУ; реальная причина краха на ~86%
  была в отсутствии Soong sandbox workaround (`sed` на `sandbox_linux.go`) —
  без него soong_build падает без ошибки. Применён проверенный рецепт:
  sandbox workaround + forwarding `GOMEMLIMIT`/`GOGC` в soong_build +
  `GOGC=50`/`GOMEMLIMIT=80% RAM` + динамический swap.
- WiFi + WebUI: `fox_16.0_wifidev` (`OF_ENABLE_WLAN := 1`), зимняя тема
  (градиент красный→белый→синий) включены в сборку.
- Доступно для скачивания: страница прогона
  `https://github.com/flinchiks6/aerami9ttest/actions/runs/53278093659`
  → «Download artifact».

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

**Критично:** WiFi + браузер — **не флаг**. OrangeFox compile-ит WLAN-страницу
и `wpa_supplicant` только в ветке `bootable/Recovery` `*_wifidev`, которая
существует **только для `fox_16.0`** (`fox_12.1_wifidev` **нет**). WiFi на
`fox_12.1` невозможно — используется `fox_16.0_wifidev` (этот порт уже
fox_16.0 / R12).

1. **Локальный manifest** (`device/xiaomi/davinci/fox_16.0_wifi.xml`):
   `<extend-project name="bootable/Recovery" revision="refs/heads/fox_16.0_wifidev"/>`.
   Копировать в `.repo/local_manifests/` перед sync.
2. **RAM-диск** (WCN39xx / SM7150, не qca6390 из munch):
   - `wpa_supplicant` — предоставляет **wifidev-ветка** bootable/Recovery;
   - `WCNSS_qcom_cfg.ini` — `recovery/root/system/etc/firmware/wlan/qca_cld/wcn39xx/`;
   - `cnss2.ko` + `qca_cld3_wcn39xx.ko` — device-specific, через `wifi/extract_wifi.sh`;
   - скрипты: `wifi-start.sh` (insmod cnss2 → qca_cld3_wcn39xx), `wifi-cnss-start.sh`,
     `davinci-wpa-cli.sh`;
   - `wpa_supplicant.conf` → `/tmp/recovery/sockets`.
3. **`init.recovery.qcom.rc`**: службы `wifi-qrtr`/`wifi-cnss`/`wifi-prepare`/
   `wpa_supplicant` + `on property:sys.fox.wlan.up=1`.
4. **`recovery.fstab`**: монт `persist` (wlan_mac.bin) + `firmware_mnt`.
5. **Флаги**: `OF_ENABLE_WLAN := 1` в `twrp_davinci.mk`, `FOX_ENABLE_WLAN`/
   `OF_ENABLE_WLAN` в `vendorsetup.sh`.
6. Тест: recovery → Settings → WLAN → подключиться → `http://<ip>:2022`.

## Фаза 2. WebUI (браузерный интерфейс)

OrangeFox отдаёт UI по HTTP; телефон/компьютер открывает recovery в браузере.

1. WebUI входит в **wifidev-ветку** bootable/Recovery — включается тем же
   `fox_16.0_wifi.xml` manifestом (не отдельным флагом).
2. Включить интернет-функции WebUI: download, install, backup (в настройках
   OrangeFox / WebUI).
3. Тест: подключиться к WiFi, узнать IP recovery, открыть
   `http://<ip-реcovery>:2022` в браузере, проверить UI и установку ZIP.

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
