#!/bin/bash
set -e

# Configuration
APP_NAME="VerificationApp"
UNSIGNED_MODE=false
LINKER_SIGNED_MODE=false

# Parse arguments
while [[ "$#" -gt 0 ]]; do
    case $1 in
        --unsigned) UNSIGNED_MODE=true ;;
        --linker-signed) LINKER_SIGNED_MODE=true ;;
        --name) APP_NAME="$2"; shift ;;
        --bundle-id) BUNDLE_ID="$2"; shift ;;
        --sign) SIGN_IDENTITY="$2"; shift ;;
        *) echo "Unknown parameter passed: $1"; exit 1 ;;
    esac
    shift
done

# Default to Ad-hoc signature if not specified
if [ -z "$SIGN_IDENTITY" ]; then
    SIGN_IDENTITY="-"
fi

# Default Bundle ID if not specified (Randomized to avoid Gatekeeper caching)
if [ -z "$BUNDLE_ID" ]; then
    RAND_SUFFIX=$(date +%s)
    BUNDLE_ID="com.example.verification.${RAND_SUFFIX}"
    echo "ℹ️  Using random Bundle ID: ${BUNDLE_ID}"
fi

SRC_DIR="src"
BUILD_DIR="build"
APP_BUNDLE="${BUILD_DIR}/${APP_NAME}.app"
CONTENTS_DIR="${APP_BUNDLE}/Contents"
MACOS_DIR="${CONTENTS_DIR}/MacOS"
RESOURCES_DIR="${CONTENTS_DIR}/Resources"

# cleanup
echo "🧹 Cleaning up previous build for ${APP_NAME}..."
rm -rf "${APP_BUNDLE}"

# Create directories
echo "📂 Creating app bundle structure..."
mkdir -p "${MACOS_DIR}"
mkdir -p "${RESOURCES_DIR}"

# Compile Swift
echo "🔨 Compiling Swift source..."
# Check if swift files exist
if [ ! -f "${SRC_DIR}/main.swift" ]; then
    echo "❌ Error: Source file ${SRC_DIR}/main.swift not found!"
    exit 1
fi

platform_check=$(uname -m)
target_flag=""
if [ "$platform_check" = "arm64" ]; then
   target_flag="-target arm64-apple-macosx11.0"
else
   target_flag="-target x86_64-apple-macosx11.0"
fi

swiftc "${SRC_DIR}/main.swift" -o "${MACOS_DIR}/${APP_NAME}" $target_flag -parse-as-library
chmod +x "${MACOS_DIR}/${APP_NAME}"

# Codesign
if [ "$UNSIGNED_MODE" = true ]; then
    echo "🚫 Removing automatic linker signature (--unsigned mode)..."
    codesign --remove-signature "${MACOS_DIR}/${APP_NAME}"
    # Wait a bit to ensure file system sync
    sleep 1
elif [ "$LINKER_SIGNED_MODE" = true ]; then
    echo "⚠️  Keeping Linker-Signed only (skipping codesign)..."
else
    echo "🔏 Signing with identity: ${SIGN_IDENTITY}..."
    codesign --force --verify --verbose --sign "${SIGN_IDENTITY}" "${APP_BUNDLE}"
fi

# Create Info.plist
echo "📝 Creating Info.plist..."
cat > "${CONTENTS_DIR}/Info.plist" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleExecutable</key>
    <string>${APP_NAME}</string>
    <key>CFBundleIdentifier</key>
    <string>${BUNDLE_ID}</string>
    <key>CFBundleName</key>
    <string>${APP_NAME}</string>
    <key>CFBundlePackageType</key>
    <string>APPL</string>
    <key>CFBundleShortVersionString</key>
    <string>1.0</string>
    <key>CFBundleVersion</key>
    <string>1</string>
    <key>LSMinimumSystemVersion</key>
    <string>11.0</string>
    <key>NSHighResolutionCapable</key>
    <true/>
</dict>
</plist>
EOF

echo "✅ Build Complete!"
echo "👉 App is located at: ${APP_BUNDLE}"
echo "📝 Signature Status:"
# Check and display the application's current signature status
codesign -dv --verbose=4 "${APP_BUNDLE}" 2>&1 | head -n 5
echo "   (You can drag this to WeChat to test transfer issues)"
