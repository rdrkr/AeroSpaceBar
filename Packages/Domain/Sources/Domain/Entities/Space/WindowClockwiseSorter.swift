// Copyright (c) 2026 AeroSpaceBar by Ronen Druker.

import Foundation

/// Orders windows deterministically in clockwise spatial order based on their screen frames.
///
/// Geometry is passed separately from `Window` so that minor pixel jitter does not
/// alter `Window` equality or trigger unnecessary UI re-renders.
public enum WindowClockwiseSorter {
    /// Maximum midpoint spread relative to minimum dimension for a single-row or single-column strip.
    private static let stripSpreadRatio: Double = 0.35

    /// Minimum distance in points from the bounding-box center for a window to be treated as on the perimeter.
    private static let centerDistanceThreshold: Double = 1.0

    /// Tolerance around `+π` used to normalize the `-π / +π` seam to `-π`.
    private static let seamTolerance: Double = 1e-6

    /// Returns `windows` ordered clockwise by their spatial frames in `frames`.
    ///
    /// Windows with valid frames are ordered first, followed by any unframed windows
    /// sorted by `id` ascending.
    /// - Parameters:
    ///   - windows: The windows to order
    ///   - frames: A lookup table mapping window IDs to their screen-space frames
    /// - Returns: The deterministically ordered array of windows
    public static func order(_ windows: [Window], frames: [Int: WindowFrame]) -> [Window] {
        var framed: [(window: Window, frame: WindowFrame)] = []
        var unframed: [Window] = []

        for window in windows {
            if let frame = frames[window.id] {
                framed.append((window, frame))
            } else {
                unframed.append(window)
            }
        }

        unframed.sort { $0.id < $1.id }

        guard framed.count > 1 else {
            return framed.map(\.window) + unframed
        }

        if isSingleRow(framed) {
            let sorted = framed.sorted { lhs, rhs in
                if lhs.frame.midX != rhs.frame.midX {
                    return lhs.frame.midX < rhs.frame.midX
                }
                return lhs.window.id < rhs.window.id
            }
            return sorted.map(\.window) + unframed
        }

        if isSingleColumn(framed) {
            let sorted = framed.sorted { lhs, rhs in
                if lhs.frame.midY != rhs.frame.midY {
                    return lhs.frame.midY < rhs.frame.midY
                }
                return lhs.window.id < rhs.window.id
            }
            return sorted.map(\.window) + unframed
        }

        let orderedFramed = sortClockwise2D(framed)
        return orderedFramed + unframed
    }

    // MARK: - Private Helpers

    /// Checks whether all framed windows form a single horizontal strip.
    private static func isSingleRow(_ framed: [(window: Window, frame: WindowFrame)]) -> Bool {
        let midYs = framed.map(\.frame.midY)
        let heights = framed.map(\.frame.height)
        guard let minMidY = midYs.min(), let maxMidY = midYs.max(), let minHeight = heights.min() else {
            return false
        }

        return (maxMidY - minMidY) <= stripSpreadRatio * minHeight
    }

    /// Checks whether all framed windows form a single vertical strip.
    private static func isSingleColumn(_ framed: [(window: Window, frame: WindowFrame)]) -> Bool {
        let midXs = framed.map(\.frame.midX)
        let widths = framed.map(\.frame.width)
        guard let minMidX = midXs.min(), let maxMidX = midXs.max(), let minWidth = widths.min() else {
            return false
        }

        return (maxMidX - minMidX) <= stripSpreadRatio * minWidth
    }

    /// A perimeter window paired with its frame and normalized polar angle.
    private struct PerimeterEntry {
        let window: Window
        let frame: WindowFrame
        let angle: Double
    }

    /// Sorts framed windows in 2D clockwise polar order starting from 9 o'clock (`-π`).
    private static func sortClockwise2D(_ framed: [(window: Window, frame: WindowFrame)]) -> [Window] {
        guard
            let minX = framed.map(\.frame.x).min(),
            let minY = framed.map(\.frame.y).min(),
            let maxX = framed.map(\.frame.maxX).max(),
            let maxY = framed.map(\.frame.maxY).max()
        else {
            return framed.map(\.window)
        }

        let centerX = (minX + maxX) / 2
        let centerY = (minY + maxY) / 2

        var perimeter: [PerimeterEntry] = []
        var centered: [Window] = []

        for entry in framed {
            let deltaX = entry.frame.midX - centerX
            let deltaY = entry.frame.midY - centerY
            if hypot(deltaX, deltaY) < centerDistanceThreshold {
                centered.append(entry.window)
            } else {
                let rawAngle = atan2(deltaY, deltaX)
                let normalizedAngle = abs(rawAngle - .pi) < seamTolerance ? -.pi : rawAngle
                perimeter.append(PerimeterEntry(window: entry.window, frame: entry.frame, angle: normalizedAngle))
            }
        }

        perimeter.sort { lhs, rhs in
            if lhs.angle != rhs.angle {
                return lhs.angle < rhs.angle
            }
            if lhs.frame.midY != rhs.frame.midY {
                return lhs.frame.midY < rhs.frame.midY
            }
            if lhs.frame.midX != rhs.frame.midX {
                return lhs.frame.midX < rhs.frame.midX
            }
            return lhs.window.id < rhs.window.id
        }

        centered.sort { $0.id < $1.id }

        return perimeter.map(\.window) + centered
    }
}
