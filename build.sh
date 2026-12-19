#!/bin/zsh
# ButtAlarm: build + install + login-da avtomatik işə düşmə
set -e
cd "$(dirname "$0")"

APP="$HOME/Applications/ButtAlarm.app"
LABEL="com.buttalarm.reminder"
PLIST="$HOME/Library/LaunchAgents/$LABEL.plist"

echo "→ Kompilyasiya…"
rm -rf build && mkdir -p build/ButtAlarm.app/Contents/{MacOS,Resources}
swiftc -O -swift-version 5 -framework Cocoa -framework WebKit main.swift Toast.swift -o build/ButtAlarm.app/Contents/MacOS/ButtAlarm
cp Resources/overlay.html build/ButtAlarm.app/Contents/Resources/

cat > build/ButtAlarm.app/Contents/Info.plist <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
  <key>CFBundleName</key><string>ButtAlarm</string>
  <key>CFBundleIdentifier</key><string>$LABEL</string>
  <key>CFBundleExecutable</key><string>ButtAlarm</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleShortVersionString</key><string>1.0</string>
  <key>LSMinimumSystemVersion</key><string>12.0</string>
  <key>LSUIElement</key><true/>
  <key>NSHighResolutionCapable</key><true/>
</dict></plist>
EOF
codesign --force --deep -s - build/ButtAlarm.app

echo "→ Quraşdırılır: $APP"
launchctl bootout "gui/$(id -u)/$LABEL" 2>/dev/null || true
pkill -x ButtAlarm 2>/dev/null || true
mkdir -p "$HOME/Applications"
rm -rf "$APP" && cp -R build/ButtAlarm.app "$APP"

cat > "$PLIST" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
  <key>Label</key><string>$LABEL</string>
  <key>ProgramArguments</key><array><string>$APP/Contents/MacOS/ButtAlarm</string></array>
  <key>RunAtLoad</key><true/>
  <key>KeepAlive</key><dict><key>SuccessfulExit</key><false/></dict>
  <key>ProcessType</key><string>Interactive</string>
</dict></plist>
EOF
launchctl bootstrap "gui/$(id -u)" "$PLIST"
echo "✓ Hazırdır. Menyu panelində 🦴 işarəsinə bax."
