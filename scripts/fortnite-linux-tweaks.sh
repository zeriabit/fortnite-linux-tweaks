#!/usr/bin/env bash
set -Eeuo pipefail

APP_NAME="Fortnite Linux Tweaks"
CONFIG_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/fortnite-linux-tweaks"
BACKUP_DIR="$CONFIG_DIR/backups"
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
  fortnite-linux-tweaks.sh info       Show hardware and gaming-tool information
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
  info) info ;;
  backup) backup_config ;;
  launcher) create_launcher ;;
  restore) restore_config ;;
  help|-h|--help) usage ;;
  *) usage >&2; exit 2 ;;
esac
