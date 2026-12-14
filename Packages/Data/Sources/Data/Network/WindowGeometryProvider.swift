// Copyright (c) 2026 AeroSpaceBar by Ronen Druker.

import CoreGraphics
import Domain
import Foundation

/// Provides screen-space window frames for a given set of window identifiers.
public protocol WindowGeometryProviderProtocol: Sendable {
    /// Returns known screen-space frames keyed by window ID.
    /// - Parameter windowIDs: The window identifiers to look up
    /// - Returns: A dictionary mapping each found window ID to its validated `WindowFrame`
    func frames(for windowIDs: [Int]) -> [Int: WindowFrame]
}

/// Queries CoreGraphics (`CGWindowListCopyWindowInfo`) for on-screen window frames.
public struct CoreGraphicsWindowGeometryProvider: WindowGeometryProviderProtocol {
    /// Creates a CoreGraphics-backed window geometry provider.
    public init() { }

    /// Returns on-screen window frames for the requested positive `windowIDs`.
    /// - Parameter windowIDs: The window identifiers to look up
    /// - Returns: A dictionary mapping each found on-screen window ID to its `WindowFrame`
    public func frames(for windowIDs: [Int]) -> [Int: WindowFrame] {
        let requestedIDs = Set(windowIDs.filter { $0 > 0 })
        guard !requestedIDs.isEmpty else {
            return [:]
        }

        let options: CGWindowListOption = [.optionOnScreenOnly, .excludeDesktopElements]
        guard let windowInfoList = CGWindowListCopyWindowInfo(options, kCGNullWindowID) as? [[String: Any]] else {
            return [:]
        }

        var result: [Int: WindowFrame] = [:]
        let windowNumberKey = kCGWindowNumber as String
        let windowBoundsKey = kCGWindowBounds as String

        for info in windowInfoList {
            guard
                let windowID = (info[windowNumberKey] as? NSNumber)?.intValue,
                requestedIDs.contains(windowID),
                let boundsDict = info[windowBoundsKey] as? NSDictionary,
                let rect = CGRect(dictionaryRepresentation: boundsDict as CFDictionary),
                let frame = WindowFrame(
                    x: Double(rect.origin.x),
                    y: Double(rect.origin.y),
                    width: Double(rect.size.width),
                    height: Double(rect.size.height)
                )
            else {
                continue
            }

            result[windowID] = frame
        }

        return result
    }
}
