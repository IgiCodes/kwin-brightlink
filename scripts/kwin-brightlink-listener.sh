#!/usr/bin/env bash
set -Eeuo pipefail

SYNC_SCRIPT="$HOME/.local/bin/kwin-brightlink/kwin-brightlink-sync.sh"
DEBOUNCE_FILE="/tmp/kwin-brightlink-last-run"
DEBOUNCE_INTERVAL=3

echo "[kwin-brightlink] Watching for Night Light changes..."

dbus-monitor "type='signal',interface='org.freedesktop.DBus.Properties',member='PropertiesChanged',path='/org/kde/KWin/NightLight'" |
  while read -r line; do
    if grep -qE "currentTemperature|enabled|running" <<<"$line"; then
      now=$(date +%s)
      last_run=$(stat -c %Y "$DEBOUNCE_FILE" 2>/dev/null || echo 0)
      if ((now - last_run < DEBOUNCE_INTERVAL)); then
        continue
      fi
      touch "$DEBOUNCE_FILE"
      echo "[kwin-brightlink] Night Light change detected → syncing..."
      systemd-run --user --quiet --unit=kwin-brightlink-sync "$SYNC_SCRIPT"
    fi
  done
