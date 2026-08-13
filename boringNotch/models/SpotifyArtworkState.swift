import Foundation

struct SpotifyArtworkKey: Equatable, Sendable {
    let title: String
    let artist: String
    let album: String
    let artworkURL: String

    init?(state: PlaybackState, artworkURL: String) {
        guard state.hasMedia, !artworkURL.isEmpty else { return nil }

        title = state.title
        artist = state.artist
        album = state.album
        self.artworkURL = artworkURL
    }
}

enum SpotifyArtworkStateReducer {
    static func applying(
        _ artwork: Data,
        requestedFor requestedKey: SpotifyArtworkKey,
        currentKey: SpotifyArtworkKey?,
        to state: PlaybackState
    ) -> PlaybackState {
        guard requestedKey == currentKey else { return state }

        var updatedState = state
        updatedState.artwork = artwork
        return updatedState
    }
}
