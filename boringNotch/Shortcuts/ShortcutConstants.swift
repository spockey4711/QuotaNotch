//
//  ShortcutConstants.swift
//  QuotaNotch
//

import KeyboardShortcuts

extension KeyboardShortcuts.Name {
    static let toggleNotchOpen = Self(
        "toggleNotchOpen",
        default: .init(.i, modifiers: [.command, .shift])
    )
}
