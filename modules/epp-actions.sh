#!/usr/bin/env bash

EPP_POLICY_ROOT="/sys/devices/system/cpu/cpufreq"

epp_write() {
    local file="$1"
    local value="$2"

    if (( EUID == 0 )); then
        printf '%s\n' "$value" > "$file"
    else
        sudo tee "$file" >/dev/null <<< "$value"
    fi
}

epp_apply() {
    echo "=== EPP OPTIMISATION ==="

    local -a policies=()
    local -a originals=()
    local policy current available
    local changes=0
    local failed=0

    for policy in "$EPP_POLICY_ROOT"/policy[0-9]*; do
        [[ -d "$policy" ]] || continue

        local file="$policy/energy_performance_preference"
        local options="$policy/energy_performance_available_preferences"

        if [[ ! -r "$file" || ! -r "$options" ]]; then
            echo "Skipping $policy: EPP information unavailable."
            continue
        fi

        current="$(<"$file")"
        available="$(<"$options")"

        if ! grep -qw -- performance <<< "$available"; then
            echo "Cannot optimise: performance is unsupported by $policy."
            return 1
        fi

        policies+=("$file")
        originals+=("$current")

        if [[ "$current" != "performance" ]]; then
            ((changes += 1))
            printf '%s: %s -> performance\n' "$policy" "$current"
        else
            printf '%s: already performance\n' "$policy"
        fi
    done

    if (( ${#policies[@]} == 0 )); then
        echo "No compatible CPU policies found."
        return 1
    fi

    if (( changes == 0 )); then
        echo "All policies already use performance. No changes needed."
        return 0
    fi

    if [[ -e "$EPP_BACKUP" ]]; then
        echo "An EPP backup already exists: $EPP_BACKUP"
        echo "Rollback the previous change before applying another."
        return 1
    fi

    echo
    echo "Changing EPP may increase power consumption and heat."
    echo "It does not guarantee higher FPS."
    read -r -p "Apply these changes? [y/N] " answer

    case "$answer" in
        y|Y|yes|YES) ;;
        *)
            echo "Cancelled. No changes made."
            return 0
            ;;
    esac

    if (( EUID != 0 )); then
        sudo -v || {
            echo "Administrator authentication failed."
            return 1
        }
    fi

    umask 077
    : > "$EPP_BACKUP"

    for i in "${!policies[@]}"; do
        printf '%s\t%s\n' "${policies[$i]%/energy_performance_preference}" \
            "${originals[$i]}" >> "$EPP_BACKUP"
    done

    for file in "${policies[@]}"; do
        if ! epp_write "$file" performance; then
            echo "Failed to update $file."
            failed=1
            break
        fi

        if [[ "$(<"$file")" != "performance" ]]; then
            echo "Verification failed for $file."
            failed=1
            break
        fi
    done

    if (( failed )); then
        echo "Attempting to restore original EPP values..."

        for i in "${!policies[@]}"; do
            epp_write "${policies[$i]}" "${originals[$i]}" || true
        done

        echo "Backup retained at $EPP_BACKUP"
        return 1
    fi

    echo "All EPP policies updated and verified."
    echo "Original values saved at: $EPP_BACKUP"
}

epp_rollback() {
    echo "=== EPP ROLLBACK ==="

    if [[ ! -f "$EPP_BACKUP" ]]; then
        echo "No EPP backup found."
        return 1
    fi

    local -a paths=()
    local -a values=()
    local policy previous file available

    while IFS=$'\t' read -r policy previous; do
        [[ -n "$policy" && -n "$previous" ]] || continue

        case "$policy" in
            "$EPP_POLICY_ROOT"/policy[0-9]*) ;;
            *)
                echo "Invalid policy path in backup. Refusing rollback."
                return 1
                ;;
        esac

        case "$previous" in
            default|performance|balance_performance|balance_power|power) ;;
            *)
                echo "Invalid saved EPP value. Refusing rollback."
                return 1
                ;;
        esac

        file="$policy/energy_performance_preference"
        available="$policy/energy_performance_available_preferences"

        if [[ ! -w "$file" && $EUID -ne 0 ]]; then
            [[ -r "$file" && -r "$available" ]] || {
                echo "Policy unavailable: $policy"
                return 1
            }
        fi

        if [[ ! -r "$file" || ! -r "$available" ]] ||
            ! grep -qw -- "$previous" "$available"; then
            echo "Saved value '$previous' is unavailable for $policy."
            return 1
        fi

        paths+=("$file")
        values+=("$previous")
    done < "$EPP_BACKUP"

    if (( ${#paths[@]} == 0 )); then
        echo "Backup contains no valid policies."
        return 1
    fi

    echo "The following original EPP values will be restored:"
    for i in "${!paths[@]}"; do
        printf '%s -> %s\n' "${paths[$i]}" "${values[$i]}"
    done

    read -r -p "Restore these values? [y/N] " answer

    case "$answer" in
        y|Y|yes|YES) ;;
        *)
            echo "Cancelled. Backup preserved."
            return 0
            ;;
    esac

    if (( EUID != 0 )); then
        sudo -v || return 1
    fi

    local failed=0

    for i in "${!paths[@]}"; do
        if ! epp_write "${paths[$i]}" "${values[$i]}" ||
            [[ "$(<"${paths[$i]}")" != "${values[$i]}" ]]; then
            echo "Failed to restore ${paths[$i]}"
            failed=1
        fi
    done

    if (( failed )); then
        echo "Some values could not be restored. Backup preserved."
        return 1
    fi

    rm -- "$EPP_BACKUP"
    echo "All original EPP values restored and verified."
}
