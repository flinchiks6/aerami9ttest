# davinci Wi-Fi / WebUI

WLAN + browser support for the OrangeFox davinci recovery.

## Why a separate manifest (and why not "12")

OrangeFox compiles the **WLAN page** and `wpa_supplicant` into a dedicated
`bootable/Recovery` branch called `*_wifidev`. That branch **does not exist for
`fox_12.1`** — the only `*_wifidev` branch is `fox_16.0_wifidev`. So Wi-Fi +
browser is **not available on `fox_12.1`**; it requires `fox_16.0`. This device
tree is already `fox_16.0` (OrangeFox R12), which satisfies "at least 12".

The mechanism is a **local manifest** that extends `bootable/Recovery` to the
`fox_16.0_wifidev` branch while the rest of the manifest stays on `fox_16.0`:

```xml
<extend-project name="bootable/Recovery" path="bootable/recovery"
                revision="refs/heads/fox_16.0_wifidev"/>
```

Copy `fox_16.0_wifi.xml` to `.repo/local_manifests/` before `repo sync`.
Without it the build is a normal fox_16.0 recovery **with no WLAN page and no
browser**.

## How it works

The OrangeFox WLAN page (in the wifidev recovery UI) sends
`setprop sys.fox.wlan.up 1`. init then runs the bring-up chain:

```
OrangeFox WLAN page
  └─ setprop sys.fox.wlan.up 1
       └─ init: on property:sys.fox.wlan.up=1 → start wifi-prepare
            └─ wifi-start.sh
                 ├─ mount /firmware (modem fallback) + WCNSS_qcom_cfg.ini symlink
                 ├─ start wifi-qrtr + wifi-cnss, wait ready
                 ├─ insmod cnss2.ko, then qca_cld3_wcn39xx.ko
                 ├─ wait /sys/class/net/wlan0 (up to ~15 s)
                 ├─ create /tmp/recovery/sockets (group wifi, 0770)
                 └─ start wpa_supplicant
```

Once `wpa_supplicant` is up, the recovery gets a DHCP address and the WebUI is
reachable at **`http://<recovery-ip>:2022`** from a browser on the same network.

## What you must extract (device-specific binaries)

The WCN39xx kernel modules and firmware are **not** in this repo — they are
vendor-specific and must match the running kernel's vermagic. Extract them from
the device (or a vendor.img dump):

```bash
cd device/xiaomi/davinci/wifi
chmod +x extract_wifi.sh
./extract_wifi.sh adb                    # from a connected, unlocked device
# ./extract_wifi.sh /path/to/vendor_dir  # from an extracted vendor.img
```

This stages:

| Asset | Ramdisk path |
|---|---|
| `cnss2.ko`, `qca_cld3_wcn39xx.ko` | `system/lib/modules/` |
| `cnss-daemon`, `qrtr-ns` | `system/bin/` |
| `libqrtr.so` | `system/lib64/wifi/` |
| `qwlan30.bin`, `bdwlan30.bin`, `otp30.bin`, … | `system/etc/firmware/wlan/qca_cld/wcn39xx/` |

If `/persist/wcn39xx/wlan_mac.bin` is empty/all-zero, Wi-Fi probe fails with
"invalid MAC address"; copy a valid 12-byte MAC from the device's `/persist`.

## Enable flags

| Flag | Where | Purpose |
|---|---|---|
| `OF_ENABLE_WLAN := 1` | `fox_davinci.mk` | turn on OrangeFox WLAN support |
| local manifest | `.repo/local_manifests/fox_16.0_wifi.xml` | bootable/Recovery → `fox_16.0_wifidev` (provides the WLAN page + WebUI + `wpa_supplicant`) |
| WLAN services | `recovery/root/init.recovery.qcom.rc` | `wifi-qrtr`, `wifi-cnss`, `wifi-prepare`, `wpa_supplicant` |
| `persist` + `firmware_mnt` | `recovery/root/system/etc/recovery.fstab` | mount MAC storage + modem firmware |

## Build

```bash
# 1. install the wifi manifest
cp device/xiaomi/davinci/fox_16.0_wifi.xml .repo/local_manifests/
# 2. extract WCN39xx assets (see above)
# 3. build
source build/envsetup.sh
lunch twrp_davinci-userdebug
mka recoveryimage
```

Boot into recovery → **Settings → WLAN** (or the Wi-Fi quick tile) → connect to
a network → open `http://<recovery-ip>:2022` in a browser.

## Troubleshooting

| Symptom | Fix |
|---|---|
| No WLAN page in UI | local manifest not installed / wrong branch; use `fox_16.0_wifidev` |
| `insmod: cnss2: not found` / vermagic mismatch | extract `.ko` from the device's `/vendor/lib/modules` (matching kernel) |
| `wlan: invalid MAC address` | stage a valid `wlan_mac.bin` into `/persist/wcn39xx/` |
| `firmware download timed out` | missing WCN39xx blobs; run `extract_wifi.sh` and confirm `/vendor/firmware` is populated |
| `wlan0` appears but no IP | check `wpa_supplicant` is running and the WLAN page credentials are correct |
| Browser unreachable | recovery and browser must be on the same LAN; confirm the WebUI is enabled (wifidev build) |
