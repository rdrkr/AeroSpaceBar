// Copyright (c) 2026 AeroSpaceBar by Ronen Druker.

import Foundation

/// A validated, immutable screen-space rectangle representing a window's frame.
///
/// Coordinates use macOS screen-space conventions where the origin `(x, y)` is
/// at the top-left of the primary display and `y` increases downward.
public struct WindowFrame: Sendable, Equatable, Hashable, Codable {
    // swiftlint:disable identifier_name
    /// The X coordinate of the frame's origin.
    public let x: Double

    /// The Y coordinate of the frame's origin.
    public let y: Double
    // swiftlint:enable identifier_name

    /// The width of the frame, guaranteed to be strictly positive and finite.
    public let width: Double

    /// The height of the frame, guaranteed to be strictly positive and finite.
    public let height: Double

    /// The X coordinate of the frame's horizontal midpoint.
    public var midX: Double {
        x + width / 2
    }

    /// The Y coordinate of the frame's vertical midpoint.
    public var midY: Double {
        y + height / 2
    }

    /// The maximum X coordinate of the frame (`x + width`).
    public var maxX: Double {
        x + width
    }

    /// The maximum Y coordinate of the frame (`y + height`).
    public var maxY: Double {
        y + height
    }

    // swiftlint:disable identifier_name
    /// Creates a validated window frame.
    ///
    /// Returns `nil` if any coordinate or dimension is non-finite, or if
    /// `width <= 0` or `height <= 0`.
    /// - Parameters:
    ///   - x: The X coordinate of the frame's origin
    ///   - y: The Y coordinate of the frame's origin
    ///   - width: The width of the frame
    ///   - height: The height of the frame
    public init?(x: Double, y: Double, width: Double, height: Double) {
        // swiftlint:enable identifier_name
        guard
            x.isFinite,
            y.isFinite,
            width.isFinite,
            height.isFinite,
            width > 0,
            height > 0
        else {
            return nil
        }

        self.x = x
        self.y = y
        self.width = width
        self.height = height
    }
}
