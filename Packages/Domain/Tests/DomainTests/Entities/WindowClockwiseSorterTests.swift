// Copyright (c) 2026 AeroSpaceBar by Ronen Druker.

@testable import Domain
import Nimble
import XCTest

final class WindowClockwiseSorterTests: XCTestCase {
    // MARK: - WindowFrame Validation

    func testWindowFrameRejectsInvalidDimensionsAndNonFiniteValues() {
        expect(WindowFrame(x: 0, y: 0, width: 0, height: 100)).to(beNil())
        expect(WindowFrame(x: 0, y: 0, width: 100, height: -1)).to(beNil())
        expect(WindowFrame(x: .nan, y: 0, width: 100, height: 100)).to(beNil())
        expect(WindowFrame(x: 0, y: .infinity, width: 100, height: 100)).to(beNil())
        expect(WindowFrame(x: 0, y: 0, width: .infinity, height: 100)).to(beNil())
        expect(WindowFrame(x: 0, y: 0, width: 100, height: -.infinity)).to(beNil())
    }

    func testWindowFrameComputedProperties() throws {
        let frame = try XCTUnwrap(WindowFrame(x: 10, y: 20, width: 100, height: 200))
        expect(frame.midX) == 60
        expect(frame.midY) == 120
        expect(frame.maxX) == 110
        expect(frame.maxY) == 220
    }

    // MARK: - Standard Tiling Layouts

    func testTwoByTwoQuadOrdersClockwise() throws {
        let topLeft = makeWindow(id: 40)
        let topRight = makeWindow(id: 10)
        let bottomRight = makeWindow(id: 20)
        let bottomLeft = makeWindow(id: 30)

        let frames: [Int: WindowFrame] = try [
            40: XCTUnwrap(WindowFrame(x: 0, y: 0, width: 500, height: 500)),
            10: XCTUnwrap(WindowFrame(x: 500, y: 0, width: 500, height: 500)),
            20: XCTUnwrap(WindowFrame(x: 500, y: 500, width: 500, height: 500)),
            30: XCTUnwrap(WindowFrame(x: 0, y: 500, width: 500, height: 500))
        ]

        let ordered = WindowClockwiseSorter.order(
            [bottomRight, bottomLeft, topRight, topLeft],
            frames: frames
        )

        expect(ordered.map(\.id)) == [40, 10, 20, 30]
    }

    func testOneLeftTwoRightOrdersClockwise() throws {
        let left = makeWindow(id: 3)
        let topRight = makeWindow(id: 1)
        let bottomRight = makeWindow(id: 2)

        let frames: [Int: WindowFrame] = try [
            3: XCTUnwrap(WindowFrame(x: 0, y: 0, width: 500, height: 1_000)),
            1: XCTUnwrap(WindowFrame(x: 500, y: 0, width: 500, height: 500)),
            2: XCTUnwrap(WindowFrame(x: 500, y: 500, width: 500, height: 500))
        ]

        let ordered = WindowClockwiseSorter.order([bottomRight, left, topRight], frames: frames)
        expect(ordered.map(\.id)) == [3, 1, 2]
    }

    func testTwoLeftOneRightOrdersClockwise() throws {
        let topLeft = makeWindow(id: 3)
        let right = makeWindow(id: 1)
        let bottomLeft = makeWindow(id: 2)

        let frames: [Int: WindowFrame] = try [
            3: XCTUnwrap(WindowFrame(x: 0, y: 0, width: 500, height: 500)),
            1: XCTUnwrap(WindowFrame(x: 500, y: 0, width: 500, height: 1_000)),
            2: XCTUnwrap(WindowFrame(x: 0, y: 500, width: 500, height: 500))
        ]

        let ordered = WindowClockwiseSorter.order([bottomLeft, right, topLeft], frames: frames)
        expect(ordered.map(\.id)) == [3, 1, 2]
    }

    func testOneTopTwoBottomOrdersClockwise() throws {
        let top = makeWindow(id: 3)
        let bottomRight = makeWindow(id: 1)
        let bottomLeft = makeWindow(id: 2)

        let frames: [Int: WindowFrame] = try [
            3: XCTUnwrap(WindowFrame(x: 0, y: 0, width: 1_000, height: 500)),
            1: XCTUnwrap(WindowFrame(x: 500, y: 500, width: 500, height: 500)),
            2: XCTUnwrap(WindowFrame(x: 0, y: 500, width: 500, height: 500))
        ]

        let ordered = WindowClockwiseSorter.order([bottomLeft, bottomRight, top], frames: frames)
        expect(ordered.map(\.id)) == [3, 1, 2]
    }

    func testTwoTopOneBottomOrdersClockwise() throws {
        let topLeft = makeWindow(id: 3)
        let topRight = makeWindow(id: 1)
        let bottom = makeWindow(id: 2)

        let frames: [Int: WindowFrame] = try [
            3: XCTUnwrap(WindowFrame(x: 0, y: 0, width: 500, height: 500)),
            1: XCTUnwrap(WindowFrame(x: 500, y: 0, width: 500, height: 500)),
            2: XCTUnwrap(WindowFrame(x: 0, y: 500, width: 1_000, height: 500))
        ]

        let ordered = WindowClockwiseSorter.order([bottom, topRight, topLeft], frames: frames)
        expect(ordered.map(\.id)) == [3, 1, 2]
    }

