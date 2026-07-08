#!/bin/bash
set -e

cd "$(dirname "$0")/.."

echo "Building TimeSpent (Debug)..."
xcodebuild -project TimeSpent.xcodeproj -scheme TimeSpent \
  -configuration Debug build

echo "Build succeeded."
