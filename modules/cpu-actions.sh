#!/usr/bin/env bash

cpu_profile_available() {
    local profile="$1"
    powerprofilesctl list 2>/dev/null |
        grep -Eq "^[[:space:]*]*${profile}([[:space:]]|:|$)"
}

cpu_apply() {
    echo "=== CPU TWEAK APPROVAL ==="

    if ! command -v powerprofilesctl >/dev/null 2>&1; then
        echo "powerprofilesctl is unavailable. No changes made."
        return 1
    fi

    local current
    current="$(powerprofilesctl get 2>/dev/null)" || {
        echo "Could not read the current power profile. No changes made."
        return 1
    }

    echo "Current power profile: $current"
    echo "Proposed profile: performance"

    if [[ "$current" == "performance" ]]; then
        echo "Already using the performance profile. No change needed."
        return 0
    fi

    if ! cpu_profile_available performance; then
        echo "Performance profile is not listed as available. No changes made."
        return 1
    fi

    if [[ -f "$CPU_PROFILE_BACKUP" ]]; then
        echo "A previous profile backup already exists:"
        echo "$CPU_PROFILE_BACKUP"
        echo "Rollback that change before creating another backup."
        return 1
    fi

    echo
    echo "This requests a performance-oriented system power profile."
    echo "It may increase power use and heat; it does not guarantee higher FPS."
    read -r -p "Apply this change? [y/N] " answer

    case "$answer" in
        y|Y|yes|YES) ;;
        *)
            echo "Cancelled. No changes made."
            return 0
            ;;
    esac

    umask 077
    printf '%s\n' "$current" > "$CPU_PROFILE_BACKUP"

    if ! powerprofilesctl set performance; then
        echo "Could not apply the profile. Attempting to restore $current."
        powerprofilesctl set "$current" || true
        return 1
    fi

    local verified
    verified="$(powerprofilesctl get 2>/dev/null || true)"

    if [[ "$verified" != "performance" ]]; then
        echo "Verification failed. Attempting to restore $current."
        powerprofilesctl set "$current" || true
        return 1
    fi

    echo "Applied and verified: performance"
    echo "Original profile saved for rollback: $CPU_PROFILE_BACKUP"
}

cpu_rollback() {
    echo "=== CPU PROFILE ROLLBACK ==="

    if [[ ! -f "$CPU_PROFILE_BACKUP" ]]; then
        echo "No saved CPU profile backup found."
        return 1
    fi

    if ! command -v powerprofilesctl >/dev/null 2>&1; then
        echo "powerprofilesctl is unavailable. Cannot restore the profile."
        return 1
    fi

    local previous
    previous="$(<"$CPU_PROFILE_BACKUP")"

    case "$previous" in
        performance|balanced|power-saver) ;;
        *)
            echo "Backup contains an unrecognised profile. Refusing to apply it."
            return 1
            ;;
    esac

    if ! cpu_profile_available "$previous"; then
        echo "The saved profile '$previous' is not currently available."
        echo "Backup preserved at: $CPU_PROFILE_BACKUP"
        return 1
    fi

    echo "Saved original profile: $previous"
    read -r -p "Restore this profile? [y/N] " answer

    case "$answer" in
        y|Y|yes|YES) ;;
        *)
            echo "Cancelled. Backup preserved."
            return 0
            ;;
    esac

    if ! powerprofilesctl set "$previous"; then
        echo "Restore failed. Backup preserved."
        return 1
    fi

    local verified
    verified="$(powerprofilesctl get 2>/dev/null || true)"

    if [[ "$verified" != "$previous" ]]; then
        echo "Verification failed. Backup preserved."
        return 1
    fi

    rm -- "$CPU_PROFILE_BACKUP"
    echo "Restored and verified: $previous"
    echo "Backup removed."
}
