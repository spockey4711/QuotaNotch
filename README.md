<p align="center">
  <img src="boringNotch/Assets.xcassets/AppIcon.appiconset/QuotaNotch-128@2x.png" width="128" height="128" alt="QuotaNotch icon">
</p>

<h1 align="center">QuotaNotch</h1>

<p align="center">
  Native media controls and Codex and Claude usage limits in the macOS notch.
</p>

> [!IMPORTANT]
> QuotaNotch is under active development. The imported Boring Notch media and display foundation builds, while the reduced V1 feature set and AI provider integration are still being implemented.

## Overview

QuotaNotch is a native macOS 14+ utility that combines compact media controls with Codex and Claude usage limits. It supports MacBooks with a physical notch as well as Macs and external displays without one.

The application is designed to remain useful for media controls when the optional CodexBar CLI is not installed. It does not implement provider authentication, access provider credentials, or make its own provider network requests.

The complete product requirements are documented in [`PRD.md`](PRD.md). The pinned upstream and integration contracts are documented in [`docs/technical-baseline.md`](docs/technical-baseline.md), and the current dependency, license, and runtime-capability inventory is in [`docs/dependencies.md`](docs/dependencies.md).

## Requirements

- macOS 14 Sonoma or newer
- Xcode with the macOS 14 SDK or newer
- Apple Silicon or Intel Mac
- CodexBar 0.49.2 or newer for AI usage data once provider integration is available

## Build from source

1. Clone the repository with its full history:

   ```bash
   git clone https://github.com/spockey4711/QuotaNotch.git
   cd QuotaNotch
   ```

2. Resolve Swift package dependencies:

   ```bash
   xcodebuild -resolvePackageDependencies -project QuotaNotch.xcodeproj
   ```

3. Build the application:

   ```bash
   xcodebuild \
     -project QuotaNotch.xcodeproj \
     -scheme QuotaNotch \
     -configuration Debug \
     -destination 'platform=macOS' \
     CODE_SIGNING_ALLOWED=NO \
     build
   ```

Run the focused unit tests with:

```bash
xcodebuild \
  -project QuotaNotch.xcodeproj \
  -scheme QuotaNotchTests \
  -destination 'platform=macOS' \
  CODE_SIGNING_ALLOWED=NO \
  test
```

For local development and launch, open `QuotaNotch.xcodeproj` in Xcode and select the `QuotaNotch` scheme. Configure your own development signing team if macOS permissions require a signed build.

## Generic Now Playing and distribution

On macOS 15.4 or newer, QuotaNotch uses the bundled MediaRemoteAdapter and Apple's private `MediaRemote.framework` to read and control the system-wide Now Playing source. The private API is not covered by Apple's public compatibility guarantees and can stop working after a macOS update. Release validation must therefore include the oldest supported macOS version after media integration or operating-system changes.

This private-framework path is not compatible with Mac App Store distribution. QuotaNotch V1 is intentionally distributed outside the Mac App Store and is not sandboxed. The fixed-argument adapter process and its embedded framework are local media integrations only; they do not add telemetry, provider network access, credential access, or an automatic updater. See [`docs/technical-baseline.md`](docs/technical-baseline.md) and [`docs/dependencies.md`](docs/dependencies.md) for the pinned artifacts, checksums, license, process behavior, and complete sandbox rationale.

## Upstream and attribution

QuotaNotch is a GPLv3 fork of [TheBoredTeam/boring.notch](https://github.com/TheBoredTeam/boring.notch). The repository retains the complete upstream Git history and pins Boring Notch v2.7.3 at commit [`16b0f11`](https://github.com/TheBoredTeam/boring.notch/commit/16b0f11f51c79d42e27c10d77fd9e53c11410fdb) as its implementation baseline.

The original GPLv3 terms remain in [`LICENSE`](LICENSE). Required notices for retained and inherited third-party work remain in [`THIRD_PARTY_LICENSES`](THIRD_PARTY_LICENSES).
