#!/usr/bin/env bash
set -Eeuo pipefail

ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

export CPU_SYSFS_ROOT="$TMP/cpu"

source "$ROOT/modules/cpu.sh"

fail() {
    echo "FAIL: $1"
    exit 1
}

pass() {
    echo "PASS: $1"
}

assert_contains() {
    local output="$1"
    local expected="$2"

    grep -Fq -- "$expected" <<< "$output" ||
        fail "Expected output not found: $expected"
}

echo "=== CPU MODULE TESTS ==="

# Create simulated Intel CPU data.
mkdir -p "$CPU_SYSFS_ROOT/cpu0/cpufreq"
mkdir -p "$CPU_SYSFS_ROOT/intel_pstate"

printf 'performance powersave\n' > "$CPU_SYSFS_ROOT/cpu0/cpufreq/scaling_available_governors"
printf 'powersave\n' > "$CPU_SYSFS_ROOT/cpu0/cpufreq/scaling_governor"
printf 'performance\n' > "$CPU_SYSFS_ROOT/cpu0/cpufreq/energy_performance_preference"
printf 'performance balance_performance balance_power power\n' > "$CPU_SYSFS_ROOT/cpu0/cpufreq/energy_performance_available_preferences"
printf 'intel_pstate\n' > "$CPU_SYSFS_ROOT/cpu0/cpufreq/scaling_driver"
printf '0\n' > "$CPU_SYSFS_ROOT/intel_pstate/no_turbo"

bash -n "$ROOT/modules/cpu.sh" ||
    fail "CPU module syntax invalid"
pass "CPU module syntax valid"

declare -F cpu_inspect >/dev/null ||
    fail "cpu_inspect function missing"
pass "CPU inspection function exists"

declare -F cpu_recommendations >/dev/null ||
    fail "cpu_recommendations function missing"
pass "CPU recommendations function exists"

# Test Intel CPU inspection against the current module output.
inspection="$(cpu_inspect)"

assert_contains "$inspection" "Available governors: performance powersave"
assert_contains "$inspection" "Current governor: powersave"
assert_contains "$inspection" "Frequency driver: intel_pstate"
assert_contains "$inspection" "Turbo status: enabled"
pass "Intel CPU inspection"

# Test Intel recommendations.
recommendations="$(cpu_recommendations)"

assert_contains "$recommendations" "Already set to performance."
assert_contains "$recommendations" "Keep the current governor."
assert_contains "$recommendations" "Do not change automatically."
pass "Intel CPU recommendations"

# Test generic CPU boost detection.
rm "$CPU_SYSFS_ROOT/intel_pstate/no_turbo"
mkdir -p "$CPU_SYSFS_ROOT/cpufreq"
printf '1\n' > "$CPU_SYSFS_ROOT/cpufreq/boost"

boost_output="$(cpu_detect_turbo)"
assert_contains "$boost_output" "CPU frequency boost: enabled"
pass "Generic CPU boost detection"

# Test missing CPU information.
export CPU_SYSFS_ROOT="$TMP/empty"
mkdir -p "$CPU_SYSFS_ROOT"

missing_output="$(cpu_inspect)"

assert_contains "$missing_output" "Current governor: unavailable"
assert_contains "$missing_output" "Energy performance preference: unavailable"
assert_contains "$missing_output" "Turbo status: unavailable"
pass "Missing CPU information handled safely"

echo
echo "All CPU tests passed."
