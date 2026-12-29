#!/usr/bin/env bash
set -Eeuo pipefail

ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

export MEMORY_PROC_ROOT="$TMP/proc"
export MEMORY_SYS_ROOT="$TMP/sys"

source "$ROOT/modules/memory.sh"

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

echo "=== MEMORY MODULE TESTS ==="

bash -n "$ROOT/modules/memory.sh" ||
    fail "Memory module syntax invalid"
pass "Memory module syntax valid"

declare -F memory_inspect >/dev/null ||
    fail "memory_inspect function missing"
pass "Memory inspection function exists"

declare -F memory_recommendations >/dev/null ||
    fail "memory_recommendations function missing"
pass "Memory recommendations function exists"

# Simulate healthy memory.
mkdir -p "$MEMORY_PROC_ROOT" "$MEMORY_SYS_ROOT/block/zram0"

cat > "$MEMORY_PROC_ROOT/meminfo" <<'MEMINFO'
MemTotal:       16384000 kB
MemAvailable:   12288000 kB
SwapTotal:       4194304 kB
SwapFree:        4194304 kB
MEMINFO

healthy="$(memory_inspect)"

assert_contains "$healthy" "Total:     16000 MiB"
assert_contains "$healthy" "Available: 12000 MiB"
assert_contains "$healthy" "Detected: zram0"
pass "RAM, swap and ZRAM detection"

recommendations="$(memory_recommendations)"

assert_contains "$recommendations" "Memory availability looks reasonable"
pass "Healthy memory recommendations"

# Simulate low available memory.
cat > "$MEMORY_PROC_ROOT/meminfo" <<'MEMINFO'
MemTotal:       16384000 kB
MemAvailable:    1000000 kB
SwapTotal:       4194304 kB
SwapFree:        1000000 kB
MEMINFO

low_memory="$(memory_recommendations)"

assert_contains "$low_memory" "Very low available memory"
pass "Low memory recommendations"

# Simulate missing memory information.
export MEMORY_PROC_ROOT="$TMP/empty"
mkdir -p "$MEMORY_PROC_ROOT"

missing="$(memory_inspect)"

assert_contains "$missing" "Memory information unavailable"
pass "Missing memory information handled safely"

echo
echo "All memory tests passed."
