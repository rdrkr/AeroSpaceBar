// Copyright (c) 2026 AeroSpaceBar by Ronen Druker.

import Combine
import Domain
import Foundation

/// Owns one setting while keeping its Combine subject private.
@MainActor
final class ConfigurationSettingStore<Value> {
    private let subject: CurrentValueSubject<Value, Never>

    /// The current value, published after every assignment.
    var value: Value {
        get { subject.value }
        set { subject.send(newValue) }
    }

    /// The current value and subsequent changes.
    var publisher: AnyPublisher<Value, Never> {
        subject.eraseToAnyPublisher()
    }

    /// Creates a store with an initial value.
    init(_ value: Value) {
        subject = CurrentValueSubject(value)
    }
}

/// Workspace window ordering preferences, separated from the main configuration store.
public extension ConfigurationRepository {
    /// Publishes the spaces appearance mode and subsequent changes.
    var spacesAppearanceModePublisher: AnyPublisher<SpacesAppearanceMode, Never> {
        spacesAppearanceModeStore.publisher
    }

    /// Publishes the current workspace window icon order and subsequent changes.
    var windowIconOrderPublisher: AnyPublisher<WindowIconOrder, Never> {
        windowIconOrderStore.publisher
    }

    /// Sets the spaces appearance mode and persists the change.
    func setSpacesAppearanceMode(_ value: SpacesAppearanceMode) {
        if value == spacesAppearanceModeStore.value {
            return
        }

        spacesAppearanceModeStore.value = value
        Task {
            if !isUpdatingFromFile {
                saveConfigurationToFile()
            }
        }
    }

    /// Sets the workspace window icon ordering and persists the change.
    func setWindowIconOrder(_ value: WindowIconOrder) {
        if value == windowIconOrderStore.value {
            return
        }

        windowIconOrderStore.value = value
        Task {
            if !isUpdatingFromFile {
                saveConfigurationToFile()
            }
        }
    }
}
