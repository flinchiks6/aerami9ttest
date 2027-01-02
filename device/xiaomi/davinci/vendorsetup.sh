#!/bin/bash
#
# Copyright (C) 2020-2026 The OrangeFox / AERA Recovery Project
#
# SPDX-License-Identifier: GPL-3.0-or-later
#

FDEVICE="davinci"

aera_get_target_device() {
    local chkdev
    chkdev=$(echo "$BASH_SOURCE" | grep -w "$FDEVICE")
    if [ -n "$chkdev" ]; then
        AERA_BUILD_DEVICE="$FDEVICE"
    else
        chkdev=$(set | grep BASH_ARGV | grep -w "$FDEVICE")
        [ -n "$chkdev" ] && AERA_BUILD_DEVICE="$FDEVICE"
    fi
}

if [ -z "$1" ] && [ -z "$AERA_BUILD_DEVICE" ]; then
    aera_get_target_device
fi

if [ "$1" = "$FDEVICE" ] || [ "$AERA_BUILD_DEVICE" = "$FDEVICE" ]; then
    export LC_ALL="C"
    # davinci is A-only (no A/B slots, dedicated recovery partition).
    export AERA_AB_DEVICE=0
    export AERA_VIRTUAL_AB_DEVICE=0
    export AERA_PRODUCT_PREFIX="AERA"
    export AERA_BUILD_STATUS="Unofficial"
    export AERA_BUILD_TYPE="Beta"
    export AERA_VANILLA_BUILD=1
    export AERA_ENABLE_EFISP=0
    export AERA_USE_UPDATED_MAGISKBOOT=1
    export AERA_USE_TAR_BINARY=1
    export AERA_USE_SED_BINARY=1
    export AERA_USE_LZ4_BINARY=1
    export AERA_USE_ZSTD_BINARY=1
    export AERA_USE_DATE_BINARY=1
    export AERA_USE_GREP_BINARY=1
    export AERA_USE_BUSYBOX_BINARY=1
    export AERA_USE_XZ_UTILS=1
    export AERA_USE_FSCK_EROFS_BINARY=1
    export AERA_USE_PATCHELF_BINARY=1
    export AERA_USE_DMSETUP=1
    export AERA_ALLOW_EARLY_SETTINGS_LOAD=1
    export TARGET_DEVICE_ALT="davinci,davinciin"
    export AERA_TARGET_DEVICES="$TARGET_DEVICE_ALT"
    export AERA_ENABLE_ROOT_MANAGER=0
    export AERA_MAINTAINER_PATCH_VERSION="${AERA_MAINTAINER_PATCH_VERSION:-1}"
fi
