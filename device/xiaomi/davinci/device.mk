#
# Copyright (C) 2023-2026 The Android Open Source Project
# Copyright (C) 2026 AERA Recovery Project (port for davinci)
#
# SPDX-License-Identifier: Apache-2.0
#

DEVICE_PATH := device/xiaomi/davinci
LOCAL_PATH := $(DEVICE_PATH)

# davinci is A-only (no A/B). Do NOT inherit virtual_ab / updatable_apex.
# Enable updating of APEXes
$(call inherit-product-if-exists, $(SRC_TARGET_DIR)/product/updatable_apex.mk)

# Configure emulated_storage.mk
$(call inherit-product-if-exists, $(SRC_TARGET_DIR)/product/emulated_storage.mk)

# OTA Assert
TARGET_OTA_ASSERT_DEVICE := davinci,davinciin

# Boot control, Firmware
PRODUCT_PACKAGES += \
    android.hardware.boot@1.2-impl.recovery \
    miui_prebuilt

# FastbootD support
PRODUCT_PACKAGES += \
    android.hardware.fastboot@1.1-impl-mock \
    fastbootd

# Partition tools
PRODUCT_PACKAGES += \
    lpflash \
    lpmake \
    lpunpack

# Update engine
PRODUCT_PACKAGES += \
    update_engine \
    update_engine_sideload \
    update_verifier

PRODUCT_PACKAGES_DEBUG += \
    update_engine_client

PRODUCT_PACKAGES += \
    otapreopt_script \
    checkpoint_gc

# API (Mi 9T shipped with Android 10 / API 29; LOS 23.x used API 28 base)
PRODUCT_SHIPPING_API_LEVEL  := 28
BOARD_SHIPPING_API_LEVEL    := 28
PRODUCT_TARGET_VNDK_VERSION := 30

# Kernel is a prebuilt LineageOS kernel (excluded from recovery.img header
# assembly); skip VINTF kernel config extraction.
PRODUCT_OTA_ENFORCE_VINTF_KERNEL_REQUIREMENTS := false

# Display Size & Density
TARGET_SCREEN_HEIGHT  := 2340
TARGET_SCREEN_DENSITY := 440
TARGET_SCREEN_WIDTH   := 1080

# Dynamic partitions (retrofit)
PRODUCT_USE_DYNAMIC_PARTITIONS := true
PRODUCT_RETROFIT_DYNAMIC_PARTITIONS := true
PRODUCT_BUILD_SUPER_PARTITION  := false

# Qualcomm decryption
PRODUCT_PACKAGES += \
    qcom_decrypt \
    qcom_decrypt_fbe

PRODUCT_SOONG_NAMESPACES += $(LOCAL_PATH)

PRODUCT_SYSTEM_PROPERTY_BLACKLIST += \
    ro.product.device \
    ro.product.name \
    ro.build.product \
    ro.bootimage.build.date.utc \
    ro.build.date.utc

PRODUCT_EXTRA_RECOVERY_KEYS += \
    vendor/recovery/security/miui

# AERA-specific settings
$(call inherit-product, $(LOCAL_PATH)/aera_davinci.mk)
