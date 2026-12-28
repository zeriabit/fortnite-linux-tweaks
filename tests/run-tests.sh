#!/usr/bin/env bash
set -Eeuo pipefail

ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
TEST_DIR="$ROOT/tests"

passed=0
failed=0

echo "=== FORTNITE LINUX TWEAKS TEST SUITE ==="
echo

for test_file in "$TEST_DIR"/test-*.sh; do
    [[ -f "$test_file" ]] || continue

    echo "Running: $(basename "$test_file")"

    if bash "$test_file"; then
        ((passed += 1))
        echo "PASS: $(basename "$test_file")"
    else
        ((failed += 1))
        echo "FAIL: $(basename "$test_file")"
    fi

    echo
done

echo "=== TEST SUMMARY ==="
echo "Passed: $passed"
echo "Failed: $failed"

if (( failed > 0 )); then
    exit 1
fi

echo "All test files passed."
