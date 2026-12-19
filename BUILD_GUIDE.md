# Сборка AERA Recovery для Xiaomi Mi 9T (davinci) — полный гайд

**Устройство:** Xiaomi Mi 9T / Redmi K20, codename `davinci`, Snapdragon 730 (SM7150)
**Что собираем:** AERA Recovery (Android 16, ветка `aera-16.0`) → `recovery.img` (64 МиБ слот)
**Где собираем:** Windows + WSL2 (Ubuntu), источники и сборка — внутри WSL, на диске ext4

> ⚠️ **Статус:** это порт (официального дерева AERA для davinci не существует).
> Дерево собрано из проверенных источников (официальный TWRP davinci, AERA-дерево
> raphael, LineageOS), но **на железе мной не тестировалось**. Первый запуск —
> только через `fastboot boot` (без записи в раздел!). См. раздел «Тестирование».

---

## 0. Что в выдаче

| Файл/папка | Назначение |
| --- | --- |
| `aera_davinci/` | Дерево устройства — клонировать в `device/xiaomi/davinci` |
| `BUILD_GUIDE.md` | Этот гайд |

---

## 1. Требования

**Железо ПК:**
- **Диск:** ≥ **250 ГБ свободно** (синхронизация источников ~150–200 ГБ + сборка ~40–80 ГБ). Меньше 200 ГБ — не хватит.
- **RAM:** 16 ГБ минимум, лучше 32 ГБ (для WSL выделяем 12–20 ГБ).
- **CPU:** 4+ ядер (6+ логических — нормально).
- Интернет стабильный (синхронизация — десятки ГБ).

**Программно:**
- Windows 10/11 с включённым WSL2.
- Ubuntu 24.04 (или 22.04) в WSL.
- Git, repo, OpenJDK — поставим ниже.
- На Windows: Android SDK Platform-Tools (`fastboot`, `adb`) — для флеша.

**Телефон:**
- **Разблокированный загрузчик** (Mi Unlock — **стирает все данные**!).
  Если не разблокирован: официальная процедура `miui.com` → Mi Unlock →
  ожидание (обычно 72 ч–7 дней) → разблокировка со стиранием.
- Батарея ≥ 50%, кабель USB (желательно в порт материнки, не в хаб).

---

## 2. Подготовка WSL2

### 2.1. Установка WSL и Ubuntu

В PowerShell **от администратора**:

```powershell
wsl --install -d Ubuntu-24.04
```

Перезагрузка, при первом запуске задайте логин/пароль Ubuntu.

### 2.2. Память и ядра для WSL

В Windows создайте/отредактируйте файл `%UserProfile%\.wslconfig`:

```ini
[wsl2]
memory=12GB
processors=6
swap=8GB
```

(Если RAM 32 ГБ — поставьте `memory=20GB`, `processors=8`.) Применяется после
`wsl --shutdown` в PowerShell.

### 2.3. Пакеты в Ubuntu

```bash
sudo apt update
sudo apt install -y \
  git git-lfs curl python3 python-is-python3 openjdk-17-jdk \
  build-essential bc bison flex g++-multilib gcc-multilib gnupg gperf \
  imagemagick lib32readline-dev lib32z1-dev libelf-dev liblz4-tool \
  libncurses5-dev libsdl1.2-dev libssl-dev libxml2 libxml2-utils lzop \
  pngcrush rsync schedtool squashfs-tools xsltproc zip zlib1g-dev \
  unzip

git lfs install
```

> Если сборка в конце ругнётся на версию Java — поставьте `openjdk-21-jdk`
> и переключитесь: `sudo update-alternatives --config java` (нужен Java 17+).

### 2.4. Инструмент repo

```bash
mkdir -p ~/.bin
curl https://storage.googleapis.com/git-repo-downloads/repo > ~/.bin/repo
chmod a+x ~/.bin/repo
echo 'export PATH=~/.bin:$PATH' >> ~/.bashrc
source ~/.bashrc

git config --global user.name "Your Name"
git config --global user.email "you@example.com"
```

