#!/bin/zsh
set -euo pipefail
setopt null_glob

ROOT_DIR="$(cd "$(dirname "$0")/../.." && pwd)"
INSTALL_ROOT="$HOME/Library/Application Support/dev.spokencontent.bridge"
BIN_DIR="$INSTALL_ROOT/bin"
LOG_DIR="$INSTALL_ROOT/logs"
CONFIG_PATH="$INSTALL_ROOT/config.json"
PLIST_PATH="$HOME/Library/LaunchAgents/dev.spokencontent.bridge.launcher.plist"
PLUGIN_PATH="$ROOT_DIR/examples/bob/SpokenContentBridge.bobplugin"
INSTALLED_PLUGIN_DIR="$HOME/Library/Application Support/com.ripperhe.Bob/VirtualSandbox/Documents/InstalledPlugin/dev.spokencontent.bridge.bob-example"
BOB_AUDIO_CACHE_DIR="$HOME/Library/Application Support/com.ripperhe.Bob/VirtualSandbox/Library/Caches/AudioCaches"

mkdir -p "$BIN_DIR" "$LOG_DIR" "$HOME/Library/LaunchAgents"
: > "$LOG_DIR/helper.stdout.log"
: > "$LOG_DIR/helper.stderr.log"
: > "$LOG_DIR/launcher.stdout.log"
: > "$LOG_DIR/launcher.stderr.log"

printf '{\n  "engine": "spoken-content"\n}\n' > "$CONFIG_PATH"

cd "$ROOT_DIR"
swift build -c release

cp ".build/release/spoken-content-bridge-helper" "$BIN_DIR/spoken-content-bridge-helper"
cp ".build/release/spoken-content-bridge-launcher" "$BIN_DIR/spoken-content-bridge-launcher"
chmod +x "$BIN_DIR/spoken-content-bridge-helper" "$BIN_DIR/spoken-content-bridge-launcher"

pkill -x spoken-content-bridge-helper 2>/dev/null || true
rm -f "$INSTALL_ROOT/state.json"
rm -f "$BOB_AUDIO_CACHE_DIR"/*.mp3 2>/dev/null || true

mkdir -p "$INSTALLED_PLUGIN_DIR"
rsync -a --delete "$PLUGIN_PATH"/ "$INSTALLED_PLUGIN_DIR"/

cat > "$PLIST_PATH" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>Label</key>
  <string>dev.spokencontent.bridge.launcher</string>
  <key>LimitLoadToSessionType</key>
  <string>Aqua</string>
  <key>ProgramArguments</key>
  <array>
    <string>$BIN_DIR/spoken-content-bridge-launcher</string>
  </array>
  <key>RunAtLoad</key>
  <true/>
  <key>KeepAlive</key>
  <true/>
  <key>StandardOutPath</key>
  <string>$LOG_DIR/launcher.stdout.log</string>
  <key>StandardErrorPath</key>
  <string>$LOG_DIR/launcher.stderr.log</string>
</dict>
</plist>
PLIST

launchctl bootout "gui/$(id -u)" "$PLIST_PATH" >/dev/null 2>&1 || true
launchctl bootstrap "gui/$(id -u)" "$PLIST_PATH"
launchctl kickstart -k "gui/$(id -u)/dev.spokencontent.bridge.launcher"

echo "Installed binaries to: $BIN_DIR"
echo "Installed LaunchAgent: $PLIST_PATH"
echo "Installed Bob example plugin to: $INSTALLED_PLUGIN_DIR"
echo "Restart Bob if it was already open."
