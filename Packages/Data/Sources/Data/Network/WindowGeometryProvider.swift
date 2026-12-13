// Copyright (c) 2026 AeroSpaceBar by Ronen Druker.

import CoreGraphics
import Domain
import Foundation

/// Supplies native window bounds without changing or activating any window.
public protocol WindowGeometryProviderProtocol: Sendable {
    /// Returns bounds keyed by native CoreGraphics window ID.
    func frames(for windowIDs: [Int]) async -> [Int: WindowFrame]
}

/// Reads all visible window bounds in one CoreGraphics query.
public struct CoreGraphicsWindowGeometryProvider: WindowGeometryProviderProtocol {
    /// Creates the provider.
    public init() { }

    /// Reads only on-screen windows; hidden-workspace windows simply have no entry.
    public func frames(for windowIDs: [Int]) -> [Int: WindowFrame] {
        let requestedIDs = Set(windowIDs.filter { $0 > 0 })
        guard !requestedIDs.isEmpty else { return [:] }

        let options: CGWindowListOption = [.optionOnScreenOnly, .excludeDesktopElements]
        guard let descriptions = CGWindowListCopyWindowInfo(options, kCGNullWindowID) as? [[String: Any]] else {
            return [:]
        }

        return descriptions.reduce(into: [Int: WindowFrame]()) { result, description in
            guard
                let number = description[kCGWindowNumber as String] as? NSNumber,
                let bounds = description[kCGWindowBounds as String] as? [String: Any],
                let frame = frame(from: bounds)
            else { return }

            let windowID = number.intValue
            guard requestedIDs.contains(windowID) else { return }

            result[windowID] = frame
        }
    }

    /// Converts CoreGraphics' dictionary representation into validated bounds.
    private func frame(from bounds: [String: Any]) -> WindowFrame? {
        guard
            let x = bounds["X"] as? NSNumber,
            let y = bounds["Y"] as? NSNumber,
            let width = bounds["Width"] as? NSNumber,
            let height = bounds["Height"] as? NSNumber
        else { return nil }

        return WindowFrame(
            x: x.doubleValue,
            y: y.doubleValue,
            width: width.doubleValue,
            height: height.doubleValue
        )
    }
}
