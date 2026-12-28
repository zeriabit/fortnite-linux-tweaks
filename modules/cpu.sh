#!/usr/bin/env bash

cpu_detect_governors() {
    echo "=== AVAILABLE CPU GOVERNORS ==="

    local file="/sys/devices/system/cpu/cpu0/cpufreq/scaling_available_governors"

    if [[ -r "$file" ]]; then
        cat "$file"
    else
        echo "Governor information unavailable"
    fi
}

cpu_detect_current_governor() {
    echo
    echo "=== CURRENT CPU GOVERNOR ==="

    local file="/sys/devices/system/cpu/cpu0/cpufreq/scaling_governor"

    if [[ -r "$file" ]]; then
        cat "$file"
    else
        echo "Governor information unavailable"
    fi
}

cpu_detect_epp() {
    echo
    echo "=== ENERGY PERFORMANCE PREFERENCE ==="

    local found=0
    local file

    for file in /sys/devices/system/cpu/cpu*/cpufreq/energy_performance_preference; do
        [[ -r "$file" ]] || continue

        printf '%s: %s\n' \
            "${file%/energy_performance_preference}" \
            "$(<"$file")"

        found=1
        break
    done

    (( found )) || echo "EPP information unavailable"
}

cpu_detect_frequency_driver() {
    echo
    echo "=== CPU FREQUENCY DRIVER ==="

    local file="/sys/devices/system/cpu/cpu0/cpufreq/scaling_driver"

    if [[ -r "$file" ]]; then
        cat "$file"
    else
        echo "Frequency driver information unavailable"
    fi
}

cpu_detect_power_profile() {
    echo
    echo "=== POWER PROFILE ==="

    if command -v powerprofilesctl >/dev/null 2>&1; then
        powerprofilesctl get 2>/dev/null || echo "Unable to read power profile"
    else
        echo "power-profiles-daemon unavailable"
    fi
}

cpu_detect_turbo() {
    echo
    echo "=== CPU TURBO STATUS ==="

    local intel="/sys/devices/system/cpu/intel_pstate/no_turbo"
    local boost="/sys/devices/system/cpu/cpufreq/boost"

    if [[ -r "$intel" ]]; then
        if [[ "$(<"$intel")" == "0" ]]; then
            echo "Intel Turbo Boost: enabled"
        else
            echo "Intel Turbo Boost: disabled"
        fi
    elif [[ -r "$boost" ]]; then
        if [[ "$(<"$boost")" == "1" ]]; then
            echo "CPU frequency boost: enabled"
        else
            echo "CPU frequency boost: disabled"
        fi
    else
        echo "Turbo/boost status unavailable"
    fi
}

cpu_inspect() {
    echo "=================================="
    echo " CPU Performance Diagnostics"
    echo "=================================="

    cpu_detect_governors
    cpu_detect_current_governor
    cpu_detect_epp
    cpu_detect_frequency_driver
    cpu_detect_power_profile
    cpu_detect_turbo

    echo
    echo "CPU inspection complete. No changes made."
}

cpu_read_value() {
    local file="$1"

    if [[ -r "$file" ]]; then
        cat "$file"
    else
        echo "unavailable"
    fi
}

cpu_recommendations() {
    echo
    echo "=================================="
    echo " CPU PERFORMANCE RECOMMENDATIONS"
    echo "=================================="

    local epp_file="/sys/devices/system/cpu/cpu0/cpufreq/energy_performance_preference"
    local governor_file="/sys/devices/system/cpu/cpu0/cpufreq/scaling_governor"
    local epp governor profile

    epp="$(cpu_read_value "$epp_file")"
    governor="$(cpu_read_value "$governor_file")"

    echo
    echo "[1] Energy Performance Preference"
    if [[ "$epp" == "performance" ]]; then
        echo "Status: Already set to performance."
        echo "Recommendation: No change needed."
    elif [[ -r "$epp_file" ]] &&
         grep -qw performance \
         /sys/devices/system/cpu/cpu0/cpufreq/energy_performance_available_preferences 2>/dev/null; then
        echo "Status: Not set to performance."
        echo "Recommendation: Consider performance mode."
        echo "Potential effect: Requests a more performance-oriented CPU power policy."
    else
        echo "Status: Performance preference unavailable or unsupported."
        echo "Recommendation: None."
    fi

    echo
    echo "[2] CPU Governor"
    echo "Current governor: $governor"

    if [[ "$governor" == "powersave" ]] &&
       [[ "$(cpu_read_value /sys/devices/system/cpu/cpu0/cpufreq/scaling_driver)" == "intel_pstate" ]]; then
        echo "Recommendation: Keep the current governor."
        echo "Reason: Intel P-state can boost dynamically, and EPP controls its performance preference."
    elif [[ "$governor" == "performance" ]]; then
        echo "Status: Already using performance governor."
        echo "Recommendation: No change needed."
    else
        echo "Recommendation: Inspect driver-specific behaviour before changing."
    fi

    echo
    echo "[3] System Power Profile"
    if command -v powerprofilesctl >/dev/null 2>&1; then
        profile="$(powerprofilesctl get 2>/dev/null || echo unavailable)"
        echo "Current profile: $profile"

        if [[ "$profile" == "performance" ]]; then
            echo "Recommendation: No change needed."
        else
            echo "Recommendation: Consider the performance profile if supported."
        fi
    else
        echo "power-profiles-daemon is unavailable."
        echo "Recommendation: No change."
    fi

    echo
    echo "[4] CPU Turbo / Boost"
    cpu_detect_turbo
    echo "Recommendation: Do not change automatically."
    echo "Reason: Boost behaviour depends on cooling and power limits."

    echo
    echo "Analysis complete. No changes made."
}
