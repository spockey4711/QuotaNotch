//
//  GenericNowPlayingPolicy.swift
//  QuotaNotch
//

import Foundation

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
}
