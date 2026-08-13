//
//  MediaControllerProtocol.swift
//  boringNotch
//
//  Created by Alexander on 2025-03-29.
//

import Foundation
import AppKit
import Combine

enum MediaControllerFailure: Equatable {
    case integrationUnavailable
}

@MainActor
protocol MediaControllerProtocol: ObservableObject {
    var playbackStatePublisher: AnyPublisher<PlaybackState, Never> { get }
    var failurePublisher: AnyPublisher<MediaControllerFailure, Never> { get }
    
    func play() async
    func pause() async
    func nextTrack() async
    func previousTrack() async
    func togglePlay() async
    func isActive() -> Bool
    func updatePlaybackInfo() async
}

extension MediaControllerProtocol {
    var failurePublisher: AnyPublisher<MediaControllerFailure, Never> {
        Empty(completeImmediately: false).eraseToAnyPublisher()
    }
}
