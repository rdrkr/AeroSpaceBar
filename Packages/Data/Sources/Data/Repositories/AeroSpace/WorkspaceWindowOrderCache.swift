// Copyright (c) 2026 AeroSpaceBar by Ronen Druker.

import Domain
import Foundation

/// Keeps the last complete, reliable spatial order independently for each workspace.
final class WorkspaceWindowOrderCache {
    /// One workspace's last complete geometry snapshot.
    private struct Snapshot {
        let orderedIDs: [Int]
        let frames: [Int: WindowFrame]
    }

    private var snapshots: [String: Snapshot] = [:]

    /// Orders windows without ever removing a window from the supplied snapshot.
    ///
    /// Only a focused workspace whose every window has fresh bounds replaces its
    /// cache. Hidden workspaces and transitional partial snapshots reuse the last
    /// reliable order; newly arrived IDs are appended in stable ID order.
    func order(
        _ windows: [Window],
        workspace: String,
        isFocused: Bool,
        mode: WindowIconOrder
    ) -> [Window] {
        guard mode == .spatial else { return windows.sorted { $0.id < $1.id } }

        let snapshot = snapshots[workspace]
        guard isFocused else {
            return orderUsingCachedIDs(windows, snapshot: snapshot)
        }

        let hasReliableGeometry = windows.allSatisfy { $0.frame != nil } && !hasOverlappingFrames(in: windows)
        if !hasReliableGeometry, snapshot != nil {
            return orderUsingCachedIDs(windows, snapshot: snapshot)
        }

        let hydratedWindows = windows.map { window in
            var hydratedWindow = window
            if hydratedWindow.frame == nil {
                hydratedWindow.frame = snapshot?.frames[window.id]
            }
            return hydratedWindow
        }
        let orderedWindows = WindowSpatialSorter.order(hydratedWindows)

        if hasReliableGeometry {
            if orderedWindows.isEmpty {
                snapshots.removeValue(forKey: workspace)
            } else {
                snapshots[workspace] = Snapshot(
                    orderedIDs: orderedWindows.map(\.id),
                    frames: Dictionary(uniqueKeysWithValues: orderedWindows.compactMap { window in
                        window.frame.map { (window.id, $0) }
                    })
                )
            }
        }

        return orderedWindows
    }

    /// Detects positive-area overlaps that indicate an in-flight tiled layout.
    private func hasOverlappingFrames(in windows: [Window]) -> Bool {
        for lhsIndex in windows.indices {
            guard let lhs = windows[lhsIndex].frame else { continue }

            for rhsIndex in windows.indices.dropFirst(lhsIndex + 1) {
                guard let rhs = windows[rhsIndex].frame else { continue }

                let overlapWidth = min(lhs.maxX, rhs.maxX) - max(lhs.x, rhs.x)
                let overlapHeight = min(lhs.maxY, rhs.maxY) - max(lhs.y, rhs.y)
                if overlapWidth > 1, overlapHeight > 1 {
                    return true
                }
            }
        }

        return false
    }

    /// Applies a cached ID order while preserving and stably placing unknown windows.
    private func orderUsingCachedIDs(_ windows: [Window], snapshot: Snapshot?) -> [Window] {
        guard let snapshot else { return windows.sorted { $0.id < $1.id } }

        let ranks = Dictionary(uniqueKeysWithValues: snapshot.orderedIDs.enumerated().map { ($0.element, $0.offset) })
        return windows.sorted { lhs, rhs in
            switch (ranks[lhs.id], ranks[rhs.id]) {
            case let (lhsRank?, rhsRank?):
                lhsRank == rhsRank ? lhs.id < rhs.id : lhsRank < rhsRank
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