### 2.5. ⚠️ Где лежат источники — только ext4, НЕ /mnt/c

Сборка AOSP **не работает** на диске Windows (`/mnt/c/...` — без учёта регистра,
медленно). Всё делаем в домашней директории WSL (`/home/USER/`), она на ext4.

---

## 3. Синхронизация источников AERA

```bash
mkdir -p ~/android/AERA_16.0
cd ~/android/AERA_16.0

repo init -u https://github.com/AERA-Recovery/android_manifest.git -b aera-16.0
repo sync -c --force-sync --no-clone-bundle --no-tags -j$(nproc)
```

- Время: ~30–90 минут в зависимости от сети.
- Если упала по сети — просто повторите ту же команду `repo sync ...` (он
  досинхронизирует).
- Не хватает места → `repo sync ... --depth=1` (обрезает историю git,
  экономит десятки ГБ; для сборки достаточно).

Проверка: в `~/android/AERA_16.0` появились `build/`, `bootable/`, `vendor/twrp/` и т.д.

---

## 4. Установка дерева устройства

Скопируйте папку `aera_davinci` из выдачи в `device/xiaomi/davinci` внутри
дерева источников. Из Windows (PowerShell), положив выдачу рядом с рабочей
папкой WSL, либо из самого WSL:

```bash
# пример: выдача лежит в /mnt/c/Users/YOU/Downloads/aera_davinci_port/
cp -r /mnt/c/Users/YOU/Downloads/aera_davinci_port/aera_davinci \
      ~/android/AERA_16.0/device/xiaomi/davinci
```

Проверьте, что файлы на месте:

```bash
ls ~/android/AERA_16.0/device/xiaomi/davinci/BoardConfig.mk   # должен существовать
ls ~/android/AERA_16.0/device/xiaomi/davinci/prebuilt/Image.gz-dtb
```

> Опционально: в `vendorsetup.sh` этого дерева замените `AERA_MAINTAINER="your-name"`
> на свой ник — он попадёт в информационную строку сборки.

---

## 5. Сборка

```bash
cd ~/android/AERA_16.0

export AERA_BUILD_DEVICE=davinci
source build/envsetup.sh

lunch twrp_davinci-bp2a-eng

mka adbd recoveryimage
```

- Первая сборка: ~30–90 минут (зависит от CPU/RAM; RAM маловато → сборка
  упадёт по памяти, см. §8).
- Лог ошибок: смотрите первое **красное** сообщение, не последнее.

**Артефакты** в `out/target/product/davinci/`:

| Файл | Что это |
| --- | --- |
| `recovery.img` | Образ рекавери для `fastboot flash` |
| `AERA-R1.0-*-davinci*.zip` | Установочный ZIP (раскапчивается внутри AERA) |

Проверьте размер (должен быть ≤ 64 МиБ = 67108864 байт):

```bash
ls -l out/target/product/davinci/recovery.img
```

---

## 6. Тестирование и установка на телефон

### 6.0. Подготовка телефона

1. **Бэкап данных** (разблокировка загрузчика уже стёрла/сотрёт данные).
2. Включите «Отладка по USB» (если система ещё загружается).
3. На ПК: установите драйверы Xiaomi/Android для fastboot (Windows).
   *Совет: fastboot/adb удобнее запускать из **Windows** (platform-tools),
   а не из WSL — WSL не видит USB без usbipd.*

### 6.1. Сначала — БЕЗ записи (обязательно для порта!)

```powershell
adb reboot bootloader
fastboot boot recovery.img
```

Телефон должен загрузиться в AERA (экран LVGL). Если загрузился — проверьте:
- тач, яркость;
- `adb devices` видит устройство;
- Mount → появляются разделы; /data расшифровывается (видны файлы / запрашивается PIN).

