#!/usr/bin/env bash

gpu_inspect() {
    echo "=================================="
    echo " GPU Diagnostics"
    echo "=================================="

    local card device vendor driver file found=0

    for card in /sys/class/drm/card[0-9]*; do
        [[ -e "$card/device/vendor" ]] || continue

        device="$card/device"
        vendor="$(<"$device/vendor")"
        found=1

        case "$vendor" in
            0x8086) echo "GPU vendor: Intel" ;;
            0x1002) echo "GPU vendor: AMD" ;;
            0x10de) echo "GPU vendor: NVIDIA" ;;
            *) echo "GPU vendor: Unknown ($vendor)" ;;
        esac

        driver="Not exposed"
        if [[ -L "$device/driver" ]]; then
            driver="$(basename "$(readlink -f "$device/driver")")"
        fi

        echo "DRM device: $(basename "$card")"
        echo "Active driver: $driver"

        case "$vendor" in
            0x8086)
                echo "Intel frequency telemetry:"
                for file in gt_cur_freq_mhz gt_act_freq_mhz \
                            gt_max_freq_mhz gt_boost_freq_mhz; do
                    if [[ -r "$card/$file" ]]; then
                        printf '  %-22s %s MHz\n' "$file" "$(<"$card/$file")"
                    elif [[ -r "$device/$file" ]]; then
                        printf '  %-22s %s MHz\n' "$file" "$(<"$device/$file")"
                    else
                        printf '  %-22s unavailable\n' "$file"
                    fi
                done
                ;;

            0x1002)
                echo "AMD telemetry:"
                if compgen -G "$device/hwmon/hwmon*" >/dev/null; then
                    echo "  Hardware monitoring interface available"
                else
                    echo "  Hardware monitoring interface unavailable"
                fi
                ;;

            0x10de)
                echo "NVIDIA telemetry:"
                if command -v nvidia-smi >/dev/null 2>&1; then
                    if ! nvidia-smi --query-gpu=name,driver_version \
                        --format=csv,noheader 2>/dev/null; then
                        echo "  NVIDIA driver unavailable or not responding"
                    fi
                else
                    echo "  nvidia-smi unavailable"
                fi
                ;;
        esac

        echo
    done

    if (( ! found )); then
        echo "No GPU devices found."
    fi

    echo "GPU inspection complete. No changes made."
}
