# Fortnite Linux Tweaks

A cautious, reversible toolkit for diagnosing and improving the Fortnite-on-Linux
experience. The initial target is CachyOS/Arch, Hyprland, Intel Iris Xe and the
Epic Games Launcher Linux Preview running through GE-Proton.

> This project does not modify Fortnite binaries, anti-cheat components, kernel
> integrity settings, Secure Boot, or game memory. It does not promise higher FPS.
> Changes are opt-in and should be measured on the user's own system.

## Current features

- `info`: reports kernel, distro, session, CPU, GPU and available gaming tools.
- `backup`: backs up `GameUserSettings.ini` before any future config work.
- `launcher`: creates an optional wrapper that uses GameMode if installed.
- `restore`: restores the newest saved Fortnite config backup.

The script currently makes no automatic graphics, kernel, Mesa, scheduler or
resolution changes. This is deliberate: those changes can be hardware-specific,
unstable, or overwritten by Fortnite. In particular, a previous 1720x1080
resolution edit did not persist, so resolution handling needs proper diagnosis
before it is automated.

## Requirements

- Bash
- Standard Linux utilities (`uname`, `cp`, `find`, `sort`, `stat`)
- Optional: `lscpu`, `lspci`, `gamemoderun`

## Install

```bash
git clone https://github.com/YOUR_USERNAME/fortnite-linux-tweaks.git
cd fortnite-linux-tweaks
chmod +x scripts/fortnite-linux-tweaks.sh
```

Run directly:

```bash
./scripts/fortnite-linux-tweaks.sh info
./scripts/fortnite-linux-tweaks.sh backup
./scripts/fortnite-linux-tweaks.sh launcher
./scripts/fortnite-linux-tweaks.sh restore
```

The script defaults to the Epic Games Launcher Linux Preview compatibility
prefix path:

```text
~/.local/share/com.epicgames.eglv2/compat/compatdata/Fortnite/pfx/drive_c/users/steamuser/AppData/Local/FortniteGame/Saved/Config/WindowsClient/GameUserSettings.ini
```

If your path differs, set it for a command:

```bash
FORTNITE_GAMEUSERSETTINGS="/path/to/GameUserSettings.ini" ./scripts/fortnite-linux-tweaks.sh backup
```

## Roadmap

- [x] Hardware and tool detection
- [x] Config backup and restore
- [x] Optional GameMode launcher wrapper
- [ ] Add a diagnostic report export
- [ ] Measure frame-time and FPS before/after changes
- [ ] Add carefully tested Hyprland gaming-session guidance
- [ ] Add opt-in, reversible graphics configuration profiles
- [ ] Investigate Fortnite resolution persistence before automating edits

## Safety

1. Close Fortnite before backing up or restoring its configuration.
2. Keep a copy of important files before testing changes.
3. Change one thing at a time and compare results under the same conditions.
4. Do not use random launch flags or environment variables without verifying
   that they apply to the installed Proton/runtime version.
5. Never disable anti-cheat, Secure Boot, kernel lockdown or module-signature
   enforcement to apply a performance tweak.

## License

MIT. See [LICENSE](LICENSE).
