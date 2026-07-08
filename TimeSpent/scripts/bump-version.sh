#!/bin/bash
set -e

cd "$(dirname "$0")/.."

PLIST="TimeSpent/Info.plist"
NEW_VERSION="$1"

if [ -z "$NEW_VERSION" ]; then
  CURRENT=$(/usr/libexec/PlistBuddy -c "Print :CFBundleShortVersionString" "$PLIST")
  echo "Current marketing version: $CURRENT"
  echo "Usage: ./scripts/bump-version.sh <new_version>"
  echo "Example: ./scripts/bump-version.sh 1.2"
  exit 1
fi

/usr/libexec/PlistBuddy -c "Set :CFBundleShortVersionString $NEW_VERSION" "$PLIST"
echo "Marketing version set to $NEW_VERSION"
