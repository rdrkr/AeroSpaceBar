// Copyright (c) 2026 AeroSpaceBar by Ronen Druker.

import Combine

/// Retrieves the window icon ordering preference.
@MainActor
public final class GetWindowIconOrderUseCase {
    private let configurationGateway: ConfigurationGateway

    /// Creates the use case.
    public init(configurationGateway: ConfigurationGateway) {
        self.configurationGateway = configurationGateway
    }

    /// Returns the current preference and subsequent changes.
    public func execute() -> AnyPublisher<WindowIconOrder, Never> {
        configurationGateway.windowIconOrderPublisher
    }
}
