#!/usr/bin/env bash
set -euo pipefail

REPO="https://github.com/IgiCodes/kwin-brightlink.git"
TMP_DIR="$(mktemp -d)"
BIN_DIR="$HOME/.local/bin/kwin-brightlink"
SYSTEMD_DIR="$HOME/.config/systemd/user"

echo "🌙 Installing kwin-brightlink..."
echo "→ Cloning repository..."
git clone --depth=1 "$REPO" "$TMP_DIR" >/dev/null 2>&1

cd "$TMP_DIR"

if command -v make >/dev/null 2>&1; then
    echo "🛠  Using Makefile install..."
    make install
else
    echo "⚠️  'make' not found — performing manual install..."
    mkdir -p "$BIN_DIR" "$SYSTEMD_DIR"
    cp scripts/kwin-brightlink-*.sh "$BIN_DIR/"
    chmod +x "$BIN_DIR"/kwin-brightlink-*.sh
    cp systemd/kwin-brightlink-*.service "$SYSTEMD_DIR/"
    systemctl --user daemon-reload
    systemctl --user enable --now kwin-brightlink-listener.service
    echo "✅ kwin-brightlink installed and running."
fi

cd ~
rm -rf "$TMP_DIR"

echo "🎉 Done! kwin-brightlink is now active."
echo "👉 To verify status:"
echo "   systemctl --user status kwin-brightlink-listener.service"
