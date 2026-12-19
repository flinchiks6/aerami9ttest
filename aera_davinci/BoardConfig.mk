# SPDX-License-Identifier: Apache-2.0
#
# AERA Recovery Project device tree for Xiaomi Mi 9T / Redmi K20 (davinci)
# SoC: Qualcomm SM7150-AA Snapdragon 730 (Kryo 470, Adreno 618)
#
# Ported from the official TWRP davinci tree (TeamWin/mauronofrio, adi8900)
# and the AERA raphael/spes trees. Partition/crypto values cross-checked
# against LineageOS android_device_xiaomi_davinci (lineage-23.0) and the
# stock MIUI V12.1.4.0.RFJMIXM (Android 11) layout.
#
# Stock MIUI on davinci is legacy (system-as-root, physical system/vendor/cust,
# FBEv1). Modern custom ROMs (LineageOS 20+, PixelOS, ...) retrofit dynamic
# partitions over cust/system/vendor and use FBEv2 + metadata encryption.
# recovery/root/system/bin/merge-fstab.sh detects the layout at boot and
# appends the matching fstab/flags, so both worlds are supported.

DEVICE_PATH := device/xiaomi/davinci

# The AERA manifest is a recovery-only subset of AOSP.
ALLOW_MISSING_DEPENDENCIES := true
BUILD_BROKEN_DUP_RULES := true
BUILD_BROKEN_ELF_PREBUILT_PRODUCT_COPY_FILES := true
BUILD_BROKEN_MISSING_REQUIRED_MODULES := true
BUILD_BROKEN_PLUGIN_VALIDATION := soong-libaosprecovery_defaults soong-libguitwrp_defaults soong-libminuitwrp_defaults soong-vold_defaults
SOONG_ALLOW_MISSING_DEPENDENCIES := true

# Architecture — Kryo 470: 2x Cortex-A76 + 6x Cortex-A55 (armv8.2)
TARGET_ARCH := arm64
TARGET_ARCH_VARIANT := armv8-2a-dotprod
TARGET_CPU_ABI := arm64-v8a
TARGET_CPU_ABI2 :=
TARGET_CPU_VARIANT := generic
TARGET_CPU_VARIANT_RUNTIME := cortex-a76

TARGET_2ND_ARCH := arm
TARGET_2ND_ARCH_VARIANT := armv8-2a
TARGET_2ND_CPU_ABI := armeabi-v7a
TARGET_2ND_CPU_ABI2 := armeabi
TARGET_2ND_CPU_VARIANT := generic

TARGET_SUPPORTS_64_BIT_APPS := true

# Assert
TARGET_OTA_ASSERT_DEVICE := davinci,davinciin

# Bootloader / platform
TARGET_BOOTLOADER_BOARD_NAME := sm6150
TARGET_NO_BOOTLOADER := true
TARGET_USES_UEFI := true

TARGET_BOARD_PLATFORM := sm6150
TARGET_BOARD_PLATFORM_GPU := qcom-adreno618
QCOM_BOARD_PLATFORMS += sm6150

# ---------------------------------------------------------------------------
# Kernel / boot image
# Prebuilt kernel Image.gz-dtb (DTB packed inside the kernel blob) from the
# working TWRP twrp-12.1 davinci tree (LineageOS-based 4.14 kernel — has the
# fscrypt v2 / dm-default-key support needed to decrypt modern FBEv2 ROMs;
# the 2019 stock kernel in the official TWRP tree may not). Stock dtbo from
# the official TWRP davinci tree: boot image header v1 with the dtbo appended
# as recovery_dtbo — the proven davinci combo.
# ---------------------------------------------------------------------------
TARGET_KERNEL_ARCH := arm64
TARGET_KERNEL_HEADER_ARCH := arm64
BOARD_KERNEL_IMAGE_NAME := Image.gz-dtb
TARGET_PREBUILT_KERNEL := $(DEVICE_PATH)/prebuilt/Image.gz-dtb

BOARD_KERNEL_BASE := 0x00000000
BOARD_KERNEL_PAGESIZE := 4096
BOARD_KERNEL_TAGS_OFFSET := 0x00000100
BOARD_RAMDISK_OFFSET := 0x01000000

