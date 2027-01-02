# AERA Recovery for davinci (Mi 9T)

Персональный порт **AERA Recovery** (Android 16) для **Xiaomi Mi 9T / Redmi K20**
(codename `davinci`, Snapdragon 730 / SM7150, AMOLED 2340×1080). Собирается в
готовый **прошивочный ZIP** + `recovery.img` через GitHub Actions.

AERA Recovery — это recovery-платформа на базе Android 16 с LVGL UI, встроенным
браузером/WebUI, WiFi-стеком, терминалом и root-менеджером. Манифест:
`AERA-Recovery/android_manifest` (ветка `aera-16.0`).

> Предыдущая выдача — OrangeFox Recovery для davinci (зимняя тема, WiFi + WebUI)
> — была собрана успешно (run #16) и теперь **заменена AERA** как активная цель.
> Workflow OrangeFox (`build-orangefox.yml`) оставлен в репозитории как
> исторический рецепт.

## Что в выдаче

| Файл/папка | Назначение |
| --- | --- |
| `device/xiaomi/davinci/` | дерево устройства AERA (`aera_davinci.mk`, `twrp_davinci.mk`, рамдиск с WLAN-стеком) |
| `.github/workflows/build-aera.yml` | сборка на GitHub Actions → recovery.img + ZIP + SHA256SUMS |
| `ROADMAP.md` | план порта |

## Сборка (GitHub Actions)

1. **Actions → AERA Recovery - Build (davinci) → Run workflow**.
2. Задать параметры:
   - `MANIFEST_BRANCH` — `aera-16.0`.
   - `DEVICE_NAME` — `davinci`.
   - `BUILD_VARIANT` — `eng`.
3. Скачать артефакт `AERA-davinci-<run_number>`: внутри `recovery.img`,
   установочный ZIP (`AERA-*.zip`) и `SHA256SUMS`. Release также публикуется.

Workflow синхронизирует AERA-манифест, размещает дерево устройства, собирает
`mka adbd recoveryimage` на hosted-раннере (4 vCPU / 16 ГБ) с поддержкой:
slimhub для освободки диска, динамический swap, отключение Soong-sandbox,
forwarding `GOMEMLIMIT`/`GOGC`, и anti-EDL gate (проверка размера ≤100 MiB,
валидности boot-image header, наличия update-binary в ZIP).

## Установка

Сначала проверка без записи (обязательно для порта):

```sh
fastboot boot recovery.img
```

Убедиться, что грузится AERA UI. Потом:

```sh
fastboot flash recovery recovery.img
fastboot reboot recovery
```

Закрепить установку: сковать ZIP на телефон и установить из File Manager
внутри AERA (переживёт ребоот).

## Ключевые особенности порта

- **A-only-устройство** (без A/B-слотов, отдельный recovery-раздел):
  `AB_OTA_UPDATER := false`, `AERA_AB_DEVICE=0`.
- **Prebuilt-ядро LineageOS** (4.14, header v2) — `TARGET_PREBUILT_KERNEL`
  → `prebuilt/Image.gz`. Компрессия рамдиска **LZMA** (`OF_USE_LZMA_COMPRESSION`),
  т.к. ABL не запускает ядро с gzip-рамдиском.
- **WiFi WCN39xx** (SM7150): AERA read-only WLAN-стек
  (`aera-rmtfs-ro`, `aera-cnss-daemon`, `aera-wlan` libs) загружается по
  запросу через `load-wifi-davinci.sh`; кеша-модули и фирма берутся из
  `/vendor/lib/modules` и modem-раздела устройства в рантайме.
- **FBE v2 + metadata encryption + wrappedkey_v0**, Keymaster 4.1.

## WiFi-фирма

Kerne-модули WCN39xx (`cnss2.ko`, `qca_cld3_wcn39xx.ko`) и фирма
(`qwlan30.bin`, `bdwlan30.bin`, `otp30.bin`, ...) — устройство-специфичные и
**не в репозитории**. В рантайме грузятся с vendor-раздела устройства. Для
стагинга в рамдиск запустите `device/xiaomi/davinci/wifi/extract_wifi.sh adb`
на разблокированном устройстве.

## Статус

- Порт дерева устройства OrangeFox → AERA: завершён (AERA-конвенции,
  AERA WLAN-стек, A-only, LZMA, prebuilt-ядро).
- Сборка в CI: workflow готов к запуску.
- На железе не тестировано: проверяйте сначала через `fastboot boot`.

## Ссылки

- AERA Recovery: https://github.com/AERA-Recovery/android_manifest (`aera-16.0`)
- Дерево-референс (sapphire, WCN39xx/bengal): https://github.com/GalaxyTMM/device_xiaomi_sapphire-AERA
- LineageOS davinci: https://wiki.lineageos.org/devices/davinci/
