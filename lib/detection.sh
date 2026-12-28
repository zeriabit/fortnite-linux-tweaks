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
