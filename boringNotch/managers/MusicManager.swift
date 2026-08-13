//
//  MusicManager.swift
//  QuotaNotch
//

import AppKit
import Combine
import Defaults
import SwiftUI

let defaultImage: NSImage = .init(
    systemSymbolName: "music.note",
    accessibilityDescription: "Album artwork"
)!

@MainActor
final class MusicManager: ObservableObject {
    static let shared = MusicManager()

    private var cancellables = Set<AnyCancellable>()
    private var controllerCancellables = Set<AnyCancellable>()
    private let mediaChecker = MediaChecker()
    private var activeController: (any MediaControllerProtocol)?
    private var artworkData: Data?
    private var flipWorkItem: DispatchWorkItem?

    public private(set) var isNowPlayingDeprecated = false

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

    init() {
        NotificationCenter.default.publisher(for: .mediaControllerChanged)
            .sink { [weak self] _ in
                self?.setActiveControllerBasedOnPreference()
            }
            .store(in: &cancellables)

        Task { @MainActor in
            if GenericNowPlayingPolicy.isSupported() {
                do {
                    isNowPlayingDeprecated = try await mediaChecker.checkDeprecationStatus()
                } catch {
                    isNowPlayingDeprecated = true
                }
            } else {
                isNowPlayingDeprecated = true
            }

            setActiveControllerBasedOnPreference()
        }
    }

    func destroy() {
        cancellables.removeAll()
        controllerCancellables.removeAll()
        flipWorkItem?.cancel()
        activeController = nil
    }

    private func createController(for type: MediaControllerType) -> (any MediaControllerProtocol)? {
        controllerCancellables.removeAll()
        activeController = nil

        let controller: (any MediaControllerProtocol)?
        switch type {
        case .nowPlaying:
            controller = isNowPlayingDeprecated ? nil : NowPlayingController()
        case .appleMusic:
            controller = AppleMusicController()
        case .spotify:
            controller = SpotifyController()
        case .youtubeMusic:
            controller = YouTubeMusicController()
        }

        controller?.playbackStatePublisher
            .receive(on: DispatchQueue.main)
            .sink { [weak self, weak controller] state in
                guard let self, let controller, self.activeController === controller else { return }
                self.updateFromPlaybackState(state)
            }
            .store(in: &controllerCancellables)

        return controller
    }

    private func setActiveControllerBasedOnPreference() {
        let preferredController = Defaults[.mediaController]
        let useGeneric = GenericNowPlayingPolicy.shouldUseGenericNowPlaying(
            adapterIsAvailable: !isNowPlayingDeprecated
        )
        let controllerType: MediaControllerType

        if useGeneric {
            controllerType = .nowPlaying
        } else if preferredController == .nowPlaying {
            controllerType = .appleMusic
        } else {
            controllerType = preferredController
        }

        if let controller = createController(for: controllerType) {
            setActiveController(controller)
            return
        }

        let fallbackType = preferredController == .nowPlaying ? .appleMusic : preferredController
        if let fallbackController = createController(for: fallbackType) {
            setActiveController(fallbackController)
        }
    }

    private func setActiveController(_ controller: any MediaControllerProtocol) {
        flipWorkItem?.cancel()
        activeController = controller
        forceUpdate()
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
