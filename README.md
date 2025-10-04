# kwin-brightlink

Sync your external monitor **hardware brightness** with KDE **Night Light** on Plasma/Wayland.
Uses `kscreen-doctor` to set brightness via KScreen (DDC/CI under the hood) and listens for
Night Light changes over D-Bus to apply smooth, time-of-day-aware brightness.

---

## Features

- Maps Night Light color temperature to real monitor brightness (hardware-level)
- Automatic: listens to Night Light state and temperature changes in real time
- Wayland-friendly: uses `kscreen-doctor` rather than direct I2C poking
- Safe by default: **HDMI outputs are ignored** out of the box (dummy plugs, TVs, HDR oddities)
- Zero-config defaults, optional tuning via environment variables
- Clean user-level systemd services

---

## License

GPL-3.0-or-later. See `LICENSE`.

---

Contributions and PRs welcome.
