#!/usr/bin/env bash
set -euo pipefail

REPO="https://github.com/IgiCodes/kwin-brightlink.git"
TMP_DIR="$(mktemp -d)"

echo "🌙 Installing kwin-brightlink..."
echo "→ Cloning repository..."

git clone --depth=1 "$REPO" "$TMP_DIR" >/dev/null

cd "$TMP_DIR"

if command -v make >/dev/null 2>&1; then
    make install
else
    echo "⚠️  'make' not found — performing manual install..."
    mkdir -p "$HOME/.local/bin" "$HOME/.config/systemd/user"
    cp scripts/kwin-brightlink-*.sh "$HOME/.local/bin/"
    chmod +x "$HOME/.local/bin/kwin-brightlink-"*.sh
    cp systemd/kwin-brightlink-*.service "$HOME/.config/systemd/user/"
    systemctl --user daemon-reload
    systemctl --user enable --now kwin-brightlink-listener.service
    echo "✅ kwin-brightlink installed and running."
fi

cd ~
rm -rf "$TMP_DIR"

echo "🎉 Done! kwin-brightlink is now active."
echo "To verify: run → systemctl --user status kwin-brightlink-listener.service"
