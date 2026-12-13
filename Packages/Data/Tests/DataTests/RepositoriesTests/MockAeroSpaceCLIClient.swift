// Copyright (c) 2026 AeroSpaceBar by Ronen Druker.

import Data
import Foundation

final class MockAeroSpaceCLIClient: AeroSpaceCLIClientProtocol, @unchecked Sendable {
    private let lock = NSLock()
    var executeResult: Result<Data, Error>?
    var executeHandler: (([String]) -> Result<Data, Error>)?
    var executedArguments: [String]?

    /// Every argument list this client was called with, in order.
    var executedCommands: [[String]] = []

    /// The number of invocations whose first argument was `subcommand`.
    /// - Parameter subcommand: The AeroSpace subcommand to count
    /// - Returns: How many times it was invoked
    func callCount(of subcommand: String) -> Int {
        lock.lock()
        defer { lock.unlock() }
        return executedCommands.count { $0.first == subcommand }
    }

    func execute(arguments: [String]) throws -> Data {
        lock.lock()
        defer { lock.unlock() }
        executedArguments = arguments
        executedCommands.append(arguments)
        if let executeHandler {
            return try executeHandler(arguments).get()
        }
        if let result = executeResult {
            return try result.get()
        }
        return Data()
    }
}

final class MockAeroSpaceCLIClientFactory: AeroSpaceCLIClientFactoryProtocol, @unchecked Sendable {
    var mockClient = MockAeroSpaceCLIClient()
    var customClient: AeroSpaceCLIClientProtocol?

    func makeClient(executablePath _: String) -> AeroSpaceCLIClientProtocol {
        customClient ?? mockClient
    }
}
