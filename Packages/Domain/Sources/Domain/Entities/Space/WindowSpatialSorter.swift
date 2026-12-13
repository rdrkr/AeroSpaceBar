// Copyright (c) 2026 AeroSpaceBar by Ronen Druker.

import Foundation

/// Produces the spatial order used for workspace window icons.
public enum WindowSpatialSorter {
    /// Bounds of the complete tiled snapshot.
    private struct SpatialBounds {
        let minX: Double
        let minY: Double
        let maxX: Double
        let maxY: Double
    }

    /// Orders framed windows clockwise from the top left, outside in.
    ///
    /// Windows without usable bounds are retained after framed windows in
    /// window-ID order. Ties also use the window ID, keeping repeated windows
    /// from the same application independent and deterministic.
    public static func order(_ windows: [Window]) -> [Window] {
        let framed = windows.filter { $0.frame != nil }
        let unframed = windows.filter { $0.frame == nil }.sorted { $0.id < $1.id }
        return orderFramed(framed) + unframed
    }

    private static func orderFramed(_ windows: [Window]) -> [Window] {
        guard windows.count > 1 else { return windows }

        let xPositions = clusteredPositions(windows.compactMap { $0.frame?.midX })
        let yPositions = clusteredPositions(windows.compactMap { $0.frame?.midY })

        if yPositions.count == 1 {
            return windows.sorted { lhs, rhs in
                compare(lhs, rhs, by: { $0.frame?.midX ?? 0 })
            }
        }

        if xPositions.count == 1 {
            return windows.sorted { lhs, rhs in
                compare(lhs, rhs, by: { $0.frame?.midY ?? 0 })
            }
        }

        if let leadingWindow = fullHeightLeadingWindow(in: windows) {
            let remaining = windows.filter { $0.id != leadingWindow.id }
            return [leadingWindow] + orderFramed(remaining)
        }

        let rings = Dictionary(grouping: windows) { window in
            ringDepth(of: window, xPositions: xPositions, yPositions: yPositions)
        }

        return rings.keys.sorted().flatMap { depth in
            rings[depth].map(orderRing) ?? []
        }
    }

    private static func orderRing(_ windows: [Window]) -> [Window] {
        guard
            windows.count > 1,
            let topLeftWindow = windows.min(by: isTopLeft),
            let topLeftFrame = topLeftWindow.frame
        else { return windows }

        let bounds = boundingFrame(of: windows)
        let centerX = (bounds.minX + bounds.maxX) / 2
        let centerY = (bounds.minY + bounds.maxY) / 2
        let startAngle = atan2(topLeftFrame.midY - centerY, topLeftFrame.midX - centerX)

        return windows.sorted { lhs, rhs in
            let lhsAngle = clockwiseAngle(of: lhs, centerX: centerX, centerY: centerY, startAngle: startAngle)
            let rhsAngle = clockwiseAngle(of: rhs, centerX: centerX, centerY: centerY, startAngle: startAngle)
            if abs(lhsAngle - rhsAngle) > 0.000001 {
                return lhsAngle < rhsAngle
            }

            return compare(lhs, rhs, by: { $0.frame?.midY ?? 0 })
        }
    }

    private static func isTopLeft(_ lhs: Window, _ rhs: Window) -> Bool {
        let lhsY = lhs.frame?.midY ?? .infinity
        let rhsY = rhs.frame?.midY ?? .infinity
        if abs(lhsY - rhsY) > 0.000001 {
            return lhsY < rhsY
        }

        let lhsX = lhs.frame?.midX ?? .infinity
        let rhsX = rhs.frame?.midX ?? .infinity
        if abs(lhsX - rhsX) > 0.000001 {
            return lhsX < rhsX
        }
        return lhs.id < rhs.id
    }

    private static func fullHeightLeadingWindow(in windows: [Window]) -> Window? {
        let bounds = boundingFrame(of: windows)
        let candidates = windows.filter { window in
            guard let frame = window.frame else { return false }

            return approximatelyEqual(frame.x, bounds.minX) &&
                approximatelyEqual(frame.y, bounds.minY) &&
                approximatelyEqual(frame.maxY, bounds.maxY)
        }

        guard candidates.count == 1, let candidate = candidates.first, let candidateFrame = candidate.frame else {
            return nil
        }

        let remaining = windows.filter { $0.id != candidate.id }
        guard
            !remaining.isEmpty,
            remaining.allSatisfy({ ($0.frame?.x ?? -Double.infinity) >= candidateFrame.maxX - 1 }) else { return nil }

        return candidate
    }

    private static func ringDepth(of window: Window, xPositions: [Double], yPositions: [Double]) -> Int {
        guard let frame = window.frame else { return .max }

        let xIndex = nearestIndex(to: frame.midX, in: xPositions)
        let yIndex = nearestIndex(to: frame.midY, in: yPositions)
        return min(xIndex, xPositions.count - 1 - xIndex, yIndex, yPositions.count - 1 - yIndex)
    }

    private static func clockwiseAngle(
        of window: Window,
        centerX: Double,
        centerY: Double,
        startAngle: Double
    ) -> Double {
        guard let frame = window.frame else { return .infinity }

        let angle = atan2(frame.midY - centerY, frame.midX - centerX)
        let normalized = (angle - startAngle).truncatingRemainder(dividingBy: 2 * Double.pi)
        return normalized >= 0 ? normalized : normalized + 2 * Double.pi
    }

    private static func boundingFrame(of windows: [Window]) -> SpatialBounds {
        let frames = windows.compactMap(\.frame)
        return SpatialBounds(
            minX: frames.map(\.x).min() ?? 0,
            minY: frames.map(\.y).min() ?? 0,
            maxX: frames.map(\.maxX).max() ?? 1,
            maxY: frames.map(\.maxY).max() ?? 1
        )
    }

    private static func clusteredPositions(_ positions: [Double]) -> [Double] {
        positions.sorted().reduce(into: []) { result, position in
            if let last = result.last, approximatelyEqual(last, position) {
                result[result.count - 1] = (last + position) / 2
            } else {
                result.append(position)
            }
        }
    }

    private static func nearestIndex(to position: Double, in positions: [Double]) -> Int {
        positions.enumerated()
            .min { lhs, rhs in
                abs(lhs.element - position) < abs(rhs.element - position)
            }?.offset ?? 0
    }

    private static func approximatelyEqual(_ lhs: Double, _ rhs: Double) -> Bool {
        abs(lhs - rhs) <= 1
    }

    private static func compare(_ lhs: Window, _ rhs: Window, by value: (Window) -> Double) -> Bool {
        let lhsValue = value(lhs)
        let rhsValue = value(rhs)
        if abs(lhsValue - rhsValue) > 0.000001 {
            return lhsValue < rhsValue
        }
        return lhs.id < rhs.id
    }
}
