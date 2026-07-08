#!/bin/bash
set -e

cd "$(dirname "$0")/.."

ARCHIVE_PATH="./TimeSpent.xcarchive"
EXPORT_PATH="./export"

if [ ! -d "$ARCHIVE_PATH" ]; then
  echo "Error: No archive found at $ARCHIVE_PATH"
  echo "Run ./scripts/archive.sh first."
  exit 1
fi

echo "Uploading to App Store Connect..."
xcodebuild -exportArchive \
  -archivePath "$ARCHIVE_PATH" \
  -exportOptionsPlist ExportOptions.plist \
  -exportPath "$EXPORT_PATH"

echo "Upload complete. Check App Store Connect for processing status."
