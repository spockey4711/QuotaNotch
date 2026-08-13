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
    case waitFailed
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
        case waitFailed
        case timedOut
    }

    private let timeout: Duration
    private let terminationGrace: Duration

    init(
        timeout: Duration = .seconds(5),
        terminationGrace: Duration = .seconds(4)
    ) {
        self.timeout = timeout
        self.terminationGrace = terminationGrace
    }

    func run(_ invocation: MediaRemoteProcessInvocation) async throws {
        guard let processGroup = MediaRemoteProcessGroup.spawn(invocation) else {
            throw MediaRemoteProcessError.launchFailed
        }

        let outcome = await withTaskGroup(of: Outcome.self) { group in
            group.addTask {
                var status: Int32 = 0
                var result: pid_t = 0
                repeat {
                    result = waitpid(processGroup.leaderPID, &status, 0)
                } while result == -1 && errno == EINTR

                guard result == processGroup.leaderPID else {
                    return .waitFailed
                }
                return .exited(status)
            }
            group.addTask {
                try? await Task.sleep(for: timeout)
                return .timedOut
            }

            let firstOutcome = await group.next() ?? .timedOut
            if case .timedOut = firstOutcome {
                await processGroup.stopAfterTimeout(grace: terminationGrace)
            } else if processGroup.hasMembers {
                await processGroup.stopRemainingMembers(grace: terminationGrace)
            }
            group.cancelAll()
            return firstOutcome
        }

        switch outcome {
        case .timedOut:
            throw MediaRemoteProcessError.timedOut
        case .waitFailed:
            throw MediaRemoteProcessError.waitFailed
        case .exited(let status):
            let exitStatus = Self.exitStatus(from: status)
            guard exitStatus == 0 else {
                throw MediaRemoteProcessError.unsuccessfulExit(exitStatus)
            }
            return
        }
    }

    private static func exitStatus(from status: Int32) -> Int32 {
        let terminationSignal = status & 0x7f
        if terminationSignal == 0 {
            return (status >> 8) & 0xff
        }
        return 128 + terminationSignal
    }
}

private struct MediaRemoteProcessGroup: Sendable {
    let leaderPID: pid_t

    var hasMembers: Bool {
        guard leaderPID > 0 else { return false }
        errno = 0
        return kill(-leaderPID, 0) == 0 || errno == EPERM
    }

    static func spawn(_ invocation: MediaRemoteProcessInvocation) -> Self? {
        var attributes: posix_spawnattr_t?
        var fileActions: posix_spawn_file_actions_t?
        guard posix_spawnattr_init(&attributes) == 0 else { return nil }
        defer { posix_spawnattr_destroy(&attributes) }
        guard posix_spawn_file_actions_init(&fileActions) == 0 else { return nil }
        defer { posix_spawn_file_actions_destroy(&fileActions) }

        let flags = Int16(POSIX_SPAWN_SETPGROUP)
        guard
            posix_spawnattr_setflags(&attributes, flags) == 0,
            posix_spawnattr_setpgroup(&attributes, 0) == 0,
            posix_spawn_file_actions_addopen(
                &fileActions,
                STDOUT_FILENO,
                "/dev/null",
                O_WRONLY,
                0
            ) == 0,
            posix_spawn_file_actions_addopen(
                &fileActions,
                STDERR_FILENO,
                "/dev/null",
                O_WRONLY,
                0
            ) == 0
        else {
            return nil
        }

        let arguments = [invocation.executableURL.path] + invocation.arguments
        let environment = ProcessInfo.processInfo.environment.map { "\($0.key)=\($0.value)" }
        let argumentPointers = arguments.map { strdup($0) } + [nil]
        let environmentPointers = environment.map { strdup($0) } + [nil]
        defer {
            for case let pointer? in argumentPointers {
                free(UnsafeMutableRawPointer(pointer))
            }
            for case let pointer? in environmentPointers {
                free(UnsafeMutableRawPointer(pointer))
            }
        }

        var mutableArguments = argumentPointers
        var mutableEnvironment = environmentPointers
        var processID: pid_t = 0
        let spawnResult = posix_spawn(
            &processID,
            invocation.executableURL.path,
            &fileActions,
            &attributes,
            &mutableArguments,
            &mutableEnvironment
        )
        guard spawnResult == 0, processID > 0 else { return nil }
        return Self(leaderPID: processID)
    }

    func stopAfterTimeout(grace: Duration) async {
        guard leaderPID > 0 else { return }
        kill(leaderPID, SIGTERM)
        await waitForExit(upTo: grace)
        await forceStopRemainingMembers()
    }

    func stopRemainingMembers(grace: Duration) async {
        guard hasMembers else { return }
        kill(-leaderPID, SIGTERM)
        await waitForExit(upTo: grace)
        await forceStopRemainingMembers()
    }

    private func forceStopRemainingMembers() async {
        guard hasMembers else { return }
        kill(-leaderPID, SIGKILL)
        await waitForExit(upTo: .seconds(1))
    }

    private func waitForExit(upTo duration: Duration) async {
        let clock = ContinuousClock()
        let startedAt = clock.now
        while hasMembers && startedAt.duration(to: clock.now) < duration {
            try? await Task.sleep(for: .milliseconds(20))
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
