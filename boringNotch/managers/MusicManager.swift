//
//  MusicManager.swift
//  QuotaNotch
//

import AppKit
import Combine
import SwiftUI

let defaultImage: NSImage = .init(
    systemSymbolName: "music.note",
    accessibilityDescription: "Album artwork"
)!

@MainActor
protocol SpotifyFallbackExplaining {
    func requestApproval() async -> Bool
}

struct SpotifyFallbackExplanationPresenter: SpotifyFallbackExplaining {
    func requestApproval() async -> Bool {
        let alert = NSAlert()
        alert.alertStyle = .informational
        alert.messageText = "Allow Spotify Automation?"
        alert.informativeText = "Generic Now Playing is unavailable. QuotaNotch can use "
            + "macOS Automation to show and control Spotify. macOS will ask you to allow "
            + "access next."
        alert.addButton(withTitle: "Continue")
        alert.addButton(withTitle: "Not Now")

        if let window = NSApp.keyWindow
            ?? NSApp.windows.first(where: { $0.isVisible && $0.styleMask.contains(.titled) }) {
            return await withCheckedContinuation { continuation in
                alert.beginSheetModal(for: window) { response in
                    continuation.resume(returning: response == .alertFirstButtonReturn)
                }
            }
        }

        return alert.runModal() == .alertFirstButtonReturn
    }
}

@MainActor
final class MusicManager: ObservableObject {
    static let shared = MusicManager()

    private var cancellables = Set<AnyCancellable>()
    private var controllerCancellables = Set<AnyCancellable>()
    private let mediaChecker = MediaChecker()
    private let spotifyFallbackExplainer: any SpotifyFallbackExplaining
    private var activeController: (any MediaControllerProtocol)?
    private var adapterIsAvailable = false
    private var spotifyFallbackActivationGate = SpotifyFallbackActivationGate()
    private var sourceSelectionTask: Task<Void, Never>?
    private var artworkData: Data?
    private var flipWorkItem: DispatchWorkItem?

    @Published private(set) var hasActiveMedia = false
    @Published var songTitle = ""
    @Published var artistName = ""
    @Published var albumArt: NSImage = defaultImage
    @Published var isPlaying = false
    @Published var album = ""
    @Published var animations: BoringAnimations = .init()
    @Published var avgColor: NSColor = .white
    @Published var bundleIdentifier: String?
    @Published var usingAppIconForArtwork = false
    @Published var isFlipping = false
    @Published var isTransitioning = false

    init(
        spotifyFallbackExplainer: (any SpotifyFallbackExplaining)? = nil
    ) {
        self.spotifyFallbackExplainer = spotifyFallbackExplainer
            ?? SpotifyFallbackExplanationPresenter()

        NSWorkspace.shared.notificationCenter.publisher(
            for: NSWorkspace.didLaunchApplicationNotification
        )
            .sink { [weak self] notification in
                guard
                    let application = notification.userInfo?[NSWorkspace.applicationUserInfoKey]
                        as? NSRunningApplication,
                    application.bundleIdentifier == "com.spotify.client"
                else {
                    return
                }
                Task { @MainActor [weak self] in
                    self?.scheduleMediaSourceSelection()
                }
            }
            .store(in: &cancellables)

        NSWorkspace.shared.notificationCenter.publisher(
            for: NSWorkspace.didTerminateApplicationNotification
        )
            .sink { [weak self] notification in
                guard
                    let application = notification.userInfo?[NSWorkspace.applicationUserInfoKey]
                        as? NSRunningApplication,
                    application.bundleIdentifier == "com.spotify.client"
                else {
                    return
                }
                Task { @MainActor [weak self] in
                    guard let self, activeController is SpotifyController else { return }
                    deactivateControllerAndClearMedia()
                }
            }
            .store(in: &cancellables)

        sourceSelectionTask = Task { @MainActor [weak self] in
            guard let self else { return }
            if GenericNowPlayingPolicy.isSupported() {
                do {
                    adapterIsAvailable = !(try await mediaChecker.checkDeprecationStatus())
                } catch {
                    adapterIsAvailable = false
                }
            }

            await selectMediaSource()
            sourceSelectionTask = nil
        }
    }

    func destroy() {
        cancellables.removeAll()
        controllerCancellables.removeAll()
        sourceSelectionTask?.cancel()
        flipWorkItem?.cancel()
        activeController = nil
    }

    private func activateController(_ controller: any MediaControllerProtocol) {
        controllerCancellables.removeAll()
        activeController = controller

        controller.playbackStatePublisher
            .receive(on: DispatchQueue.main)
            .sink { [weak self, weak controller] state in
                guard let self, let controller, self.activeController === controller else { return }
                self.updateFromPlaybackState(state)
            }
            .store(in: &controllerCancellables)

        controller.failurePublisher
            .receive(on: DispatchQueue.main)
            .sink { [weak self, weak controller] _ in
                guard let self, let controller, self.activeController === controller else { return }
                self.handleControllerFailure()
            }
            .store(in: &controllerCancellables)

        flipWorkItem?.cancel()
        forceUpdate()
    }

    private func scheduleMediaSourceSelection() {
        guard sourceSelectionTask == nil else { return }
        sourceSelectionTask = Task { @MainActor [weak self] in
            guard let self else { return }
            await selectMediaSource()
            sourceSelectionTask = nil
        }
    }

