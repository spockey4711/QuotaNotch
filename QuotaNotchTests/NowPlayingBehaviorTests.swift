//
//  NowPlayingBehaviorTests.swift
//  QuotaNotchTests
//

import Darwin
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
                "processIdentifier": 42,
                "bundleIdentifier": "com.example.player.session",
                "parentApplicationBundleIdentifier": "com.example.player"
              },
              "diff": false
            }
            """
        )

        var reducer = NowPlayingStateReducer()
        let state = reducer.reduce(with: update)

        XCTAssertTrue(state.hasMedia)
        XCTAssertEqual(state.title, "Test title")
        XCTAssertEqual(state.artist, "Test artist")
        XCTAssertEqual(state.album, "Test album")
        XCTAssertEqual(state.artwork, Data("art".utf8))
        XCTAssertEqual(state.bundleIdentifier, "com.example.player")
        XCTAssertTrue(state.isPlaying)
    }

    func testDiffPreservesMetadataAndArtworkWhileUpdatingPlayback() throws {
        var reducer = NowPlayingStateReducer()
        let current = reducer.reduce(
            with: try decodeUpdate(
                """
                {
                  "payload": {
                    "processIdentifier": 42,
                    "title": "Test title",
                    "artist": "Test artist",
                    "album": "Test album",
                    "artworkData": "YXJ0",
                    "playing": true,
                    "bundleIdentifier": "com.example.player"
                  },
                  "diff": false
                }
                """
            )
        )
        let update = try decodeUpdate(
            """
            {
              "payload": { "playing": false },
              "diff": true
            }
            """
        )

        let state = reducer.reduce(with: update)

        XCTAssertFalse(state.isPlaying)
        XCTAssertTrue(state.hasMedia, "Paused media remains available while metadata exists")
        XCTAssertEqual(state.title, current.title)
        XCTAssertEqual(state.artist, current.artist)
        XCTAssertEqual(state.artwork, current.artwork)
    }

    func testDiffCanExplicitlyClearMetadataAndArtwork() throws {
        var reducer = NowPlayingStateReducer()
        _ = reducer.reduce(
            with: try decodeUpdate(
                """
                {
                  "payload": {
                    "processIdentifier": 42,
                    "title": "Test title",
                    "artist": "Test artist",
                    "album": "Test album",
                    "artworkData": "YXJ0",
                    "playing": false,
                    "bundleIdentifier": "com.example.player"
                  },
                  "diff": false
                }
                """
            )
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
                "processIdentifier": null,
                "parentApplicationBundleIdentifier": null,
                "bundleIdentifier": null
              },
              "diff": true
            }
            """
        )

        let state = reducer.reduce(with: update)

        XCTAssertFalse(state.hasMedia)
        XCTAssertEqual(state.artist, "")
        XCTAssertEqual(state.album, "")
        XCTAssertNil(state.artwork)
        XCTAssertEqual(state.bundleIdentifier, "")
    }

    func testFullUpdateWithoutMetadataClearsActiveMedia() throws {
        var reducer = NowPlayingStateReducer()
        _ = reducer.reduce(
            with: try decodeUpdate(
                """
                {
                  "payload": {
                    "processIdentifier": 42,
                    "title": "Test title",
                    "playing": false
                  },
                  "diff": false
                }
                """
            )
        )
        let update = try decodeUpdate(
            """
            {
              "payload": {},
              "diff": false
            }
            """
        )

        let state = reducer.reduce(with: update)

        XCTAssertFalse(state.hasMedia)
        XCTAssertEqual(state.title, "")
        XCTAssertEqual(state.artist, "")
        XCTAssertNil(state.artwork)
        XCTAssertEqual(state.bundleIdentifier, "")
    }

    func testMandatoryNowPlayingFieldsDoNotRequireBundleIdentifier() throws {
        let update = try decodeUpdate(
            """
            {
              "payload": {
                "processIdentifier": 42,
                "title": "Paused track",
                "playing": false
              },
              "diff": false
            }
            """
        )

        var reducer = NowPlayingStateReducer()
        let state = reducer.reduce(with: update)

        XCTAssertTrue(state.hasMedia)
        XCTAssertEqual(state.title, "Paused track")
        XCTAssertFalse(state.isPlaying)
        XCTAssertEqual(state.bundleIdentifier, "")
    }

    func testDiffReactivatesMediaAfterIdleState() throws {
        var reducer = NowPlayingStateReducer()
        _ = reducer.reduce(
            with: try decodeUpdate(
                """
                { "payload": {}, "diff": false }
                """
            )
        )

        let state = reducer.reduce(
            with: try decodeUpdate(
                """
                {
                  "payload": {
                    "processIdentifier": 84,
                    "title": "New session",
                    "artist": "New artist",
                    "artworkData": "bmV3IGFydA==",
                    "playing": true
                  },
                  "diff": true
                }
                """
            )
        )

        XCTAssertTrue(state.hasMedia)
        XCTAssertEqual(state.title, "New session")
        XCTAssertEqual(state.artist, "New artist")
        XCTAssertEqual(state.artwork, Data("new art".utf8))
        XCTAssertTrue(state.isPlaying)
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

    func testControlCommandsDispatchThroughAdapterProcess() async throws {
        let processRunner = RecordingMediaRemoteProcessRunner()
        let sender = MediaRemoteCommandSender(
            executableURL: URL(fileURLWithPath: "/usr/bin/perl"),
            scriptURL: URL(fileURLWithPath: "/app/mediaremote-adapter.pl"),
            frameworkURL: URL(fileURLWithPath: "/app/MediaRemoteAdapter.framework"),
            processRunner: processRunner
        )

        try await sender.send(.previous)
        try await sender.send(.togglePlayPause)
        try await sender.send(.next)

        let invocations = await processRunner.recordedInvocations()
        XCTAssertEqual(
            invocations,
            [
                invocation(commandID: 5),
                invocation(commandID: 2),
                invocation(commandID: 4)
            ]
        )
    }

    func testProcessRunnerRejectsNonzeroExit() async {
        let runner = FoundationMediaRemoteProcessRunner(timeout: .seconds(1))
        let invocation = MediaRemoteProcessInvocation(
            executableURL: URL(fileURLWithPath: "/usr/bin/false"),
            arguments: []
        )

        do {
            try await runner.run(invocation)
            XCTFail("Expected a nonzero-exit error")
        } catch let error as MediaRemoteProcessError {
            XCTAssertEqual(error, .unsuccessfulExit(1))
        } catch {
            XCTFail("Unexpected error: \(error)")
        }
    }

    func testProcessRunnerTimesOutAndReapsChild() async {
        let runner = FoundationMediaRemoteProcessRunner(timeout: .milliseconds(50))
        let invocation = MediaRemoteProcessInvocation(
            executableURL: URL(fileURLWithPath: "/bin/sleep"),
            arguments: ["5"]
        )
        let startedAt = Date()

        do {
            try await runner.run(invocation)
            XCTFail("Expected a timeout error")
        } catch let error as MediaRemoteProcessError {
            XCTAssertEqual(error, .timedOut)
        } catch {
            XCTFail("Unexpected error: \(error)")
        }

        XCTAssertLessThan(Date().timeIntervalSince(startedAt), 6)
    }

    func testProcessRunnerTimesOutAndTerminatesSpawnedChild() async throws {
        let pidFile = FileManager.default.temporaryDirectory.appendingPathComponent(
            "QuotaNotchProcessGroup-\(UUID().uuidString).pid"
        )
        defer { try? FileManager.default.removeItem(at: pidFile) }
        let program = """
        $SIG{TERM} = sub {};
        my $child = fork();
        exit 2 unless defined $child;
        if ($child == 0) {
            $SIG{TERM} = sub {};
            sleep 30;
            exit 0;
        }
        open(my $file, '>', $ARGV[0]) or exit 3;
        print $file "$$ $child";
        close($file);
        sleep 30;
        """
        let runner = FoundationMediaRemoteProcessRunner(
            timeout: .milliseconds(250),
            terminationGrace: .milliseconds(100)
        )
        let invocation = MediaRemoteProcessInvocation(
            executableURL: URL(fileURLWithPath: "/usr/bin/perl"),
            arguments: ["-e", program, pidFile.path]
        )

        do {
            try await runner.run(invocation)
            XCTFail("Expected a timeout error")
        } catch let error as MediaRemoteProcessError {
            XCTAssertEqual(error, .timedOut)
        } catch {
            XCTFail("Unexpected error: \(error)")
        }

        let pidText = try String(contentsOf: pidFile, encoding: .utf8)
        let processIDs = pidText.split(separator: " ").compactMap { pid_t($0) }
        XCTAssertEqual(processIDs.count, 2)
        for processID in processIDs {
            errno = 0
            XCTAssertEqual(kill(processID, 0), -1)
            XCTAssertEqual(errno, ESRCH)
        }
    }

    func testCommandSenderPropagatesFailureAndStopsDispatching() async {
        let processRunner = FailingMediaRemoteProcessRunner()
        let sender = MediaRemoteCommandSender(
            executableURL: URL(fileURLWithPath: "/usr/bin/perl"),
            scriptURL: URL(fileURLWithPath: "/app/mediaremote-adapter.pl"),
            frameworkURL: URL(fileURLWithPath: "/app/MediaRemoteAdapter.framework"),
            processRunner: processRunner
        )

        do {
            try await sender.send(.next)
            XCTFail("Expected the adapter failure")
        } catch let error as MediaRemoteProcessError {
            XCTAssertEqual(error, .unsuccessfulExit(9))
        } catch {
            XCTFail("Unexpected error: \(error)")
        }

        do {
            try await sender.send(.previous)
            XCTFail("Expected the sender to remain unavailable")
        } catch let error as MediaRemoteProcessError {
            XCTAssertEqual(error, .unavailable)
        } catch {
            XCTFail("Unexpected error: \(error)")
        }

        let invocationCount = await processRunner.invocationCount()
        XCTAssertEqual(invocationCount, 1)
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

    func testMediaSourceSelectionUsesOnlyHealthyGenericOrRunningSpotify() {
        let supported = OperatingSystemVersion(majorVersion: 15, minorVersion: 4, patchVersion: 0)
        let unsupported = OperatingSystemVersion(majorVersion: 14, minorVersion: 7, patchVersion: 0)

        XCTAssertEqual(
            GenericNowPlayingPolicy.selectMediaSource(
                on: supported,
                adapterIsAvailable: true,
                spotifyIsRunning: true
            ),
            .genericNowPlaying
        )
        XCTAssertEqual(
            GenericNowPlayingPolicy.selectMediaSource(
                on: supported,
                adapterIsAvailable: false,
                spotifyIsRunning: true
            ),
            .spotifyFallback
        )
        XCTAssertEqual(
            GenericNowPlayingPolicy.selectMediaSource(
                on: unsupported,
                adapterIsAvailable: false,
                spotifyIsRunning: false
            ),
            .unavailable
        )
    }

    @MainActor
    func testSpotifyFallbackExplainsBeforeActivation() async {
        var events: [String] = []
        let gate = SpotifyFallbackActivationGate()

        let permitted = await gate.permitsActivation(
            isSpotifyRunning: {
                events.append("running")
                return true
            },
            requestApproval: {
                events.append("explanation")
                return true
            }
        )
        if permitted {
            events.append("factory")
        }

        XCTAssertTrue(permitted)
        XCTAssertEqual(events, ["running", "explanation", "running", "factory"])
    }

    @MainActor
    func testSpotifyFallbackDoesNotExplainOrActivateWhenSpotifyIsAbsent() async {
        var events: [String] = []
        let gate = SpotifyFallbackActivationGate()

        let permitted = await gate.permitsActivation(
            isSpotifyRunning: {
                events.append("running")
                return false
            },
            requestApproval: {
                events.append("explanation")
                return true
            }
        )
        if permitted {
            events.append("factory")
        }

        XCTAssertFalse(permitted)
        XCTAssertEqual(events, ["running"])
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
                String(commandID)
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

private actor FailingMediaRemoteProcessRunner: MediaRemoteProcessRunning {
    private var invocations = 0

    func run(_ invocation: MediaRemoteProcessInvocation) throws {
        invocations += 1
        throw MediaRemoteProcessError.unsuccessfulExit(9)
    }

    func invocationCount() -> Int {
        invocations
    }
}
