#!/usr/bin/env bash
set -Eeuo pipefail

ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"

source "$ROOT/modules/gamemode.sh"

passed=0
failed=0

pass() {
    echo "PASS: $1"
    ((passed += 1))
}

fail() {
    echo "FAIL: $1"
    ((failed += 1))
}

assert_contains() {
    local output="$1"
    local expected="$2"
    local description="$3"

    if [[ "$output" == *"$expected"* ]]; then
        pass "$description"
    else
        fail "$description"
    fi
}

# Mock system dependencies so tests never change the real system.
GAME_MODE_LAUNCHER=1
GAME_MODE_DAEMON=1
GAME_MODE_ACTIVE=1

gamemode_have() {
    case "$1" in
        gamemoderun) (( GAME_MODE_LAUNCHER )) ;;
        gamemoded) (( GAME_MODE_DAEMON )) ;;
        *) return 1 ;;
    esac
}

gamemode_daemon_active() {
    (( GAME_MODE_ACTIVE && GAME_MODE_DAEMON ))
}

command() {
    if [[ "$1" == "-v" ]]; then
        case "$2" in
            gamemoderun) echo "/usr/bin/gamemoderun" ;;
            gamemoded) echo "/usr/bin/gamemoded" ;;
            *) return 1 ;;
        esac
    else
        builtin command "$@"
    fi
}

gamemoded() {
    if [[ "$1" == "-s" ]]; then
        echo "gamemode is inactive"
    fi
}

echo "=== GAMEMODE MODULE TESTS ==="

bash -n "$ROOT/modules/gamemode.sh" &&
    pass "GameMode module syntax valid"

declare -F gamemode_status >/dev/null &&
    pass "GameMode status function exists"

declare -F gamemode_recommendations >/dev/null &&
    pass "GameMode recommendations function exists"

# Installed and active daemon.
GAME_MODE_LAUNCHER=1
GAME_MODE_DAEMON=1
GAME_MODE_ACTIVE=1

output="$(gamemode_status)"
assert_contains "$output" "GameMode executable:" "Installed launcher detected"
assert_contains "$output" "Daemon status: Running" "Active daemon detected"
assert_contains "$output" "Session status:" "Session status displayed"

# Launcher missing.
GAME_MODE_LAUNCHER=0
output="$(gamemode_status)"
assert_contains "$output" "GameMode: Not installed" "Missing launcher handled"

# Launcher installed, daemon missing.
GAME_MODE_LAUNCHER=1
GAME_MODE_DAEMON=0
output="$(gamemode_status)"
assert_contains "$output" "Daemon executable: Not found" "Missing daemon handled"

# Daemon installed but inactive.
GAME_MODE_DAEMON=1
GAME_MODE_ACTIVE=0
output="$(gamemode_status)"
assert_contains "$output" "Daemon status: Not active or unavailable" "Inactive daemon handled"

# Recommendations.
GAME_MODE_ACTIVE=1
output="$(gamemode_recommendations)"
assert_contains "$output" "GameMode launcher is available" "Available launcher recommendation"

GAME_MODE_LAUNCHER=0
output="$(gamemode_recommendations)"
assert_contains "$output" "GameMode is unavailable" "Unavailable launcher recommendation"

echo
echo "Passed: $passed"
echo "Failed: $failed"

(( failed == 0 ))
