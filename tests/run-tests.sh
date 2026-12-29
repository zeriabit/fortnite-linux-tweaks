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

if command -v python3 >/dev/null 2>&1; then
    echo "Running: Python engine unit tests"
    if (cd "$ROOT" && python3 -m unittest discover -s tests -p 'test_*.py' -v); then
        ((passed += 1))
        echo "PASS: Python engine unit tests"
    else
        ((failed += 1))
        echo "FAIL: Python engine unit tests"
    fi
else
    echo "SKIP: Python engine unit tests (python3 not found)"
fi

echo
echo "=== TEST SUMMARY ==="
echo "Passed: $passed"
echo "Failed: $failed"

if (( failed > 0 )); then
    exit 1
fi

echo "All available test files passed."
