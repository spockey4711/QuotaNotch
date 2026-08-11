//
//  AppIcons.swift
//  QuotaNotch
//

import AppKit

func appIconImage(for bundleIdentifier: String) -> NSImage? {
    guard let applicationURL = NSWorkspace.shared.urlForApplication(
        withBundleIdentifier: bundleIdentifier
    ) else {
        return nil
    }

    let icon = NSWorkspace.shared.icon(forFile: applicationURL.path)
    icon.size = NSSize(width: 256, height: 256)
    return icon
}
