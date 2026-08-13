//
//  LegacyPreferenceCleanerTests.swift
//  QuotaNotchTests
//

import XCTest

final class LegacyPreferenceCleanerTests: XCTestCase {
    func testClearRemovesLegacyValuesAndPreservesCurrentPreferences() throws {
        let suiteName = "LegacyPreferenceCleanerTests.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }

        for key in LegacyPreferenceCleaner.removedKeys {
            defaults.set("legacy", forKey: key)
            defaults.set("shortcut", forKey: "KeyboardShortcuts_\(key)")
        }
        defaults.set(true, forKey: "openNotchOnHover")

        LegacyPreferenceCleaner.clear(from: defaults)

        for key in LegacyPreferenceCleaner.removedKeys {
            XCTAssertNil(defaults.object(forKey: key), "Expected \(key) to be removed")
            XCTAssertNil(
                defaults.object(forKey: "KeyboardShortcuts_\(key)"),
                "Expected the legacy shortcut for \(key) to be removed"
            )
        }
        XCTAssertEqual(defaults.object(forKey: "openNotchOnHover") as? Bool, true)
    }

    func testClearIsIdempotent() throws {
        let suiteName = "LegacyPreferenceCleanerTests.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }

        defaults.set(true, forKey: "showWhatsNew")

        LegacyPreferenceCleaner.clear(from: defaults)
        LegacyPreferenceCleaner.clear(from: defaults)

        XCTAssertNil(defaults.object(forKey: "showWhatsNew"))
    }

    func testClearRemovesUpdaterWindowState() throws {
        let suiteName = "LegacyPreferenceCleanerTests.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }

        defaults.set(
            "490 411 599 402 0 0 1512 950 ",
            forKey: "NSWindow Frame SUUpdateAlert2"
        )

        LegacyPreferenceCleaner.clear(from: defaults)

        XCTAssertNil(defaults.object(forKey: "NSWindow Frame SUUpdateAlert2"))
    }

    func testClearRemovesObsoleteMediaPolicyPreferences() throws {
        let suiteName = "LegacyPreferenceCleanerTests.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }

        defaults.set("Spotify", forKey: "mediaController")
        defaults.set(3.0, forKey: "waitInterval")

        LegacyPreferenceCleaner.clear(from: defaults)

        XCTAssertNil(defaults.object(forKey: "mediaController"))
        XCTAssertNil(defaults.object(forKey: "waitInterval"))
    }
}
