#
# SPDX-License-Identifier: Apache-2.0
#

$(call inherit-product, $(SRC_TARGET_DIR)/product/base.mk)
$(call inherit-product, $(SRC_TARGET_DIR)/product/core_64_bit_only.mk)
$(call inherit-product, $(SRC_TARGET_DIR)/product/emulated_storage.mk)
$(call inherit-product, vendor/twrp/config/common.mk)
$(call inherit-product, device/xiaomi/davinci/device.mk)

PRODUCT_RELEASE_NAME := davinci
PRODUCT_DEVICE := davinci
PRODUCT_NAME := twrp_davinci
PRODUCT_BRAND := Xiaomi
PRODUCT_MODEL := Mi 9T
PRODUCT_MANUFACTURER := Xiaomi

# Wi-Fi / WebUI (WCN39xx). Requires bootable/Recovery on the fox_16.0_wifidev
# branch via the fox_16.0_wifi.xml local manifest. This flag enables the
# OrangeFox WLAN page; the wifidev branch provides the page + wpa_supplicant.
OF_ENABLE_WLAN := 1
