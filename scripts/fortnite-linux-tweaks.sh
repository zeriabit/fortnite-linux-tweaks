#!/usr/bin/env bash
set -Eeuo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(dirname "$SCRIPT_DIR")"

source "$PROJECT_ROOT/lib/detection.sh"
source "$PROJECT_ROOT/modules/cpu.sh"
source "$PROJECT_ROOT/modules/cpu-actions.sh"
source "$PROJECT_ROOT/modules/epp-actions.sh"
source "$PROJECT_ROOT/modules/gpu.sh"
source "$PROJECT_ROOT/modules/memory.sh"
source "$PROJECT_ROOT/modules/gamemode.sh"

APP_NAME="Fortnite Linux Tweaks"
CONFIG_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/fortnite-linux-tweaks"
EPP_BACKUP="${EPP_BACKUP:-$CONFIG_DIR/epp.backup}"
BACKUP_DIR="$CONFIG_DIR/backups"
CPU_PROFILE_BACKUP="$CONFIG_DIR/cpu-power-profile.backup"
LOG_DIR="${XDG_STATE_HOME:-$HOME/.local/state}/fortnite-linux-tweaks"
LOG_FILE="$LOG_DIR/tweaks.log"
GAMEUSERSETTINGS="${FORTNITE_GAMEUSERSETTINGS:-$HOME/.local/share/com.epicgames.eglv2/compat/compatdata/Fortnite/pfx/drive_c/users/steamuser/AppData/Local/FortniteGame/Saved/Config/WindowsClient/GameUserSettings.ini}"

mkdir -p "$CONFIG_DIR" "$BACKUP_DIR" "$LOG_DIR"

log() { printf '[%s] %s\n' "$(date '+%F %T')" "$*" | tee -a "$LOG_FILE"; }
have() { command -v "$1" >/dev/null 2>&1; }

usage() {
  cat <<'EOF'
Fortnite Linux Tweaks

Usage:
  fortnite-linux-tweaks.sh detect     Detect hardware and system information
  fortnite-linux-tweaks.sh info       Show hardware and gaming-tool information
  fortnite-linux-tweaks.sh cpu        Show CPU diagnostics
  fortnite-linux-tweaks.sh gpu        Show GPU diagnostics
  fortnite-linux-tweaks.sh gpu-recommend Show GPU recommendations
  fortnite-linux-tweaks.sh recommend Show CPU recommendations
  fortnite-linux-tweaks.sh apply      Review and apply an approved CPU tweak
  fortnite-linux-tweaks.sh rollback   Restore the saved CPU power profile
  fortnite-linux-tweaks.sh epp        Review and apply EPP optimisation
  fortnite-linux-tweaks.sh epp-rollback Restore saved EPP preferences
  fortnite-linux-tweaks.sh gamemode   Check GameMode installation and status
  fortnite-linux-tweaks.sh run        Run a command with GameMode when available
  fortnite-linux-tweaks.sh backup     Back up Fortnite's GameUserSettings.ini
  fortnite-linux-tweaks.sh launcher   Create a safe optional launch wrapper
  fortnite-linux-tweaks.sh restore    Restore the newest saved config backup
  fortnite-linux-tweaks.sh help       Show this help

Optional environment:
  FORTNITE_GAMEUSERSETTINGS=/path/to/GameUserSettings.ini
EOF
}

info() {
  echo "=== System ==="
  echo "Kernel: $(uname -r)"
  echo "Distro: $(. /etc/os-release 2>/dev/null; echo "${PRETTY_NAME:-unknown}")"
  echo "Session: ${XDG_SESSION_TYPE:-unknown}"
  echo "Desktop: ${XDG_CURRENT_DESKTOP:-unknown}"
  echo
  echo "=== CPU ==="
  if have lscpu; then lscpu | grep -E 'Model name|CPU\(s\)|Thread|Core|MHz' | head -n 8; else echo "lscpu not installed"; fi
  echo
  echo "=== Memory ==="
  if have free; then
    free -h
  else
    echo "free command not installed"
  fi

  echo
  echo "=== CPU power settings ==="
  if [[ -r /sys/devices/system/cpu/cpu0/cpufreq/scaling_governor ]]; then
    echo "Governor: $(cat /sys/devices/system/cpu/cpu0/cpufreq/scaling_governor)"
  else
    echo "Governor: unavailable"
  fi

  if [[ -r /sys/devices/system/cpu/intel_pstate/no_turbo ]]; then
    if [[ "$(cat /sys/devices/system/cpu/intel_pstate/no_turbo)" == "0" ]]; then
      echo "Intel Turbo Boost: enabled"
    else
      echo "Intel Turbo Boost: disabled"
    fi
  fi

  if have powerprofilesctl; then
    echo "Power profile: $(powerprofilesctl get 2>/dev/null || echo unknown)"
  fi

  echo
  echo "=== GPU ==="
  if have lspci; then lspci -nnk | grep -A3 -Ei 'VGA compatible|3D controller|Display controller' || true; else echo "lspci not installed"; fi
  echo
  echo "=== Gaming tools ==="
  for tool in gamemoderun mangohud gamescope vulkaninfo glxinfo; do
    if have "$tool"; then printf '%-14s %s\n' "$tool" "$(command -v "$tool")"
    else printf '%-14s not found\n' "$tool"; fi
  done
  echo
  echo "=== Fortnite config ==="
  if [[ -f "$GAMEUSERSETTINGS" ]]; then
    echo "Found: $GAMEUSERSETTINGS"
    stat -c 'Modified: %y | Size: %s bytes' "$GAMEUSERSETTINGS" 2>/dev/null || true
  else
    echo "Not found at the default path."
    echo "Set FORTNITE_GAMEUSERSETTINGS if your install uses another location."
  fi
}


