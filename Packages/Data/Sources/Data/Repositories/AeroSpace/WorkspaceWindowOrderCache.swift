// Copyright (c) 2026 AeroSpaceBar by Ronen Druker.

import Domain
import Foundation

/// Maintains the last known clockwise window order per workspace so off-screen
/// workspaces retain their spatial ordering when live window frames are unavailable.
public actor WorkspaceWindowOrderCache {
    /// Maps workspace IDs to their last known ordered window IDs.
    private var cachedOrderByWorkspace: [String: [Int]] = [:]

    /// Creates an empty workspace window order cache.
    public init() { }

    /// Orders the windows of every space in `spaces` and prunes workspaces that no longer exist.
    /// - Parameters:
    ///   - spaces: The spaces whose windows should be ordered
    ///   - frames: Live screen-space frames keyed by window ID
    /// - Returns: The spaces with their `windows` arrays ordered
    public func orderSpaces(_ spaces: [Space], frames: [Int: WindowFrame]) -> [Space] {
        let activeWorkspaceIDs = Set(spaces.map(\.id))
        cachedOrderByWorkspace = cachedOrderByWorkspace.filter { activeWorkspaceIDs.contains($0.key) }

        return spaces.map { space in
            var updatedSpace = space
            updatedSpace.windows = orderWindows(space.windows, in: space.id, frames: frames)
            return updatedSpace
        }
    }

    /// Orders `windows` for a single workspace using live frames when available and
    /// falling back to cached ordering for off-screen or unframed windows.
    /// - Parameters:
    ///   - windows: The current windows in the workspace
    ///   - workspaceID: The workspace identifier
    ///   - frames: Live screen-space frames keyed by window ID
    /// - Returns: The deterministically ordered windows for the workspace
    public func orderWindows(
        _ windows: [Window],
        in workspaceID: String,
        frames: [Int: WindowFrame]
    ) -> [Window] {
        guard !windows.isEmpty else {
            cachedOrderByWorkspace.removeValue(forKey: workspaceID)
            return []
        }

        var framedWindows: [Window] = []
        var unframedWindows: [Window] = []

        for window in windows {
            if frames[window.id] != nil {
                framedWindows.append(window)
            } else {
                unframedWindows.append(window)
            }
        }

        let previousOrder = cachedOrderByWorkspace[workspaceID] ?? []
        let ordered: [Window] = if framedWindows.isEmpty {
            orderUnframed(unframedWindows, cachedIDs: previousOrder)
        } else {
            WindowClockwiseSorter.order(framedWindows, frames: frames) +
                orderUnframed(unframedWindows, cachedIDs: previousOrder)
        }

        cachedOrderByWorkspace[workspaceID] = ordered.map(\.id)
        return ordered
    }

    /// Returns the cached window ID order for `workspaceID`, if any.
    /// - Parameter workspaceID: The workspace identifier
    /// - Returns: The cached array of window IDs, or `nil` if not cached
    public func cachedWindowIDs(for workspaceID: String) -> [Int]? {
        cachedOrderByWorkspace[workspaceID]
    }

    // MARK: - Private Helpers

    /// Orders unframed windows according to `cachedIDs`, placing unseen windows last by `id` ascending.
    private func orderUnframed(_ windows: [Window], cachedIDs: [Int]) -> [Window] {
        guard !cachedIDs.isEmpty else {
            return windows.sorted { $0.id < $1.id }
        }

        var rankByID: [Int: Int] = [:]
        for (index, id) in cachedIDs.enumerated() where rankByID[id] == nil {
            rankByID[id] = index
        }

        return windows.sorted { lhs, rhs in
            switch (rankByID[lhs.id], rankByID[rhs.id]) {
            case let (lhsRank?, rhsRank?):
                lhsRank < rhsRank
            case (_?, nil):
                true
            case (nil, _?):
                false
            case (nil, nil):
                lhs.id < rhs.id
            }
        }
    }
}
