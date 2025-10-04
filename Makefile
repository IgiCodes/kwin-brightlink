PREFIX ?= $(HOME)/.local
BIN_DIR = $(PREFIX)/bin/kwin-brightlink
SYSTEMD_DIR = $(HOME)/.config/systemd/user

install:
	@echo "Installing kwin-brightlink..."
	mkdir -p $(BIN_DIR) $(SYSTEMD_DIR)
	cp scripts/kwin-brightlink-sync.sh $(BIN_DIR)/
	cp scripts/kwin-brightlink-listener.sh $(BIN_DIR)/
	chmod +x $(BIN_DIR)/kwin-brightlink-*.sh
	cp systemd/kwin-brightlink-*.service $(SYSTEMD_DIR)/
	systemctl --user daemon-reload
	systemctl --user enable --now kwin-brightlink-listener.service
	@echo "✅ kwin-brightlink installed and running."

uninstall:
	@echo "Removing kwin-brightlink..."
	systemctl --user disable --now kwin-brightlink-listener.service || true
	rm -f $(BIN_DIR)/kwin-brightlink-*.sh
	rm -f $(SYSTEMD_DIR)/kwin-brightlink-*.service
	systemctl --user daemon-reload
	@echo "✅ kwin-brightlink uninstalled."

.PHONY: install uninstall
