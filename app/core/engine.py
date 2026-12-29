"""Safe Python interface to the existing Bash diagnostics engine."""

from __future__ import annotations

import os
import subprocess
from pathlib import Path


PROJECT_ROOT = Path(__file__).resolve().parents[2]
ENGINE_SCRIPT = PROJECT_ROOT / "scripts" / "fortnite-linux-tweaks.sh"
APP_CONFIG_DIR = Path(
    os.environ.get("XDG_CONFIG_HOME", Path.home() / ".config")
) / "fortnite-linux-tweaks"
BACKUP_DIR = APP_CONFIG_DIR / "backups"
LOG_FILE = Path(
    os.environ.get("XDG_STATE_HOME", Path.home() / ".local" / "state")
) / "fortnite-linux-tweaks" / "tweaks.log"


class EngineError(RuntimeError):
    """Raised when a diagnostic or requested operation fails."""


class Engine:
    """Interface between the PySide6 application and the Bash engine.

    Diagnostic methods are read-only. Mutating operations are separate methods
    and are only called after an explicit action in the UI.
    """

    def run(
        self,
        *args: str,
        input_text: str | None = None,
        timeout: int = 45,
    ) -> str:
        if not ENGINE_SCRIPT.is_file():
            raise FileNotFoundError(f"Engine script not found: {ENGINE_SCRIPT}")

        result = subprocess.run(
            ["bash", str(ENGINE_SCRIPT), *args],
            cwd=PROJECT_ROOT,
            input=input_text,
            capture_output=True,
            text=True,
            check=False,
            timeout=timeout,
            env=os.environ.copy(),
        )

        output = result.stdout.strip()
        error = result.stderr.strip()

        if result.returncode != 0:
            raise EngineError(error or output or "Engine command failed.")

        return output or error or "Command completed without output."

    def run_system_tool(self, *args: str, timeout: int = 15) -> str:
        """Run a fixed system utility without invoking a shell."""
        if not args:
            raise ValueError("A system utility is required.")

        executable = args[0]
        from shutil import which

        if which(executable) is None:
            return f"{executable} is not installed."

        result = subprocess.run(
            list(args),
            capture_output=True,
            text=True,
            check=False,
            timeout=timeout,
        )
        output = result.stdout.strip()
        error = result.stderr.strip()
        if result.returncode != 0:
            return error or output or f"{executable} returned an error."
        return output or f"{executable} returned no information."

    # Read-only diagnostics
    def get_system_info(self) -> str:
        return self.run("info")

    def get_hardware_detection(self) -> str:
        return self.run("detect")

    def get_cpu_info(self) -> str:
        return self.run("cpu")

    def get_cpu_recommendations(self) -> str:
        return self.run("recommend")

    def get_gpu_info(self) -> str:
        return self.run("gpu")

    def get_gpu_recommendations(self) -> str:
        return self.run("gpu-recommend")

    def get_memory_info(self) -> str:
        return self.run("memory")

    def get_memory_recommendations(self) -> str:
        return self.run("memory-recommend")

    def get_gaming_info(self) -> str:
        return self.run("gamemode")

    def get_gaming_recommendations(self) -> str:
        return self.run("gamemode-recommend")

    def get_thermal_info(self) -> str:
        return self.run_system_tool("sensors")

    # Explicit user-requested operations
    def create_backup(self) -> str:
        return self.run("backup")

    def restore_latest_backup(self) -> str:
        # The UI must ask for confirmation before calling this method.
        return self.run("restore", input_text="y\n")

    # Local application data
    def list_backups(self) -> str:
        if not BACKUP_DIR.is_dir():
            return f"No backup directory exists yet.\nExpected location: {BACKUP_DIR}"

        backups = sorted(
            BACKUP_DIR.glob("GameUserSettings.ini.*.bak"),
            key=lambda path: path.stat().st_mtime,
            reverse=True,
        )
        if not backups:
            return f"No Fortnite configuration backups found.\nLocation: {BACKUP_DIR}"

        lines = ["Fortnite configuration backups (newest first):", ""]
        for backup in backups:
            stat = backup.stat()
            size = stat.st_size
            modified = __import__("datetime").datetime.fromtimestamp(
                stat.st_mtime
            ).astimezone().strftime("%Y-%m-%d %H:%M:%S %Z")
            lines.append(f"{backup.name}\n  Modified: {modified} | Size: {size:,} bytes")
        lines.extend(["", f"Location: {BACKUP_DIR}"])
        return "\n".join(lines)

    def get_history(self) -> str:
        if not LOG_FILE.is_file():
            return f"No operation history found yet.\nExpected location: {LOG_FILE}"

        try:
            lines = LOG_FILE.read_text(encoding="utf-8", errors="replace").splitlines()
        except OSError as error:
            raise EngineError(f"Could not read operation history: {error}") from error

        if not lines:
            return "The operation history is empty."
        return "\n".join(lines[-300:])

    def get_settings_info(self) -> str:
        return (
            "Application paths\n"
            "-----------------\n"
            f"Project: {PROJECT_ROOT}\n"
            f"Engine: {ENGINE_SCRIPT}\n"
            f"Configuration: {APP_CONFIG_DIR}\n"
            f"Backups: {BACKUP_DIR}\n"
            f"History: {LOG_FILE}\n\n"
            "Safety model\n"
            "------------\n"
            "• Diagnostics do not modify system settings.\n"
            "• Tweaks require an explicit user action.\n"
            "• Backups are kept before supported configuration changes.\n"
            "• No anti-cheat, Secure Boot, kernel lockdown, or driver security "
            "settings are changed by this application."
        )
