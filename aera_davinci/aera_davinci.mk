# SPDX-License-Identifier: Apache-2.0
#
# AERA product configuration, inherited by twrp_davinci.mk.
# Display metrics (AERA_SCREEN_H, AERA_STATUS_INDENT_*) and the crypto /
# partition switches live in BoardConfig.mk so Soong and early Make bridges
# consume them.

# Quick backup list
AERA_QUICK_BACKUP_LIST := /boot;/data;

# Wi-Fi in recovery (qca_cld3 on the 4.14 kernel) is not ported yet, same
# status as the raphael tree. Enable once the bring-up exists:
# AERA_ENABLE_WLAN := 1
