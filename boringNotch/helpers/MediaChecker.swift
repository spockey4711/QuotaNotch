//
//  MediaChecker.swift
//  boringNotch
//
//  Created by Alexander on 2025-07-26.
//

import Foundation

@MainActor
final class MediaChecker: Sendable {

    enum MediaCheckerError: Error {
        case missingResources
        case processExecutionFailed
    }

    private let processRunner: any MediaRemoteProcessRunning

    init(
        processRunner: any MediaRemoteProcessRunning = FoundationMediaRemoteProcessRunner(
            timeout: .seconds(10)
        )
    ) {
        self.processRunner = processRunner
    }

    func checkDeprecationStatus() async throws -> Bool {
        guard GenericNowPlayingPolicy.isSupported() else { return true }

        guard let scriptURL = Bundle.main.url(forResource: "mediaremote-adapter", withExtension: "pl"),
              let nowPlayingTestClientPath = Bundle.main.url(forResource: "MediaRemoteAdapterTestClient", withExtension: nil)?.path,
              let frameworkPath = Bundle.main.privateFrameworksPath?.appending("/MediaRemoteAdapter.framework")
        else {
            throw MediaCheckerError.missingResources
        }

        let invocation = MediaRemoteProcessInvocation(
            executableURL: URL(fileURLWithPath: "/usr/bin/perl"),
            arguments: [scriptURL.path, frameworkPath, nowPlayingTestClientPath, "test"]
        )

        do {
            try await processRunner.run(invocation)
        } catch {
            throw MediaCheckerError.processExecutionFailed
        }

        return false
    }
}