BOARD_KERNEL_CMDLINE := console=ttyMSM0,115200n8 androidboot.hardware=qcom androidboot.console=ttyMSM0 androidboot.memcg=1 lpm_levels.sleep_disabled=1 video=vfb:640x400,bpp=32,memsize=3072000 msm_rtb.filter=0x237 service_locator.enable=1 swiotlb=1 androidboot.usbcontroller=a600000.dwc3 firmware_class.path=/vendor/firmware_mnt/image earlycon=msm_geni_serial,0x880000 loop.max_part=7 cgroup.memory=nokmem,nosocket androidboot.selinux=permissive
BOARD_KERNEL_CMDLINE += androidboot.vbmeta.avb_version=1.0

BOARD_KERNEL_SEPARATED_DTBO := true
BOARD_PREBUILT_DTBOIMAGE := $(DEVICE_PATH)/prebuilt/dtbo.img
BOARD_INCLUDE_RECOVERY_DTBO := true

BOARD_BOOTIMG_HEADER_VERSION := 1
BOARD_MKBOOTIMG_ARGS := --ramdisk_offset $(BOARD_RAMDISK_OFFSET)
BOARD_MKBOOTIMG_ARGS += --tags_offset $(BOARD_KERNEL_TAGS_OFFSET)
BOARD_MKBOOTIMG_ARGS += --header_version $(BOARD_BOOTIMG_HEADER_VERSION)

# ---------------------------------------------------------------------------
# Partitions
# ---------------------------------------------------------------------------
BOARD_FLASH_BLOCK_SIZE := 262144
BOARD_BOOTIMAGE_PARTITION_SIZE := 134217728
BOARD_RECOVERYIMAGE_PARTITION_SIZE := 67108864
BOARD_CACHEIMAGE_PARTITION_SIZE := 268435456
BOARD_CACHEIMAGE_FILE_SYSTEM_TYPE := ext4
BOARD_DTBOIMG_PARTITION_SIZE := 33554432

# Dynamic partitions (retrofit layout used by LineageOS and other modern ROMs;
# identical super geometry to LineageOS davinci and to raphael).
BOARD_SUPER_PARTITION_SIZE := 6442450944
BOARD_SUPER_PARTITION_GROUPS := qti_dynamic_partitions
BOARD_QTI_DYNAMIC_PARTITIONS_SIZE := 6438256640
BOARD_QTI_DYNAMIC_PARTITIONS_PARTITION_LIST := odm product system system_ext vendor
BOARD_SUPER_PARTITION_BLOCK_DEVICES := cust system vendor
BOARD_SUPER_PARTITION_METADATA_DEVICE := system
BOARD_SUPER_PARTITION_CUST_DEVICE_SIZE := 1073741824
BOARD_SUPER_PARTITION_SYSTEM_DEVICE_SIZE := 3758096384
BOARD_SUPER_PARTITION_VENDOR_DEVICE_SIZE := 1610612736

# Logical partitions are ext4 on davinci (see LineageOS sm6150-common fstab)
SSI_PARTITIONS := product system system_ext
TREBLE_PARTITIONS := odm vendor
ALL_PARTITIONS := $(SSI_PARTITIONS) $(TREBLE_PARTITIONS)

$(foreach p, $(call to-upper, $(ALL_PARTITIONS)), \
    $(eval BOARD_$(p)IMAGE_FILE_SYSTEM_TYPE := ext4))

$(foreach p, $(call to-upper, $(ALL_PARTITIONS)), \
    $(eval TARGET_COPY_OUT_$(p) := $(call to-lower, $(p))))

# File systems
TARGET_USERIMAGES_USE_EXT4 := true
TARGET_USERIMAGES_USE_F2FS := true
TARGET_USES_MKE2FS := true
BOARD_USES_METADATA_PARTITION := true
BOARD_HAS_LARGE_FILESYSTEM := true
BOARD_SUPPRESS_SECURE_ERASE := true

# ---------------------------------------------------------------------------
# Security patch level
# Recovery must report a far-future patch level so keymaster keys created by
# older ROM versions are never rejected as "from the future" (standard TWRP
# practice; it does not weaken userdata encryption).
# ---------------------------------------------------------------------------
PLATFORM_VERSION := 99.87.36
PLATFORM_VERSION_LAST_STABLE := $(PLATFORM_VERSION)
PLATFORM_SECURITY_PATCH := 2099-12-31
VENDOR_SECURITY_PATCH := $(PLATFORM_SECURITY_PATCH)

