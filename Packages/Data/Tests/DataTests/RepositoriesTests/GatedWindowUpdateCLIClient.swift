// Copyright (c) 2026 AeroSpaceBar by Ronen Druker.

@testable import Data
import Domain
import Foundation

/// Suspends one full window snapshot until the test releases it.
actor AsyncRefreshGate {
    private var isStarted = false
    private var isReleased = false
    private var startWaiters: [CheckedContinuation<Void, Never>] = []
    private var releaseWaiters: [CheckedContinuation<Void, Never>] = []

    func waitUntilStarted() async {
        guard !isStarted else { return }

        await withCheckedContinuation { continuation in
            startWaiters.append(continuation)
        }
    }

    func markStartedAndWait() async {
        isStarted = true
        startWaiters.forEach { $0.resume() }
        startWaiters.removeAll()

        guard !isReleased else { return }

        await withCheckedContinuation { continuation in
            releaseWaiters.append(continuation)
        }
    }

    func release() {
        isReleased = true
        releaseWaiters.forEach { $0.resume() }
        releaseWaiters.removeAll()
    }
}

/// Returns an updated window set only after the concurrent binding refresh can run.
actor GatedWindowUpdateCLIClient: AeroSpaceCLIClientProtocol {
    private let gate: AsyncRefreshGate

    init(gate: AsyncRefreshGate) {
        self.gate = gate
    }

    func execute(arguments: [String]) async throws -> Data {
        if arguments.starts(with: ["list-workspaces", "--all"]) {
            return Data(#"[{"workspace":"1"}]"#.utf8)
        }
        if arguments.starts(with: ["list-workspaces", "--focused"]) {
            return Data(#"[{"workspace":"1"}]"#.utf8)
        }
        if arguments.starts(with: ["list-windows", "--all"]) {
            await gate.markStartedAndWait()
            let json = """
            [
              {"window-id":2,"window-id-native":902,"window-title":"TR","app-name":"App","workspace":"1"},
              {"window-id":3,"window-id-native":903,"window-title":"BR","app-name":"App","workspace":"1"},
              {"window-id":4,"window-id-native":904,"window-title":"BL","app-name":"App","workspace":"1"},
              {"window-id":5,"window-id-native":905,"window-title":"New TL","app-name":"App","workspace":"1"}
            ]
            """
            return Data(json.utf8)
        }
        if arguments.starts(with: ["list-windows", "--focused"]) {
            return Data(#"[{"window-id":2,"window-title":"TR","app-name":"App","workspace":"1"}]"#.utf8)
        }
        return Data("[]".utf8)
    }
}
