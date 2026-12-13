// Copyright (c) 2026 AeroSpaceBar by Ronen Druker.

import AppKit
import Combine
@testable import Data
@testable import Domain
import Nimble
import XCTest

/// Tests the AeroSpace event-subscription path introduced for AeroSpace 0.21.0+.
///
/// The repository builds its own dependencies, so each test constructs a
/// repository with a specific reported AeroSpace version to select the mode
/// under test.
@MainActor
final class AeroSpaceRepositorySubscriptionTests: XCTestCase {
    /// A version that supports `aerospace subscribe`.
    private static let modernVersion = "0.21.3-Beta"

    /// A version predating `aerospace subscribe`.
    private static let legacyVersion = "0.20.3-Beta"

    /// Long enough for the 150ms refresh debounce to elapse.
    private static let debounceWait = Duration.milliseconds(400)

    private var mockConfigGateway: MockConfigurationGateway?
    private var mockCLIFactory: MockAeroSpaceCLIClientFactory?
    private var mockEventMonitor: MockAeroSpaceEventMonitor?
    private var mockGeometryProvider: MockWindowGeometryProvider?
    private var repository: AeroSpaceRepository?

    override func tearDown() async throws {
        repository = nil
        mockConfigGateway = nil
        mockCLIFactory = nil
        mockEventMonitor = nil
        mockGeometryProvider = nil
    }

    /// Builds a repository reporting the given AeroSpace version.
    ///
    /// The legacy-callback cleanup flag is pre-set so that constructing a
    /// repository never touches an AeroSpace config file; the cleanup itself is
    /// covered by `testSubscriptionModeIssuesNoConfigReload`.
    /// - Parameter version: The AeroSpace version to report
    /// - Returns: The configured repository
    private func makeRepository(version: String) -> AeroSpaceRepository {
        UserDefaults.standard.set(true, forKey: UserDefaultsKeys.hasRemovedLegacyAeroSpaceCallbacks.rawValue)

        let configGateway = MockConfigurationGateway()
        // The mock captures its emit-values at init, so drive the subjects instead.
        configGateway.emitCurrentAeroSpaceVersion(version)
        configGateway.setAeroSpacePath("/opt/homebrew/bin/aerospace")

        let cliFactory = MockAeroSpaceCLIClientFactory()
        // An empty JSON array decodes as both [Space] and [Window], so every
        // fetch in a refresh succeeds.
        cliFactory.mockClient.executeResult = .success(Data("[]".utf8))

        let eventMonitor = MockAeroSpaceEventMonitor()
        let geometryProvider = MockWindowGeometryProvider()
        let runningAppChecker = MockRunningAppChecker()
        runningAppChecker.isRunningResult = true

        mockConfigGateway = configGateway
        mockCLIFactory = cliFactory
        mockEventMonitor = eventMonitor
        mockGeometryProvider = geometryProvider

        let repository = AeroSpaceRepository(
            iconCache: MockIconCache(),
            getAeroSpacePathUseCase: GetAeroSpacePathUseCase(configurationGateway: configGateway),
            getAeroSpaceConfigPathUseCase: GetAeroSpaceConfigPathUseCase(configurationGateway: configGateway),
            getOptimizedPerformanceEnabledUseCase: GetOptimizedPerformanceEnabledUseCase(
                configurationGateway: configGateway
            ),
            getSpacesColorPropertiesUseCase: GetSpacesColorPropertiesUseCase(configurationGateway: configGateway),
            getAeroSpaceVersionUseCase: GetAeroSpaceVersionUseCase(configurationGateway: configGateway),
            getWindowIconOrderUseCase: GetWindowIconOrderUseCase(configurationGateway: configGateway),
            windowGeometryProvider: geometryProvider,
            eventMonitor: eventMonitor,
            cliFactory: cliFactory,
            commandExecutor: MockCommandExecutor(),
            runningAppChecker: runningAppChecker
        )
        self.repository = repository
        return repository
    }

    /// Waits long enough for a debounced refresh to run.
    private func waitForDebounce() async throws {
        try await Task.sleep(for: Self.debounceWait)
    }

