#!/system/bin/sh
# Bring up WCN39xx (SM7150) Wi-Fi before the OrangeFox WLAN client reports the
# supplicant running. Adapted from the kona/qca6390 stack for davinci/WCN39xx:
# WCN39xx is a PCIe chip and requires cnss2.ko to be loaded before the WLAN
# driver qca_cld3_wcn39xx.ko.
exec >>/tmp/wifi-start.log 2>&1
set -e

# 1) Firmware: WCN39xx blobs live in the vendor partition (qwlan30.bin,
#    bdwlan30.bin, otp30.bin, ...) under /vendor/firmware or /firmware/image.
#    /vendor is already mounted by init; if /firmware/image is empty, try the
#    modem partition as a fallback (same trick the kona stack uses).
if [ ! -r /firmware/image/qca_cld/wcn39xx/qwlan30.bin ] &&
   [ ! -r /vendor/firmware/wlan/qca_cld/qwlan30.bin ]; then
    slot="$(getprop ro.boot.slot_suffix)"
    mkdir -p /firmware
    mount -t vfat -o ro,shortname=lower "/dev/block/bootdevice/by-name/modem${slot}" /firmware 2>/dev/null || true
fi

# 2) WCNSS_qcom_cfg.ini: the qca_cld3 driver reads it from
#    /system/etc/firmware/wlan/qca_cld/WCNSS_qcom_cfg.ini (symlinked here from
#    the chip subdir so the driver finds it without a chip-specific path).
config_dir=/system/etc/firmware/wlan/qca_cld
mkdir -p "$config_dir"
ln -sfn wcn39xx/WCNSS_qcom_cfg.ini "$config_dir/WCNSS_qcom_cfg.ini"

# 3) wlan_mac.bin: WCN39xx probe fails with "invalid MAC address" when
#    /persist/wcn39xx/wlan_mac.bin is missing or all zeros. Copy any valid MAC
#    from the usual locations, otherwise derive a locally-administered one from
#    the SoC serial so the interface can register.
if [ ! -s /persist/wcn39xx/wlan_mac.bin ] && [ -d /persist ]; then
    for src in /persist/wlan_mac.bin /data/misc/wifi/wlan_mac.bin; do
        if [ -s "$src" ]; then
            cp -f "$src" /persist/wcn39xx/wlan_mac.bin 2>/dev/null || true
            break
        fi
    done
    if [ ! -s /persist/wcn39xx/wlan_mac.bin ]; then
        serial=$(cat /sys/devices/soc0/serial_number 2>/dev/null | tr -cd '[:alnum:]' | head -c 16)
        [ -n "$serial" ] || serial=$(cat /proc/cpuinfo 2>/dev/null | awk -F: '/Serial/{print $2; exit}' | tr -cd '[:alnum:]' | head -c 16)
        if [ -n "$serial" ]; then
            # deterministic 6 hex bytes from the serial, locally-administered (02)
            mac=$(printf '02:%s:%s:%s:%s:%s' \
                $(printf '%s' "$serial" | cksum | awk '{print $1}') \
                $(printf '%s' "$serial" | tail -c 3 | od -An -tx1 | tr -d ' \n') \
                $(printf '%s' "${serial}x" | cksum | awk '{print $1}') \
                $(printf '%s' "$serial" | head -c 2 | od -An -tx1 | tr -d ' \n') \
                $(printf '%s' "$serial" | wc -c | awk '{print $1}'))
            # keep only valid hex digits, ensure 6 octets
            hex=$(printf '%s' "$mac" | tr ':' '\n' | sed 's/^02$/02/' | tr -cd '0-9a-fA-F' | tr 'A-F' 'a-f')
            hex=$(printf '%02s' "$hex" | cut -c1-12)
            [ ${#hex} -eq 12 ] && printf "$(printf '%s' "$hex" | sed 's/../&:/g' | sed 's/:$//')" > /persist/wcn39xx/wlan_mac.bin 2>/dev/null || true
        fi
    fi
fi

# 4) WLAN probe needs the IPA SMMU configuration from the IPA driver.
printf 1 > /dev/ipa 2>/dev/null || true

# 5) Start QRTR + CNSS user-space services and wait for them to be ready.
setprop ctl.start wifi-qrtr
setprop ctl.start wifi-cnss
svc_tries=0
until [ "$(getprop init.svc.wifi-qrtr)" = running ] &&
      [ "$(getprop init.svc.wifi-cnss)" = running ]; do
    if [ "$svc_tries" -ge 40 ]; then
        echo "Warning: timed out waiting for wifi-qrtr/wifi-cnss; continuing"
        break
    fi
    svc_tries=$((svc_tries + 1))
    sleep 0.25
done

# 6) Load the kernel modules. cnss2.ko MUST precede qca_cld3_wcn39xx.ko on
#    PCIe WCN39xx — the WLAN driver depends on cnss_wlan_* symbols it exports.
if [ ! -d /sys/module/wlan ]; then
    if [ -f /system/lib/modules/cnss2.ko ]; then
        insmod /system/lib/modules/cnss2.ko 2>/dev/null || true
    fi
    if [ -f /system/lib/modules/qca_cld3_wcn39xx.ko ]; then
        insmod /system/lib/modules/qca_cld3_wcn39xx.ko
    elif [ -f /system/lib/modules/qca_cld3_wlan.ko ]; then
        insmod /system/lib/modules/qca_cld3_wlan.ko
    else
        echo "No WLAN driver module found in /system/lib/modules"
        exit 1
    fi
fi

# 7) Some WCN39xx builds expose a /dev/wlan power/ctl node.
if [ ! -d /sys/class/net/wlan0 ] && [ -w /dev/wlan ]; then
    printf ON > /dev/wlan 2>/dev/null || true
fi

# 8) The driver may register wlan0 asynchronously (up to ~15s).
tries=0
until [ -d /sys/class/net/wlan0 ]; do
    if [ "$tries" -ge 60 ]; then
        echo "Timed out waiting for wlan0"
        exit 1
    fi
    tries=$((tries + 1))
    sleep 0.25
done
echo "wlan0 is up"

# 9) The OrangeFox WLAN client uses this Unix control socket.
mkdir -p /tmp/recovery/sockets
chgrp wifi /tmp/recovery /tmp/recovery/sockets 2>/dev/null || true
chmod 0770 /tmp/recovery /tmp/recovery/sockets 2>/dev/null || true

# 10) Start the supplicant (config: /vendor/etc/wifi/wpa_supplicant.conf).
setprop ctl.start wpa_supplicant
