#!/bin/sh
if [ -f /system/build.prop ] && command -v getprop >/dev/null 2>&1; then
    i=0
    while [ -z "$(getprop wifi.interface)" ] && [ "$i" -lt 50 ]; do
        sleep 0.2
        i=$((i + 1))
    done

    iface="$(getprop wifi.direct.interface)"
    if [ -n "$iface" ]; then
        export AETHERCAST_DEDICATED_P2P_INTERFACE="$iface"
        export AETHERCAST_NEED_FIRMWARE=1
        export AETHERCAST_DRIVER_CMD_IFACE="$(getprop wifi.interface)"
    fi
fi

exec /usr/sbin/aethercast "$@"
