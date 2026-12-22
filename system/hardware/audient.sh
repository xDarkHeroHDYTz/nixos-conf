#!/usr/bin/env bash
set -euo pipefail

VENDOR_ID="2708"
SYS_ROOT="${AUDIENT_SYS_ROOT:-/sys}"
MARKER_FILE="${AUDIENT_MARKER_FILE:-/run/audient-present}"

clog() {
    logger -t audient-usb "[audient-usb] $1" || true
    echo "[audient-usb] $1"
}

write_sysfs() {
    printf '%s\n' "$2" > "$1" 2>/dev/null
}

get_audient_port() {
    target_vid="$1"
    for dev_path in "$SYS_ROOT"/bus/usb/devices/*; do
        if [ -d "$dev_path" ]; then
            base="${dev_path##*/}"
            # Ignora directorios con dos puntos en el nombre (ej. usb1:1.0)
            case "$base" in
                *:* ) continue ;;
            esac
            if [ -f "$dev_path/idVendor" ]; then
                current_vid=$(cat "$dev_path/idVendor" 2>/dev/null)
                if [ "$current_vid" = "$target_vid" ]; then
                    echo "$base"
                    return 0
                fi
            fi
        fi
    done
    return 1
}

case "${1:-}" in
    pre)
        rm -f "$MARKER_FILE"
        PORT=$(get_audient_port "$VENDOR_ID") || PORT=""
        if [ -n "$PORT" ]; then
            clog "Preparing Audient on port $PORT for suspend..."
            power_ctl="$SYS_ROOT/bus/usb/devices/$PORT/power/control"
            if [ -f "$power_ctl" ] && ! write_sysfs "$power_ctl" "on"; then
                clog "WARNING: could not disable USB autosuspend for port $PORT."
            fi
            if ! touch "$MARKER_FILE"; then
                clog "ERROR: could not create marker $MARKER_FILE."
                exit 1
            fi
            unbind="$SYS_ROOT/bus/usb/drivers/usb/unbind"
            if [ ! -f "$unbind" ] || ! write_sysfs "$unbind" "$PORT"; then
                rm -f "$MARKER_FILE"
                clog "ERROR: could not isolate Audient on port $PORT before suspend."
                exit 1
            fi
            clog "Audient successfully isolated before suspend."
        else
            clog "Audient device not found, suspending normally."
        fi
        ;;

    post)
        if [ ! -f "$MARKER_FILE" ]; then
            clog "Audient was not present before suspend. Skipping post-resume wait."
            exit 0
        fi
        rm -f "$MARKER_FILE"

        clog "System resumed. Waiting for USB bus initialization..."
        PORT=""
        i=1
        while [ "$i" -le 20 ]; do
            PORT=$(get_audient_port "$VENDOR_ID") || PORT=""
            if [ -n "$PORT" ]; then
                break
            fi
            sleep 0.5
            i=$((i + 1))
        done

        if [ -z "$PORT" ]; then
            clog "CRITICAL ERROR: Audient failed to reappear on the USB bus after resume!"
            exit 1
        fi

        driver_link="$SYS_ROOT/bus/usb/devices/$PORT/driver"
        if [ -L "$driver_link" ]; then
            clog "Device already bound by kernel."
        else
            bind="$SYS_ROOT/bus/usb/drivers/usb/bind"
            if [ ! -f "$bind" ] || ! write_sysfs "$bind" "$PORT"; then
                clog "CRITICAL ERROR: failed to bind Audient on port $PORT to USB driver."
                exit 1
            fi
            if [ ! -L "$driver_link" ]; then
                clog "CRITICAL ERROR: Audient on port $PORT is not bound after bind attempt!"
                exit 1
            fi
            clog "Manually bound device to USB driver."
        fi

        power_ctl="$SYS_ROOT/bus/usb/devices/$PORT/power/control"
        power_ok=0
        j=1
        while [ "$j" -le 10 ]; do
            if [ -f "$power_ctl" ] && write_sysfs "$power_ctl" "on"; then
                power_ok=1
                break
            fi
            sleep 0.1
            j=$((j + 1))
        done
        if [ "$power_ok" -ne 1 ]; then
            clog "CRITICAL ERROR: failed to disable USB autosuspend for port $PORT."
            exit 1
        fi
        clog "USB autosuspend permanently disabled for port $PORT."
        clog "Audient on port $PORT successfully resumed."
        ;;
esac
