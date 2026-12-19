# android_device_xiaomi_davinci-AERA

Дерево устройства для сборки **AERA Recovery** (Android 16, ветка `aera-16.0`)
для **Xiaomi Mi 9T / Redmi K20** (codename `davinci`, Snapdragon 730 / SM7150).

Порт собран из:
- официального TWRP-дерева davinci (TeamWin/mauronofrio + adi8900, twrp-12.1) —
  пребилт-ядро, dtbo, бинарники keymaster/gatekeeper/qseecomd/vibrator, fstab;
- community-дерева AERA для raphael (QCerberusQ) — структура AERA-дерева,
  merge-fstab.sh (детект legacy/dynamic), AERA-флаги;
- LineageOS `android_device_xiaomi_davinci` (lineage-23.0) — геометрия super,
  fstab для FBEv2.

## Статус

Бета-порт, **не проверен на железе**. Что заложено:

| Возможность | Ожидание |
| --- | --- |
| Загрузка (LineageOS-based 4.14 kernel с fscrypt v2, header v1 + stock dtbo) | должно работать (конфиг TWRP twrp-12.1 + official TWRP) |
| Отображение/тач (AMOLED 2340x1080, brightness path) | должно работать |
| ADB, MTP, USB OTG | должно работать |
| Расшифровка /data на стоковом MIUI (FBEv1) | должно работать (флаги TWRP) |
| Расшифровка /data на LineageOS и др. (FBEv2) | должно работать (fstab из LineageOS) |
| Динамические разделы (retrofit) + legacy | авто-детект в merge-fstab.sh |
| Вибратор | должно работать |
| Flash ZIP / образов, backup/restore | должно работать |
| Wi-Fi в рекавери | **не портировано** (отключено, как на raphael) |
| GPU-ускорение LVGL (EGL/gralloc) | **не портировано** — будет софтверный рендер |
| Root Manager | отключён (`AERA_ENABLE_ROOT_MANAGER=0`, бюджет 64 МиБ) |

## Сборка

См. подробный гайд `BUILD_GUIDE.md` в корне выдачи (WSL2, пошагово).

Кратко:

```sh
repo init -u https://github.com/AERA-Recovery/android_manifest.git -b aera-16.0
repo sync -c --force-sync --no-clone-bundle --no-tags -j$(nproc)
# склонировать это дерево в device/xiaomi/davinci
export AERA_BUILD_DEVICE=davinci
source build/envsetup.sh
lunch twrp_davinci-bp2a-eng
mka adbd recoveryimage
```

Артефакт: `out/target/product/davinci/recovery.img`
(+ установочный ZIP с префиксом `AERA-R1.0-*-davinci`).

## Установка (кратко)

```sh
fastboot boot recovery.img        # сначала проверить без записи
fastboot flash recovery recovery.img
fastboot reboot recovery
```

Далее внутри AERA: File Manager → выбрать ZIP AERA → установить (это
закрепляет рекавери). Подробности и риски — в BUILD_GUIDE.md.

## Credits

- AERA Recovery Project (aera-recovery.com, github.com/AERA-Recovery)
- TWRP: mauronofrio, adi8900, DavinciRecoveries, TeamWin
- AERA raphael tree: QCerberusQ
- AERA spes tree: michaaels
- LineageOS davinci/sm6150-common maintainers
