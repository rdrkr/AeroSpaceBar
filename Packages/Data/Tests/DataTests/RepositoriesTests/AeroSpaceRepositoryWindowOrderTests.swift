// Copyright (c) 2026 AeroSpaceBar by Ronen Druker.

import Combine
@testable import Data
@testable import Domain
import Nimble
import XCTest

@MainActor
final class AeroSpaceRepositoryWindowOrderTests: XCTestCase {
    func testRepositoryOrdersWindowsClockwiseAndPreservesOrderWhenOffScreen() async throws {
        let mockConfigGateway = MockConfigurationGateway()
        let mockIconCache = MockIconCache()
        let mockEventMonitor = MockAeroSpaceEventMonitor()
        let mockCommandExecutor = MockCommandExecutor()
        let mockRunningAppChecker = MockRunningAppChecker()
        mockRunningAppChecker.isRunningResult = true

        let cliClient = StubAeroSpaceCLIClient()
        let cliFactory = StubAeroSpaceCLIClientFactory(client: cliClient)
        let geometryProvider = MockWindowGeometryProvider()

        // Left full-height (id: 30), Top-Right (id: 10), Bottom-Right (id: 20)
        geometryProvider.framesByID = try [
            30: XCTUnwrap(WindowFrame(x: 0, y: 0, width: 500, height: 1_000)),
            10: XCTUnwrap(WindowFrame(x: 500, y: 0, width: 500, height: 500)),
            20: XCTUnwrap(WindowFrame(x: 500, y: 500, width: 500, height: 500))
        ]

        let repository = AeroSpaceRepository(
            iconCache: mockIconCache,
            getAeroSpacePathUseCase: GetAeroSpacePathUseCase(configurationGateway: mockConfigGateway),
            getAeroSpaceConfigPathUseCase: GetAeroSpaceConfigPathUseCase(configurationGateway: mockConfigGateway),
            getOptimizedPerformanceEnabledUseCase: GetOptimizedPerformanceEnabledUseCase(
                configurationGateway: mockConfigGateway
            ),
            getSpacesColorPropertiesUseCase: GetSpacesColorPropertiesUseCase(configurationGateway: mockConfigGateway),
            getAeroSpaceVersionUseCase: GetAeroSpaceVersionUseCase(configurationGateway: mockConfigGateway),
            eventMonitor: mockEventMonitor,
            cliFactory: cliFactory,
            commandExecutor: mockCommandExecutor,
            runningAppChecker: mockRunningAppChecker,
            windowGeometryProvider: geometryProvider
        )

        var emittedSpaces: [[Space]] = []
        var cancellables: Set<AnyCancellable> = []
        repository.spacesWithWindowsPublisher
            .dropFirst()
            .sink { emittedSpaces.append($0) }
            .store(in: &cancellables)

        // First refresh: workspace "1" is on-screen with live frames
        await repository.updateSpacesData()
        await Task.yield()

        expect(emittedSpaces.last?.first?.windows.map(\.id)) == [30, 10, 20]

        // Second refresh: workspace "1" goes off-screen (no live frames)
        geometryProvider.framesByID = [:]
        await repository.updateSpacesData()
        await Task.yield()

        // Order must still be preserved as [30, 10, 20], not reverted to [10, 20, 30]
        expect(emittedSpaces.last?.first?.windows.map(\.id)) == [30, 10, 20]
    }
}

// MARK: - Test Doubles

private final class MockWindowGeometryProvider: WindowGeometryProviderProtocol, @unchecked Sendable {
    var framesByID: [Int: WindowFrame] = [:]

    func frames(for windowIDs: [Int]) -> [Int: WindowFrame] {
        var result: [Int: WindowFrame] = [:]
        for id in windowIDs {
            if let frame = framesByID[id] {
                result[id] = frame
            }
        }
        return result
    }
}

private final class StubAeroSpaceCLIClient: AeroSpaceCLIClientProtocol, @unchecked Sendable {
    func execute(arguments: [String]) throws -> Data {
        if arguments.first == "list-workspaces", arguments.contains("--all") {
            return Data(#"[{"workspace":"1"}]"#.utf8)
        }
        if arguments.first == "list-workspaces", arguments.contains("--focused") {
            return Data(#"[{"workspace":"1"}]"#.utf8)
        }
        if arguments.first == "list-windows", arguments.contains("--all") {
            return Data(
                #"[{"window-id":20,"app-name":"B","window-title":"BR","workspace":"1"},"#
                    .appending(#"{"window-id":10,"app-name":"A","window-title":"TR","workspace":"1"},"#)
                    .appending(#"{"window-id":30,"app-name":"C","window-title":"L","workspace":"1"}]"#)
                    .utf8
            )
        }
        if arguments.first == "list-windows", arguments.contains("--focused") {
            return Data(#"[{"window-id":10,"app-name":"A","window-title":"TR","workspace":"1"}]"#.utf8)
        }
        return Data()
    }
}

private final class StubAeroSpaceCLIClientFactory: AeroSpaceCLIClientFactoryProtocol, @unchecked Sendable {
    private let client: AeroSpaceCLIClientProtocol

    init(client: AeroSpaceCLIClientProtocol) {
        self.client = client
    }

    func makeClient(executablePath _: String) -> AeroSpaceCLIClientProtocol {
        client
    }
}
