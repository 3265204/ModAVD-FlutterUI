# Read-only probe in one adb shell. Only time samples, policy values and counters
# leave the guest. Keep task names, layer identities and process IDs local.
set -f
export LC_ALL=C
front() {
    dumpsys activity activities 2>/dev/null |
        sed -n 's/^.*topResumedActivity=ActivityRecord{[^ ]* u0 \([[:alnum:]_.]*\/[[:alnum:]_.$]*\) .*/\1/p'
}
identify() {
    active=$(front)
    set -- $active
    [ "$#" -eq 1 ] || return 1
    pkg=${active%/*}
    case "$pkg" in ''|android|com.android.systemui) return 1 ;; esac
    proc=$(pidof "$pkg" 2>/dev/null)
    case "$proc" in ''|*[!0-9]*) return 1 ;; esac
    name=${active#*/}
    case "$name" in .*) name="$pkg$name" ;; esac
    layer=$(dumpsys SurfaceFlinger --list 2>/dev/null |
        sed -n 's/^RequestedLayerState{//;s/^{//;s/ parentId=.*$//;s/}$//;/^\([0-9a-fA-F]* \)\{0,1\}SurfaceView\[[[:alnum:]_.]*\/[[:alnum:]_.$]*\](BLAST)#[0-9][0-9]*$/p' |
        grep -F "SurfaceView[$pkg/" )
    [ -n "$layer" ] && [ "$(printf '%s\n' "$layer" | wc -l)" -eq 1 ] || return 1
    case "$layer" in
        *"SurfaceView[$pkg/$name](BLAST)#"*|*"SurfaceView[$active](BLAST)#"*) ;;
        *) return 1 ;;
    esac
    [ -z "$initial" ] || [ "$initial" = "$proc:$active:$layer" ] || return 1
    initial="$proc:$active:$layer"
}
snapshot() {
    echo SNAP
    display=$(dumpsys display 2>/dev/null | sed -n 's/.*mActiveSfDisplayMode=.*vsyncRate=\([0-9.]*\).*/PANEL \1/p;s/^[[:space:]]*mActiveRenderFrameRate=\([0-9.]*\).*$/RENDER \1/p')
    printf '%s\n' "$display"
    panel=$(printf '%s\n' "$display" | sed -n 's/^PANEL \([0-9]*\).*/\1/p')
    case "$panel" in ''|*[!0-9]*) exit 1 ;; esac
    if [ "$panel" -le 180 ]; then step=0.30
    elif [ "$panel" -le 300 ]; then step=0.18
    else step=0.11
    fi
    dumpsys thermalservice 2>/dev/null | sed -n 's/^[[:space:]]*Thermal Status: \([0-6]\).*$/THERMAL \1/p'
    printf 'SAVER %s\n' "$(settings get global low_power 2>/dev/null)"
    printf 'PEAK %s\n' "$(settings get system peak_refresh_rate 2>/dev/null)"
    set +f
    for p in /sys/devices/system/cpu/cpufreq/policy[0-9]*; do
        [ -d "$p" ] || continue
        read -r cur < "$p/scaling_cur_freq" || cur=0
        read -r cap < "$p/scaling_max_freq" || cap=0
        read -r top < "$p/cpuinfo_max_freq" || top=0
        read -r driver < "$p/scaling_driver" || driver=unknown
        case "$driver" in modavd-virtual|dummy) ;; *) driver=other ;; esac
        echo CPU "${p##*policy}" "$cur" "$cap" "$top" "$driver"
    done 2>/dev/null
    set -f
    echo END
}
clock_cs() {
    read -r wall unused < /proc/uptime || exit 1
    stamp=$(( ${wall%%.*} * 100 + 1${wall#*.} - 100 ))
}
initial=''
identify || exit 1
snapshot
clock_cs
begin=$stamp
middle=0
while :; do
    clock_cs
    elapsed=$((stamp - begin))
    [ "$elapsed" -ge 0 ] && [ "$elapsed" -le 3500 ] || exit 1
    echo POLL "$elapsed" || exit 1
    dumpsys SurfaceFlinger --latency "$layer" 2>/dev/null || exit 1
    [ "$elapsed" -lt 3000 ] || break
    if [ "$middle" = 0 ] && [ "$elapsed" -ge 1450 ]; then
        identify || exit 1
        snapshot
        middle=1
    fi
    sleep "$step"
done
identify || exit 1
snapshot
echo DONE
