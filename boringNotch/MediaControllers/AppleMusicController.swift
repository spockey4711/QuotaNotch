//
//  AppleMusicController.swift
//  boringNotch
//
//  Created by Alexander on 2025-03-29.
//

import Foundation
import Combine
import SwiftUI

class AppleMusicController: MediaControllerProtocol {
    // MARK: - Properties
    @Published private var playbackState = PlaybackState(bundleIdentifier: "com.apple.Music")
    
    var playbackStatePublisher: AnyPublisher<PlaybackState, Never> {
        $playbackState.eraseToAnyPublisher()
    }

    private var notificationTask: Task<Void, Never>?
    private var refreshGate = LatestMediaRefreshGate()
    
    // MARK: - Initialization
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
                named: NSNotification.Name("com.apple.Music.playerInfo")
            )
            
            for await _ in notifications {
                await self?.updatePlaybackInfo()
            }
        }
    }
    
    deinit {
        notificationTask?.cancel()
    }
    
    // MARK: - Protocol Implementation
    func play() async {
        await executeCommand("play")
    }
    
    func pause() async {
        await executeCommand("pause")
    }
    
    func togglePlay() async {
        await executeCommand("playpause")
    }
    
    func nextTrack() async {
        await executeCommand("next track")
    }
    
    func previousTrack() async {
        await executeCommand("previous track")
    }
    
    func isActive() -> Bool {
        let runningApps = NSWorkspace.shared.runningApplications
        return runningApps.contains { $0.bundleIdentifier == "com.apple.Music" }
    }

    func updatePlaybackInfo() async {
        let refreshToken = refreshGate.begin()
        guard let fetchedDescriptor = try? await fetchPlaybackInfoAsync() else { return }
        guard let descriptor = refreshGate.accept(fetchedDescriptor, from: refreshToken) else {
            return
        }
        guard descriptor.numberOfItems >= 6 else { return }
        var updatedState = self.playbackState
        
        updatedState.hasMedia = descriptor.atIndex(1)?.booleanValue ?? false
        updatedState.isPlaying = descriptor.atIndex(2)?.booleanValue ?? false
        updatedState.title = descriptor.atIndex(3)?.stringValue ?? "Unknown"
        updatedState.artist = descriptor.atIndex(4)?.stringValue ?? "Unknown"
        updatedState.album = descriptor.atIndex(5)?.stringValue ?? "Unknown"
        updatedState.artwork = descriptor.atIndex(6)?.data as Data?
        self.playbackState = updatedState
    }
    
    // MARK: - Private Methods
    
    private func executeCommand(_ command: String) async {
        let script = "tell application \"Music\" to \(command)"
        try? await AppleScriptHelper.executeVoid(script)
    }
    
    private func fetchPlaybackInfoAsync() async throws -> NSAppleEventDescriptor? {
        let script = """
        tell application "Music"
            set isRunning to true
            try
                set playerState to player state is playing
                set currentTrackName to name of current track
                set currentTrackArtist to artist of current track
                set currentTrackAlbum to album of current track

                try
                    set artData to data of artwork 1 of current track
                on error
                    set artData to ""
                end try
                
                return {true, playerState, currentTrackName, currentTrackArtist, currentTrackAlbum, artData}
            on error
                return {false, false, "Not Playing", "Unknown", "Unknown", ""}
            end try
        end tell
        """
        
        return try await AppleScriptHelper.execute(script)
    }
    
}
