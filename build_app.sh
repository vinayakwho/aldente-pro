#!/bin/bash
set -e

APP_NAME="AlDente Pro"
BUNDLE_DIR="build/${APP_NAME}.app"
CONTENTS_DIR="${BUNDLE_DIR}/Contents"
MACOS_DIR="${CONTENTS_DIR}/MacOS"
RESOURCES_DIR="${CONTENTS_DIR}/Resources"

echo "Building AlDente Pro release binary..."
swift build -c release

echo "Creating macOS application bundle..."
mkdir -p "${MACOS_DIR}" "${RESOURCES_DIR}"

cp ".build/release/AlDenteApp" "${MACOS_DIR}/AlDenteApp"
cp ".build/release/aldentectl" "${MACOS_DIR}/aldentectl"

# Copy App Icon if available
if [ -f "AppIcon.icns" ]; then
    cp "AppIcon.icns" "${RESOURCES_DIR}/AppIcon.icns"
fi

# Create Info.plist
cat <<EOF > "${CONTENTS_DIR}/Info.plist"
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleExecutable</key>
    <string>AlDenteApp</string>
    <key>CFBundleIdentifier</key>
    <string>com.apphousekitchen.aldentepro</string>
    <key>CFBundleName</key>
    <string>AlDente Pro</string>
    <key>CFBundleIconFile</key>
    <string>AppIcon</string>
    <key>CFBundlePackageType</key>
    <string>APPL</string>
    <key>CFBundleShortVersionString</key>
    <string>1.28</string>
    <key>CFBundleVersion</key>
    <string>1</string>
    <key>LSMinimumSystemVersion</key>
    <string>13.0</string>
    <key>NSHighResolutionCapable</key>
    <true/>
    <key>NSSupportsAutomaticGraphicsSwitching</key>
    <true/>
    <key>LSUIElement</key>
    <false/>
</dict>
</plist>
EOF

echo "✓ Application bundle created at ${BUNDLE_DIR}"

# Install to /Applications
echo "Installing AlDente Pro to /Applications..."
rm -rf "/Applications/${APP_NAME}.app" 2>/dev/null || true
cp -R "${BUNDLE_DIR}" "/Applications/${APP_NAME}.app"

# Refresh LaunchServices database
/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister -f "/Applications/${APP_NAME}.app" 2>/dev/null || true

echo "✓ AlDente Pro successfully installed in /Applications!"
