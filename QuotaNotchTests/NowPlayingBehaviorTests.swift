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
                "bundleIdentifier": "com.example.player.session",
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
            hasMedia: true,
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
            hasMedia: true,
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
            hasMedia: true,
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

    func testPresentationSentinelsCannotMarkMediaAvailable() {
        let state = PlaybackState(
            hasMedia: false,
            title: "Not Playing",
            artist: "Unknown"
        )

        XCTAssertFalse(state.hasMedia)
    }

    func testAvailabilityIsIndependentOfPresentationTitle() {
        let state = PlaybackState(
            hasMedia: true,
            bundleIdentifier: "com.example.player",
            isPlaying: false,
            title: ""
        )

        XCTAssertTrue(state.hasMedia)
    }

    func testControlCommandsDispatchThroughAdapterProcess() async {
        let processRunner = RecordingMediaRemoteProcessRunner()
        let sender = MediaRemoteCommandSender(
            executableURL: URL(fileURLWithPath: "/usr/bin/perl"),
            scriptURL: URL(fileURLWithPath: "/app/mediaremote-adapter.pl"),
            frameworkURL: URL(fileURLWithPath: "/app/MediaRemoteAdapter.framework"),
            processRunner: processRunner
        )

        await sender.send(.previous)
        await sender.send(.togglePlayPause)
        await sender.send(.next)

        let invocations = await processRunner.recordedInvocations()
        XCTAssertEqual(
            invocations,
            [
                invocation(commandID: 5),
                invocation(commandID: 2),
                invocation(commandID: 4),
            ]
        )
    }

    func testStaleSpotifyArtworkCannotRestoreClearedMedia() {
        let activeState = PlaybackState(
            hasMedia: true,
            bundleIdentifier: "com.spotify.client",
            isPlaying: true,
            title: "First track",
            artist: "Artist",
            album: "Album"
        )
        let request = SpotifyArtworkKey(
            state: activeState,
            artworkURL: "https://example.com/first.jpg"
        )!
        let clearedState = PlaybackState(
            hasMedia: false,
            bundleIdentifier: "com.spotify.client",
            title: "Unknown",
            artist: "Unknown",
            album: "Unknown"
        )

        let state = SpotifyArtworkStateReducer.applying(
            Data("stale artwork".utf8),
            requestedFor: request,
            currentKey: nil,
            to: clearedState
        )

        XCTAssertEqual(state, clearedState)
        XCTAssertFalse(state.hasMedia)
        XCTAssertNil(state.artwork)
    }

    func testSpotifyArtworkAppliesOnlyToMatchingTrackAndURL() {
        let state = PlaybackState(
            hasMedia: true,
            bundleIdentifier: "com.spotify.client",
            isPlaying: false,
            title: "Current track",
            artist: "Artist",
            album: "Album"
        )
        let currentKey = SpotifyArtworkKey(
            state: state,
            artworkURL: "https://example.com/current.jpg"
        )!
        let staleKey = SpotifyArtworkKey(
            state: state,
            artworkURL: "https://example.com/stale.jpg"
        )!

        let rejectedState = SpotifyArtworkStateReducer.applying(
            Data("stale artwork".utf8),
            requestedFor: staleKey,
            currentKey: currentKey,
            to: state
        )
        let acceptedState = SpotifyArtworkStateReducer.applying(
            Data("current artwork".utf8),
            requestedFor: currentKey,
            currentKey: currentKey,
            to: state
        )

        XCTAssertNil(rejectedState.artwork)
        XCTAssertEqual(acceptedState.artwork, Data("current artwork".utf8))
    }

    func testMediaRefreshGateRejectsOlderResultAfterNewerRefreshBegins() {
        var refreshGate = LatestMediaRefreshGate()
        let olderRefresh = refreshGate.begin()
        let latestRefresh = refreshGate.begin()
        let activeState = PlaybackState(
            hasMedia: true,
            bundleIdentifier: "com.spotify.client",
            isPlaying: true,
            title: "Old track"
        )
        let clearedState = PlaybackState(
            hasMedia: false,
            bundleIdentifier: "com.spotify.client",
            title: "Unknown"
        )

        XCTAssertEqual(refreshGate.accept(clearedState, from: latestRefresh), clearedState)
        XCTAssertNil(refreshGate.accept(activeState, from: olderRefresh))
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

    private func invocation(commandID: Int) -> MediaRemoteProcessInvocation {
        MediaRemoteProcessInvocation(
            executableURL: URL(fileURLWithPath: "/usr/bin/perl"),
            arguments: [
                "/app/mediaremote-adapter.pl",
                "/app/MediaRemoteAdapter.framework",
                "send",
                String(commandID),
            ]
        )
    }
}

private actor RecordingMediaRemoteProcessRunner: MediaRemoteProcessRunning {
    private var invocations: [MediaRemoteProcessInvocation] = []

    func run(_ invocation: MediaRemoteProcessInvocation) {
        invocations.append(invocation)
    }

    func recordedInvocations() -> [MediaRemoteProcessInvocation] {
        invocations
    }
}
