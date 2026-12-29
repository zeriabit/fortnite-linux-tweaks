#!/usr/bin/env bash

gamemode_have() {
    command -v "$1" >/dev/null 2>&1
}

gamemode_daemon_active() {
    command -v systemctl >/dev/null 2>&1 &&
        systemctl --user is-active --quiet gamemoded 2>/dev/null
}

gamemode_status() {
    echo "=================================="
    echo " GAMEMODE DIAGNOSTICS"
    echo "=================================="

    if ! gamemode_have gamemoderun; then
        echo "GameMode: Not installed"
        echo "Recommendation: Install GameMode if supported by your distribution."
        return 0
    fi

    echo "GameMode executable: $(command -v gamemoderun)"

    if gamemode_have gamemoded; then
        echo "Daemon executable: $(command -v gamemoded)"
    else
        echo "Daemon executable: Not found"
    fi

    if gamemode_daemon_active; then
        echo "Daemon status: Running"
    else
        echo "Daemon status: Not active or unavailable"
    fi

    if gamemode_have gamemoded; then
        printf "Session status: "
        gamemoded -s 2>/dev/null || echo "Unable to query status"
    else
        echo "Session status: Cannot query without gamemoded"
    fi

    echo
    echo "GameMode inspection complete. No changes made."
}

gamemode_recommendations() {
    echo
    echo "=================================="
    echo " GAMEMODE RECOMMENDATIONS"
    echo "=================================="

    if ! gamemode_have gamemoderun; then
        echo "Status: GameMode is unavailable."
        echo "Recommendation: Consider installing GameMode."
        return 0
    fi

    echo "Status: GameMode launcher is available."

    if gamemode_have gamemoded; then
        echo "Daemon: Installed."
    else
        echo "Daemon: Not found."
        echo "Recommendation: Check your GameMode installation."
    fi

  if ! gamemode_have gamemoded; then
    :

  elif gamemode_daemon_active; then
        echo "Daemon: Running."
    else
        echo "Recommendation: Check whether the user GameMode daemon is available and running."
    fi

    echo
    echo "Recommendation: Use gamemoderun when launching supported games."
    echo "No settings have been changed."
}