gamemode_status() {
  echo "=== GameMode ==="

  if ! have gamemoderun; then
    echo "GameMode: Not installed"
    return 1
  fi

  echo "GameMode executable: $(command -v gamemoderun)"

  if have systemctl && systemctl --user is-active --quiet gamemoded; then
    echo "Daemon: Running"
  else
    echo "Daemon: Not active or unavailable"
  fi

  if have gamemoded; then
    printf "Session status: "
    gamemoded -s 2>/dev/null || echo "Unable to query status"
  else
    echo "gamemoded command not found"
  fi
}

run_game() {
  if [[ $# -eq 0 ]]; then
    echo "Usage: $0 run <command> [arguments...]"
    return 2
  fi

  if have gamemoderun; then
    log "Launching command through GameMode: $*"
    exec gamemoderun "$@"
  else
    log "GameMode not found. Launching normally: $*"
    exec "$@"
  fi
}

backup_config() {
  if [[ ! -f "$GAMEUSERSETTINGS" ]]; then
    log "Fortnite config not found: $GAMEUSERSETTINGS"
    log "No changes were made."
    return 1
  fi
  local stamp dest
  stamp="$(date '+%Y%m%d-%H%M%S')"
  dest="$BACKUP_DIR/GameUserSettings.ini.$stamp.bak"
  cp -a -- "$GAMEUSERSETTINGS" "$dest"
  log "Backup created: $dest"
}

create_launcher() {
  local launcher="$CONFIG_DIR/launch-fortnite.sh"
  cat > "$launcher" <<'EOF'
#!/usr/bin/env bash
# Optional launch wrapper. Start the Epic Games Launcher through this script.
# It only enables GameMode/MangoHud when those tools are installed.
set -Eeuo pipefail

if command -v gamemoderun >/dev/null 2>&1; then
  echo "GameMode detected. Launching Epic Games Launcher with GameMode."
  exec gamemoderun "$@"
else
  echo "GameMode not installed; launching without it."
  exec "$@"
fi
EOF
  chmod +x "$launcher"
  log "Created launcher: $launcher"
  log "Pass your normal Epic Games Launcher command as arguments; this wrapper does not guess the launcher command."
}

restore_config() {
  local latest
  latest="$(find "$BACKUP_DIR" -maxdepth 1 -type f -name 'GameUserSettings.ini.*.bak' -printf '%T@ %p\n' 2>/dev/null | sort -nr | head -n1 | cut -d' ' -f2-)"
  if [[ -z "${latest:-}" || ! -f "$latest" ]]; then
    log "No backup found. Nothing restored."
    return 1
  fi
  if [[ ! -f "$GAMEUSERSETTINGS" ]]; then
    mkdir -p "$(dirname "$GAMEUSERSETTINGS")"
  else
    cp -a -- "$GAMEUSERSETTINGS" "$GAMEUSERSETTINGS.before-restore.$(date '+%Y%m%d-%H%M%S')"
  fi
  cp -a -- "$latest" "$GAMEUSERSETTINGS"
  log "Restored config from: $latest"
}

case "${1:-help}" in
  detect) detect_system ;;
  cpu) cpu_inspect ;;
  gpu) gpu_inspect ;;
  gpu-recommend) gpu_recommendations ;;
  recommend) cpu_recommendations ;;
  apply) cpu_apply ;;
  rollback) cpu_rollback ;;
  epp) epp_apply ;;
  epp-rollback) epp_rollback ;;
  info) info ;;
  gamemode) gamemode_status ;;
  run) shift; run_game "$@" ;;
  backup) backup_config ;;
  launcher) create_launcher ;;
  restore) restore_config ;;
  memory) memory_inspect ;;
  memory-recommend) memory_recommendations ;;
  gamemode-recommend) gamemode_recommendations ;;
  help|-h|--help) usage ;;
  *) usage >&2; exit 2 ;;
esac
