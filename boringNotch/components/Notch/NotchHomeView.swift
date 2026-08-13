//
//  NotchHomeView.swift
//  QuotaNotch
//

import SwiftUI

struct NotchHomeView: View {
    @ObservedObject private var musicManager = MusicManager.shared
    let albumArtNamespace: Namespace.ID

    private var hasMedia: Bool {
        musicManager.hasActiveMedia
    }

    var body: some View {
        Group {
            if hasMedia {
                MusicPlayerView(albumArtNamespace: albumArtNamespace)
                    .transition(.opacity)
            }
        }
    }
}

struct MusicPlayerView: View {
    @ObservedObject private var musicManager = MusicManager.shared
    let albumArtNamespace: Namespace.ID

    var body: some View {
        HStack(spacing: 16) {
            Button(action: musicManager.openMusicApp) {
                Image(nsImage: musicManager.albumArt)
                    .resizable()
                    .scaledToFill()
                    .frame(width: 90, height: 90)
                    .clipShape(RoundedRectangle(cornerRadius: MusicPlayerImageSizes.cornerRadiusInset.opened))
                    .matchedGeometryEffect(id: "albumArt", in: albumArtNamespace)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Open media app")

            VStack(alignment: .leading, spacing: 14) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(musicManager.songTitle)
                        .font(.headline)
                        .foregroundStyle(.white)
                        .lineLimit(1)
                    if !musicManager.artistName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                        Text(musicManager.artistName)
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(.white.opacity(0.65))
                            .lineLimit(1)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                HStack(spacing: 22) {
                    mediaButton(
                        icon: "backward.fill",
                        label: "Previous track",
                        action: musicManager.previousTrack
                    )
                    mediaButton(
                        icon: musicManager.isPlaying ? "pause.fill" : "play.fill",
                        label: musicManager.isPlaying ? "Pause" : "Play",
                        size: 18,
                        action: musicManager.togglePlay
                    )
                    mediaButton(
                        icon: "forward.fill",
                        label: "Next track",
                        action: musicManager.nextTrack
                    )
                }
                .frame(maxWidth: .infinity, alignment: .center)
            }
        }
        .padding(.horizontal, 5)
        .padding(.bottom, 8)
    }

    private func mediaButton(
        icon: String,
        label: String,
        size: CGFloat = 15,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.system(size: size, weight: .semibold))
                .foregroundStyle(.white)
                .frame(width: 34, height: 30)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
    }
}
