// Copyright (c) 2026 AeroSpaceBar by Ronen Druker.

/// Persists the window icon ordering preference.
@MainActor
public final class SetWindowIconOrderUseCase {
    private let configurationGateway: ConfigurationGateway

    /// Creates the use case.
    public init(configurationGateway: ConfigurationGateway) {
        self.configurationGateway = configurationGateway
    }

    /// Saves a new ordering preference.
    public func execute(value: WindowIconOrder) async {
        await configurationGateway.setWindowIconOrder(value)
    }
}
