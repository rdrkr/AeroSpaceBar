// Copyright (c) 2026 AeroSpaceBar by Ronen Druker.

import Foundation

/// Controls how window icons are ordered inside every workspace.
public enum WindowIconOrder: String, Codable, CaseIterable, Sendable {
    /// Sort by AeroSpace's stable window identifier.
    case windowID = "window-id"

    /// Sort clockwise from the top-left window, proceeding from the outside in.
    case spatial
}
