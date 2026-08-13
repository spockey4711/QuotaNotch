# Dependencies and runtime capabilities

**Updated:** 2026-08-13

**Applies to:** QuotaNotch after the issue #6 generic Now Playing implementation

This is the committed inventory of every third-party package, copied component, embedded binary, and external runtime integration that remains in the project. `QuotaNotch.xcodeproj/project.xcworkspace/xcshareddata/swiftpm/Package.resolved` is the machine-readable source of truth for resolved Swift package versions.

QuotaNotch does not include an automatic updater, telemetry SDK, analytics SDK, or external crash-reporting service.

## Swift packages

| Dependency | Resolved version | Purpose | License |
| --- | ---: | --- | --- |
| [Defaults](https://github.com/sindresorhus/Defaults) | 9.0.6 | Typed storage and SwiftUI bindings for retained display, hover, and media preferences | MIT |
| [KeyboardShortcuts](https://github.com/sindresorhus/KeyboardShortcuts) | 2.4.0 | Retained global shortcut for opening and closing the notch | MIT |
| [LaunchAtLogin-Modern](https://github.com/sindresorhus/LaunchAtLogin-Modern) | 1.1.0 | The user-controlled Start at login setting | MIT |
| [MacroVisionKit](https://github.com/TheBoredTeam/MacroVisionKit) | 0.2.0 | Detects full-screen media spaces so the retained notch window follows upstream full-screen behavior | MIT |
| [swift-syntax](https://github.com/swiftlang/swift-syntax) | 602.0.0 | Transitive build-time dependency of Defaults macros; it is not used as a runtime service | Apache-2.0 |

The package graph contains no Sparkle, Lottie, Pow, AsyncXPCConnection, SwiftUIIntrospect, or SkyLightWindow product after cleanup.

## Embedded and copied components

| Component | Version | Purpose | License |
| --- | ---: | --- | --- |
| [Boring Notch](https://github.com/TheBoredTeam/boring.notch) | v2.7.3, commit `16b0f11f51c79d42e27c10d77fd9e53c11410fdb` | GPLv3 fork foundation for the retained notch, media, and display implementation | GPL-3.0 |
| [MediaRemoteAdapter](https://github.com/ungive/mediaremote-adapter/tree/v0.7.2) script | v0.7.2 | Checks, streams, and controls generic Now Playing on macOS 15.4 or newer | BSD-3-Clause |
| MediaRemoteAdapter framework | bundle 0.1.0, pinned v0.7.2 artifact | Embedded universal framework loaded by the adapter script | BSD-3-Clause |
| MediaRemoteAdapterTestClient | pinned v0.7.2 artifact | Embedded universal executable used by the adapter health check | BSD-3-Clause |
| DynamicNotchKit-derived code | upstream v2.7.3 snapshot | Notch geometry retained in `NotchShape.swift` | MIT |
| NotchDrop-derived code | upstream v2.7.3 snapshot | Retained window and notch interaction foundations | MIT |
| Parrot-derived code | upstream v2.7.3 snapshot | Private Core Graphics Space declarations retained in `CGSSpace.swift` | MPL-2.0 |

The complete copied-code license texts are retained in [`THIRD_PARTY_LICENSES`](../THIRD_PARTY_LICENSES). The embedded media artifacts are pinned by these SHA-256 checksums:

```text
MediaRemoteAdapter.framework binary  91eb19837ca9f2779e476dc8e67d12bc28331dd557c87a19b0e45463c739c2fc
MediaRemoteAdapterTestClient         f177cc4a7d79ea5d70f330eac6266884527039196215738373ea813034285c2a
mediaremote-adapter.pl               9ac5ed4532ad78431a85dd30e353efeca84391c4b84c760de74399c09cc2f2ca
```

## External and system integrations

| Integration | Version | Purpose | License or terms |
| --- | --- | --- | --- |
| CodexBar CLI | 0.49.2 minimum, optional and separately installed | Future Codex and Claude usage source; no CodexBar binary or source is embedded | MIT |
| Apple Music | Version supplied with macOS 14+ | Retained upstream AppleScript media controller code; not selected by the V1 media-source policy | Apple platform terms; not redistributed |
| Spotify | User-installed version | Retained direct AppleScript media controller | Spotify terms; not redistributed |
| [Pear Desktop YouTube Music API](https://github.com/pear-devs/pear-desktop) | User-installed, not pinned by the inherited v2.7.3 controller | Retained upstream media controller code; not selected by the V1 media-source policy | MIT; not redistributed |
| Apple `MediaRemote.framework` | Version supplied by macOS 15.4+ | Generic Now Playing metadata and commands | Apple platform terms; private API and not Mac App Store compatible |
| Apple `/usr/bin/perl` | Version supplied by macOS 14+ | Runs the fixed-argument MediaRemoteAdapter script | Artistic-1.0 or GPL-1.0-or-later; not redistributed |
| macOS AppKit, SwiftUI, Foundation, Core Graphics, and related frameworks | Version supplied by macOS 14+ | Native application, window, media, and display behavior | Apple SDK and platform terms |

## Permissions and network surface

QuotaNotch V1 is intentionally non-sandboxed for the fixed-argument MediaRemote adapter process, future user-selected CodexBar executable, private media framework, and Apple Music and Spotify Apple Events paths. The app target has no sandbox entitlement file and no updater, camera, calendar, file-bookmark, network-server, or updater Mach-service entitlement.

The remaining Apple Events usage description supports retained media controllers. The Info.plist App Transport Security exception currently permits the inherited localhost HTTP YouTube Music controller. Media artwork can be loaded from the active player's supplied HTTP or HTTPS artwork URL. These paths are media functionality, not telemetry. Provider-limit integration must not add provider network access.

No component sends analytics, telemetry, crash reports, account identities, credentials, or raw provider output.