    func testThreeColumnsOrdersLeftToRight() throws {
        let left = makeWindow(id: 30)
        let middle = makeWindow(id: 10)
        let right = makeWindow(id: 20)

        let frames: [Int: WindowFrame] = try [
            30: XCTUnwrap(WindowFrame(x: 12, y: 38, width: 460, height: 900)),
            10: XCTUnwrap(WindowFrame(x: 484, y: 38, width: 460, height: 900)),
            20: XCTUnwrap(WindowFrame(x: 956, y: 38, width: 460, height: 900))
        ]

        let ordered = WindowClockwiseSorter.order([right, left, middle], frames: frames)
        expect(ordered.map(\.id)) == [30, 10, 20]
    }

    func testThreeRowsOrdersTopToBottom() throws {
        let top = makeWindow(id: 30)
        let middle = makeWindow(id: 10)
        let bottom = makeWindow(id: 20)

        let frames: [Int: WindowFrame] = try [
            30: XCTUnwrap(WindowFrame(x: 16, y: 40, width: 1_400, height: 280)),
            10: XCTUnwrap(WindowFrame(x: 16, y: 332, width: 1_400, height: 280)),
            20: XCTUnwrap(WindowFrame(x: 16, y: 624, width: 1_400, height: 280))
        ]

        let ordered = WindowClockwiseSorter.order([bottom, top, middle], frames: frames)
        expect(ordered.map(\.id)) == [30, 10, 20]
    }

    // MARK: - Gaps, Asymmetry & Edge Cases

    func testToleratesRealisticTilingGapsAndAsymmetry() throws {
        // 12pt outer/inner gaps, slightly asymmetric widths and heights
        let topLeft = makeWindow(id: 101)
        let topRight = makeWindow(id: 102)
        let bottomRight = makeWindow(id: 103)
        let bottomLeft = makeWindow(id: 104)

        let frames: [Int: WindowFrame] = try [
            101: XCTUnwrap(WindowFrame(x: 12, y: 38, width: 700, height: 420)),
            102: XCTUnwrap(WindowFrame(x: 724, y: 38, width: 680, height: 450)),
            103: XCTUnwrap(WindowFrame(x: 724, y: 500, width: 680, height: 400)),
            104: XCTUnwrap(WindowFrame(x: 12, y: 470, width: 700, height: 430))
        ]

        let ordered = WindowClockwiseSorter.order(
            [bottomLeft, topRight, bottomRight, topLeft],
            frames: frames
        )

        expect(ordered.map(\.id)) == [101, 102, 103, 104]
    }

    func testCenteredWindowPlacedAfterPerimeterSortedByID() throws {
        let topLeft = makeWindow(id: 1)
        let bottomRight = makeWindow(id: 2)
        let centeredA = makeWindow(id: 50)
        let centeredB = makeWindow(id: 40)

        let frames: [Int: WindowFrame] = try [
            1: XCTUnwrap(WindowFrame(x: 0, y: 0, width: 200, height: 200)),
            2: XCTUnwrap(WindowFrame(x: 800, y: 800, width: 200, height: 200)),
            50: XCTUnwrap(WindowFrame(x: 400, y: 400, width: 200, height: 200)),
            40: XCTUnwrap(WindowFrame(x: 450, y: 450, width: 100, height: 100))
        ]

        let ordered = WindowClockwiseSorter.order(
            [centeredA, bottomRight, centeredB, topLeft],
            frames: frames
        )

        expect(ordered.map(\.id)) == [1, 2, 40, 50]
    }

    func testUnframedWindowsPlacedAfterFramedSortedByID() throws {
        let topLeft = makeWindow(id: 10)
        let bottomRight = makeWindow(id: 20)
        let unframedLow = makeWindow(id: 5)
        let unframedHigh = makeWindow(id: 30)

        let frames: [Int: WindowFrame] = try [
            10: XCTUnwrap(WindowFrame(x: 0, y: 0, width: 400, height: 400)),
            20: XCTUnwrap(WindowFrame(x: 600, y: 600, width: 400, height: 400))
        ]

        let ordered = WindowClockwiseSorter.order(
            [unframedHigh, bottomRight, unframedLow, topLeft],
            frames: frames
        )

        expect(ordered.map(\.id)) == [10, 20, 5, 30]
    }

    func testSingleFramedWindowAndUnframedFallback() throws {
        let framed = makeWindow(id: 99)
        let unframedB = makeWindow(id: 20)
        let unframedA = makeWindow(id: 10)

        let frames: [Int: WindowFrame] = try [
            99: XCTUnwrap(WindowFrame(x: 0, y: 0, width: 500, height: 500))
        ]

        let ordered = WindowClockwiseSorter.order([unframedB, framed, unframedA], frames: frames)
        expect(ordered.map(\.id)) == [99, 10, 20]
    }

    func testDeterministicTieBreakingForIdenticalFramesAndAppNames() throws {
        let first = makeWindow(id: 30, appName: "Terminal")
        let second = makeWindow(id: 10, appName: "Terminal")
        let third = makeWindow(id: 20, appName: "Terminal")

        let sameFrame = try XCTUnwrap(WindowFrame(x: 100, y: 100, width: 400, height: 400))
        let frames: [Int: WindowFrame] = [
            30: sameFrame,
            10: sameFrame,
            20: sameFrame
        ]

        let ordered = WindowClockwiseSorter.order([first, second, third], frames: frames)
        expect(ordered.map(\.id)) == [10, 20, 30]
    }

    // MARK: - Helpers

    private func makeWindow(id: Int, appName: String = "App") -> Window {
        Window(
            id: id,
            title: "Window \(id)",
            appName: appName,
            workspace: "1"
        )
    }
}
