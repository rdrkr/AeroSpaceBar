// Copyright (c) 2026 AeroSpaceBar by Ronen Druker.

import Domain
import Nimble
import XCTest

final class WindowSpatialSorterTests: XCTestCase {
    func testWindowIDModeRemainsAvailable() {
        expect(WindowIconOrder.windowID.rawValue) == "window-id"
        expect(ConfigurationDefaults.windowIconOrder) == .windowID
    }

    func testSingleRowOrdersLeftToRight() {
        let windows = [
            window(3, x: 200, y: 0),
            window(1, x: 0, y: 0),
            window(2, x: 100, y: 0)
        ]

        expect(self.ids(WindowSpatialSorter.order(windows))) == [1, 2, 3]
    }

    func testSingleColumnOrdersTopToBottom() {
        let windows = [
            window(3, x: 0, y: 200),
            window(1, x: 0, y: 0),
            window(2, x: 0, y: 100)
        ]

        expect(self.ids(WindowSpatialSorter.order(windows))) == [1, 2, 3]
    }

    func testTwoByTwoOrdersClockwiseFromTopLeft() {
        let windows = [
            window(4, x: 0, y: 100),
            window(2, x: 100, y: 0),
            window(1, x: 0, y: 0),
            window(3, x: 100, y: 100)
        ]

        expect(self.ids(WindowSpatialSorter.order(windows))) == [1, 2, 3, 4]
    }

    func testThreeByThreeOrdersOuterRingThenCenter() {
        let windows = [
            window(9, x: 100, y: 100),
            window(7, x: 0, y: 200),
            window(5, x: 200, y: 200),
            window(3, x: 200, y: 0),
            window(1, x: 0, y: 0),
            window(8, x: 0, y: 100),
            window(6, x: 100, y: 200),
            window(4, x: 200, y: 100),
            window(2, x: 100, y: 0)
        ]

        expect(self.ids(WindowSpatialSorter.order(windows))) == [1, 2, 3, 4, 5, 6, 7, 8, 9]
    }

    func testWideTwoByTwoStartsAtActualTopLeftWindow() {
        let windows = [
            window(4, x: 0, y: 450, width: 800, height: 450),
            window(2, x: 800, y: 0, width: 800, height: 450),
            window(1, x: 0, y: 0, width: 800, height: 450),
            window(3, x: 800, y: 450, width: 800, height: 450)
        ]

        expect(self.ids(WindowSpatialSorter.order(windows))) == [1, 2, 3, 4]
    }

    func testWideThreeByThreeStartsEachRingAtActualTopLeftWindow() {
        let windows = [
            window(9, x: 600, y: 375, width: 600, height: 375),
            window(7, x: 0, y: 750, width: 600, height: 375),
            window(5, x: 1_200, y: 750, width: 600, height: 375),
            window(3, x: 1_200, y: 0, width: 600, height: 375),
            window(1, x: 0, y: 0, width: 600, height: 375),
            window(8, x: 0, y: 375, width: 600, height: 375),
            window(6, x: 600, y: 750, width: 600, height: 375),
            window(4, x: 1_200, y: 375, width: 600, height: 375),
            window(2, x: 600, y: 0, width: 600, height: 375)
        ]

        expect(self.ids(WindowSpatialSorter.order(windows))) == [1, 2, 3, 4, 5, 6, 7, 8, 9]
    }

    func testUnequalColumnsAndRowsPreserveClockwiseSpatialOrder() {
        let columnWidths = [500.0, 300.0, 900.0]
        let rowHeights = [400.0, 200.0, 500.0]
        let xPositions = [0.0, 500.0, 800.0]
        let yPositions = [0.0, 400.0, 600.0]
        let expectedIDs = [1, 2, 3, 4, 5, 6, 7, 8, 9]
        let spatialIDs = [[1, 2, 3], [8, 9, 4], [7, 6, 5]]
        var windows: [Window] = []

        for row in 0 ..< 3 {
            for column in 0 ..< 3 {
                let id = spatialIDs[row][column]
                windows.append(window(
                    id,
                    x: xPositions[column],
                    y: yPositions[row],
                    width: columnWidths[column],
                    height: rowHeights[row]
                ))
            }
        }

        expect(self.ids(WindowSpatialSorter.order(windows.reversed()))) == expectedIDs
    }

    func testLargeLeftWindowPrecedesRightColumn() {
        let windows = [
            window(3, x: 100, y: 100, width: 100, height: 100),
            window(2, x: 100, y: 0, width: 100, height: 100),
            window(1, x: 0, y: 0, width: 100, height: 200)
        ]

        expect(self.ids(WindowSpatialSorter.order(windows))) == [1, 2, 3]
    }

    func testSameAppWindowsRemainIndependentAndStable() {
        let windows = [
            window(20, x: 100, y: 0, appName: "SameApp"),
            window(10, x: 100, y: 0, appName: "SameApp")
        ]

        expect(self.ids(WindowSpatialSorter.order(windows))) == [10, 20]
    }

    func testMissingGeometryNeverDropsWindowsAndUsesIDFallback() {
        let windows = [
            window(30, x: 100, y: 0),
            Window(id: 20, title: "Missing", appName: "App", workspace: "1"),
            Window(id: 10, title: "Missing", appName: "App", workspace: "1")
        ]

        expect(self.ids(WindowSpatialSorter.order(windows))) == [30, 10, 20]
        expect(self.ids(WindowSpatialSorter.order(windows.filter { $0.frame == nil }))) == [10, 20]
    }

    func testInvalidGeometryIsRejected() {
        expect(WindowFrame(x: .nan, y: 0, width: 100, height: 100)).to(beNil())
        expect(WindowFrame(x: 0, y: 0, width: 0, height: 100)).to(beNil())
        expect(WindowFrame(x: 0, y: 0, width: 100, height: -1)).to(beNil())
    }

    private func window(
        _ id: Int,
        x: Double,
        y: Double,
        width: Double = 100,
        height: Double = 100,
        appName: String = "App"
    ) -> Window {
        Window(
            id: id,
            frame: WindowFrame(x: x, y: y, width: width, height: height),
            title: "Window \(id)",
            appName: appName,
            workspace: "1"
        )
    }

    private func ids(_ windows: [Window]) -> [Int] {
        windows.map(\.id)
    }
}
