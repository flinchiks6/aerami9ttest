# OrangeFox Recovery device tree — davinci

Дерево устройства для сборки **OrangeFox Recovery** (ветка `fox_16.0`, R12)
для **Xiaomi Mi 9T / Redmi K20** (`davinci`, Snapdragon 730 / SM7150),
с **зимней темой** (градиент красный → белый → синий, снежинка, холодная палитра UI).

Базовое дерево взято из `20032773/ofox_device_xiaomi_davinci` (fox_16.0, R12,
с фиксами retrofit dynamic partitions и FBEv2 decryption для LineageOS/PixelOS).

## Зимняя тема (Winter Edition)

Тема перекрывает базовую `portrait_hdpi` тему OrangeFox, меняя только цвета и
сплэш (layout остаётся рабочим):

| Файл в `recovery/root/twres/` | Что меняет |
| --- | --- |
| `themes/accent.xml` | акцент → холодный синий `#4DA3FF` |
| `themes/style.xml` | фон/карты/текст → зимняя ночная палитра |
| `splash.xml` | сплэш: градиент красный→белый→синий + снежинка + «Winter Edition» |
| `images/winter/background.jpg` | фон-градиент 1080×2340 |
| `images/winter/snowflake.png` | снежинка-логотип 540×540 |

Подключение гарантировано хуком `BOARD_RECOVERY_IMAGE_PREPARE` в
`BoardConfig.mk`: зимние файлы переносятся в `/twres/` на финальном этапе
сборки и выигрывают у собранной темы.

## Сборка

1. Синхронизировать OrangeFox:

   ```bash
   repo init --depth=1 -u https://gitlab.com/OrangeFox/Manifest.git -b fox_16.0
   repo sync -j8 --force-sync
   ```

2. Положить это дерево в `device/xiaomi/davinci` (или клонировать
   `20032773/ofox_device_xiaomi_davinci`). Локальный manifest
   (`local_manifests/davinci.xml`) фиксирует util-linux до конфликта Soong.

3. Собрать:

   ```bash
   source build/envsetup.sh
   export ALLOW_MISSING_DEPENDENCIES=true
   export FOX_USE_TWRP_RECOVERY_IMAGE_BUILDER=1
   lunch twrp_davinci-eng
   mka adbd recoveryimage
   ```

4. Проверить:

   ```bash
   fastboot boot out/target/product/davinci/recovery.img
   ```

   При успешной загрузке должен показаться зимний сплэш (красно-бело-синий
   градиент + снежинка).

## Артефакты

- `out/target/product/davinci/recovery.img` — образ рекавери (≤ 64 МиБ).
- Установочный ZIP (название от OrangeFox, `OrangeFox-*-davinci*.zip`) — для
  установки из текущего recovery.

## Файлы

| Файл | Назначение |
| --- | --- |
| `BoardConfig.mk` | платформа, ядро, разделы, AVB, crypto, зимняя тема (хук) |
| `device.mk` | packages, API, dynamic partitions |
| `twrp_davinci.mk` | product config |
| `vendorsetup.sh` | lunch-меню и переменные окружения |
| `prebuilt/` | пребилт-ядро `Image.gz` + `dtb/` + `dtbo.img` (из LOS recovery) |
| `recovery/root/` | ramdisk: init.rc, fstab, flags, vendor-бинарники, зимняя тема |
| `extract-files.sh` | обновление ядра/vendor-блобов из LineageOS recovery |
| `local_manifests/davinci.xml` | фикс util-linux для fox_16.0 |
| `fox_16.0_wifi.xml` | локальный manifest → bootable/Recovery на `fox_16.0_wifidev` (WiFi+WebUI) |
| `wifi/` | извлечение WCN39xx (.ko/фирма) + документация (`wifi/README.md`) |

## WiFi / WebUI

WiFi + браузер включаются локальным manifestом `fox_16.0_wifi.xml`
(bootable/Recovery → `fox_16.0_wifidev`). **WiFi работает только на `fox_16.0`** —
ветка `fox_12.1_wifidev` не существует. Стек — WCN39xx/SM7150: `wifi-start.sh`
(`cnss2.ko` → `qca_cld3_wcn39xx.ko`), `wifi-cnss-start.sh`, `davinci-wpa-cli.sh`,
WCNSS-конфиг, `wpa_supplicant.conf`. WCN39xx-модули/фирма — device-specific,
извлекайте через `wifi/extract_wifi.sh adb`. Подробности: `docs/wifi-and-webui.md`.

## Ссылки

- OrangeFox davinci: https://github.com/OrangeFoxRecovery/device_xiaomi_davinci
- Фокс R12 davinci: https://github.com/20032773/ofox_device_xiaomi_davinci
- OrangeFox Manifest: https://gitlab.com/OrangeFox/Manifest
- LineageOS davinci: https://wiki.lineageos.org/devices/davinci/
