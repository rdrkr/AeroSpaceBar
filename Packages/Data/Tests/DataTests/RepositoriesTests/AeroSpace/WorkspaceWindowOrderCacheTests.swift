// Copyright (c) 2026 AeroSpaceBar by Ronen Druker.

@testable import Data
import Domain
import Nimble
import XCTest

final class WorkspaceWindowOrderCacheTests: XCTestCase {
    func testHiddenWorkspaceWithoutCacheUsesWindowIDs() {
        let cache = WorkspaceWindowOrderCache()
        let windows = [window(3, frame: nil), window(1, frame: nil), window(2, frame: nil)]

        expect(self.ids(cache.order(windows, workspace: "1", isFocused: false, mode: .spatial))) == [1, 2, 3]
    }

    func testHiddenWorkspaceReusesLastReliableOrder() {
        let cache = WorkspaceWindowOrderCache()
        let reliable = twoByTwo()
        _ = cache.order(reliable, workspace: "1", isFocused: true, mode: .spatial)

        let hidden = [window(4, frame: nil), window(2, frame: nil), window(1, frame: nil), window(3, frame: nil)]
        expect(self.ids(cache.order(hidden, workspace: "1", isFocused: false, mode: .spatial))) == [1, 2, 3, 4]
    }

    func testAdditionsAndRemovalsDoNotDropWindows() {
        let cache = WorkspaceWindowOrderCache()
        _ = cache.order(twoByTwo(), workspace: "1", isFocused: true, mode: .spatial)

        let changed = [window(5, frame: nil), window(3, frame: nil), window(1, frame: nil)]
        expect(self.ids(cache.order(changed, workspace: "1", isFocused: false, mode: .spatial))) == [1, 3, 5]
    }

    func testPartialTransitionDoesNotPolluteCachedOrder() {
        let cache = WorkspaceWindowOrderCache()
        _ = cache.order(twoByTwo(), workspace: "1", isFocused: true, mode: .spatial)

        var partial = twoByTwo()
        partial[0].frame = nil
        partial[1].frame = frame(x: 0, y: 100)
        _ = cache.order(partial, workspace: "1", isFocused: true, mode: .spatial)

        let hidden = [window(4, frame: nil), window(3, frame: nil), window(2, frame: nil), window(1, frame: nil)]
        expect(self.ids(cache.order(hidden, workspace: "1", isFocused: false, mode: .spatial))) == [1, 2, 3, 4]
    }

    func testOverlappingTransitionDoesNotPolluteOrReorderCachedSnapshot() {
        let cache = WorkspaceWindowOrderCache()
        _ = cache.order(twoByTwo(), workspace: "1", isFocused: true, mode: .spatial)

        let transitional = [
            window(4, frame: WindowFrame(x: 0, y: 0, width: 800, height: 450)),
            window(3, frame: WindowFrame(x: 400, y: 0, width: 800, height: 450)),
            window(2, frame: WindowFrame(x: 400, y: 200, width: 800, height: 450)),
            window(1, frame: WindowFrame(x: 0, y: 200, width: 800, height: 450))
        ]
        expect(self.ids(cache.order(transitional, workspace: "1", isFocused: true, mode: .spatial))) == [1, 2, 3, 4]

        let hidden = [window(4, frame: nil), window(2, frame: nil), window(3, frame: nil), window(1, frame: nil)]
        expect(self.ids(cache.order(hidden, workspace: "1", isFocused: false, mode: .spatial))) == [1, 2, 3, 4]
    }

    func testCachesAreIndependentPerWorkspace() {
        let cache = WorkspaceWindowOrderCache()
        _ = cache.order(twoByTwo(), workspace: "A", isFocused: true, mode: .spatial)
        _ = cache.order([window(9, frame: frame(x: 0, y: 0))], workspace: "B", isFocused: true, mode: .spatial)

        let hiddenA = [window(4, frame: nil), window(1, frame: nil), window(3, frame: nil), window(2, frame: nil)]
        let hiddenB = [window(9, frame: nil), window(1, frame: nil)]
        expect(self.ids(cache.order(hiddenA, workspace: "A", isFocused: false, mode: .spatial))) == [1, 2, 3, 4]
        expect(self.ids(cache.order(hiddenB, workspace: "B", isFocused: false, mode: .spatial))) == [9, 1]
    }

    func testWindowIDModeBypassesSpatialCache() {
        let cache = WorkspaceWindowOrderCache()
        let windows = twoByTwo().reversed()
        expect(self.ids(cache.order(Array(windows), workspace: "1", isFocused: true, mode: .windowID))) == [1, 2, 3, 4]
    }

    private func twoByTwo() -> [Window] {
        [
            window(1, frame: frame(x: 0, y: 0)),
            window(2, frame: frame(x: 100, y: 0)),
            window(3, frame: frame(x: 100, y: 100)),
            window(4, frame: frame(x: 0, y: 100))
        ]
    }

    private func frame(x: Double, y: Double) -> WindowFrame? {
        WindowFrame(x: x, y: y, width: 100, height: 100)
    }

    private func window(_ id: Int, frame: WindowFrame?) -> Window {
        Window(id: id, frame: frame, title: "Window \(id)", appName: "App", workspace: "1")
    }

    private func ids(_ windows: [Window]) -> [Int] {
        windows.map(\.id)
    }
}
