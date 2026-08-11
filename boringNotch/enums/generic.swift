//
//  generic.swift
//  QuotaNotch
//

import Defaults

public enum Style {
    case notch
    case floating
}

public enum NotchState {
    case closed
    case open
}

enum WindowHeightMode: String, Defaults.Serializable {
    case matchMenuBar = "Match menu bar height"
    case matchRealNotchSize = "Match real notch height"
    case custom = "Custom height"
}
