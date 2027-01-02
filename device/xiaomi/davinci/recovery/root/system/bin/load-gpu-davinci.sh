#!/system/bin/sh
# Early Adreno 618 KGSL loader for WebKit/browser GPU on davinci (SM7150).
# Never blocks or fails boot: always exits 0 so software fallback stays safe.
PATH=/system/bin:/sbin
export PATH
GLOG="/tmp/aera-gpu-boot.log"
glog() {
    echo "I:aera-gpu: $*" >> /tmp/recovery.log 2>/dev/null || true
    echo "AERA-GPU: $*" > /dev/kmsg 2>/dev/null || true
    echo "$(cut -d' ' -f1 /proc/uptime 2>/dev/null) $*" >> "$GLOG" 2>/dev/null || true
}
for p in /sys/devices/system/cpu/cpufreq/policy*; do
    [ -w "$p/scaling_governor" ] && echo performance > "$p/scaling_governor" 2>/dev/null || true
done
KVER="$(uname -r)"
glog "early-boot gpu init (kernel=$KVER)"
mod_loaded() {
    m="${1%.ko}"
    [ -d "/sys/module/$m" ] && return 0
    alt="$(echo "$m" | tr '-' '_')"
    [ -d "/sys/module/$alt" ] && return 0
    return 1
}
try_insmod() {
    p="$1"
    [ -f "$p" ] || return 1
    mod_loaded "${p##*/}" && return 0
    err="$(insmod "$p" 2>&1)"
    if [ $? -eq 0 ]; then
        glog "loaded $p"
    else
        glog "WARN insmod $p: $err"
    fi
}
if [ ! -e /dev/kgsl-3d0 ]; then
    GDIR=""
    if [ -f /vendor/lib/modules/aera-gpu/msm_kgsl.ko ]; then
        GDIR="/vendor/lib/modules/aera-gpu"
    else
        for d in "/vendor_dlkm/lib/modules/${KVER}" /vendor_dlkm/lib/modules "/vendor/lib/modules/${KVER}" /vendor/lib/modules /vendor/lib/modules/1.1; do
            if [ -f "$d/msm_kgsl.ko" ]; then
                GDIR="$d"
                break
            fi
        done
    fi
    if [ -n "$GDIR" ]; then
        for gmod in qcom_va_minidump.ko qcom-dcvs.ko mdt_loader.ko msm_performance.ko msm_kgsl.ko; do
            [ -f "${GDIR}/${gmod}" ] && try_insmod "${GDIR}/${gmod}"
        done
        i=0
        while [ ! -e /dev/kgsl-3d0 ] && [ "$i" -lt 20 ]; do
            sleep 0.05
            i=$((i + 1))
        done
    else
        glog "WARN msm_kgsl.ko not found for $KVER"
    fi
fi
if [ -e /dev/kgsl-3d0 ]; then
    chmod 0666 /dev/kgsl-3d0 2>/dev/null || true
    [ -w /sys/class/kgsl/kgsl-3d0/force_clk_on ] && echo 1 > /sys/class/kgsl/kgsl-3d0/force_clk_on 2>/dev/null || true
    [ -w /sys/class/kgsl/kgsl-3d0/min_pwrlevel ] && echo 2 > /sys/class/kgsl/kgsl-3d0/min_pwrlevel 2>/dev/null || true
    glog "kgsl READY: $(cat /sys/class/kgsl/kgsl-3d0/gpu_model 2>/dev/null) min_pwr=$(cat /sys/class/kgsl/kgsl-3d0/min_pwrlevel 2>/dev/null)"
else
    glog "WARN /dev/kgsl-3d0 absent at early-boot"
fi
exit 0
