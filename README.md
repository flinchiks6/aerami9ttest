# OrangeFox Recovery for davinci — Winter Edition

Персональный порт **OrangeFox Recovery** для **Xiaomi Mi 9T / Redmi K20**
(codename `davinci`, Snapdragon 730 / SM7150, AMOLED 2340×1080)
с **зимним дизайном**: градиент красный → белый → синий, снежинка, холодная
палитра UI. Собирается в готовый **прошивочный ZIP**.

## Что в выдаче

| Файл/папка | Назначение |
| --- | --- |
| `device/xiaomi/davinci/` | дерево устройства OrangeFox (fox_16.0 / R12) + зимняя тема |
| `.github/workflows/build-orangefox.yml` | сборка на GitHub Actions → recovery.img + ZIP |
| `ROADMAP.md` | план порта (WiFi, WebUI, загрузка прошивок) |

## Зимняя тема

- **Сплэш**: градиент красный → белый → синий, снежинка-логотип, «Winter Edition».
- **UI**: холодная ночная палитра (тёмно-синий фон, ледяные карты, белый текст,
  синий акцент).
- Файлы темы: `device/xiaomi/davinci/recovery/root/twres/`
  (`themes/accent.xml`, `themes/style.xml`, `splash.xml`, `images/winter/`).
- Подключение: хук `BOARD_RECOVERY_IMAGE_PREPARE` в `BoardConfig.mk`
  гарантированно переносит тему в `/twres/` при сборке.

## Сборка (GitHub Actions)

Сборка основана на шаблоне **[flinchiks6/OrangeFox-Action-Builder](https://github.com/flinchiks6/OrangeFox-Action-Builder)**,
адаптирована под davinci: добавлена ветка `fox_16.0`, локальное дерево устройства
+ зимняя тема, и оптимизация диска для лимита ~35 ГБ.

1. **Actions → OrangeFox - Build (davinci, Winter Edition) → Run workflow**.
2. Задать параметры:
   - `MANIFEST_BRANCH` — `fox_16.0` (для davinci; `12.1`/`11.0` как альтернативы).
   - `DEVICE_NAME` — `davinci`.
   - `BUILD_TARGET` — `recovery`.
   - `RUNNER` — `ubuntu-22.04` (для `fox_16.0` лучше **self-hosted с ≥35 ГБ**).
3. Скачать артефакт `orangefox-davinci-winter-<id>`: внутри `recovery.img`,
   установочный ZIP и `SHA256SUMS`.

> **Лимит 35 ГБ:** workflow удаляет git-объекты после синхронизации
> (`mka` их не тянет), использует `OF_USE_LZMA_COMPRESSION`,
> `FOX_DRASTIC_SIZE_REDUCTION`, `ccache` (4 ГБ) и сборку `-j2`. Это укладывает
> `fox_16.0` в ~35 ГБ, но без запаса — для комфорта возьмите runner с 40–50 ГБ.
> Если лимит жёсткий, можно собрать на `12.1` (~28 ГБ), но зимний дизайн и
> дерево под `fox_16.0`.

## Установка

Сначала проверка без записи (обязательно для порта):

```sh
fastboot boot recovery.img
```

Убедиться, что показывается зимний сплэш и UI грузится. Потом:

```sh
fastboot flash recovery recovery.img
fastboot reboot recovery
```

Закрепить установку: сковать ZIP на телефон и установить из File Manager
внутри OrangeFox (переживёт ребоот).

## Статус

- Базовый порт OrangeFox davinci (fox_16.0) — рабочий (из реального дерева
  `20032773/ofox_device_xiaomi_davinci`).
- Зимняя тема — включена и подключена к сборке.
- **WiFi + WebUI (браузер)** — реализован через локальный manifest
  `fox_16.0_wifi.xml` (bootable/Recovery → `fox_16.0_wifidev`) + стек WCN39xx
  (`wifi-start.sh`, `cnss2.ko`/`qca_cld3_wcn39xx.ko`, WCNSS-конфиг). **WiFi возможен
  только на `fox_16.0`** — ветка `fox_12.1_wifidev` не существует (см.
  `docs/wifi-and-webui.md`). WCN39xx-модули/фирма извлекаются с устройства через
  `device/xiaomi/davinci/wifi/extract_wifi.sh`.
- На железе не тестировано: проверяйте только через `fastboot boot` сначала.

## Ссылки

- OrangeFox: https://orangefox.download/
- Manifest: https://gitlab.com/OrangeFox/Manifest
- Дерево davinci: https://github.com/20032773/ofox_device_xiaomi_davinci
- Builder (основа сборки): https://github.com/flinchiks6/OrangeFox-Action-Builder
- LineageOS davinci: https://wiki.lineageos.org/devices/davinci/
