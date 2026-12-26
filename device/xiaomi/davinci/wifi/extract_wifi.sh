#!/usr/bin/env bash
#
# extract_wifi.sh — pull the SM7150 / WCN39xx Wi-Fi assets needed by the
# davinci recovery ramdisk out of a device (via adb) or an extracted vendor
# image.
#
# The WCN39xx kernel modules (cnss2.ko, qca_cld3_wcn39xx.ko) and firmware
# blobs (qwlan30.bin, bdwlan30.bin, otp30.bin, ...) are device/vendor-specific
# binaries and are NOT shipped in this repo. They must be taken from the actual
# device's vendor partition (or a stock vendor.img dump) to match the running
# kernel's vermagic — a mismatched .ko will fail to load with
# "vermagic mismatch" / "module layout" errors.
#
# Usage:
#   ./extract_wifi.sh adb                      # pull from a connected, unlocked device
#   ./extract_wifi.sh /path/to/vendor_dir      # pull from an extracted vendor.img
#
# Output is staged under device/xiaomi/davinci/recovery/root/system/ so the
# build picks it up automatically:
#   system/lib/modules/  -> cnss2.ko, qca_cld3_wcn39xx.ko
#   system/bin/          -> cnss-daemon, qrtr-ns
#   system/lib64/wifi/   -> libqrtr.so
#   system/etc/firmware/wlan/qca_cld/wcn39xx/ -> firmware blobs
#
set -euo pipefail

DEVICE="device/xiaomi/davinci"
ROOT="${DEVICE}/recovery/root/system"
MODE="${1:-}"

MODULES_OUT="${ROOT}/lib/modules"
BIN_OUT="${ROOT}/bin"
LIB_OUT="${ROOT}/lib64/wifi"
FW_OUT="${ROOT}/etc/firmware/wlan/qca_cld/wcn39xx"

mkdir -p "$MODULES_OUT" "$BIN_OUT" "$LIB_OUT" "$FW_OUT"

# File name -> destination dir prefix. Order matters: modules first.
dest_for() {
    case "$1" in
        cnss2.ko|qca_cld3_wcn39xx.ko|qca_cld3_wlan.ko|cnss_nl.ko|cnss_prealloc.ko|cnss_utils.ko) echo "mod" ;;
        cnss-daemon|qrtr-ns) echo "bin" ;;
        libqrtr.so) echo "lib" ;;
        *.bin) echo "fw" ;;
        *) echo "" ;;
    esac
}

fetch() {
    # $1 = basename, $2 = full remote path, $3 = is_adb(0|1)
    local base="$1" path="$2" is_adb="$3" kind dest
    kind="$(dest_for "$base")"
    [ -z "$kind" ] && return 0
    case "$kind" in
        mod) dest="$MODULES_OUT" ;;
        bin) dest="$BIN_OUT" ;;
        lib) dest="$LIB_OUT" ;;
        fw)  dest="$FW_OUT" ;;
    esac
    echo "  -> $base  ($path)"
    if [ "$is_adb" = 1 ]; then
        adb pull "$path" "$dest/$base" >/dev/null
    else
        cp -f "$path" "$dest/$base"
    fi
}

scan_and_fetch() {
    local src="$1" is_adb="$2"
    local names="cnss2.ko qca_cld3_wcn39xx.ko qca_cld3_wlan.ko cnss_nl.ko cnss_prealloc.ko cnss_utils.ko cnss-daemon qrtr-ns libqrtr.so qwlan30.bin bdwlan30.bin otp30.bin wlan_fw.bin wlan_cal.bin fw_api.bin"
    local found=""
    for n in $names; do
        if [ "$is_adb" = 1 ]; then
            p=$(adb shell "find $src -type f -name '$n' 2>/dev/null" | head -1)
        else
            p=$(find "$src" -type f -name "$n" 2>/dev/null | head -1)
        fi
        [ -n "$p" ] && found="$found $p"
    done
    [ -z "$found" ] && return 1
    for p in $found; do
        fetch "$(basename "$p")" "$p" "$is_adb"
    done
}

echo "==> Extracting WCN39xx Wi-Fi assets for davinci"
echo "    output: $ROOT"

if [ "$MODE" = "adb" ]; then
    echo "==> Source: adb (connected device). Checking device is reachable..."
    adb get-state >/dev/null 2>&1 || { echo "ERROR: device not reachable via adb."; exit 1; }
    scan_and_fetch "/vendor" 1 || true
    scan_and_fetch "/firmware" 1 || true
elif [ -n "$MODE" ] && [ -d "$MODE" ]; then
    echo "==> Source: local vendor directory $MODE"
    scan_and_fetch "$MODE" 0 || { echo "ERROR: no WCN39xx assets found under $MODE"; exit 1; }
else
    echo "ERROR: pass 'adb' or a vendor directory path."
    exit 1
fi

echo
echo "==> Done. Staged into the ramdisk (build picks it up automatically):"
echo "    - system/lib/modules/{cnss2.ko,qca_cld3_wcn39xx.ko}"
echo "    - system/bin/{cnss-daemon,qrtr-ns}"
echo "    - system/lib64/wifi/libqrtr.so"
echo "    - system/etc/firmware/wlan/qca_cld/wcn39xx/*.bin"
echo
echo "    Also push a valid MAC from the device if missing:"
echo "    adb shell 'cat /persist/wcn39xx/wlan_mac.bin'  (12 bytes)"
echo
echo "==> Staged files:"
find "$ROOT/lib/modules" "$ROOT/bin" "$ROOT/lib64/wifi" "$ROOT/etc/firmware/wlan/qca_cld/wcn39xx" -type f 2>/dev/null | sort || true
