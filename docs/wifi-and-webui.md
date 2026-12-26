# WiFi / WebUI в OrangeFox davinci

Цель: в рекавери — браузерный UI (WebUI), интернет по WiFi, скачивание
прошивок прямо в recovery и их установка.

## Главный технический факт

**WiFi + браузер — это не флаг сборки.** OrangeFox compile-ит страницу WLAN
и `wpa_supplicant` только в ветке `bootable/Recovery` с названием
`*_wifidev`. Такая ветка существует **только для `fox_16.0`**:

| Ветка bootable/Recovery | WiFi / WebUI |
|---|---|
| `fox_16.0` | ❌ нет WLAN-страницы |
| `fox_16.0_wifidev` | ✅ WLAN-страница + WebUI + `wpa_supplicant` |
| `fox_12.1` / `l10n_fox_12.1` / `fox_12.1_exp` | ❌ `fox_12.1_wifidev` **не существует** |

**Следовательно, WiFi + браузер на `fox_12.1` технически невозможно.** WiFi
доступен только на `fox_16.0`. Этот порт — `fox_16.0` (OrangeFox R12), то есть
版本 ≥12, поэтому требование «с wifi и браузером хотя бы на 12» выполняется
через `fox_16.0_wifidev`.

> Флага `FOX_INCLUDE_WIFI` / `OF_USE_WEBUI` не существует. Включить WiFi
> нужно **локальным manifestом**, перенаправляющим `bootable/Recovery` на
> `fox_16.0_wifidev`.

## Механизм

`device/xiaomi/davinci/fox_16.0_wifi.xml` — локальный manifest:

```xml
<extend-project name="bootable/Recovery" path="bootable/recovery"
                revision="refs/heads/fox_16.0_wifidev"/>
```

Копируете его в `.repo/local_manifests/` перед `repo sync`. Без этого —
обычный fox_16.0 без WLAN-страницы и браузера.

## Стек давицкого WiFi (WCN39xx / SM7150)

SM7150 использует **WCN39xx (PCIe)**. Это не конский порт из munch (kona /
qca6390): WCN39xx требует **`cnss2.ko` до `qca_cld3_wcn39xx.ko`** и фирменные
WCN39xx-блоки.

Структура:

```
device/xiaomi/davinci/
├── fox_16.0_wifi.xml                              # локальный manifest → wifidev
├── wifi/
│   ├── extract_wifi.sh                            # извлечение WCN39xx .ko + firmware
│   └── README.md
└── recovery/root/
    ├── init.recovery.qcom.rc                      # WLAN-службы + sys.fox.wlan.up
    └── system/
        ├── bin/
        │   ├── wifi-start.sh                      # подъём WCN39xx
        │   ├── wifi-cnss-start.sh                 # cnss-daemon в namespace
        │   └── davinci-wpa-cli.sh                 # wrapper для wpa_cli
        ├── lib/modules/                            # cnss2.ko, qca_cld3_wcn39xx.ko  ← извлечено
        ├── lib64/wifi/                             # libqrtr.so                      ← извлечено
        ├── bin/                                   # cnss-daemon, qrtr-ns            ← извлечено
        ├── etc/firmware/wlan/qca_cld/wcn39xx/     # WCNSS_qcom_cfg.ini + firmware ← извлечено
        └── etc/wifi/wpa_supplicant.conf           # /tmp/recovery/sockets
```

Цепочка запуска (OrangeFox WLAN page → setprop → init):

```
OrangeFox WLAN page
  └─ setprop sys.fox.wlan.up 1
       └─ init: on property:sys.fox.wlan.up=1 → start wifi-prepare
            └─ wifi-start.sh
                 ├─ симлинк WCNSS_qcom_cfg.ini → /system/etc/firmware/wlan/qca_cld/
                 ├─ start wifi-qrtr + wifi-cnss, waiting
                 ├─ insmod cnss2.ko, затем qca_cld3_wcn39xx.ko
                 ├─ waiting /sys/class/net/wlan0 (до ~15 с)
                 ├─ /tmp/recovery/sockets (group wifi, 0770)
                 └─ start wpa_supplicant
```

После поднятия `wpa_supplicant` рекавери получает DHCP-адрес, и WebUI доступна
по **`http://<ip-recovery>:2022`** из браузера в той же сети.

## Включение

| Элемент | Где | Назначение |
|---|---|---|
| Локальный manifest | `.repo/local_manifests/fox_16.0_wifi.xml` | bootable/Recovery → `fox_16.0_wifidev` (страница + WebUI + supplicant) |
| `OF_ENABLE_WLAN := 1` | `twrp_davinci.mk` | включить WLAN-клиент OrangeFox |
| `FOX_ENABLE_WLAN` / `OF_ENABLE_WLAN` | `vendorsetup.sh` | флажки сборки |
| WLAN-службы | `init.recovery.qcom.rc` | `wifi-qrtr`, `wifi-cnss`, `wifi-prepare`, `wpa_supplicant` |
| `persist` + `firmware_mnt` | `recovery.fstab` | MAC-адрес WCN39xx + фирма modem |

## Извлечение WCN39xx-бинарников (обязательно)

`cnss2.ko`, `qca_cld3_wcn39xx.ko`, `cnss-daemon`, `qrtr-ns`, `libqrtr.so` и
WCN39xx-фирма (`qwlan30.bin`, `bdwlan30.bin`, `otp30.bin`, …) — это
device-specific бинарники, их нет в репозитории и выдумать нельзя (нужен
верный vermagic ядра). Берётся с устройства/vendor:

```bash
cd device/xiaomi/davinci/wifi
chmod +x extract_wifi.sh
./extract_wifi.sh adb                # с разблокированного устройства
# ./extract_wifi.sh /path/to/vendor  # из разжатого vendor.img
```

Если `/persist/wcn39xx/wlan_mac.bin` пустой/нулевой — WiFi не поднимается
(«invalid MAC address»); скопируйте валидный 12-байтный MAC из `/persist`.

## Сборка

```bash
cp device/xiaomi/davinci/fox_16.0_wifi.xml .repo/local_manifests/
cd device/xiaomi/davinci/wifi && ./extract_wifi.sh adb && cd -
source build/envsetup.sh
lunch twrp_davinci-userdebug
mka recoveryimage
```

Или через workflow (`.github/workflows/build-orangefox.yml`) с `MANIFEST_BRANCH=fox_16.0`
и `WITH_WIFI=true` (workflow запретит WiFi на других ветках).

## Проверка

1. `fastboot boot recovery.img` (или скорую recovery) → в recovery.
2. Settings → WLAN → подключиться к сети.
3. Получить IP → открыть `http://<ip>:2022` в браузере.
4. Скачивать/прошивать ZIP через WebUI.

## Тroubleshooting

| Симптом | Причина / решение |
|---|---|
| Нет страницы WLAN в UI | manifest не установлен / не wifidev-ветка; только `fox_16.0_wifidev` |
| `insmod: vermagic mismatch` | `.ko` не соответствует ядру; извлекайте из `/vendor/lib/modules` устройства |
| `cnss2: probe failed` / unknown symbol | загружайте `cnss2.ko` **перед** `qca_cld3_wcn39xx.ko` |
| `wlan: invalid MAC address` | нужен валидный `wlan_mac.bin` в `/persist/wcn39xx/` |
| `firmware download timed out` | нет WCN39xx-фирмы; запустите `extract_wifi.sh`, проверьте `/vendor/firmware` |
| `wlan0` есть, но IP нет | проверьте `wpa_supplicant` и данные WLAN-страницы |
| Браузер не доходит | одной сети LAN; WebUI только в wifidev-сборке |
