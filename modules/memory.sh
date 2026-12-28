#!/usr/bin/env bash

MEMORY_PROC_ROOT="${MEMORY_PROC_ROOT:-/proc}"
MEMORY_SYS_ROOT="${MEMORY_SYS_ROOT:-/sys}"

memory_inspect() {
    echo "=================================="
    echo " MEMORY PERFORMANCE DIAGNOSTICS"
    echo "=================================="

    local meminfo="$MEMORY_PROC_ROOT/meminfo"
    local swap_total=0
    local swap_free=0
    local total=0
    local available=0
    local used=0

    if [[ ! -r "$meminfo" ]]; then
        echo "Memory information unavailable."
        return 0
    fi

    total="$(awk '/^MemTotal:/ {print $2}' "$meminfo")"
    available="$(awk '/^MemAvailable:/ {print $2}' "$meminfo")"
    swap_total="$(awk '/^SwapTotal:/ {print $2}' "$meminfo")"
    swap_free="$(awk '/^SwapFree:/ {print $2}' "$meminfo")"

    if [[ "$total" =~ ^[0-9]+$ ]] &&
       [[ "$available" =~ ^[0-9]+$ ]]; then
        used=$((total - available))

        echo
        echo "=== RAM ==="
        printf 'Total:     %s MiB\n' "$((total / 1024))"
        printf 'Available: %s MiB\n' "$((available / 1024))"
        printf 'In use:    %s MiB\n' "$((used / 1024))"
    else
        echo "RAM information incomplete."
    fi

    if [[ "$swap_total" =~ ^[0-9]+$ ]] &&
       [[ "$swap_free" =~ ^[0-9]+$ ]]; then
        echo
        echo "=== SWAP ==="
        printf 'Total: %s MiB\n' "$((swap_total / 1024))"
        printf 'Used:  %s MiB\n' "$(((swap_total - swap_free) / 1024))"
        printf 'Free:  %s MiB\n' "$((swap_free / 1024))"
    fi

    echo
    echo "=== ZRAM ==="

    local zram_found=0
    local device

    for device in "$MEMORY_SYS_ROOT"/block/zram*; do
        [[ -e "$device" ]] || continue
        echo "Detected: ${device##*/}"
        zram_found=1
    done

    (( zram_found )) || echo "No ZRAM devices detected."

    echo
    echo "=== MEMORY PRESSURE ==="

    if [[ -r "$MEMORY_PROC_ROOT/pressure/memory" ]]; then
        cat "$MEMORY_PROC_ROOT/pressure/memory"
    else
        echo "Memory pressure information unavailable."
    fi

    echo
    echo "Memory inspection complete. No changes made."
}

memory_recommendations() {
    echo
    echo "=================================="
    echo " MEMORY RECOMMENDATIONS"
    echo "=================================="

    local meminfo="$MEMORY_PROC_ROOT/meminfo"
    local available total usage_percent

    if [[ ! -r "$meminfo" ]]; then
        echo "Memory information unavailable."
        return 0
    fi

    total="$(awk '/^MemTotal:/ {print $2}' "$meminfo")"
    available="$(awk '/^MemAvailable:/ {print $2}' "$meminfo")"

    if ! [[ "$total" =~ ^[0-9]+$ &&
            "$available" =~ ^[0-9]+$ ]] ||
       (( total == 0 )); then
        echo "Insufficient memory information for recommendations."
        return 0
    fi

    usage_percent=$(( (total - available) * 100 / total ))

    echo
    echo "Estimated memory usage: ${usage_percent}%"

    if (( available * 100 / total < 10 )); then
        echo "Status: Very low available memory."
        echo "Recommendation: Check background applications before gaming."
    elif (( available * 100 / total < 20 )); then
        echo "Status: Limited available memory."
        echo "Recommendation: Consider closing unnecessary background applications."
    else
        echo "Status: Memory availability looks reasonable."
        echo "Recommendation: No memory changes needed."
    fi

    echo
    echo "Recommendation: Do not disable swap or change swappiness automatically."
    echo "Reason: Memory requirements vary by workload and system configuration."

    echo
    echo "Analysis complete. No changes made."
}
