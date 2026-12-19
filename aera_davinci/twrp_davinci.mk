# SPDX-License-Identifier: Apache-2.0

# Inherit AOSP product makefiles
$(call inherit-product, $(SRC_TARGET_DIR)/product/base.mk)
$(call inherit-product, $(SRC_TARGET_DIR)/product/core_64_bit.mk)

# Device Definitions
PRODUCT_RELEASE_NAME := davinci

# Inherit TWRP common configuration
$(call inherit-product, vendor/twrp/config/common.mk)

# Inherit from davinci device
$(call inherit-product, device/xiaomi/davinci/device.mk)

# Inherit AERA product configuration
$(call inherit-product, device/xiaomi/davinci/aera_davinci.mk)

# Device identifier. This must come after all inclusions.
PRODUCT_DEVICE := davinci
PRODUCT_NAME := twrp_davinci
PRODUCT_BRAND := Xiaomi
PRODUCT_MODEL := Xiaomi Mi 9T
PRODUCT_MANUFACTURER := Xiaomi
