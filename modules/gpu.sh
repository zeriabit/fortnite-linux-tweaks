#!/usr/bin/env bash

GPU_SYSFS_ROOT="${GPU_SYSFS_ROOT:-/sys/class/drm}"

gpu_inspect() {
    echo "=================================="
    echo " GPU Diagnostics"
    echo "=================================="

    local card device vendor driver file found=0

    for card in "$GPU_SYSFS_ROOT"/card[0-9]*; do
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

gpu_recommendations() {
    echo "=================================="
    echo " GPU PERFORMANCE RECOMMENDATIONS"
    echo "=================================="

    local card device vendor driver found=0

    for card in "$GPU_SYSFS_ROOT"/card[0-9]*; do
        [[ -e "$card/device/vendor" ]] || continue

        device="$card/device"
        vendor="$(<"$device/vendor")"
        found=1

        driver="unknown"
        if [[ -L "$device/driver" ]]; then
            driver="$(basename "$(readlink -f "$device/driver")")"
        fi

        echo
        echo "GPU: $vendor"
        echo "Active driver: $driver"

        case "$vendor" in
            0x8086)
                echo "Vendor: Intel"
                case "$driver" in
                    i915|xe)
                        echo "Status: Supported Intel kernel driver detected."
                        echo "Recommendation: Keep kernel-managed GPU frequency scaling."
                        echo "Avoid forcing maximum GPU clocks."
                        ;;
                    *)
                        echo "Recommendation: Verify Intel graphics driver support."
                        ;;
                esac
                ;;

            0x1002)
                echo "Vendor: AMD"
                if [[ "$driver" == "amdgpu" ]]; then
                    echo "Status: AMDGPU driver detected."
                    echo "Recommendation: Keep automatic GPU power management enabled."
                    echo "Inspect supported controls before considering changes."
                else
                    echo "Recommendation: Verify that the AMDGPU driver is active."
                fi
                ;;

            0x10de)
                echo "Vendor: NVIDIA"
                if [[ "$driver" == "nvidia" || "$driver" == "nouveau" ]]; then
                    echo "Status: NVIDIA graphics driver detected."
                else
                    echo "Status: No recognised active NVIDIA driver."
                fi

                if command -v nvidia-smi >/dev/null 2>&1; then
                    if nvidia-smi -L >/dev/null 2>&1; then
                        echo "Monitoring: NVIDIA utility can communicate with the driver."
                    else
                        echo "Monitoring: NVIDIA utility cannot communicate with the driver."
                    fi
                else
                    echo "Monitoring: nvidia-smi unavailable."
                fi
                ;;

            *)
                echo "Recommendation: No vendor-specific optimisation available."
                ;;
        esac
    done

    echo
    if (( ! found )); then
        echo "No GPU devices found. Cannot make hardware-specific recommendations."
    fi

    if command -v gamemoderun >/dev/null 2>&1; then
        echo "GameMode: Available."
        echo "Recommendation: Use GameMode when launching supported games."
    else
        echo "GameMode: Not installed."
        echo "Recommendation: Consider installing GameMode through your distribution."
    fi

    if command -v mangohud >/dev/null 2>&1; then
        echo "MangoHud: Available for performance monitoring."
    else
        echo "MangoHud: Not detected."
    fi

    echo
    echo "Analysis complete. No changes made."
}