    private func selectMediaSource() async {
        let spotifyIsRunning = NSWorkspace.shared.runningApplications.contains {
            $0.bundleIdentifier == "com.spotify.client"
        }
        let selection = GenericNowPlayingPolicy.selectMediaSource(
            adapterIsAvailable: adapterIsAvailable,
            spotifyIsRunning: spotifyIsRunning
        )

        switch selection {
        case .genericNowPlaying:
            guard !(activeController is NowPlayingController) else { return }
            guard let controller = NowPlayingController() else {
                adapterIsAvailable = false
                await selectMediaSource()
                return
            }
            activateController(controller)
        case .spotifyFallback:
            guard !(activeController is SpotifyController) else { return }
            let activationAllowed = await spotifyFallbackActivationGate.permitsActivation(
                isSpotifyRunning: {
                    NSWorkspace.shared.runningApplications.contains(where: {
                        $0.bundleIdentifier == "com.spotify.client"
                    })
                },
                requestApproval: {
                    await spotifyFallbackExplainer.requestApproval()
                }
            )
            guard activationAllowed else {
                deactivateControllerAndClearMedia()
                return
            }
            activateController(SpotifyController())
        case .unavailable:
            deactivateControllerAndClearMedia()
        }
    }

    private func handleControllerFailure() {
        adapterIsAvailable = false
        deactivateControllerAndClearMedia()
        scheduleMediaSourceSelection()
    }

    private func deactivateControllerAndClearMedia() {
        controllerCancellables.removeAll()
        activeController = nil
        updateFromPlaybackState(PlaybackState())
    }

    private func updateFromPlaybackState(_ state: PlaybackState) {
        if hasActiveMedia != state.hasMedia {
            withAnimation(.smooth) {
                hasActiveMedia = state.hasMedia
            }
        }

        if isPlaying != state.isPlaying {
            withAnimation(.smooth) {
                isPlaying = state.isPlaying
            }
        }

        let normalizedBundleIdentifier = state.bundleIdentifier.isEmpty
            ? nil
            : state.bundleIdentifier
        let metadataChanged = state.title != songTitle
            || state.artist != artistName
            || state.album != album
            || normalizedBundleIdentifier != bundleIdentifier
        let artworkChanged = state.artwork != artworkData

        if metadataChanged || artworkChanged {
            triggerFlipAnimation()
        }

        if artworkChanged || normalizedBundleIdentifier != bundleIdentifier {
            artworkData = state.artwork
            updateArtwork(for: state, bundleIdentifier: normalizedBundleIdentifier)
        }

        songTitle = state.title
        artistName = state.artist
        album = state.album
        bundleIdentifier = normalizedBundleIdentifier
    }

    private func triggerFlipAnimation() {
        flipWorkItem?.cancel()
        let workItem = DispatchWorkItem { [weak self] in
            self?.isFlipping = true
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
                self?.isFlipping = false
            }
        }
        flipWorkItem = workItem
        DispatchQueue.main.async(execute: workItem)
    }

    private func updateArtwork(for state: PlaybackState, bundleIdentifier: String?) {
        if let artwork = state.artwork {
            DispatchQueue.global(qos: .userInitiated).async { [weak self] in
                let image = NSImage(data: artwork)
                DispatchQueue.main.async { [weak self] in
                    guard let self, self.artworkData == artwork else { return }
                    if let image {
                        self.usingAppIconForArtwork = false
                        self.updateAlbumArt(newAlbumArt: image)
                    } else {
                        self.updateFallbackArtwork(bundleIdentifier: bundleIdentifier)
                    }
                }
            }
            return
        }

        updateFallbackArtwork(bundleIdentifier: bundleIdentifier)
    }

    private func updateFallbackArtwork(bundleIdentifier: String?) {
        if let appIcon = appIconImage(for: bundleIdentifier ?? "") {
            usingAppIconForArtwork = true
            updateAlbumArt(newAlbumArt: appIcon)
        } else {
            usingAppIconForArtwork = false
            updateAlbumArt(newAlbumArt: defaultImage)
        }
    }

    func updateAlbumArt(newAlbumArt: NSImage) {
        withAnimation(.smooth) {
            albumArt = newAlbumArt
            calculateAverageColor()
        }
    }

    private func calculateAverageColor() {
        let image = albumArt
        image.averageColor { [weak self] color in
            DispatchQueue.main.async {
                guard let self, self.albumArt === image else { return }
                withAnimation(.smooth) {
                    self.avgColor = color ?? .white
                }
            }
        }
    }

    func playPause() {
        togglePlay()
    }

    func play() {
        Task { await activeController?.play() }
    }

    func pause() {
        Task { await activeController?.pause() }
    }

    func togglePlay() {
        Task { await activeController?.togglePlay() }
    }

    func nextTrack() {
        Task { await activeController?.nextTrack() }
    }

    func previousTrack() {
        Task { await activeController?.previousTrack() }
    }

    func openMusicApp() {
        guard
            let bundleIdentifier,
            let appURL = NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundleIdentifier)
        else {
            return
        }

        NSWorkspace.shared.openApplication(
            at: appURL,
            configuration: NSWorkspace.OpenConfiguration()
        )
    }

    func forceUpdate() {
        Task { [weak self] in
            guard let controller = self?.activeController, controller.isActive() else { return }
            if let youtubeController = controller as? YouTubeMusicController {
                await youtubeController.pollPlaybackState()
            } else {
                await controller.updatePlaybackInfo()
            }
        }
    }
}
