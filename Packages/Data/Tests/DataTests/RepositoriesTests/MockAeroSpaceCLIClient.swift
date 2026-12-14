// Copyright (c) 2026 AeroSpaceBar by Ronen Druker.

import Data
import Foundation

final class MockAeroSpaceCLIClient: AeroSpaceCLIClientProtocol, @unchecked Sendable {
    private let lock = NSLock()
    private var _executeResult: Result<Data, Error>?
    private var _executedArguments: [String]?
    private var _executedCommands: [[String]] = []

    var executeResult: Result<Data, Error>? {
        get { lock.withLock { _executeResult } }
        set { lock.withLock { _executeResult = newValue } }
    }

    var executedArguments: [String]? {
        lock.withLock { _executedArguments }
    }

    /// Every argument list this client was called with, in order.
    var executedCommands: [[String]] {
        lock.withLock { _executedCommands }
    }

    /// The number of invocations whose first argument was `subcommand`.
    /// - Parameter subcommand: The AeroSpace subcommand to count
    /// - Returns: How many times it was invoked
    func callCount(of subcommand: String) -> Int {
        lock.withLock {
            _executedCommands.count { $0.first == subcommand }
        }
    }

    func execute(arguments: [String]) throws -> Data {
        let result = lock.withLock {
            _executedArguments = arguments
            _executedCommands.append(arguments)
            return _executeResult
        }
        if let result {
            return try result.get()
        }
        return Data()
    }
}

final class MockAeroSpaceCLIClientFactory: AeroSpaceCLIClientFactoryProtocol, @unchecked Sendable {
    var mockClient = MockAeroSpaceCLIClient()

    func makeClient(executablePath _: String) -> AeroSpaceCLIClientProtocol {
        mockClient
    }
}
