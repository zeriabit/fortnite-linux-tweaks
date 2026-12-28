#!/usr/bin/env bash
set -Eeuo pipefail

ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

export GPU_SYSFS_ROOT="$TMP/drm"

source "$ROOT/modules/gpu.sh"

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

# Create simulated driver targets.
mkdir -p "$TMP/drivers/"{i915,amdgpu,nvidia}

# Intel GPU.
mkdir -p "$GPU_SYSFS_ROOT/card0/device"
echo "0x8086" > "$GPU_SYSFS_ROOT/card0/device/vendor"
ln -s "$TMP/drivers/i915" "$GPU_SYSFS_ROOT/card0/device/driver"

echo 900 > "$GPU_SYSFS_ROOT/card0/gt_cur_freq_mhz"
echo 950 > "$GPU_SYSFS_ROOT/card0/gt_max_freq_mhz"

# AMD GPU.
mkdir -p "$GPU_SYSFS_ROOT/card1/device/hwmon/hwmon0"
echo "0x1002" > "$GPU_SYSFS_ROOT/card1/device/vendor"
ln -s "$TMP/drivers/amdgpu" "$GPU_SYSFS_ROOT/card1/device/driver"

# NVIDIA GPU.
mkdir -p "$GPU_SYSFS_ROOT/card2/device"
echo "0x10de" > "$GPU_SYSFS_ROOT/card2/device/vendor"
ln -s "$TMP/drivers/nvidia" "$GPU_SYSFS_ROOT/card2/device/driver"

echo "=== GPU MODULE TESTS ==="

declare -F gpu_inspect >/dev/null ||
    fail "gpu_inspect function missing"
pass "GPU inspection function exists"

declare -F gpu_recommendations >/dev/null ||
    fail "gpu_recommendations function missing"
pass "GPU recommendations function exists"

bash -n "$ROOT/modules/gpu.sh" ||
    fail "GPU module syntax invalid"
pass "GPU module syntax valid"

inspection="$(gpu_inspect)"

assert_contains "$inspection" "GPU vendor: Intel"
assert_contains "$inspection" "Active driver: i915"
assert_contains "$inspection" "gt_cur_freq_mhz"
assert_contains "$inspection" "900 MHz"
pass "Intel detection and telemetry"

assert_contains "$inspection" "GPU vendor: AMD"
assert_contains "$inspection" "Active driver: amdgpu"
assert_contains "$inspection" "Hardware monitoring interface available"
pass "AMD detection and hwmon interface"

assert_contains "$inspection" "GPU vendor: NVIDIA"
assert_contains "$inspection" "Active driver: nvidia"
pass "NVIDIA detection"

recommendations="$(gpu_recommendations)"

assert_contains "$recommendations" "Supported Intel kernel driver detected"
assert_contains "$recommendations" "AMDGPU driver detected"
assert_contains "$recommendations" "NVIDIA graphics driver detected"
pass "Vendor-specific recommendations"

echo
echo "All GPU tests passed."
