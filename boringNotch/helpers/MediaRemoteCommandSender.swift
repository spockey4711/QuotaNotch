//
//  MediaRemoteCommandSender.swift
//  QuotaNotch
//

import Darwin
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

enum MediaRemoteProcessError: Error, Equatable {
    case launchFailed
    case timedOut
    case unsuccessfulExit(Int32)
    case unavailable
}

enum MediaRemoteProcessTerminator {
    static func stopAndReap(_ process: Process) async {
        guard process.processIdentifier > 0 else { return }
        if process.isRunning {
            process.terminate()
            try? await Task.sleep(for: .milliseconds(100))
        }
        if process.isRunning {
            kill(process.processIdentifier, SIGKILL)
        }
        await Task.detached(priority: .userInitiated) {
            process.waitUntilExit()
        }.value
    }
}

struct FoundationMediaRemoteProcessRunner: MediaRemoteProcessRunning {
    private enum Outcome: Sendable {
        case exited(Int32)
        case timedOut
    }

    private let timeout: Duration

    init(timeout: Duration = .seconds(5)) {
        self.timeout = timeout
    }

    func run(_ invocation: MediaRemoteProcessInvocation) async throws {
        let process = Process()
        process.executableURL = invocation.executableURL
        process.arguments = invocation.arguments
        process.standardOutput = FileHandle.nullDevice
        process.standardError = FileHandle.nullDevice

        let terminationStatuses = AsyncStream<Int32> { continuation in
            process.terminationHandler = { completedProcess in
                continuation.yield(completedProcess.terminationStatus)
                continuation.finish()
            }
        }

        do {
            try process.run()
        } catch {
            throw MediaRemoteProcessError.launchFailed
        }

        let outcome = await withTaskGroup(of: Outcome.self) { group in
            group.addTask {
                var iterator = terminationStatuses.makeAsyncIterator()
                return .exited(await iterator.next() ?? -1)
            }
            group.addTask {
                try? await Task.sleep(for: timeout)
                return .timedOut
            }

            let firstOutcome = await group.next() ?? .timedOut
            if case .timedOut = firstOutcome {
                await MediaRemoteProcessTerminator.stopAndReap(process)
            }
            group.cancelAll()
            return firstOutcome
        }

        switch outcome {
        case .timedOut:
            throw MediaRemoteProcessError.timedOut
        case .exited(let status) where status != 0:
            throw MediaRemoteProcessError.unsuccessfulExit(status)
        case .exited:
            return
        }
    }
}

actor MediaRemoteCommandSender {
    private let executableURL: URL
    private let scriptURL: URL
    private let frameworkURL: URL
    private let processRunner: any MediaRemoteProcessRunning
    private var failed = false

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

    func send(_ command: MediaRemoteCommand) async throws {
        guard !failed else {
            throw MediaRemoteProcessError.unavailable
        }

        let invocation = MediaRemoteProcessInvocation(
            executableURL: executableURL,
            arguments: [
                scriptURL.path,
                frameworkURL.path,
                "send",
                String(command.rawValue),
            ]
        )

        do {
            try await processRunner.run(invocation)
        } catch {
            failed = true
            throw error
        }
    }
}
