#!/system/bin/sh
# Run on Android via adb shell sh -s. Pass --apply to compile.
set -eu
[ "$(getprop ro.product.device)" = CPH1920 ] && [ "$(getprop ro.build.version.sdk)" = 30 ] || exit 2
action=${1:---check}
case "$action" in
    --check) ;;
    --apply)
        dumpsys battery | grep -Eq '(USB|AC|Wireless) powered: true' || exit 2
        [ "$(df -k /data | tail -1 | awk '{print $4}')" -gt 4000000 ] || exit 2
        ;;
    *) exit 2 ;;
esac
report=$(dumpsys package dexopt)
show() {
    printf '%s\n' "$report" | awk -v key="[$1]" '
        /^  \[/ { selected = ($1 == key) }
        selected && /path:/ && ++paths > 1 { exit }
        selected && /status=/ { print }
    '
}
for pkg in com.android.settings com.google.android.calculator \
           com.google.android.contacts com.google.android.documentsui \
           com.google.android.settings.intelligence com.google.android.gms \
           com.android.phone com.mediatek.ims com.android.providers.media.module \
           com.android.permissioncontroller
do
    case "$pkg" in
        com.android.providers.media.module|com.android.permissioncontroller) mode=speed-profile ;;
        *) mode=speed ;;
    esac
    current=$(show "$pkg" || true)
    echo "$pkg target=$mode ${current:-unavailable}"
    [ "$action" = --apply ] && [ -n "$current" ] || continue
    if ! printf '%s\n' "$current" | grep -Fv "[status=$mode]" | grep -Fv '[status=speed]' >/dev/null; then
        continue
    fi
    dumpsys power | grep -q 'mWakefulness=Asleep' || exit 2
    [ "$(dumpsys telephony.registry | grep -c '^ *mCallState=0')" = 2 ] || exit 2
    dumpsys thermalservice | grep -q 'Thermal Status: 0' || exit 2
    cmd package compile -f -m "$mode" "$pkg"
    report=$(dumpsys package dexopt)
    show "$pkg" | grep -F "[status=$mode]"
done