    /// Installs a two-workspace fixture with four independently identifiable windows.
    private func installWindowFixture() async throws {
        guard let mockCLIFactory, let mockGeometryProvider else {
            XCTFail("Dependencies not initialized")
            return
        }

        try await waitForDebounce()
        mockCLIFactory.mockClient.executeHandler = { arguments in
            if arguments.starts(with: ["list-workspaces", "--all"]) {
                return .success(Data(#"[{"workspace":"1"},{"workspace":"2"}]"#.utf8))
            }
            if arguments.starts(with: ["list-workspaces", "--focused"]) {
                return .success(Data(#"[{"workspace":"1"}]"#.utf8))
            }
            if arguments.starts(with: ["list-windows", "--all"]) {
                let json = """
                [
                  {"window-id":4,"window-id-native":904,"window-title":"BL","app-name":"App","workspace":"1"},
                  {"window-id":2,"window-id-native":902,"window-title":"TR","app-name":"App","workspace":"1"},
                  {"window-id":1,"window-id-native":901,"window-title":"TL","app-name":"App","workspace":"1"},
                  {"window-id":3,"window-id-native":903,"window-title":"BR","app-name":"App","workspace":"1"}
                ]
                """
                return .success(Data(json.utf8))
            }
            if arguments.starts(with: ["list-windows", "--focused"]) {
                return .success(Data(
                    #"[{"window-id":1,"window-title":"TL","app-name":"App","workspace":"1"}]"#.utf8
                ))
            }
            return .success(Data("[]".utf8))
        }

        await mockGeometryProvider.setFrames([
            901: WindowFrame(x: 0, y: 0, width: 100, height: 100),
            902: WindowFrame(x: 100, y: 0, width: 100, height: 100),
            903: WindowFrame(x: 100, y: 100, width: 100, height: 100),
            904: WindowFrame(x: 0, y: 100, width: 100, height: 100)
        ].compactMapValues { $0 })
    }

    /// Loads the fixture and enables spatial ordering.
    private func loadSpatialFixture() async throws -> AeroSpaceRepository {
        let repository = makeRepository(version: Self.modernVersion)
        try await installWindowFixture()
        await repository.updateSpacesData()
        mockConfigGateway?.emitWindowIconOrder(.spatial)
        try await waitForDebounce()
        return repository
    }

    // MARK: - Mode Selection

    func testModernVersionStartsEventSubscription() async throws {
        // Given a repository running against AeroSpace 0.21.3
        _ = makeRepository(version: Self.modernVersion)
        try await waitForDebounce()

        guard let mockEventMonitor else {
            XCTFail("Dependencies not initialized")
            return
        }

        // Then the event monitor is started
        expect(mockEventMonitor.startCount) >= 1
    }

    func testSubscribesToEveryEventType() async throws {
        // Given a repository running against a modern AeroSpace
        _ = makeRepository(version: Self.modernVersion)
        try await waitForDebounce()

        guard let mockEventMonitor else {
            XCTFail("Dependencies not initialized")
            return
        }

        // Then it subscribes to every event type AeroSpace offers, so a newly
        // relevant event is never silently missed
        expect(Set(mockEventMonitor.subscribedEvents)) == Set(AeroSpaceEventType.allCases)
    }

    func testLegacyVersionDoesNotStartEventSubscription() async throws {
        // Given a repository running against AeroSpace 0.20.3
        _ = makeRepository(version: Self.legacyVersion)
        try await waitForDebounce()

        guard let mockEventMonitor else {
            XCTFail("Dependencies not initialized")
            return
        }

        // Then the event monitor is never started and the legacy path is used
        expect(mockEventMonitor.startCount) == 0
    }

    func testSubscriptionModeIssuesNoConfigReload() async throws {
        // Given a repository running against a modern AeroSpace
        _ = makeRepository(version: Self.modernVersion)
        try await waitForDebounce()

        guard let mockCLIFactory else {
            XCTFail("Dependencies not initialized")
            return
        }

        // Then it never rewrites and reloads the user's AeroSpace config, which
        // only the legacy callback path does
        expect(mockCLIFactory.mockClient.callCount(of: "reload-config")) == 0
    }

    // MARK: - Event Handling

    func testRefreshableEventTriggersRefresh() async throws {
        // Given a running subscription
        _ = makeRepository(version: Self.modernVersion)
        try await waitForDebounce()

        guard let mockEventMonitor, let mockCLIFactory else {
            XCTFail("Dependencies not initialized")
            return
        }

        let before = mockCLIFactory.mockClient.callCount(of: "list-workspaces")

        // When a focus change arrives
        mockEventMonitor.emit(.event(.focusChanged(windowId: 42, workspace: "1")))
        try await waitForDebounce()

        // Then spaces are refetched
        expect(mockCLIFactory.mockClient.callCount(of: "list-workspaces")) > before
    }

    func testInputOnlyEventDoesNotTriggerRefresh() async throws {
        // Given a running subscription
        _ = makeRepository(version: Self.modernVersion)
        try await waitForDebounce()

        guard let mockEventMonitor, let mockCLIFactory else {
            XCTFail("Dependencies not initialized")
            return
        }

        let before = mockCLIFactory.mockClient.callCount(of: "list-workspaces")

        // When only binding and mode events arrive, which cannot change the
        // spaces model
        mockEventMonitor.emit(.event(.bindingTriggered(mode: "main", binding: "alt-1")))
        mockEventMonitor.emit(.event(.modeChanged(mode: "main")))
        try await waitForDebounce()

        // Then no refetch happens
        expect(mockCLIFactory.mockClient.callCount(of: "list-workspaces")) == before
    }

    func testEventBurstIsCoalescedIntoOneRefresh() async throws {
        // Given a running subscription
        _ = makeRepository(version: Self.modernVersion)
        try await waitForDebounce()

        guard let mockEventMonitor, let mockCLIFactory else {
            XCTFail("Dependencies not initialized")
            return
        }

        let before = mockCLIFactory.mockClient.callCount(of: "list-workspaces")

        // When AeroSpace emits the burst a single workspace switch produces
        mockEventMonitor.emit(.event(.focusedWorkspaceChanged(workspace: "2", previousWorkspace: "1")))
        mockEventMonitor.emit(.event(.focusChanged(windowId: 7, workspace: "2")))
        mockEventMonitor.emit(.event(.focusedMonitorChanged(workspace: "2", monitorId: 1)))
        try await waitForDebounce()

        // Then the debounce collapses them into one refresh, which issues
        // list-workspaces twice (all workspaces, then the focused one)
        let refreshCalls = mockCLIFactory.mockClient.callCount(of: "list-workspaces") - before
        expect(refreshCalls) == 2
    }

    func testNativeIDQueryFallsBackToLegacyWindowFormat() async throws {
        let repository = makeRepository(version: Self.modernVersion)
        guard let mockCLIFactory else {
            XCTFail("Dependencies not initialized")
            return
        }

        mockCLIFactory.mockClient.executeHandler = { arguments in
            if arguments.starts(with: ["list-windows", "--all"]) {
                if arguments.contains(
                    "%{window-id} %{window-id-native} %{app-name} %{window-title} %{workspace}"
                ) {
                    return .failure(AppError.commandExecutionError("Unknown format variable"))
                }
                return .success(Data(
                    #"[{"window-id":42,"window-title":"Legacy","app-name":"App","workspace":"1"}]"#.utf8
                ))
            }
            if arguments.starts(with: ["list-workspaces", "--all"]) {
                return .success(Data(#"[{"workspace":"1"}]"#.utf8))
            }
            return .success(Data("[]".utf8))
        }

        await repository.updateSpacesData()
        try await waitForDebounce()

        expect(mockCLIFactory.mockClient.callCount(of: "list-windows")) >= 2
        let spaces = repository.spacesWithWindowsPublisher.blockingFirst()
        let windows = spaces.first?.windows
        expect(windows?.map(\.id)) == [42]
        expect(windows?.first?.nativeID).to(beNil())
    }

    // MARK: - Spatial Ordering And Immediate Publication

    func testNativeIDsSupplyGeometryAndSpatialOrder() async throws {
        let repository = try await loadSpatialFixture()
        let spaces = repository.spacesWithWindowsPublisher.blockingFirst()
        let windows = spaces.first { $0.id == "1" }?.windows

        expect(windows?.map(\.id)) == [1, 2, 3, 4]
        expect(windows?.first { $0.id == 1 }?.frame?.x) == 0
        expect(windows?.first { $0.id == 2 }?.frame?.x) == 100
    }

    func testBindingTriggeredReordersWithoutAnyFullCLIRefresh() async throws {
        let repository = try await loadSpatialFixture()
        guard let mockCLIFactory, let mockEventMonitor, let mockGeometryProvider else {
            XCTFail("Dependencies not initialized")
            return
        }

        let cliCallsBefore = mockCLIFactory.mockClient.executedCommands
        await mockGeometryProvider.setFrames([
            901: WindowFrame(x: 100, y: 0, width: 100, height: 100),
            902: WindowFrame(x: 0, y: 0, width: 100, height: 100),
            903: WindowFrame(x: 100, y: 100, width: 100, height: 100),
            904: WindowFrame(x: 0, y: 100, width: 100, height: 100)
        ].compactMapValues { $0 })
        let geometryCallsBefore = await mockGeometryProvider.calls

        mockEventMonitor.emit(.event(.bindingTriggered(mode: "main", binding: "alt-1")))
        mockEventMonitor.emit(.event(.bindingTriggered(mode: "main", binding: "alt-1")))
        try await waitForDebounce()

        let geometryCallsAfter = await mockGeometryProvider.calls
        expect(mockCLIFactory.mockClient.executedCommands) == cliCallsBefore
        expect(geometryCallsAfter) == geometryCallsBefore + 1
        let windows = repository.spacesWithWindowsPublisher.blockingFirst().first { $0.id == "1" }?.windows
        expect(windows?.map(\.id)) == [2, 1, 3, 4]
    }

    func testBindingRefreshDoesNotCancelConcurrentFullWindowChanges() async throws {
        let repository = try await loadSpatialFixture()
        guard let mockCLIFactory, let mockEventMonitor, let mockGeometryProvider else {
            XCTFail("Dependencies not initialized")
            return
        }

        let gate = AsyncRefreshGate()
        mockCLIFactory.customClient = GatedWindowUpdateCLIClient(gate: gate)
        let fullRefresh = Task { await repository.updateSpacesData() }
        await gate.waitUntilStarted()

        await mockGeometryProvider.setFrames([
            905: WindowFrame(x: 0, y: 0, width: 800, height: 450),
            902: WindowFrame(x: 800, y: 0, width: 800, height: 450),
            903: WindowFrame(x: 800, y: 450, width: 800, height: 450),
            904: WindowFrame(x: 0, y: 450, width: 800, height: 450)
        ].compactMapValues { $0 })
        mockEventMonitor.emit(.event(.bindingTriggered(mode: "main", binding: "alt-1")))
        try await waitForDebounce()

        await gate.release()
        await fullRefresh.value
        mockCLIFactory.customClient = nil

        let windows = repository.spacesWithWindowsPublisher.blockingFirst().first { $0.id == "1" }?.windows
        expect(windows?.map(\.id)) == [5, 2, 3, 4]
        expect(windows?.contains { $0.id == 1 }) == false
    }

    func testFocusEventPublishesBeforeFullCalibration() async throws {
        let repository = makeRepository(version: Self.modernVersion)
        try await installWindowFixture()
        await repository.updateSpacesData()
        guard let mockEventMonitor else {
            XCTFail("Dependencies not initialized")
            return
        }

        mockEventMonitor.emit(.event(.focusChanged(windowId: 2, workspace: "1")))
        try await Task.sleep(for: .milliseconds(30))

        let windows = repository.spacesWithWindowsPublisher.blockingFirst().first { $0.id == "1" }?.windows
        expect(windows?.first { $0.id == 1 }?.isFocused) == false
        expect(windows?.first { $0.id == 2 }?.isFocused) == true
    }

    func testWorkspaceEventPublishesFocusImmediately() async throws {
        let repository = makeRepository(version: Self.modernVersion)
        try await installWindowFixture()
        await repository.updateSpacesData()
        guard let mockEventMonitor else {
            XCTFail("Dependencies not initialized")
            return
        }

        mockEventMonitor.emit(.event(.focusedWorkspaceChanged(workspace: "2", previousWorkspace: "1")))
        try await Task.sleep(for: .milliseconds(30))

        let spaces = repository.spacesWithWindowsPublisher.blockingFirst()
        expect(spaces.first { $0.id == "1" }?.isFocused) == false
        expect(spaces.first { $0.id == "2" }?.isFocused) == true
    }

    // MARK: - Connection State

    func testDisconnectMarksAeroSpaceAsNotRunning() async throws {
        // Given a connected subscription
        let repository = makeRepository(version: Self.modernVersion)
        try await waitForDebounce()

        guard let mockEventMonitor else {
            XCTFail("Dependencies not initialized")
            return
        }

        mockEventMonitor.emit(.connected)
        try await waitForDebounce()

        var states: [Bool] = []
        let cancellable = repository.aeroSpaceRunningPublisher.sink { states.append($0) }
        defer { cancellable.cancel() }

        // When the connection drops, as it does when AeroSpace quits
        mockEventMonitor.emit(.disconnected)
        try await waitForDebounce()

        // Then the app reports AeroSpace as not running
        expect(states.last) == false
    }
}
