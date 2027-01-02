#
# Copyright (C) 2023-2026 The Android Open Source Project
# Copyright (C) 2026 AERA Recovery Project (port for davinci)
#
# SPDX-License-Identifier: Apache-2.0
#

# Inherit from core configurations
$(call inherit-product, $(SRC_TARGET_DIR)/product/core_64_bit_only.mk)
$(call inherit-product, $(SRC_TARGET_DIR)/product/base.mk)

# Inherit from AERA/TWRP common configuration (before device.mk so
# common.mk's PRODUCT_EXTRA_RECOVERY_KEYS := does not overwrite ours)
$(call inherit-product, vendor/twrp/config/common.mk)

# Inherit from device configuration
$(call inherit-product, device/xiaomi/davinci/device.mk)

# Device identifier
PRODUCT_DEVICE := davinci
PRODUCT_NAME := twrp_davinci
PRODUCT_BRAND := Xiaomi
PRODUCT_MODEL := Mi 9T
PRODUCT_MANUFACTURER := Xiaomi

PRODUCT_GMS_CLIENTID_BASE := android-xiaomi

# Theme
AERA_STATUS_ICONS_ALIGN := center
