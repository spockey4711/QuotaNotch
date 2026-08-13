//
//  MediaRemoteCommandSender.swift
//  QuotaNotch
//

import Foundation

enum MediaRemoteCommand: Int, Sendable {
    case play = 0
    case pause = 1
    case togglePlayPause = 2
    case next = 4
    case previous = 5
}

struct MediaRemoteProcessInvocation: Equatable, Sendable {
    let executableURL: URL
    let arguments: [String]
}

protocol MediaRemoteProcessRunning: Sendable {
    func run(_ invocation: MediaRemoteProcessInvocation) async throws
}

struct FoundationMediaRemoteProcessRunner: MediaRemoteProcessRunning {
    func run(_ invocation: MediaRemoteProcessInvocation) async throws {
        try await Task.detached(priority: .userInitiated) {
            let process = Process()
            process.executableURL = invocation.executableURL
            process.arguments = invocation.arguments
            process.standardOutput = FileHandle.nullDevice
            process.standardError = FileHandle.nullDevice
            try process.run()
            process.waitUntilExit()
        }.value
    }
}

struct MediaRemoteCommandSender: Sendable {
    private let executableURL: URL
    private let scriptURL: URL
    private let frameworkURL: URL
    private let processRunner: any MediaRemoteProcessRunning

    init?(
        bundle: Bundle = .main,
        processRunner: any MediaRemoteProcessRunning = FoundationMediaRemoteProcessRunner()
    ) {
        guard
            let scriptURL = bundle.url(forResource: "mediaremote-adapter", withExtension: "pl"),
            let privateFrameworksPath = bundle.privateFrameworksPath
        else {
            return nil
        }

        self.init(
            executableURL: URL(fileURLWithPath: "/usr/bin/perl"),
            scriptURL: scriptURL,
            frameworkURL: URL(fileURLWithPath: privateFrameworksPath)
                .appendingPathComponent("MediaRemoteAdapter.framework"),
            processRunner: processRunner
        )
    }

    init(
        executableURL: URL,
        scriptURL: URL,
        frameworkURL: URL,
        processRunner: any MediaRemoteProcessRunning
    ) {
        self.executableURL = executableURL
        self.scriptURL = scriptURL
        self.frameworkURL = frameworkURL
        self.processRunner = processRunner
    }

    func send(_ command: MediaRemoteCommand) async {
        let invocation = MediaRemoteProcessInvocation(
            executableURL: executableURL,
            arguments: [
                scriptURL.path,
                frameworkURL.path,
                "send",
                String(command.rawValue),
            ]
        )

        try? await processRunner.run(invocation)
    }
}
