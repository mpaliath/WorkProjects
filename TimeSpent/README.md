# Where Did My Time Go

A macOS menu bar app for tracking how you spend your time.

- **Bundle ID:** `com.timespent.app`
- **Team ID:** `U4J6FD52VY`
- **Minimum macOS:** 13.0
- **Category:** Productivity

## Requirements

- Xcode 15.4+
- Apple Developer account with "Apple Distribution" certificate
- App created in [App Store Connect](https://appstoreconnect.apple.com) under "Where Did My Time Go"

## Building

```bash
./scripts/build.sh
```

## Publishing a New Version

### 1. Update the marketing version

```bash
./scripts/bump-version.sh 1.2
```

The build number (`CFBundleVersion`) is incremented automatically on every Release/Archive build.

### 2. Archive

```bash
./scripts/archive.sh
```

Or in Xcode: **Product → Archive**

### 3. Upload to App Store Connect

```bash
./scripts/upload.sh
```

Or in Xcode: **Window → Organizer** → select archive → **Distribute App** → **App Store Connect** → **Upload**

### 4. Submit for TestFlight / Review

1. Go to [App Store Connect](https://appstoreconnect.apple.com)
2. Select **Where Did My Time Go**
3. The new build should appear under **TestFlight** after processing (~5-15 min)
4. Add release notes and submit for review, or distribute to testers via TestFlight

## Scripts

| Script | Purpose |
|--------|---------|
| `scripts/build.sh` | Debug build |
| `scripts/archive.sh` | Create a Release archive |
| `scripts/upload.sh` | Upload archive to App Store Connect |
| `scripts/bump-version.sh <version>` | Set the marketing version (e.g. `1.2`) |
| `scripts/clearDebugCoreData.sh` | Clear local Core Data for debugging |

### Notes

- The build number auto-increments on Release builds via a shell script build phase ("Increment Build Number")
- Each upload to App Store Connect requires a unique build number — this is handled automatically
- If you need to reset the build number, edit `CFBundleVersion` in `TimeSpent/Info.plist`
