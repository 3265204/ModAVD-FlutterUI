# Embedded in one adb shell request, with validated positional arguments.
# Output only the installation identity and the mode. No daemon or game files.
action=$1
shift
case "$action" in
    read) previous='' ;;
    performance) previous=standard ;;
    standard) previous=performance ;;
    *) exit 2 ;;
esac
[ "$(am get-current-user)" = 0 ] || exit 1
for item do
    name=${item%%:*}
    rows=$(pm list packages -3 -U --user 0 "$name") || exit 1
    uid=$(printf '%s\n' "$rows" | awk -v key="package:$name" '$1 == key && $2 ~ /^uid:[0-9]+$/ {print substr($2,5)}') || exit 1
    if [ -z "$uid" ]; then
        # A missing package and an unexpected PM response are different.
        case "$rows" in ''|package:*) ;; *) exit 1 ;; esac
        printf '%s|-|-\n' "$name"
        continue
    fi
    stamp=$(dumpsys package "$name" | sed -nE '/^ *User 0:/,/^ *User [1-9]/{s/^ *firstInstallTime=//p;}' | tr -d ' :-')
    identity="$uid:$stamp"
    modes=$(cmd game list-modes "$name" 2>/dev/null) || modes=unknown
    # Check both identity and current preference again after journaling.
    if [ "$action" != read ] && [ "$item" = "$name:$identity" ]; then
        case "$modes" in
            "$name current mode: $previous, available game modes: ["*)
                cmd game mode --user 0 "$action" "$name" >/dev/null 2>&1
                modes=$(cmd game list-modes "$name" 2>/dev/null) || modes=unknown
                ;;
        esac
    fi
    printf '%s|%s|%s\n' "$name" "$identity" "$modes"
done
