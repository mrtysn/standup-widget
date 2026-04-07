#!/bin/bash
# DESC: Bundle StandupWidget into a macOS .app and install launchd schedule
set -euo pipefail

APP_NAME="Standup"
BUNDLE_ID="com.mert.standup-widget"
APP_DIR="$HOME/Applications/${APP_NAME}.app"
CONTENTS="$APP_DIR/Contents"
MACOS="$CONTENTS/MacOS"
PLIST_LABEL="com.mert.standup-generate"
PLIST_PATH="$HOME/Library/LaunchAgents/${PLIST_LABEL}.plist"
CLAUDE_PATH="$HOME/.local/bin/claude"
WORK_DIR="$HOME/dev/cypher-backend-core"

# Build release
echo "Building..."
swift build -c release 2>&1

# Create bundle structure
rm -rf "$APP_DIR"
mkdir -p "$MACOS" "$CONTENTS/Resources"

# Copy binary and icon
cp .build/release/StandupWidget "$MACOS/StandupWidget"
cp AppIcon.icns "$CONTENTS/Resources/AppIcon.icns"

# Create Info.plist
cat > "$CONTENTS/Info.plist" << 'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleIdentifier</key>
    <string>com.mert.standup-widget</string>
    <key>CFBundleName</key>
    <string>Standup</string>
    <key>CFBundleDisplayName</key>
    <string>Standup</string>
    <key>CFBundleExecutable</key>
    <string>StandupWidget</string>
    <key>CFBundleIconFile</key>
    <string>AppIcon</string>
    <key>CFBundleVersion</key>
    <string>1.0</string>
    <key>CFBundleShortVersionString</key>
    <string>1.0</string>
    <key>CFBundlePackageType</key>
    <string>APPL</string>
    <key>LSUIElement</key>
    <true/>
    <key>NSHighResolutionCapable</key>
    <true/>
</dict>
</plist>
PLIST

echo "Bundled to: $APP_DIR"

# Install launchd plist for daily standup generation
if [[ "${1:-}" == "--with-launchd" ]]; then
    # Unload existing if present
    launchctl list "$PLIST_LABEL" &>/dev/null && launchctl unload "$PLIST_PATH" 2>/dev/null || true

    cat > "$PLIST_PATH" << LAUNCHD
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>Label</key>
    <string>${PLIST_LABEL}</string>
    <key>ProgramArguments</key>
    <array>
        <string>${CLAUDE_PATH}</string>
        <string>-p</string>
        <string>--allowedTools</string>
        <string>Bash,Write</string>
        <string>/standup</string>
    </array>
    <key>WorkingDirectory</key>
    <string>${WORK_DIR}</string>
    <key>StartCalendarInterval</key>
    <dict>
        <key>Hour</key>
        <integer>8</integer>
        <key>Minute</key>
        <integer>57</integer>
    </dict>
    <key>StandardOutPath</key>
    <string>${HOME}/.local-logs/standup-generate.log</string>
    <key>StandardErrorPath</key>
    <string>${HOME}/.local-logs/standup-generate.log</string>
</dict>
</plist>
LAUNCHD

    mkdir -p "$HOME/.local-logs"
    launchctl load "$PLIST_PATH"
    echo "launchd schedule installed: daily at 08:57"
    echo "  Plist: $PLIST_PATH"
    echo "  Log:   ~/.local-logs/standup-generate.log"
else
    echo ""
    echo "Tip: run './bundle.sh --with-launchd' to install daily standup generation schedule"
fi