# AVB (unlocked bootloader accepts the test-keyed recovery)
BOARD_AVB_ENABLE := true
BOARD_AVB_ROLLBACK_INDEX := $(PLATFORM_SECURITY_PATCH_TIMESTAMP)
BOARD_AVB_RECOVERY_KEY_PATH := external/avb/test/data/testkey_rsa4096.pem
BOARD_AVB_RECOVERY_ALGORITHM := SHA256_RSA4096
BOARD_AVB_RECOVERY_ROLLBACK_INDEX := 1
BOARD_AVB_RECOVERY_ROLLBACK_INDEX_LOCATION := 1
BOARD_AVB_MAKE_VBMETA_IMAGE_ARGS += --flags 3

# Properties
TARGET_VENDOR_PROP += $(DEVICE_PATH)/vendor.prop

# Recovery
TARGET_RECOVERY_DEVICE_DIRS += $(DEVICE_PATH)
TARGET_RECOVERY_FSTAB := $(DEVICE_PATH)/recovery/root/system/etc/recovery.fstab
# Pixel format: BGRA_8888 — both davinci TWRP trees use it (RGBX produced
# wrong colors/screenshot tint on this panel).
TARGET_RECOVERY_PIXEL_FORMAT := BGRA_8888
RECOVERY_SDCARD_ON_DATA := true
TARGET_RECOVERY_QCOM_RTC_FIX := true

TARGET_RECOVERY_DEVICE_MODULES += \
    libion \
    libxml2 \
    libicuuc

# ---------------------------------------------------------------------------
# AERA - Display & Theme (AMOLED 2340x1080 @ 60 Hz, density 440)
# ---------------------------------------------------------------------------
AERA_BRIGHTNESS_PATH := "/sys/class/backlight/panel0-backlight/brightness"
AERA_MAX_BRIGHTNESS := 2047
AERA_DEFAULT_BRIGHTNESS := 1200
AERA_THEME := portrait_hdpi
AERA_FRAMERATE := 60
AERA_UI_ADAPTIVE_RESOLUTION := true
AERA_SCREEN_H := 2340
AERA_STATUS_INDENT_LEFT := 48
AERA_STATUS_INDENT_RIGHT := 48
AERA_NO_SCREEN_BLANK := true

# AERA - Hardware & Input
AERA_INPUT_BLACKLIST := "hbtp_vm"
AERA_HAS_EDL_MODE := true
AERA_EXCLUDE_DEFAULT_USB_INIT := true

# AERA - File System & Storage
AERA_INCLUDE_NTFS_3G := true
AERA_NO_EXFAT_FUSE := true
AERA_PREPARE_DATA_MEDIA_EARLY := true
AERA_ENABLE_FS_COMPRESSION := true
AERA_WIPE_METADATA_AFTER_DATAFORMAT := 1
AERA_USE_SERIALNO_PROPERTY_FOR_DEVICE_ID := true

# AERA - System Tools
AERA_EXCLUDE_APEX := true
AERA_INCLUDE_RESETPROP := true
AERA_INCLUDE_LIBRESETPROP := true
AERA_INCLUDE_REPACKTOOLS := true
AERA_USE_TOOLBOX := true

# AERA - Language
AERA_DEFAULT_LANGUAGE := en
AERA_EXTRA_LANGUAGES := true

# AERA - Crypto: stock davinci uses FBEv1 (ICE + wrapped keys, fscrypt
# policy 1); modern ROMs use FBEv2 + metadata encryption and are handled by
# recovery-fbev2.fstab (see merge-fstab.sh). Keymaster is QTI 4.0.
AERA_INCLUDE_CRYPTO := true
AERA_INCLUDE_CRYPTO_FBE := true
AERA_INCLUDE_FBE_METADATA_DECRYPT := true
BOARD_USES_QCOM_FBE_DECRYPTION := true
AERA_USE_FSCRYPT_POLICY := 1
AERA_DEFAULT_KEYMASTER_VERSION := 4.0
AERA_FORCE_KEYMASTER_VER := true

# AERA - Debug
TARGET_USES_LOGD := true
AERA_INCLUDE_LOGCAT := true

# AERA - Logical partition tools (dynamic-partition ROMs)
AERA_ENABLE_ALL_PARTITION_TOOLS := 1
AERA_INCLUDE_LPDUMP := true
AERA_INCLUDE_LPTOOLS := true

# AERA - Fastbootd
AERA_INCLUDE_FASTBOOTD := true

# AERA - Vibrator (QTI AIDL vibrator HAL shipped in the ramdisk)
AERA_SUPPORT_INPUT_AIDL_HAPTICS := true

# Ramdisk budget: the recovery partition is 64 MiB — XZ-pack the recovery
# runtime inside the ramdisk (same mechanism raphael uses).
AERA_USE_EXTREME_COMPRESSION := 1
