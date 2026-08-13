//
//  NowPlayingController.swift
//  boringNotch
//
//  Created by Alexander on 2025-03-29.
//

import AppKit
import Combine
import Foundation

final class NowPlayingController: ObservableObject, MediaControllerProtocol {
    // Stub for now to conform with ControllerProtocol
    func updatePlaybackInfo() async {}

    // MARK: - Properties
    @Published private(set) var playbackState = PlaybackState()

    var playbackStatePublisher: AnyPublisher<PlaybackState, Never> {
        $playbackState.eraseToAnyPublisher()
    }

    private let failureSubject = PassthroughSubject<MediaControllerFailure, Never>()

    var failurePublisher: AnyPublisher<MediaControllerFailure, Never> {
        failureSubject.eraseToAnyPublisher()
    }

    // MARK: - Media Remote Functions
    private let commandSender: MediaRemoteCommandSender

    private var process: Process?
    private var pipeHandler: JSONLinesPipeHandler?
    private var streamTask: Task<Void, Never>?
    private var stateReducer = NowPlayingStateReducer()
    private var integrationFailed = false

    // MARK: - Initialization
    init?() {
        guard let commandSender = MediaRemoteCommandSender() else { return nil }
        self.commandSender = commandSender

        Task { await setupNowPlayingObserver() }
    }

    deinit {
        streamTask?.cancel()
        
        if let pipeHandler = self.pipeHandler {
            Task { await pipeHandler.close()
            }
        }
        
        if let process = self.process {
            Task {
                await MediaRemoteProcessTerminator.stopAndReap(process)
            }
        }

        self.process = nil
        self.pipeHandler = nil
    }

    // MARK: - Protocol Implementation
    func play() async {
        await send(.play)
    }

    func pause() async {
        await send(.pause)
    }

    func togglePlay() async {
        await send(.togglePlayPause)
    }

    func nextTrack() async {
        await send(.next)
    }

    func previousTrack() async {
        await send(.previous)
    }

    func isActive() -> Bool {
        return !integrationFailed
    }
    
    // MARK: - Setup Methods
    private func setupNowPlayingObserver() async {
        let process = Process()
        guard
            let scriptURL = Bundle.main.url(forResource: "mediaremote-adapter", withExtension: "pl"),
            let frameworkPath = Bundle.main.privateFrameworksPath?.appending("/MediaRemoteAdapter.framework")
        else {
            failIntegration()
            return
        }
        
        process.executableURL = URL(fileURLWithPath: "/usr/bin/perl")
        process.arguments = [scriptURL.path, frameworkPath, "stream"]
        
        let pipeHandler = JSONLinesPipeHandler()
        process.standardOutput = await pipeHandler.getPipe()
        process.standardError = FileHandle.nullDevice
        
        self.process = process
        self.pipeHandler = pipeHandler

        do {
            try process.run()
            streamTask = Task { [weak self] in
                await self?.processJSONStream()
            }
        } catch {
            self.process = nil
            failIntegration()
        }
    }

    // MARK: - Async Stream Processing
    private func processJSONStream() async {
        guard let pipeHandler = self.pipeHandler else { return }

        do {
            try await pipeHandler.readJSONLines(as: NowPlayingUpdate.self) { [weak self] update in
                await self?.handleAdapterUpdate(update)
            }
            guard !Task.isCancelled else { return }
            failIntegration()
        } catch {
            guard !Task.isCancelled else { return }
            failIntegration()
        }
    }

    // MARK: - Update Methods
    private func handleAdapterUpdate(_ update: NowPlayingUpdate) async {
        guard !integrationFailed else { return }
        playbackState = stateReducer.reduce(with: update)
    }

    private func send(_ command: MediaRemoteCommand) async {
        guard !integrationFailed else { return }
        do {
            try await commandSender.send(command)
        } catch {
            failIntegration()
        }
    }

    private func failIntegration() {
        guard !integrationFailed else { return }
        integrationFailed = true
        playbackState = PlaybackState()
        streamTask?.cancel()
        if let process {
            self.process = nil
            Task {
                await MediaRemoteProcessTerminator.stopAndReap(process)
            }
        }
        failureSubject.send(.integrationUnavailable)
    }
}

actor JSONLinesPipeHandler {
    private let pipe: Pipe
    private let fileHandle: FileHandle
    private var buffer = ""
    
    init() {
        self.pipe = Pipe()
        self.fileHandle = pipe.fileHandleForReading
    }
    
    func getPipe() -> Pipe {
        return pipe
    }
    
    func readJSONLines<T: Decodable>(
        as type: T.Type,
        onLine: @escaping (T) async -> Void
    ) async throws {
        try await processLines(as: type) { decodedObject in
            await onLine(decodedObject)
        }
    }
    
    private func processLines<T: Decodable>(as type: T.Type, onLine: @escaping (T) async -> Void) async throws {
        while true {
            let data = try await readData()
            guard !data.isEmpty else { break }
            
            if let chunk = String(data: data, encoding: .utf8) {
                buffer.append(chunk)
                
                while let range = buffer.range(of: "\n") {
                    let line = String(buffer[..<range.lowerBound])
                    buffer = String(buffer[range.upperBound...])
                    
                    if !line.isEmpty {
                        await processJSONLine(line, as: type, onLine: onLine)
                    }
                }
            }
        }
    }
    
    private func processJSONLine<T: Decodable>(_ line: String, as type: T.Type, onLine: @escaping (T) async -> Void) async {
        guard let data = line.data(using: .utf8) else {
            return
        }
        do {
            let decodedObject = try JSONDecoder().decode(T.self, from: data)
            await onLine(decodedObject)
        } catch {
            // Ignore lines that can't be decoded
        }
    }
    
    private func readData() async throws -> Data {
        return try await withCheckedThrowingContinuation { continuation in
            
            fileHandle.readabilityHandler = { handle in
                let data = handle.availableData
                handle.readabilityHandler = nil
                continuation.resume(returning: data)
            }
        }
    }
    
    func close() async {
        do {
            fileHandle.readabilityHandler = nil
            try fileHandle.close()
            try pipe.fileHandleForWriting.close()
        } catch {
            // The adapter may already have closed either end during teardown.
        }
    }
}
