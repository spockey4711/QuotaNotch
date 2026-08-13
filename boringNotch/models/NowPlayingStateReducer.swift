//
//  NowPlayingStateReducer.swift
//  QuotaNotch
//

import Foundation

struct NowPlayingUpdate: Decodable {
    let payload: NowPlayingPayload
    let diff: Bool?
}

struct NowPlayingPayload: Decodable {
    let processIdentifier: Int?
    let title: String?
    let artist: String?
    let album: String?
    let artworkData: String?
    let playing: Bool?
    let parentApplicationBundleIdentifier: String?
    let bundleIdentifier: String?

    let containsProcessIdentifier: Bool
    let containsTitle: Bool
    let containsArtist: Bool
    let containsAlbum: Bool
    let containsArtworkData: Bool
    let containsPlaying: Bool
    let containsParentApplicationBundleIdentifier: Bool
    let containsBundleIdentifier: Bool

    private enum CodingKeys: String, CodingKey {
        case processIdentifier
        case title
        case artist
        case album
        case artworkData
        case playing
        case parentApplicationBundleIdentifier
        case bundleIdentifier
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)

        containsProcessIdentifier = container.contains(.processIdentifier)
        containsTitle = container.contains(.title)
        containsArtist = container.contains(.artist)
        containsAlbum = container.contains(.album)
        containsArtworkData = container.contains(.artworkData)
        containsPlaying = container.contains(.playing)
        containsParentApplicationBundleIdentifier = container.contains(
            .parentApplicationBundleIdentifier
        )
        containsBundleIdentifier = container.contains(.bundleIdentifier)

        processIdentifier = try container.decodeIfPresent(Int.self, forKey: .processIdentifier)
        title = try container.decodeIfPresent(String.self, forKey: .title)
        artist = try container.decodeIfPresent(String.self, forKey: .artist)
        album = try container.decodeIfPresent(String.self, forKey: .album)
        artworkData = try container.decodeIfPresent(String.self, forKey: .artworkData)
        playing = try container.decodeIfPresent(Bool.self, forKey: .playing)
        parentApplicationBundleIdentifier = try container.decodeIfPresent(
            String.self,
            forKey: .parentApplicationBundleIdentifier
        )
        bundleIdentifier = try container.decodeIfPresent(String.self, forKey: .bundleIdentifier)
    }
}

struct NowPlayingStateReducer {
    private struct Snapshot {
        var processIdentifier: Int?
        var title: String?
        var artist: String?
        var album: String?
        var artworkData: String?
        var playing: Bool?
        var parentApplicationBundleIdentifier: String?
        var bundleIdentifier: String?
    }

    private var snapshot = Snapshot()

    mutating func reduce(with update: NowPlayingUpdate) -> PlaybackState {
        if update.diff != true {
            snapshot = Snapshot()
        }

        let payload = update.payload
        if payload.containsProcessIdentifier {
            snapshot.processIdentifier = payload.processIdentifier
        }
        if payload.containsTitle {
            snapshot.title = payload.title
        }
        if payload.containsArtist {
            snapshot.artist = payload.artist
        }
        if payload.containsAlbum {
            snapshot.album = payload.album
        }
        if payload.containsArtworkData {
            snapshot.artworkData = payload.artworkData
        }
        if payload.containsPlaying {
            snapshot.playing = payload.playing
        }
        if payload.containsParentApplicationBundleIdentifier {
            snapshot.parentApplicationBundleIdentifier =
                payload.parentApplicationBundleIdentifier
        }
        if payload.containsBundleIdentifier {
            snapshot.bundleIdentifier = payload.bundleIdentifier
        }

        let encodedArtwork = snapshot.artworkData ?? ""
        let trimmedArtwork = encodedArtwork.trimmingCharacters(in: .whitespacesAndNewlines)

        return PlaybackState(
            hasMedia: snapshot.processIdentifier != nil
                && snapshot.title != nil
                && snapshot.playing != nil,
            bundleIdentifier: snapshot.parentApplicationBundleIdentifier
                ?? snapshot.bundleIdentifier
                ?? "",
            isPlaying: snapshot.playing ?? false,
            title: snapshot.title ?? "",
            artist: snapshot.artist ?? "",
            album: snapshot.album ?? "",
            artwork: trimmedArtwork.isEmpty ? nil : Data(base64Encoded: trimmedArtwork)
        )
    }
}
