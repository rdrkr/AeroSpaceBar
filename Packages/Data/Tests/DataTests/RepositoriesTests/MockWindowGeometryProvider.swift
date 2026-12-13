// Copyright (c) 2026 AeroSpaceBar by Ronen Druker.

@testable import Data
import Domain
import Foundation

/// Controllable geometry provider for event and ordering tests.
actor MockWindowGeometryProvider: WindowGeometryProviderProtocol {
    private var storedFrames: [Int: WindowFrame] = [:]
    private(set) var calls = 0

    func setFrames(_ frames: [Int: WindowFrame]) {
        storedFrames = frames
    }

    func frames(for windowIDs: [Int]) -> [Int: WindowFrame] {
        calls += 1
        return storedFrames.filter { windowIDs.contains($0.key) }
    }
}
