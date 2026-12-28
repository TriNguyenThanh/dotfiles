# Dynamic Island — panel plasmoid + headless collector
PREFIX      ?= $(HOME)/.local
PLUGIN_ID   ?= com.arvin.dynamicisland
SRC         := dynamic-island
SHARE_DIR   ?= $(PREFIX)/share/plasma-dynamic-island
BIN_DIR     ?= $(PREFIX)/bin
SYSTEMD_USER_DIR ?= $(HOME)/.config/systemd/user
AUTOSTART_DIR    ?= $(HOME)/.config/autostart
SERVICE_NAME     := plasma-dynamic-island-collector.service

.PHONY: install uninstall plasma check test optimize-theme restore-theme theme-status

test:
	node tests/run.js

check:
	@command -v kpackagetool6 >/dev/null || { \
		echo "error: kpackagetool6 not found. On Arch/Manjaro install plasma-workspace / plasma-desktop."; \
		exit 1; \
	}
	@command -v python3 >/dev/null || { \
		echo "error: python3 not found. On Arch/Manjaro: pacman -S python"; \
		exit 1; \
	}
	@command -v plasmashell >/dev/null || { \
		echo "error: plasmashell not found. Install KDE Plasma 6 first."; \
		exit 1; \
	}
	@echo "Dependencies OK (kpackagetool6, python3, plasmashell)"

install: check
	@if kpackagetool6 -t Plasma/Applet -l 2>/dev/null | grep -qx '$(PLUGIN_ID)'; then \
		kpackagetool6 -t Plasma/Applet -u "$(CURDIR)/$(SRC)"; \
	else \
		kpackagetool6 -t Plasma/Applet -i "$(CURDIR)/$(SRC)"; \
	fi
	mkdir -p "$(SHARE_DIR)/scripts" "$(SHARE_DIR)/data" "$(BIN_DIR)"
	# v1.3 collector only — the legacy collector is not shipped
	install -m 755 scripts/di-v13-collector.sh "$(SHARE_DIR)/scripts/di-v13-collector.sh"
	install -m 644 scripts/di-system-metrics.py "$(SHARE_DIR)/scripts/di-system-metrics.py"
	install -m 755 scripts/di-theme-optimize.py "$(SHARE_DIR)/scripts/di-theme-optimize.py"
	install -m 644 data/theme-optimize.conf "$(SHARE_DIR)/data/theme-optimize.conf"
	install -m 755 scripts/di-activate-pid.sh "$(BIN_DIR)/di-activate-pid.sh"
	@# Seed the greeting-name env file; never clobber an existing user-edited copy
	@if [ -f .env ] && [ ! -f "$(HOME)/.config/dynamic-island.env" ]; then \
		install -m 644 .env "$(HOME)/.config/dynamic-island.env"; \
	fi
	@# Stop existing systemd service or legacy nohup collector before upgrading
	@if command -v systemctl >/dev/null 2>&1 && systemctl --user show-environment >/dev/null 2>&1; then \
		systemctl --user stop "$(SERVICE_NAME)" 2>/dev/null || true; \
	fi
	@if [ -f "$(SHARE_DIR)/collector.pid" ]; then \
		kill "$$(cat "$(SHARE_DIR)/collector.pid")" 2>/dev/null || true; \
		rm -f "$(SHARE_DIR)/collector.pid"; \
	fi
	@ps -eo pid=,args= | awk '/\/plasma-dynamic-island\/scripts\/di-v13-collector\.sh($$| )/ {print $$1}' | while read -r pid; do kill "$$pid" 2>/dev/null || true; done
	@sleep 0.2
	@if command -v systemctl >/dev/null 2>&1 && systemctl --user show-environment >/dev/null 2>&1; then \
		mkdir -p "$(SYSTEMD_USER_DIR)"; \
		sed 's|@SHARE_DIR@|$(SHARE_DIR)|g' "data/$(SERVICE_NAME)" > "$(SYSTEMD_USER_DIR)/$(SERVICE_NAME)"; \
		chmod 644 "$(SYSTEMD_USER_DIR)/$(SERVICE_NAME)"; \
		rm -f "$(AUTOSTART_DIR)/plasma-dynamic-island-collector.desktop"; \
		systemctl --user daemon-reload; \
		systemctl --user enable "$(SERVICE_NAME)"; \
		systemctl --user restart "$(SERVICE_NAME)"; \
		echo "Systemd user service: $(SYSTEMD_USER_DIR)/$(SERVICE_NAME)"; \
	else \
		mkdir -p "$(AUTOSTART_DIR)"; \
		sed 's|@SHARE_DIR@|$(SHARE_DIR)|g' data/plasma-dynamic-island-autostart.desktop > "$(AUTOSTART_DIR)/plasma-dynamic-island-collector.desktop"; \
		chmod 644 "$(AUTOSTART_DIR)/plasma-dynamic-island-collector.desktop"; \
		nohup "$(SHARE_DIR)/scripts/di-v13-collector.sh" >/tmp/di-v13-collector.log 2>&1 </dev/null & echo $$! > "$(SHARE_DIR)/collector.pid"; \
		echo "Autostart: $(AUTOSTART_DIR)/plasma-dynamic-island-collector.desktop"; \
	fi
	@# Soft reload — do not fail install if plasmashell replace is denied
	@plasmashell --replace >/dev/null 2>&1 </dev/null & \
		echo "Installed $(PLUGIN_ID)"; \
		echo ""; \
		echo "Add to panel: right-click panel → Add Widgets → search \"Dynamic Island\""; \
		echo "Collector log: /tmp/di-v13-collector.log"

uninstall:
	@command -v kpackagetool6 >/dev/null && kpackagetool6 -t Plasma/Applet -r "$(PLUGIN_ID)" 2>/dev/null || true
	@if command -v systemctl >/dev/null 2>&1 && systemctl --user show-environment >/dev/null 2>&1; then \
		systemctl --user disable --now "$(SERVICE_NAME)" 2>/dev/null || true; \
		rm -f "$(SYSTEMD_USER_DIR)/$(SERVICE_NAME)"; \
		systemctl --user daemon-reload 2>/dev/null || true; \
	else \
		rm -f "$(SYSTEMD_USER_DIR)/$(SERVICE_NAME)"; \
	fi
	@if [ -f "$(SHARE_DIR)/collector.pid" ]; then kill "$$(cat "$(SHARE_DIR)/collector.pid")" 2>/dev/null || true; fi
	@ps -eo pid=,args= | awk '/\/plasma-dynamic-island\/scripts\/di-v13-collector\.sh($$| )/ {print $$1}' | while read -r pid; do kill "$$pid" 2>/dev/null || true; done
	rm -rf "$(SHARE_DIR)"
	rm -f "$(BIN_DIR)/di-activate-pid.sh"
	rm -f "$(AUTOSTART_DIR)/plasma-dynamic-island-collector.desktop"
	@plasmashell --replace >/dev/null 2>&1 </dev/null & \
		echo "Removed $(PLUGIN_ID), collector scripts, and startup entry"

plasma:
	@plasmashell --replace >/dev/null 2>&1 </dev/null &
	@echo "plasmashell reload requested"

optimize-theme:
	python3 scripts/di-theme-optimize.py --apply

restore-theme:
	python3 scripts/di-theme-optimize.py --restore

theme-status:
	python3 scripts/di-theme-optimize.py --status
