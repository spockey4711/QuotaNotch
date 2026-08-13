//
//  SpotifyController.swift
//  boringNotch
//
//  Created by Alexander on 2025-03-29.
//

import Foundation
import Combine
import SwiftUI

class SpotifyController: MediaControllerProtocol {
    // MARK: - Properties
    @Published private var playbackState: PlaybackState = PlaybackState(
        bundleIdentifier: "com.spotify.client"
    )
    
    var playbackStatePublisher: AnyPublisher<PlaybackState, Never> {
        $playbackState.eraseToAnyPublisher()
    }

    private var notificationTask: Task<Void, Never>?
    
    // Constant for time between command and update
    private let commandUpdateDelay: Duration = .milliseconds(25)

    private var refreshGate = LatestMediaRefreshGate()
    private var currentArtworkKey: SpotifyArtworkKey?
    private var loadedArtworkKey: SpotifyArtworkKey?
    private var artworkLoadGeneration: UInt = 0
    private var artworkFetchTask: Task<Void, Never>?
    
    init() {
        setupPlaybackStateChangeObserver()
        Task {
            if isActive() {
                await updatePlaybackInfo()
            }
        }
    }
    
    private func setupPlaybackStateChangeObserver() {
        notificationTask = Task { @Sendable [weak self] in
            let notifications = DistributedNotificationCenter.default().notifications(
                named: NSNotification.Name("com.spotify.client.PlaybackStateChanged")
            )
            
            for await _ in notifications {
                await self?.updatePlaybackInfo()
            }
        }
    }
    
    deinit {
        notificationTask?.cancel()
        artworkFetchTask?.cancel()
    }
    
    // MARK: - Protocol Implementation
    func play() async { await executeCommand("play") }
    func pause() async { await executeCommand("pause") }
    func togglePlay() async { await executeCommand("playpause") }
    func nextTrack() async { await executeCommand("next track") }
    func previousTrack() async {
        await executeAndRefresh("previous track")
    }
    
    func isActive() -> Bool {
        NSWorkspace.shared.runningApplications.contains { $0.bundleIdentifier == playbackState.bundleIdentifier }
    }
    
    func updatePlaybackInfo() async {
        let refreshToken = refreshGate.begin()
        guard let fetchedDescriptor = try? await fetchPlaybackInfoAsync() else { return }
        guard let descriptor = refreshGate.accept(fetchedDescriptor, from: refreshToken) else {
            return
        }
        guard descriptor.numberOfItems >= 6 else { return }
        
        let hasMedia = descriptor.atIndex(1)?.booleanValue ?? false
        let isPlaying = descriptor.atIndex(2)?.booleanValue ?? false
        let currentTrack = descriptor.atIndex(3)?.stringValue ?? "Unknown"
        let currentTrackArtist = descriptor.atIndex(4)?.stringValue ?? "Unknown"
        let currentTrackAlbum = descriptor.atIndex(5)?.stringValue ?? "Unknown"
        let artworkURL = descriptor.atIndex(6)?.stringValue ?? ""
        
        var state = PlaybackState(
            hasMedia: hasMedia,
            bundleIdentifier: "com.spotify.client",
            isPlaying: isPlaying,
            title: currentTrack,
            artist: currentTrackArtist,
            album: currentTrackAlbum,
            artwork: nil
        )
        let artworkKey = SpotifyArtworkKey(state: state, artworkURL: artworkURL)

        artworkLoadGeneration &+= 1
        let loadGeneration = artworkLoadGeneration
        artworkFetchTask?.cancel()
        artworkFetchTask = nil
        currentArtworkKey = artworkKey

        if artworkKey == loadedArtworkKey, let existingArtwork = playbackState.artwork {
            state.artwork = existingArtwork
        }

        playbackState = state

        guard
            state.artwork == nil,
            let artworkKey,
            let url = URL(string: artworkKey.artworkURL)
        else {
            return
        }

        artworkFetchTask = Task { [weak self] in
            guard let self else { return }

            do {
                let data = try await ImageService.shared.fetchImageData(from: url)
                try Task.checkCancellation()

                guard artworkLoadGeneration == loadGeneration else { return }

                let updatedState = SpotifyArtworkStateReducer.applying(
                    data,
                    requestedFor: artworkKey,
                    currentKey: currentArtworkKey,
                    to: playbackState
                )
                guard updatedState != playbackState else { return }

                playbackState = updatedState
                loadedArtworkKey = artworkKey
                artworkFetchTask = nil
            } catch {
                if artworkLoadGeneration == loadGeneration {
                    artworkFetchTask = nil
                }
            }
        }
    }
    
// MARK: - Private Methods
    
    private func executeCommand(_ command: String) async {
        let script = "tell application \"Spotify\" to \(command)"
        try? await AppleScriptHelper.executeVoid(script)
    }

    private func executeAndRefresh(_ command: String) async {
        await executeCommand(command)
        try? await Task.sleep(for: commandUpdateDelay)
        await updatePlaybackInfo()
    }
    
    private func fetchPlaybackInfoAsync() async throws -> NSAppleEventDescriptor? {
        let script = """
        tell application "Spotify"
            set isRunning to true
            try
                set playerState to player state is playing
                set currentTrackName to name of current track
                set currentTrackArtist to artist of current track
                set currentTrackAlbum to album of current track
                set artworkURL to artwork url of current track
                return {true, playerState, currentTrackName, currentTrackArtist, currentTrackAlbum, artworkURL}
            on error
                return {false, false, "Unknown", "Unknown", "Unknown", ""}
            end try
        end tell
        """
        
        return try await AppleScriptHelper.execute(script)
    }
    
}
