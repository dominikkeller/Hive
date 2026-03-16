#!/bin/bash
set -euo pipefail

cd "$(dirname "$0")"

APP_NAME="Hive"
BUNDLE_DIR=".build/${APP_NAME}.app"
CONTENTS="${BUNDLE_DIR}/Contents"
MACOS="${CONTENTS}/MacOS"
RESOURCES="${CONTENTS}/Resources"

echo "Building release binary..."
swift build -c release

echo "Assembling ${APP_NAME}.app bundle..."
rm -rf "${BUNDLE_DIR}"
mkdir -p "${MACOS}" "${RESOURCES}"

cp .build/release/Hive "${MACOS}/Hive"
cp Sources/Resources/Info.plist "${CONTENTS}/Info.plist"

# Install to /Applications
INSTALL_DIR="/Applications/${APP_NAME}.app"
if [ -d "${INSTALL_DIR}" ]; then
    echo "Removing old ${INSTALL_DIR}..."
    rm -rf "${INSTALL_DIR}"
fi
cp -R "${BUNDLE_DIR}" "${INSTALL_DIR}"

echo "Installed to ${INSTALL_DIR}"
echo "You can now open it from Spotlight or the dock."
