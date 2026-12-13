// Copyright (c) 2026 AeroSpaceBar by Ronen Druker.

import Domain
import Nimble
import XCTest

@MainActor
final class WindowIconOrderUseCaseTests: XCTestCase {
    func testGetAndSetWindowIconOrder() async {
        let gateway = MockConfigurationGateway()
        let get = GetWindowIconOrderUseCase(configurationGateway: gateway)
        let set = SetWindowIconOrderUseCase(configurationGateway: gateway)

        expect(get.execute().blockingFirst()) == .windowID
        await set.execute(value: .spatial)

        expect(gateway.setWindowIconOrderCalls) == [.spatial]
        expect(get.execute().blockingFirst()) == .spatial
    }
}
