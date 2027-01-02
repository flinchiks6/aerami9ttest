# device_xiaomi_davinci-AERA

Xiaomi Mi 9T / Redmi K20 (codename **davinci**) — AERA Recovery device tree.

This tree is a port of the OrangeFox `fox_16.0` davinci tree to the
**AERA Recovery Project** (Android 16, `AERA-Recovery/android_manifest`, branch
`aera-16.0`). It follows AERA device-tree conventions:

- `aera_davinci.mk` — AERA configuration variables (`AERA_*`)
- `twrp_davinci.mk` — lunch product (`twrp_davinci-eng`)
- `vendorsetup.sh` — AERA build environment exports
- `device.mk` / `BoardConfig.mk` — AERA build integration
- `prebuilt/Android.mk` — staging of vendor blobs + symlinks into the ramdisk
- `recovery/root/` — AERA ramdisk (WLAN stack, audio, GPU, init rc)

## Device specifications

Device                  | Xiaomi Mi 9T / Redmi K20
-----------------------:|:-----------------------
SoC                     | Qualcomm Snapdragon 730 (SM7150)
CPU                     | Octa-core (2x2.2 GHz Cortex-A76 & 6x1.8 GHz Cortex-A75)
GPU                     | Adreno 618
Memory                  | 6 GB RAM
Shipped Android Version | 10.0
Storage                 | 64/128 GB (UFS 2.1)
Display                 | 1080 x 2340 pixels, 6.39 inches (~403 ppi), AMOLED

## Key device differences (vs. the OrangeFox tree)

- **A-only device** (no A/B slots) with a dedicated recovery partition.
  `AB_OTA_UPDATER := false` and `AERA_AB_DEVICE=0` in `vendorsetup.sh`.
- **Prebuilt LineageOS kernel** (4.14, header v2) — `TARGET_PREBUILT_KERNEL`
  points at `prebuilt/Image.gz`. The ABL does not boot the core from a gzip
  ramdisk, so ramdisk compression uses **LZMA** (`OF_USE_LZMA_COMPRESSION := 1`;
  the kernel has `CONFIG_RD_LZMA`).
- **WCN39xx Wi-Fi** (SM7150). The AERA read-only WLAN stack
  (`aera-rmtfs-ro`, `aera-cnss-daemon`, `aera-wlan` libs) is loaded on demand by
  `load-wifi-davinci.sh`; kernel modules are pulled from `/vendor/lib/modules`
  and firmware from the modem partition at runtime.
- **FBE v2 + metadata encryption + wrappedkey_v0**, Keymaster 4.1.

## Build

```bash
# 1. Sync AERA sources
mkdir -p ~/aera && cd ~/aera
repo init --depth=1 -u https://github.com/AERA-Recovery/android_manifest.git -b aera-16.0
repo sync -c --force-sync --no-clone-bundle --no-tags -j"$(nproc)"

# 2. Place this tree
mkdir -p device/xiaomi/davinci
# (copy this repo's device/xiaomi/davinci here)

# 3. Build
source build/envsetup.sh
lunch twrp_davinci-bp2a-eng
mka adbd recoveryimage
```

Outputs land in `out/target/product/davinci/` (`recovery.img`, `AERA-*.zip`).

## Wi-Fi firmware

The WCN39xx kernel modules (`cnss2.ko`, `qca_cld3_wcn39xx.ko`) and firmware
blobs (`qwlan30.bin`, `bdwlan30.bin`, `otp30.bin`, ...) are device/vendor-specific
and are **not** shipped in this repo. They are loaded at runtime from the device's
vendor partition. To stage them into the ramdisk instead, run
`wifi/extract_wifi.sh adb` (or a local vendor dir) against an unlocked device.

## Flash

```bash
fastboot flash recovery recovery.img
```

Keep a stock `recovery.img` backup ready.
