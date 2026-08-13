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
    let title: String?
    let artist: String?
    let album: String?
    let artworkData: String?
    let playing: Bool?
    let parentApplicationBundleIdentifier: String?
    let bundleIdentifier: String?

    let containsTitle: Bool
    let containsArtist: Bool
    let containsAlbum: Bool
    let containsArtworkData: Bool
    let containsPlaying: Bool
    let containsParentApplicationBundleIdentifier: Bool
    let containsBundleIdentifier: Bool

    private enum CodingKeys: String, CodingKey {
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

        containsTitle = container.contains(.title)
        containsArtist = container.contains(.artist)
        containsAlbum = container.contains(.album)
        containsArtworkData = container.contains(.artworkData)
        containsPlaying = container.contains(.playing)
        containsParentApplicationBundleIdentifier = container.contains(
            .parentApplicationBundleIdentifier
        )
        containsBundleIdentifier = container.contains(.bundleIdentifier)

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

enum NowPlayingStateReducer {
    static func reduce(_ current: PlaybackState, with update: NowPlayingUpdate) -> PlaybackState {
        let payload = update.payload
        var next = update.diff == true ? current : PlaybackState()

        if payload.containsTitle {
            next.title = payload.title ?? ""
        }
        if payload.containsArtist {
            next.artist = payload.artist ?? ""
        }
        if payload.containsAlbum {
            next.album = payload.album ?? ""
        }
        if payload.containsPlaying {
            next.isPlaying = payload.playing ?? false
        }
        if payload.containsArtworkData {
            let encodedArtwork = payload.artworkData ?? ""
            let trimmedArtwork = encodedArtwork.trimmingCharacters(in: .whitespacesAndNewlines)
            next.artwork = trimmedArtwork.isEmpty ? nil : Data(base64Encoded: trimmedArtwork)
        }
        if payload.containsParentApplicationBundleIdentifier
            || payload.containsBundleIdentifier
        {
            next.bundleIdentifier = payload.parentApplicationBundleIdentifier
                ?? payload.bundleIdentifier
                ?? ""
        }

        if update.diff != true {
            next.hasMedia = payload.title != nil
                && payload.playing != nil
                && payload.bundleIdentifier != nil
        } else if (payload.containsTitle && payload.title == nil)
            || (payload.containsPlaying && payload.playing == nil)
            || (payload.containsBundleIdentifier && payload.bundleIdentifier == nil)
        {
            next.hasMedia = false
        }

        return next
    }
}
