//
//  BoringViewCoordinator.swift
//  QuotaNotch
//

import AppKit
import SwiftUI

@MainActor
final class BoringViewCoordinator: ObservableObject {
    static let shared = BoringViewCoordinator()

    @AppStorage("firstLaunch") var firstLaunch = true
    @AppStorage("showWhatsNew") var showWhatsNew = true

    @AppStorage("preferred_screen_name") private var legacyPreferredScreenName: String?

    @AppStorage("preferred_screen_uuid") var preferredScreenUUID: String? {
        didSet {
            if let preferredScreenUUID {
                selectedScreenUUID = preferredScreenUUID
            }
            NotificationCenter.default.post(name: .selectedScreenChanged, object: nil)
        }
    }

    @Published var selectedScreenUUID = NSScreen.main?.displayUUID ?? ""

    private init() {
        if preferredScreenUUID == nil,
           let legacyPreferredScreenName,
           let screen = NSScreen.screens.first(where: { $0.localizedName == legacyPreferredScreenName }) {
            preferredScreenUUID = screen.displayUUID
            self.legacyPreferredScreenName = nil
        }

        if preferredScreenUUID == nil {
            preferredScreenUUID = NSScreen.main?.displayUUID
        }
        selectedScreenUUID = preferredScreenUUID ?? NSScreen.main?.displayUUID ?? ""
    }
}
