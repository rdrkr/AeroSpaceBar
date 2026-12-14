// Copyright (c) 2026 AeroSpaceBar by Ronen Druker.

@testable import Data
import Domain
import Nimble
import XCTest

final class WorkspaceWindowOrderCacheTests: XCTestCase {
    func testLiveUpdateOrdersClockwiseAndCachesOrder() async throws {
        let cache = WorkspaceWindowOrderCache()
        let windows = [makeWindow(id: 2), makeWindow(id: 1), makeWindow(id: 3)]
        let frames: [Int: WindowFrame] = try [
            1: XCTUnwrap(WindowFrame(x: 500, y: 0, width: 500, height: 500)),
            2: XCTUnwrap(WindowFrame(x: 500, y: 500, width: 500, height: 500)),
            3: XCTUnwrap(WindowFrame(x: 0, y: 0, width: 500, height: 1_000))
        ]

        let ordered = await cache.orderWindows(windows, in: "1", frames: frames)
        expect(ordered.map(\.id)) == [3, 1, 2]

        let cached = await cache.cachedWindowIDs(for: "1")
        expect(cached) == [3, 1, 2]
    }

    func testOffScreenWorkspaceRetainsCachedOrder() async throws {
        let cache = WorkspaceWindowOrderCache()
        let windows = [makeWindow(id: 2), makeWindow(id: 1), makeWindow(id: 3)]
        let liveFrames: [Int: WindowFrame] = try [
            1: XCTUnwrap(WindowFrame(x: 500, y: 0, width: 500, height: 500)),
            2: XCTUnwrap(WindowFrame(x: 500, y: 500, width: 500, height: 500)),
            3: XCTUnwrap(WindowFrame(x: 0, y: 0, width: 500, height: 1_000))
        ]

        _ = await cache.orderWindows(windows, in: "1", frames: liveFrames)

        // Workspace goes off-screen (no live frames, windows arrive in arbitrary order)
        let offScreen = await cache.orderWindows(
            [makeWindow(id: 1), makeWindow(id: 2), makeWindow(id: 3)],
            in: "1",
            frames: [:]
        )
        expect(offScreen.map(\.id)) == [3, 1, 2]
    }

    func testOffScreenNewWindowsAppendedByIDAscendingAndClosedWindowsPruned() async throws {
        let cache = WorkspaceWindowOrderCache()
        let liveFrames: [Int: WindowFrame] = try [
            10: XCTUnwrap(WindowFrame(x: 0, y: 0, width: 500, height: 1_000)),
            20: XCTUnwrap(WindowFrame(x: 500, y: 0, width: 500, height: 1_000))
        ]

        _ = await cache.orderWindows([makeWindow(id: 20), makeWindow(id: 10)], in: "1", frames: liveFrames)

        // Window 10 closed; windows 5 and 30 added while off-screen
        let updated = await cache.orderWindows(
            [makeWindow(id: 30), makeWindow(id: 20), makeWindow(id: 5)],
            in: "1",
            frames: [:]
        )
        expect(updated.map(\.id)) == [20, 5, 30]

        let cached = await cache.cachedWindowIDs(for: "1")
        expect(cached) == [20, 5, 30]
    }

    func testPartialFramesOrderFramedClockwiseThenCachedUnframed() async throws {
        let cache = WorkspaceWindowOrderCache()
        let initialFrames: [Int: WindowFrame] = try [
            1: XCTUnwrap(WindowFrame(x: 0, y: 0, width: 300, height: 1_000)),
            2: XCTUnwrap(WindowFrame(x: 300, y: 0, width: 300, height: 1_000)),
            3: XCTUnwrap(WindowFrame(x: 600, y: 0, width: 300, height: 1_000))
        ]
        _ = await cache.orderWindows(
            [makeWindow(id: 3), makeWindow(id: 2), makeWindow(id: 1)],
            in: "1",
            frames: initialFrames
        )

        // Only windows 2 and 3 have live frames; window 1 is unframed (was cached), window 4 is unseen
        let partialFrames: [Int: WindowFrame] = try [
            2: XCTUnwrap(WindowFrame(x: 500, y: 0, width: 500, height: 1_000)),
            3: XCTUnwrap(WindowFrame(x: 0, y: 0, width: 500, height: 1_000))
        ]
        let ordered = await cache.orderWindows(
            [makeWindow(id: 4), makeWindow(id: 1), makeWindow(id: 2), makeWindow(id: 3)],
            in: "1",
            frames: partialFrames
        )
        expect(ordered.map(\.id)) == [3, 2, 1, 4]
    }

    func testOrderSpacesPrunesRemovedWorkspaces() async throws {
        let cache = WorkspaceWindowOrderCache()
        let frames: [Int: WindowFrame] = try [
            1: XCTUnwrap(WindowFrame(x: 0, y: 0, width: 500, height: 500)),
            2: XCTUnwrap(WindowFrame(x: 500, y: 0, width: 500, height: 500))
        ]

        let space1 = Space(id: "1", windows: [makeWindow(id: 2), makeWindow(id: 1)])
        let space2 = Space(id: "2", windows: [makeWindow(id: 3)])

        _ = await cache.orderSpaces([space1, space2], frames: frames)
        let cachedSpace2 = await cache.cachedWindowIDs(for: "2")
        expect(cachedSpace2) == [3]

        // Space "2" is removed
        let remaining = await cache.orderSpaces([space1], frames: frames)
        expect(remaining.first?.windows.map(\.id)) == [1, 2]

        let prunedSpace2 = await cache.cachedWindowIDs(for: "2")
        expect(prunedSpace2).to(beNil())
    }

    // MARK: - Helpers

    private func makeWindow(id: Int) -> Window {
        Window(id: id, title: "Window \(id)", appName: "App", workspace: "1")
    }
}