Если не загрузилось — см. §8 («Не загружается»). **Ничего не флешите**, пока
`fastboot boot` не заработает.

### 6.2. Установка (запись в раздел recovery)

```powershell
fastboot flash recovery recovery.img
fastboot reboot recovery
```

> ⚠️ На Xiaomi после перезагрузки надо **сразу** ловить рекавери:
> зажмите **Volume Up + Power** при появлении логотипа MI (иначе система
> может затереть рекавери). Либо используйте `fastboot reboot recovery`.

### 6.3. Закрепление установки (шаг OrangeFox-стиля)

1. Скопируйте ZIP `AERA-R1.0-*-davinci*.zip` в внутреннюю память телефона
   (когда телефон в AERA: `adb push file.zip /sdcard/`).
2. В AERA: **File Manager** → этот ZIP → подтвердить установку.
3. После установки: **Reboot → Recovery** — телефон перезагрузится в AERA.

Теперь AERA стоит постоянно. В настройках AERA (если опция есть) включите
**Keep AERA installed** — тогда установка ROM-зов через AERA не сотрёт рекавери.

### 6.4. Возврат к стоку

```powershell
fastboot flash recovery <стоковый recovery.img>
```

(стоковый recovery достаётся из Fastboot-ROM V12.1.4.0.RFJMIXM, файл
`recovery.img` внутри `firmware-update/`).

---

## 7. Работа с ROM-ами (контекст для davinci)

- **Сток MIUI** (любая, включая финальную V12.1.4.0.RFJMIXM, Android 11):
  легаси-разделы (system-as-root) + **FBEv1**. Дерево это умеет: при загрузке
  `merge-fstab.sh` детектит отсутствие LP-метадата и подключает
  `recovery-fbev1.fstab` (флаги `fileencryption=ice,wrappedkey`).
- **Современные кастомные ROM** (LineageOS 20/21/22/23, PixelOS, Kenvyra
  «dynamic»-сборки): **ретрофит-динамические разделы** (super поверх
  cust/system/vendor) + **FBEv2** с metadata-шифрованием. Дерево детектит
  LP-магию в `by-name/system` и подключает `recovery-fbev2.fstab` (флаги
  LineageOS, включая `wrappedkey_v0`).
- Ставить ROM: AERA → Install ZIP (или ADB Sideload). Для EROFS-ROMов
  (PixelOS) в дереве включён `AERA_USE_FSCK_EROFS_BINARY=1`.
- Wi-Fi в рекавери пока **нет** — флешите по USB/OTG/ADB.

**Диагностика расшифровки** (если /data не читается):

```powershell
adb shell dmesg | findstr merge-fstab
```

В логе будет либо `dynamic/FBEv2`, либо `legacy/FBEv1` — плюс имя загруженного
fstab. Пришлите этот лог, если что — по нему понятно, куда копать.

---

## 8. Troubleshooting

### Сборка

| Симптом | Решение |
| --- | --- |
| `lunch: ... twrp_davinci ... not found` | Дерево не в `device/xiaomi/davinci`; или не делали `export AERA_BUILD_DEVICE=davinci` **до** `source build/envsetup.sh`; откройте новый shell и повторите |
| `Out of memory` / ninja killed | Добавьте swap (`fallocate -l 8G /swapfile` … см. `swapon`), уменьшите параллелизм: `mka -j3 adbd recoveryimage` |
| `No space left on device` | `df -h ~`; почистите `out/`, повторите sync с `--depth=1` |
| Ошибка Java/версия JDK | `sudo apt install openjdk-21-jdk`, `update-alternatives` → 17/21 |
| Ошибка про «case sensitivity» / пути | Убедитесь, что всё в `~/...`, а не в `/mnt/c/...` |
| `recovery.img` > 64 МиБ (ошибка размера) | Уберите языки/шрифты: в `BoardConfig.mk` закомментируйте `AERA_EXTRA_LANGUAGES`, либо добавьте отсечение CJK-шрифтов по образцу spes-дерева (`BOARD_RECOVERY_IMAGE_PREPARE`) |
| Синхронизация падает по TLS/сети | Повторите `repo sync ...`; при повторных падениях `-j4` вместо `-j$(nproc)` |

