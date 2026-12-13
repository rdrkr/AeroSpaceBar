// Copyright (c) 2026 AeroSpaceBar by Ronen Druker.

import Foundation

/// A window's bounds in macOS screen coordinates, with the origin at the top left.
public struct WindowFrame: Codable, Hashable, Sendable {
    /// The horizontal coordinate of the window's left edge.
    public let x: Double

    /// The vertical coordinate of the window's top edge.
    public let y: Double

    /// The window width.
    public let width: Double

    /// The window height.
    public let height: Double

    /// Creates validated window bounds.
    public init?(x: Double, y: Double, width: Double, height: Double) {
        guard
            x.isFinite,
            y.isFinite,
            width.isFinite,
            height.isFinite,
            width > 0,
            height > 0 else { return nil }

        self.x = x
        self.y = y
        self.width = width
        self.height = height
    }

    /// The horizontal center of the window.
    public var midX: Double {
        x + width / 2
    }

    /// The vertical center of the window.
    public var midY: Double {
        y + height / 2
    }

    /// The horizontal coordinate of the window's right edge.
    public var maxX: Double {
        x + width
    }

    /// The vertical coordinate of the window's bottom edge.
    public var maxY: Double {
        y + height
    }
}
