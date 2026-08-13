//
//  NowPlayingBehaviorTests.swift
//  QuotaNotchTests
//

import Foundation
import XCTest

final class NowPlayingBehaviorTests: XCTestCase {
    func testFullUpdateProjectsAvailableMetadataAndArtwork() throws {
        let update = try decodeUpdate(
            """
            {
              "payload": {
                "title": "Test title",
                "artist": "Test artist",
                "album": "Test album",
                "artworkData": "YXJ0",
                "playing": true,
                "parentApplicationBundleIdentifier": "com.example.player"
              },
              "diff": false
            }
            """
        )

        let state = NowPlayingStateReducer.reduce(PlaybackState(), with: update)

        XCTAssertTrue(state.hasMedia)
        XCTAssertEqual(state.title, "Test title")
        XCTAssertEqual(state.artist, "Test artist")
        XCTAssertEqual(state.album, "Test album")
        XCTAssertEqual(state.artwork, Data("art".utf8))
        XCTAssertEqual(state.bundleIdentifier, "com.example.player")
        XCTAssertTrue(state.isPlaying)
    }

    func testDiffPreservesMetadataAndArtworkWhileUpdatingPlayback() throws {
        let current = PlaybackState(
            bundleIdentifier: "com.example.player",
            isPlaying: true,
            title: "Test title",
            artist: "Test artist",
            album: "Test album",
            artwork: Data("art".utf8)
        )
        let update = try decodeUpdate(
            """
            {
              "payload": { "playing": false },
              "diff": true
            }
            """
        )

        let state = NowPlayingStateReducer.reduce(current, with: update)

        XCTAssertFalse(state.isPlaying)
        XCTAssertTrue(state.hasMedia, "Paused media remains available while metadata exists")
        XCTAssertEqual(state.title, current.title)
        XCTAssertEqual(state.artist, current.artist)
        XCTAssertEqual(state.artwork, current.artwork)
    }

    func testDiffCanExplicitlyClearMetadataAndArtwork() throws {
        let current = PlaybackState(
            bundleIdentifier: "com.example.player",
            isPlaying: false,
            title: "Test title",
            artist: "Test artist",
            album: "Test album",
            artwork: Data("art".utf8)
        )
        let update = try decodeUpdate(
            """
            {
              "payload": {
                "title": null,
                "artist": null,
                "album": null,
                "artworkData": null,
                "playing": false,
                "parentApplicationBundleIdentifier": null,
                "bundleIdentifier": null
              },
              "diff": true
            }
            """
        )

        let state = NowPlayingStateReducer.reduce(current, with: update)

        XCTAssertFalse(state.hasMedia)
        XCTAssertEqual(state.artist, "")
        XCTAssertEqual(state.album, "")
        XCTAssertNil(state.artwork)
        XCTAssertEqual(state.bundleIdentifier, "")
    }

    func testFullUpdateWithoutMetadataClearsActiveMedia() throws {
        let current = PlaybackState(
            bundleIdentifier: "com.example.player",
            isPlaying: false,
            title: "Test title",
            artist: "Test artist",
            album: "Test album",
            artwork: Data("art".utf8)
        )
        let update = try decodeUpdate(
            """
            {
              "payload": { "playing": false },
              "diff": false
            }
            """
        )

        let state = NowPlayingStateReducer.reduce(current, with: update)

        XCTAssertFalse(state.hasMedia)
        XCTAssertEqual(state.title, "")
        XCTAssertEqual(state.artist, "")
        XCTAssertNil(state.artwork)
        XCTAssertEqual(state.bundleIdentifier, "")
    }

    func testWhitespaceOnlyTitleIsNotActiveMedia() {
        let state = PlaybackState(title: "  \n  ")

        XCTAssertFalse(state.hasMedia)
    }

    func testGenericNowPlayingSupportStartsAtMacOS15Point4() {
        XCTAssertFalse(
            GenericNowPlayingPolicy.isSupported(
                on: OperatingSystemVersion(majorVersion: 15, minorVersion: 3, patchVersion: 9)
            )
        )
        XCTAssertTrue(
            GenericNowPlayingPolicy.isSupported(
                on: OperatingSystemVersion(majorVersion: 15, minorVersion: 4, patchVersion: 0)
            )
        )
        XCTAssertTrue(
            GenericNowPlayingPolicy.isSupported(
                on: OperatingSystemVersion(majorVersion: 16, minorVersion: 0, patchVersion: 0)
            )
        )
    }

    func testGenericNowPlayingRequiresSupportedOSAndAvailableAdapter() {
        let supported = OperatingSystemVersion(majorVersion: 15, minorVersion: 4, patchVersion: 0)

        XCTAssertTrue(
            GenericNowPlayingPolicy.shouldUseGenericNowPlaying(
                on: supported,
                adapterIsAvailable: true
            )
        )
        XCTAssertFalse(
            GenericNowPlayingPolicy.shouldUseGenericNowPlaying(
                on: supported,
                adapterIsAvailable: false
            )
        )
    }

    private func decodeUpdate(_ json: String) throws -> NowPlayingUpdate {
        try JSONDecoder().decode(NowPlayingUpdate.self, from: Data(json.utf8))
    }
}