### Загрузка на телефоне

| Симптом | Решение |
| --- | --- |
| `fastboot boot` → чёрный экран/залипание на MI | Подождите 60 с; проверьте батарею; попробуйте другой USB-порт (2.0, напрямую в материнку). Если залипает — скиньте лог: соберите с `AERA_INCLUDE_LOGCAT=1` (уже включён) и смотрите `adb logcat`, когда появится |
| После `fastboot flash recovery` система затёрла рекавери | Ловите рекавери зажатием Vol+Power сразу после логотипа; либо ставьте ZIP-установщик (§6.3) — он переживает перезагрузку |
| Залипание на логотипе при загрузке в Android | Скорее всего затёрт/бит рекавери: `fastboot flash recovery` заново стоковый или наш |
| AERA загрузилась, но /data не расшифровывается | §7, диагностика `dmesg | merge-fstab`; уточните, какая у вас прошивка (MIUI версия / ROM) |
| Не работает тач/яркость | Пришлите логи (`adb shell dmesg`, модель прошивки) — правится в `BoardConfig.mk` (путь яркости уже `panel0-backlight`, `AERA_INPUT_BLACKLIST := hbtp_vm`) |
| Нет Wi-Fi | Это известный TODO порта (§ в README дерева), не бага вашей сборки |

### Откат / спасение

- Стоковый recovery: из Fastboot-ROM `firmware-update/recovery.img`.
- Полный откат: Mi Flash Tool + Fastboot-ROM V12.1.4.0.RFJMIXM (Clean all).
- **Не блокируйте загрузчик** обратно с кастомным рекавери/-ROM — будет
  «кирпич» (восстанавливается только через EDL/Mi Flash, если повезёт).

---

## 9. Дальнейшая работа над портом (TODO)

1. **Wi-Fi в рекавери** — перенести bring-up qca_cld3 (как в spes-дереве:
   `WCNSS_qcom_cfg.ini`, `wpa_supplicant`, скрипты подъёма интерфейса) +
   включить `AERA_ENABLE_WLAN := 1`.
2. **GPU/EGL** — сейчас LVGL, скорее всего, отрисовывается софтверно
   (рабочее, но менее плавное). Для аппаратного ускорения нужны
   Adreno EGL/gralloc-блобы в ramdisk + possibly патчи shared-source
   (см. опыт дерева chiron в org AERA-Recovery).
3. **Root Manager** — после стабилизации можно `AERA_ENABLE_ROOT_MANAGER=1`
   (бюджет 64 МиБ следить!).
4. **Харденинг/публикация**: если всё заработает — форкните дерево к себе на
   GitHub и напишите в Telegram-чат AERA (t.me/aera_recovery_project) /
   XDA-тред — там мейнтейнеры помогут с доводкой и, возможно, войдёт в
   официальную поддержку.

---

## 10. Полезные ссылки

- AERA Recovery Project: https://aera-recovery.com/
- Исходники AERA: https://github.com/AERA-Recovery
- Манифест (инструкция по sync): https://github.com/AERA-Recovery/android_manifest
- Комьюнити: https://t.me/aera_recovery_project
- TWRP davinci (референс): https://github.com/TeamWin/android_device_xiaomi_davinci
- AERA raphael (референс-структура): https://github.com/QCerberusQ/android_device_xiaomi_raphael-AERA
- LineageOS davinci: https://wiki.lineageos.org/devices/davinci/
- Разблокировка загрузчика Xiaomi: https://en.miui.com/unlock.html
