#!/usr/bin/env bash

detect_distribution() {
    if [[ -r /etc/os-release ]]; then
        . /etc/os-release
        printf '%s (%s)\n' "${PRETTY_NAME:-Unknown}" "${ID:-unknown}"
    else
        echo "Unknown Linux distribution"
    fi
}

detect_cpu() {
    echo "=== CPU ==="

    if command -v lscpu >/dev/null 2>&1; then
        lscpu | grep -E '^(Architecture|Vendor ID|Model name|CPU\(s\)|Thread\(s\) per core|Core\(s\) per socket|Socket\(s\)):' || true
    else
        echo "lscpu unavailable"
    fi
}

detect_gpu() {
    echo "=== GPU ==="

    if ! command -v lspci >/dev/null 2>&1; then
        echo "lspci unavailable"
        return 0
    fi

    lspci -nnk | awk '
        /VGA compatible controller|3D controller|Display controller/ {
            print
            show=1
            next
        }
        show && /Kernel driver in use:/ {
            print
            show=0
        }
    '
}

detect_memory() {
    echo "=== MEMORY ==="

    if command -v free >/dev/null 2>&1; then
        free -h
    else
        grep -E '^(MemTotal|MemAvailable|SwapTotal|SwapFree):' /proc/meminfo
    fi
}

detect_desktop() {
    echo "=== DESKTOP ENVIRONMENT ==="
    echo "Session type: ${XDG_SESSION_TYPE:-Unknown}"
    echo "Desktop: ${XDG_CURRENT_DESKTOP:-Unknown}"
    echo "Session desktop: ${DESKTOP_SESSION:-Unknown}"
}

detect_gaming_tools() {
    echo "=== GAMING TOOLS ==="

    local tools=(gamemoderun gamemoded mangohud gamescope vulkaninfo glxinfo sensors)
    local tool

    for tool in "${tools[@]}"; do
        if command -v "$tool" >/dev/null 2>&1; then
            printf '%-14s %s\n' "$tool" "$(command -v "$tool")"
        else
            printf '%-14s Not installed\n' "$tool"
        fi
    done
}

detect_package_managers() {
    echo "=== PACKAGE MANAGERS ==="

    local managers=(pacman apt dnf zypper apk xbps-install)
    local manager
    local found=0

    for manager in "${managers[@]}"; do
        if command -v "$manager" >/dev/null 2>&1; then
            echo "$manager"
            found=1
        fi
    done

    (( found )) || echo "No recognised package manager detected."
}

detect_system() {
    echo "=================================="
    echo " Fortnite Linux Tweaks"
    echo " Hardware Detection"
    echo "=================================="

    echo
    echo "=== SYSTEM ==="
    echo "Distribution: $(detect_distribution)"
    echo "Kernel: $(uname -r)"
    echo "Architecture: $(uname -m)"

    echo
    detect_cpu
    echo
    detect_gpu
    echo
    detect_gpu_vendors
    echo
    detect_memory
    echo
    detect_desktop
    echo
    detect_gaming_tools
    echo
    detect_package_managers

    echo
    echo "Detection complete. No changes made."
}

detect_gpu_vendors() {
    echo "=== GPU VENDOR DETAILS ==="

    local device vendor name driver file found=0

    for device in /sys/class/drm/card[0-9]*/device; do
        [[ -r "$device/vendor" ]] || continue

        vendor="$(<"$device/vendor")"
        name="Unknown"

        case "$vendor" in
            0x8086) name="Intel" ;;
            0x1002) name="AMD" ;;
            0x10de) name="NVIDIA" ;;
        esac

        driver="Not exposed"
        if [[ -L "$device/driver" ]]; then
            driver="$(basename "$(readlink -f "$device/driver")")"
        fi

        printf 'Vendor: %s (%s)\n' "$name" "$vendor"
        printf 'Driver: %s\n' "$driver"

        case "$vendor" in
            0x8086)
                for file in gt_cur_freq_mhz gt_act_freq_mhz gt_max_freq_mhz gt_boost_freq_mhz; do
                    if [[ -r "$device/$file" ]]; then
                        printf '%s: %s MHz\n' "$file" "$(<"$device/$file")"
                    else
                        printf '%s: unavailable\n' "$file"
                    fi
                done
                ;;
            0x1002)
                [[ -d "$device/hwmon" ]] \
                    && echo "AMD hwmon telemetry: available" \
                    || echo "AMD hwmon telemetry: unavailable"
                ;;
            0x10de)
                if command -v nvidia-smi >/dev/null 2>&1; then
                    echo "NVIDIA monitoring: nvidia-smi available"
                else
                    echo "NVIDIA monitoring: nvidia-smi unavailable"
                fi
                ;;
        esac

        echo
        found=1
    done

    if (( ! found )); then
        echo "No GPU devices found through DRM sysfs."
    fi
}
