# Fortnite Linux Tweaks

A cautious, reversible Linux gaming toolkit with a PySide6 desktop application
and a Bash diagnostics engine. It helps inspect hardware and gaming tools,
review recommendations, and manage Fortnite configuration backups.

The initial target is CachyOS/Arch, Hyprland, Intel Iris Xe and the Epic Games
Launcher Linux Preview running through GE-Proton. The detection modules also
recognise Intel, AMD and NVIDIA graphics devices and common Linux distributions.

> This project does not modify Fortnite binaries, anti-cheat components, kernel
> integrity settings, Secure Boot, or game memory. It does not promise higher FPS.
> Diagnostics are read-only. Any supported change must remain opt-in, reversible,
> and measurable on the user's own system.

## Features

### Desktop application

Run the PySide6 application with `python3 -m app.main`. It includes:

- **Dashboard:** read-only hardware and system detection.
- **CPU:** CPU power diagnostics and recommendations.
- **GPU:** graphics device, active driver and available telemetry.
- **Memory:** RAM, swap, ZRAM and memory-pressure diagnostics.
- **Gaming:** GameMode status and recommendations.
- **Thermals:** sensor output when the `sensors` utility is available.
- **Desktop:** distribution, kernel, session and gaming-tool information.
- **Backups & Restore:** create, list and restore Fortnite configuration backups.
- **History:** view the operation log.
- **Settings:** application paths and the project's safety model.

Long-running inspections run in worker threads so the interface remains
responsive. Restoring a backup requires an explicit confirmation in the UI;
the current configuration is copied aside before the saved version is restored.

### Bash engine

The existing CLI remains available:

| Command | Purpose |
| --- | --- |
| `detect` | Detect hardware and system information |
| `info` | Show system and gaming-tool information |
| `cpu` / `recommend` | CPU diagnostics and recommendations |
| `gpu` / `gpu-recommend` | GPU diagnostics and recommendations |
| `memory` / `memory-recommend` | Memory diagnostics and recommendations |
| `gamemode` / `gamemode-recommend` | GameMode status and recommendations |
| `backup` / `restore` | Back up or restore Fortnite configuration |
| `launcher` | Create an optional GameMode launch wrapper |
| `run` | Run a supplied command with GameMode when available |
| `apply` / `rollback` | Review and manage the supported CPU power profile |
| `epp` / `epp-rollback` | Review and manage supported EPP settings |

The script currently avoids automatic graphics, kernel, Mesa, scheduler or
resolution changes. Those changes can be hardware-specific, unstable, or
overwritten by Fortnite. In particular, resolution handling needs proper
diagnosis before it is automated.

## Requirements

- Linux
- Bash
- Python 3.10 or newer
- PySide6 for the desktop application
- Standard Linux utilities (`uname`, `cp`, `find`, `sort`, `stat`)
- Optional diagnostics: `lscpu`, `lspci`, `sensors`, `gamemoderun`,
  `gamemoded`, `mangohud`, `gamescope`, `vulkaninfo`, `glxinfo`

Install PySide6 using your distribution's package manager or Python environment.
For example, in a virtual environment:

```bash
python3 -m venv .venv
source .venv/bin/activate
python -m pip install PySide6
```

## Install and run

```bash
git clone https://github.com/zeriabit/fortnite-linux-tweaks.git
cd fortnite-linux-tweaks
chmod +x scripts/fortnite-linux-tweaks.sh tests/run-tests.sh
python3 -m app.main
```

Run the CLI directly:

```bash
./scripts/fortnite-linux-tweaks.sh info
./scripts/fortnite-linux-tweaks.sh cpu
./scripts/fortnite-linux-tweaks.sh gpu
./scripts/fortnite-linux-tweaks.sh memory
./scripts/fortnite-linux-tweaks.sh gamemode
./scripts/fortnite-linux-tweaks.sh backup
```

## Fortnite configuration path

The script defaults to the Epic Games Launcher Linux Preview compatibility
prefix path:

```text
~/.local/share/com.epicgames.eglv2/compat/compatdata/Fortnite/pfx/drive_c/users/steamuser/AppData/Local/FortniteGame/Saved/Config/WindowsClient/GameUserSettings.ini
```

If your path differs, set it for a command:

```bash
FORTNITE_GAMEUSERSETTINGS="/path/to/GameUserSettings.ini" ./scripts/fortnite-linux-tweaks.sh backup
```

## Tests

Run the shell tests and Python engine unit tests:

```bash
./tests/run-tests.sh
```

The Python unit tests use mocks for subprocess calls and do not change system
settings. The shell tests use simulated system data where supported.

## Safety principles

1. Diagnostics do not modify system settings.
2. Review each recommendation before applying anything.
3. Back up configuration before changing or restoring it.
4. Close Fortnite before backing up or restoring its configuration.
5. Change one thing at a time and compare results under the same conditions.
6. Do not use random launch flags or environment variables without verifying
   that they apply to the installed Proton/runtime version.
7. Never disable anti-cheat, Secure Boot, kernel lockdown or module-signature
   enforcement to apply a performance tweak.
8. Do not force GPU clocks or disable kernel-managed graphics power management.

## License

MIT. See [LICENSE](LICENSE).
