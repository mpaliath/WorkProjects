#!/bin/bash
set -e

cd "$(dirname "$0")/.."

ARCHIVE_PATH="./TimeSpent.xcarchive"

echo "Archiving TimeSpent (Release)..."
xcodebuild -project TimeSpent.xcodeproj -scheme TimeSpent \
  -configuration Release archive \
  -archivePath "$ARCHIVE_PATH"

echo "Archive created at $ARCHIVE_PATH"
