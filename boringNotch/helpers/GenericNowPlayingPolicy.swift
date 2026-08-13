//
//  GenericNowPlayingPolicy.swift
//  QuotaNotch
//

import Foundation

enum MediaSourceSelection: Equatable {
    case genericNowPlaying
    case spotifyFallback
    case unavailable
}

@MainActor
final class SpotifyFallbackActivationGate {
    private var approval: Bool?

    func permitsActivation(
        isSpotifyRunning: () -> Bool,
        requestApproval: () async -> Bool
    ) async -> Bool {
        guard isSpotifyRunning() else { return false }
        if approval == nil {
            approval = await requestApproval()
        }
        return approval == true && isSpotifyRunning()
    }
}

enum GenericNowPlayingPolicy {
    static let minimumVersion = OperatingSystemVersion(
        majorVersion: 15,
        minorVersion: 4,
        patchVersion: 0
    )

    static func isSupported(
        on version: OperatingSystemVersion = ProcessInfo.processInfo.operatingSystemVersion
    ) -> Bool {
        guard version.majorVersion == minimumVersion.majorVersion else {
            return version.majorVersion > minimumVersion.majorVersion
        }
        guard version.minorVersion == minimumVersion.minorVersion else {
            return version.minorVersion > minimumVersion.minorVersion
        }
        return version.patchVersion >= minimumVersion.patchVersion
    }

    static func shouldUseGenericNowPlaying(
        on version: OperatingSystemVersion = ProcessInfo.processInfo.operatingSystemVersion,
        adapterIsAvailable: Bool
    ) -> Bool {
        isSupported(on: version) && adapterIsAvailable
    }

    static func selectMediaSource(
        on version: OperatingSystemVersion = ProcessInfo.processInfo.operatingSystemVersion,
        adapterIsAvailable: Bool,
        spotifyIsRunning: Bool
    ) -> MediaSourceSelection {
        if shouldUseGenericNowPlaying(on: version, adapterIsAvailable: adapterIsAvailable) {
            return .genericNowPlaying
        }
        return spotifyIsRunning ? .spotifyFallback : .unavailable
    }
}
