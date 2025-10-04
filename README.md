# kwin-brightlink

<p align="center">
  <img src="https://img.shields.io/github/license/IgiCodes/kwin-brightlink?style=for-the-badge" alt="License: GPL-3.0">
  <img src="https://img.shields.io/github/v/release/IgiCodes/kwin-brightlink?style=for-the-badge&include_prereleases" alt="GitHub release (latest)">
  <img src="https://img.shields.io/github/last-commit/IgiCodes/kwin-brightlink?style=for-the-badge" alt="Last Commit">
  <img src="https://img.shields.io/github/issues/IgiCodes/kwin-brightlink?style=for-the-badge" alt="Issues">
</p>

Sync your monitor **hardware brightness** with KDE [**Night Light**](https://wiki.archlinux.org/title/KDE#:~:text=Night%20Light) on Plasma/Wayland.
Uses `kscreen-doctor` to set brightness via KScreen (DDC/CI under the hood) and listens for
Night Light changes over D-Bus to apply smooth, time-of-day-aware brightness.

> Tested on Fedora + Plasma (Wayland). No compositor hacks, no XRandR fakery.

## 🚀 Quick Install

```bash
bash <(curl -fsSL https://raw.githubusercontent.com/IgiCodes/kwin-brightlink/main/install.sh)
```

---

## Features

- Maps Night Light color temperature to real monitor brightness (hardware-level)
- Automatic: listens to Night Light state and temperature changes in real time
- Wayland-friendly: uses `kscreen-doctor` rather than direct I2C poking
- Zero-config defaults, optional tuning via environment variables
- Clean user-level systemd services

---

## How it works

- Reads Night Light via D-Bus (`org.kde.KWin.NightLight`):
  - `enabled`
  - `currentTemperature` (K)
  - `targetTemperature` (night baseline)
- Computes a brightness value between `MIN_BRIGHTNESS` and `MAX_BRIGHTNESS` by **linear interpolation**:
  - 6500 K → `MAX_BRIGHTNESS`
  - `targetTemperature` → `MIN_BRIGHTNESS`
- Applies that brightness to all **enabled** outputs using:
  ```bash
  kscreen-doctor output.<CONNECTOR>.brightness.<PERCENT>
  ```

If Night Light is disabled, brightness is forced to `MAX_BRIGHTNESS`.

---

## Requirements

- KDE Plasma on Wayland
- `kscreen-doctor` (provided by Plasma Workspace / KScreen)
- `qdbus` (Qt DBus CLI)
- `systemd --user` session (default on modern distros)

Verify the tools exist:

```bash
command -v kscreen-doctor
command -v qdbus
```

---

## 🛠️ Advanced Installation

### Option A: Makefile (recommended)

```bash
unzip kwin-brightlink.zip
cd kwin-brightlink
make install
```

This will:

- copy scripts to `~/.local/bin/`
- install user services to `~/.config/systemd/user/`
- enable and start the live listener: `kwin-brightlink-listener.service`

### Option B: Manual

Copy files yourself:

```bash
mkdir -p ~/.local/bin ~/.config/systemd/user
cp scripts/kwin-brightlink-sync.sh ~/.local/bin/
cp scripts/kwin-brightlink-listener.sh ~/.local/bin/
chmod +x ~/.local/bin/kwin-brightlink-*.sh

cp systemd/kwin-brightlink-*.service ~/.config/systemd/user/
systemctl --user daemon-reload
systemctl --user enable --now kwin-brightlink-listener.service
```

---

## Verify

1. Check the listener is running:

```bash
systemctl --user status kwin-brightlink-listener.service
```

2. Force a brightness sync on demand:

```bash
~/.local/bin/kwin-brightlink-sync.sh VERBOSE=true
```

3. Drive Night Light to test the mapping:

```bash
# Temporarily preview a temp
qdbus org.kde.KWin /org/kde/KWin/NightLight org.kde.KWin.NightLight.preview 5000
# Revert to normal Night Light control
qdbus org.kde.KWin /org/kde/KWin/NightLight org.kde.KWin.NightLight.stopPreview
```

4. Inspect current outputs and brightness:

```bash
kscreen-doctor -o | sed -r 's/\x1B\[[0-9;]*[mGKHF]//g' | grep -A5 'Brightness control'
```

---

## Usage

You normally don’t need to touch anything. The listener watches D-Bus and launches
the sync script whenever Night Light changes (enabled/disabled or temperature transitions).

Run a one‑off sync manually any time:

```bash
~/.local/bin/kwin-brightlink-sync.sh
```

Enable extra logs for a single run:

```bash
VERBOSE=true ~/.local/bin/kwin-brightlink-sync.sh
```

---

## Configuration

These are environment variables read by the sync script:

- `MIN_BRIGHTNESS` (default `20`)  
  Brightness at your Night Light **night** temperature.

- `MAX_BRIGHTNESS` (default `100`)  
  Brightness at **6500 K** (daylight).

- `VERBOSE` (default `false`)  
  Set `true` to print progress messages. Systemd logs capture only warnings/errors by default.

---

## Uninstall

```bash
cd kwin-brightlink
make uninstall
```

or manually:

```bash
systemctl --user disable --now kwin-brightlink-listener.service
rm -f ~/.local/bin/kwin-brightlink-*.sh
rm -f ~/.config/systemd/user/kwin-brightlink-*.service
systemctl --user daemon-reload
```

---

## Troubleshooting

### Nothing changes when Night Light runs

- Ensure the listener is active:
  ```bash
  systemctl --user status kwin-brightlink-listener.service
  journalctl --user -u kwin-brightlink-listener.service -n 100 --no-pager
  ```
- Night Light values visible?
  ```bash
  qdbus org.kde.KWin /org/kde/KWin/NightLight org.freedesktop.DBus.Properties.GetAll org.kde.KWin.NightLight
  ```

### One display updates, the other doesn’t

- Verify connectors and brightness support:
  ```bash
  kscreen-doctor -o | sed -r 's/\x1B\[[0-9;]*[mGKHF]//g'
  ```
  Look for lines like `Brightness control: supported` under each `Output:` block.

### HDR or “local dimming” quirks

- HDR can interfere with brightness control or DDC/CI. If a display ignores commands,
  toggle HDR off on the display OSD or in Plasma for that output, then try again.

### Avoid poking sleeping displays

- This project uses KScreen’s brightness API rather than raw I2C commands. That’s
  generally safe when an output is enabled but blanked. If a particular model
  still gets cranky, consider excluding it by connector in the script.

### Run the sync on a schedule as a fallback

The live listener is usually enough, but you can add a timer if you like:

```ini
# ~/.config/systemd/user/kwin-brightlink.timer
[Unit]
Description=Periodic kwin-brightlink sync

[Timer]
OnBootSec=2min
OnUnitActiveSec=10min
AccuracySec=1min
Persistent=true

[Install]
WantedBy=default.target
```

```bash
systemctl --user daemon-reload
systemctl --user enable --now kwin-brightlink.timer
```

---

## Design notes

- We deliberately avoid `ddcutil` for steady-state operation to reduce the chance of
  upsetting certain monitors during sleep/wake. KScreen’s path is Wayland-friendly and stable.
- 6500 K is treated as “day” and `targetTemperature` as “night” to match KDE’s model.
- Mapping is linear for simplicity. If you want a gamma curve, adapt the `awk` block accordingly.

---

## License

GPL-3.0-or-later. See `LICENSE`.

---

Contributions and PRs welcome.
