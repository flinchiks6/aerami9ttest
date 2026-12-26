#!/system/bin/sh
# Wrapper for wpa_cli. When the OrangeFox WLAN client issues a -i/-p pair and
# WLAN bring-up or wpa_supplicant is active, wait for the control socket to
# appear (max ~16s) so scan/status commands do not race the supplicant.
if [ "$#" -ge 5 ] && [ "$1" = -i ] && [ "$3" = -p ] && [ ! -S "$4/$2" ]; then
    tries=0
    while [ ! -S "$4/$2" ] && [ "$tries" -lt 64 ]; do
        case "$(/system/bin/getprop sys.fox.wlan.up):$(/system/bin/getprop init.svc.wifi-prepare):$(/system/bin/getprop init.svc.wpa_supplicant)" in
            1:*|*:running:*|*:running|*:restarting) ;;
            *) break ;;
        esac
        tries=$((tries + 1))
        sleep 0.25
    done
fi
exec /system/bin/wpa_cli.real "$@"
