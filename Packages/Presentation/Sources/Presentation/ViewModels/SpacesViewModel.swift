// Copyright (c) 2025 AeroSpaceBar by Ronen Druker.

import AppKit
import Combine
import Domain
import SwiftUI

/// ViewModel for managing spaces data and interactions.
///
/// This ViewModel manages the state of spaces data, including fetching,
/// updating, and providing user interactions for spaces and windows.
/// It runs on the main actor and uses Combine for reactive updates.
@MainActor
public final class SpacesViewModel: ObservableObject {
    /// Whether AeroSpace is currently running on the system.
    @Published var isAeroSpaceRunning: Bool

    /// The current desktop wallpaper image.
    @Published var wallpaper: NSImage?

    /// The list of all available spaces with their associated windows (including empty spaces).
    @Published var allSpaces: [Space]

    /// The list of available spaces with their associated windows (filtered based on showEmptySpaces setting).
    @Published var spaces: [Space]

    /// UI configuration properties.
    @Published var spacesAppearanceMode: SpacesAppearanceMode {
        didSet {
            Task.detached(priority: .utility) { [self] in
                await setSpacesAppearanceModeUseCase.execute(value: spacesAppearanceMode)
            }
        }
    }

    /// Whether icons follow spatial clockwise order instead of window IDs.
    @Published var spatialWindowIconOrderEnabled: Bool {
        didSet {
            let order: WindowIconOrder = spatialWindowIconOrderEnabled ? .spatial : .windowID
            Task.detached(priority: .utility) { [self] in
                await setWindowIconOrderUseCase.execute(value: order)
            }
        }
    }

    @Published var menuBarHeight: Double
    @Published var showWindowTitles: Bool {
        didSet {
            Task.detached(priority: .utility) { [self] in
                await setShowWindowTitlesUseCase.execute(value: showWindowTitles)
            }
        }
    }

    @Published var focusWindowOnClick: Bool {
        didSet {
            Task.detached(priority: .utility) { [self] in
                await setFocusWindowOnClickUseCase.execute(enabled: focusWindowOnClick)
            }
        }
    }

    @Published var showEmptySpaces: Bool {
        didSet {
            Task.detached(priority: .utility) { [self] in
                await setShowEmptySpacesUseCase.execute(value: showEmptySpaces)
            }
        }
    }

    /// The set of space IDs that are hidden from the menu bar interface.
    @Published var hiddenSpaces: Set<String> {
        didSet {
            Task.detached(priority: .utility) { [self] in
                await setHiddenSpacesUseCase.execute(value: Array(hiddenSpaces))
            }
        }
    }

    /// Whether to show the Apple Button as a space background.
    @Published var showAppleButtonAsSpace: Bool {
        didSet {
            Task.detached(priority: .utility) { [self] in
                await setShowAppleButtonAsSpaceUseCase.execute(value: showAppleButtonAsSpace)
            }
        }
    }

    /// The color properties for the Apple Button space element.
    @Published var appleButtonColorProperties: ColorProperties {
        didSet {
            Task.detached(priority: .utility) { [self] in
                await setAppleButtonColorPropertiesUseCase.execute(value: appleButtonColorProperties)
            }
        }
    }

    /// The geometric properties for the Apple Button space element.
    @Published var appleButtonGeometricProperties: GeometricProperties {
        didSet {
            Task.detached(priority: .utility) { [self] in
                await setAppleButtonGeometricPropertiesUseCase.execute(value: appleButtonGeometricProperties)
            }
        }
    }

    /// The effect properties for the Apple Button space element.
    @Published var appleButtonEffectProperties: EffectProperties {
        didSet {
            Task.detached(priority: .utility) { [self] in
                await setAppleButtonEffectPropertiesUseCase.execute(value: appleButtonEffectProperties)
            }
        }
    }

    @Published var globalSpacesColorProperties: ColorProperties {
        didSet {
            Task.detached(priority: .utility) { [self] in
                await setGlobalSpacesColorPropertiesUseCase.execute(value: globalSpacesColorProperties)
            }
        }
    }

    /// Global geometric properties for spaces.
    @Published var globalSpacesGeometricProperties: GeometricProperties {
        didSet {
            Task.detached(priority: .utility) { [self] in
                await setGlobalSpacesGeometricPropertiesUseCase.execute(value: globalSpacesGeometricProperties)
            }
        }
    }

    /// Global effect properties for spaces.
    @Published var globalSpacesEffectProperties: EffectProperties {
        didSet {
            Task.detached(priority: .utility) { [self] in
                await setGlobalSpacesEffectPropertiesUseCase.execute(value: globalSpacesEffectProperties)
            }
        }
    }

    /// Whether the Quick Hide trigger key is currently being held.
    @Published var isQuickHideTriggerKeyPressed: Bool = false

    /// Whether the Quick Hide feature is enabled.
    @Published var isQuickHideEnabled: Bool

    /// Whether the system menu bar is currently visible.
    @Published var isMenuBarVisible: Bool

    /// Whether spaces functionality is enabled via feature flags.
    @Published var isSpacesEnabled: Bool

    /// The current theme mode.
    @Published var themeMode: ThemeMode

    /// The current theme preset.
    @Published var themePresetColorProperties: ThemePresetColorProperties

    /// The current theme preset geometric properties.
    @Published var themePresetGeometricProperties: GeometricProperties {
        didSet {
            Task.detached(priority: .utility) { [self] in
                await setThemePresetGeometricPropertiesUseCase.execute(value: themePresetGeometricProperties)
            }
        }
    }

    /// The current theme preset effect properties.
    @Published var themePresetEffectProperties: EffectProperties {
        didSet {
            Task.detached(priority: .utility) { [self] in
                await setThemePresetEffectPropertiesUseCase.execute(value: themePresetEffectProperties)
            }
        }
    }

    // MARK: - Spaces Use Cases

    /// The use cases for spaces operations.
    private let getSpacesUseCase: GetSpacesUseCase
    private let setFocusSpaceUseCase: SetFocusSpaceUseCase
    private let setFocusWindowUseCase: SetFocusWindowUseCase
    private let getAeroSpaceStatusUseCase: GetAeroSpaceStatusUseCase
    private let startAeroSpaceUseCase: StartAeroSpaceUseCase

    /// Use case for getting desktop wallpaper image.
    private let getWallpaperUseCase: GetWallpaperUseCase

    /// Use case for getting menu bar visibility status.
    private let getMenuBarVisibilityUseCase: GetMenuBarVisibilityUseCase

    /// Use cases for UI configuration properties.
    private let getMenuBarHeightUseCase: GetMenuBarHeightUseCase
    private let getShowWindowTitlesUseCase: GetShowWindowTitlesUseCase
    private let getFocusWindowOnClickUseCase: GetFocusWindowOnClickUseCase
    private let getFeatureFlagsUseCase: GetFeatureFlagsUseCase
    private let getSpacesAppearanceModeUseCase: GetSpacesAppearanceModeUseCase
    private let setSpacesAppearanceModeUseCase: SetSpacesAppearanceModeUseCase
    private let getWindowIconOrderUseCase: GetWindowIconOrderUseCase
    private let setWindowIconOrderUseCase: SetWindowIconOrderUseCase
    private let getGlobalSpacesColorPropertiesUseCase: GetGlobalSpacesColorPropertiesUseCase
    private let setGlobalSpacesColorPropertiesUseCase: SetGlobalSpacesColorPropertiesUseCase
    private let getGlobalSpacesGeometricPropertiesUseCase: GetGlobalSpacesGeometricPropertiesUseCase
    private let setGlobalSpacesGeometricPropertiesUseCase: SetGlobalSpacesGeometricPropertiesUseCase
    private let getGlobalSpacesEffectPropertiesUseCase: GetGlobalSpacesEffectPropertiesUseCase
    private let setGlobalSpacesEffectPropertiesUseCase: SetGlobalSpacesEffectPropertiesUseCase
    private let getSpacesColorPropertiesUseCase: GetSpacesColorPropertiesUseCase
    private let setSpacesColorPropertiesUseCase: SetSpacesColorPropertiesUseCase
    private let getSpacesGeometricPropertiesUseCase: GetSpacesGeometricPropertiesUseCase
    private let setSpacesGeometricPropertiesUseCase: SetSpacesGeometricPropertiesUseCase
    private let getSpacesEffectPropertiesUseCase: GetSpacesEffectPropertiesUseCase
    private let setSpacesEffectPropertiesUseCase: SetSpacesEffectPropertiesUseCase
    private let getThemeModeUseCase: GetThemeModeUseCase
    private let getThemePresetColorPropertiesUseCase: GetThemePresetColorPropertiesUseCase
    private let getThemePresetGeometricPropertiesUseCase: GetThemePresetGeometricPropertiesUseCase
    private let setThemePresetGeometricPropertiesUseCase: SetThemePresetGeometricPropertiesUseCase
    private let getThemePresetEffectPropertiesUseCase: GetThemePresetEffectPropertiesUseCase
    private let setThemePresetEffectPropertiesUseCase: SetThemePresetEffectPropertiesUseCase
    private let getQuickHideTriggerKeyPressStateUseCase: GetQuickHideTriggerKeyPressStateUseCase
    private let getQuickHideEnabledUseCase: GetQuickHideEnabledUseCase

    /// Use cases for Apple Button configuration properties.
    private let getShowAppleButtonAsSpaceUseCase: GetShowAppleButtonAsSpaceUseCase
    private let setShowAppleButtonAsSpaceUseCase: SetShowAppleButtonAsSpaceUseCase
    private let getAppleButtonColorPropertiesUseCase: GetAppleButtonColorPropertiesUseCase
    private let setAppleButtonColorPropertiesUseCase: SetAppleButtonColorPropertiesUseCase
    private let getAppleButtonGeometricPropertiesUseCase: GetAppleButtonGeometricPropertiesUseCase
    private let setAppleButtonGeometricPropertiesUseCase: SetAppleButtonGeometricPropertiesUseCase
    private let getAppleButtonEffectPropertiesUseCase: GetAppleButtonEffectPropertiesUseCase
    private let setAppleButtonEffectPropertiesUseCase: SetAppleButtonEffectPropertiesUseCase

    /// Use cases for Spaces-related UI configuration properties.
    private let setFocusWindowOnClickUseCase: SetFocusWindowOnClickUseCase
    private let getShowEmptySpacesUseCase: GetShowEmptySpacesUseCase
    private let setShowEmptySpacesUseCase: SetShowEmptySpacesUseCase
    private let getHiddenSpacesUseCase: GetHiddenSpacesUseCase
    private let setHiddenSpacesUseCase: SetHiddenSpacesUseCase
    private let setShowWindowTitlesUseCase: SetShowWindowTitlesUseCase

    /// Cancellable subscriptions for Combine publishers.
    private var cancellables: Set<AnyCancellable> = []

    /// Initializes the spaces ViewModel with the specified dependencies.
    ///
    /// This initializer sets up all use cases and begins monitoring for data updates.
    /// - Parameters:
    ///   - getSpacesUseCase: Use case for getting spaces data
    ///   - setFocusSpaceUseCase: Use case for focusing spaces
    ///   - setFocusWindowUseCase: Use case for focusing windows
    ///   - getAeroSpaceStatusUseCase: Use case for checking AeroSpace status
    ///   - getShowWindowTitlesUseCase: Use case for getting window titles display setting
    ///   - getWallpaperUseCase: Use case for getting wallpaper image
    ///   - getMenuBarHeightUseCase: Use case for getting menu bar height
    ///   - getSpacesAppearanceModeUseCase: Use case for getting spaces appearance mode
    ///   - setSpacesAppearanceModeUseCase: Use case for setting spaces appearance mode
    ///   - getGlobalSpacesColorPropertiesUseCase: Use case for getting consolidated space color properties
    ///   - setGlobalSpacesColorPropertiesUseCase: Use case for setting consolidated space color properties
    ///   - getGlobalSpacesGeometricPropertiesUseCase: Use case for getting consolidated space geometric properties
    ///   - setGlobalSpacesGeometricPropertiesUseCase: Use case for setting consolidated space geometric properties
    ///   - getGlobalSpacesEffectPropertiesUseCase: Use case for getting consolidated space effect properties
    ///   - setGlobalSpacesEffectPropertiesUseCase: Use case for setting consolidated space effect properties
    ///   - getSpacesColorPropertiesUseCase: Use case for getting space color properties
    ///   - setSpacesColorPropertiesUseCase: Use case for setting space color properties
    ///   - getSpacesGeometricPropertiesUseCase: Use case for getting space geometric properties
    ///   - setSpacesGeometricPropertiesUseCase: Use case for setting space geometric properties
    ///   - getSpacesEffectPropertiesUseCase: Use case for getting space effect properties
    ///   - setSpacesEffectPropertiesUseCase: Use case for setting space effect properties
    ///   - getThemeModeUseCase: Use case for getting theme mode
    ///   - getThemePresetColorPropertiesUseCase: Use case for getting theme preset
    ///   - getThemePresetGeometricPropertiesUseCase: Use case for getting theme preset geometric properties
    ///   - setThemePresetGeometricPropertiesUseCase: Use case for setting theme preset geometric properties
    ///   - getThemePresetEffectPropertiesUseCase: Use case for getting theme preset effect properties
    ///   - setThemePresetEffectPropertiesUseCase: Use case for setting theme preset effect properties
    ///   - getGlobeKeyPressStateUseCase: Use case for getting globe key press state
    ///   - getShowAppleButtonAsSpaceUseCase: Use case for getting show Apple Button as space setting
    ///   - setShowAppleButtonAsSpaceUseCase: Use case for setting show Apple Button as space setting
    ///   - getAppleButtonColorPropertiesUseCase: Use case for getting Apple Button color properties
    ///   - setAppleButtonColorPropertiesUseCase: Use case for setting Apple Button color properties
    ///   - getAppleButtonGeometricPropertiesUseCase: Use case for getting Apple Button geometric properties
    ///   - setAppleButtonGeometricPropertiesUseCase: Use case for setting Apple Button geometric properties
    ///   - getAppleButtonEffectPropertiesUseCase: Use case for getting Apple Button effect properties
    ///   - setAppleButtonEffectPropertiesUseCase: Use case for setting Apple Button effect properties
    ///   - getQuickHideTriggerKeyPressStateUseCase: Use case for getting Quick Hide trigger key press state
    ///   - getQuickHideEnabledUseCase: Use case for getting Quick Hide enabled state
    init(
        getSpacesUseCase: GetSpacesUseCase,
        setFocusSpaceUseCase: SetFocusSpaceUseCase,
        setFocusWindowUseCase: SetFocusWindowUseCase,
        getAeroSpaceStatusUseCase: GetAeroSpaceStatusUseCase,
        startAeroSpaceUseCase: StartAeroSpaceUseCase,
        getShowWindowTitlesUseCase: GetShowWindowTitlesUseCase,
        setShowWindowTitlesUseCase: SetShowWindowTitlesUseCase,
        getFocusWindowOnClickUseCase: GetFocusWindowOnClickUseCase,
        setFocusWindowOnClickUseCase: SetFocusWindowOnClickUseCase,
        getShowEmptySpacesUseCase: GetShowEmptySpacesUseCase,
        setShowEmptySpacesUseCase: SetShowEmptySpacesUseCase,
        getHiddenSpacesUseCase: GetHiddenSpacesUseCase,
        setHiddenSpacesUseCase: SetHiddenSpacesUseCase,
        getWallpaperUseCase: GetWallpaperUseCase,
        getMenuBarVisibilityUseCase: GetMenuBarVisibilityUseCase,
        getMenuBarHeightUseCase: GetMenuBarHeightUseCase,
        getFeatureFlagsUseCase: GetFeatureFlagsUseCase,
        getSpacesAppearanceModeUseCase: GetSpacesAppearanceModeUseCase,
        setSpacesAppearanceModeUseCase: SetSpacesAppearanceModeUseCase,
        getWindowIconOrderUseCase: GetWindowIconOrderUseCase,
        setWindowIconOrderUseCase: SetWindowIconOrderUseCase,
        getGlobalSpacesColorPropertiesUseCase: GetGlobalSpacesColorPropertiesUseCase,
        setGlobalSpacesColorPropertiesUseCase: SetGlobalSpacesColorPropertiesUseCase,
        getGlobalSpacesGeometricPropertiesUseCase: GetGlobalSpacesGeometricPropertiesUseCase,
        setGlobalSpacesGeometricPropertiesUseCase: SetGlobalSpacesGeometricPropertiesUseCase,
        getGlobalSpacesEffectPropertiesUseCase: GetGlobalSpacesEffectPropertiesUseCase,
        setGlobalSpacesEffectPropertiesUseCase: SetGlobalSpacesEffectPropertiesUseCase,
        getSpacesColorPropertiesUseCase: GetSpacesColorPropertiesUseCase,
        setSpacesColorPropertiesUseCase: SetSpacesColorPropertiesUseCase,
        getSpacesGeometricPropertiesUseCase: GetSpacesGeometricPropertiesUseCase,
        setSpacesGeometricPropertiesUseCase: SetSpacesGeometricPropertiesUseCase,
        getSpacesEffectPropertiesUseCase: GetSpacesEffectPropertiesUseCase,
        setSpacesEffectPropertiesUseCase: SetSpacesEffectPropertiesUseCase,
        getThemeModeUseCase: GetThemeModeUseCase,
        getThemePresetColorPropertiesUseCase: GetThemePresetColorPropertiesUseCase,
        getThemePresetGeometricPropertiesUseCase: GetThemePresetGeometricPropertiesUseCase,
        setThemePresetGeometricPropertiesUseCase: SetThemePresetGeometricPropertiesUseCase,
        getThemePresetEffectPropertiesUseCase: GetThemePresetEffectPropertiesUseCase,
        setThemePresetEffectPropertiesUseCase: SetThemePresetEffectPropertiesUseCase,
        getShowAppleButtonAsSpaceUseCase: GetShowAppleButtonAsSpaceUseCase,
        setShowAppleButtonAsSpaceUseCase: SetShowAppleButtonAsSpaceUseCase,
        getAppleButtonColorPropertiesUseCase: GetAppleButtonColorPropertiesUseCase,
        setAppleButtonColorPropertiesUseCase: SetAppleButtonColorPropertiesUseCase,
        getAppleButtonGeometricPropertiesUseCase: GetAppleButtonGeometricPropertiesUseCase,
        setAppleButtonGeometricPropertiesUseCase: SetAppleButtonGeometricPropertiesUseCase,
        getAppleButtonEffectPropertiesUseCase: GetAppleButtonEffectPropertiesUseCase,
        setAppleButtonEffectPropertiesUseCase: SetAppleButtonEffectPropertiesUseCase,
        getQuickHideTriggerKeyPressStateUseCase: GetQuickHideTriggerKeyPressStateUseCase,
        getQuickHideEnabledUseCase: GetQuickHideEnabledUseCase
    ) {
        // Initialize spaces use cases
        self.getSpacesUseCase = getSpacesUseCase
        self.setFocusSpaceUseCase = setFocusSpaceUseCase
        self.setFocusWindowUseCase = setFocusWindowUseCase
        self.getAeroSpaceStatusUseCase = getAeroSpaceStatusUseCase
        self.startAeroSpaceUseCase = startAeroSpaceUseCase

        // Initialize wallpaper use case
        self.getWallpaperUseCase = getWallpaperUseCase
        self.getMenuBarVisibilityUseCase = getMenuBarVisibilityUseCase
        self.getShowWindowTitlesUseCase = getShowWindowTitlesUseCase
        self.setShowWindowTitlesUseCase = setShowWindowTitlesUseCase
        self.getFocusWindowOnClickUseCase = getFocusWindowOnClickUseCase
        self.setFocusWindowOnClickUseCase = setFocusWindowOnClickUseCase
        self.getShowEmptySpacesUseCase = getShowEmptySpacesUseCase
        self.setShowEmptySpacesUseCase = setShowEmptySpacesUseCase
        self.getHiddenSpacesUseCase = getHiddenSpacesUseCase
        self.setHiddenSpacesUseCase = setHiddenSpacesUseCase

        // Initialize UI configuration use cases
        self.getMenuBarHeightUseCase = getMenuBarHeightUseCase
        self.getFeatureFlagsUseCase = getFeatureFlagsUseCase
        self.getGlobalSpacesColorPropertiesUseCase = getGlobalSpacesColorPropertiesUseCase
        self.setGlobalSpacesColorPropertiesUseCase = setGlobalSpacesColorPropertiesUseCase
        self.getGlobalSpacesGeometricPropertiesUseCase = getGlobalSpacesGeometricPropertiesUseCase
        self.setGlobalSpacesGeometricPropertiesUseCase = setGlobalSpacesGeometricPropertiesUseCase
        self.getGlobalSpacesEffectPropertiesUseCase = getGlobalSpacesEffectPropertiesUseCase
        self.setGlobalSpacesEffectPropertiesUseCase = setGlobalSpacesEffectPropertiesUseCase
        self.getSpacesAppearanceModeUseCase = getSpacesAppearanceModeUseCase
        self.setSpacesAppearanceModeUseCase = setSpacesAppearanceModeUseCase
        self.getWindowIconOrderUseCase = getWindowIconOrderUseCase
        self.setWindowIconOrderUseCase = setWindowIconOrderUseCase
        self.getSpacesColorPropertiesUseCase = getSpacesColorPropertiesUseCase
        self.setSpacesColorPropertiesUseCase = setSpacesColorPropertiesUseCase
        self.getSpacesGeometricPropertiesUseCase = getSpacesGeometricPropertiesUseCase
        self.setSpacesGeometricPropertiesUseCase = setSpacesGeometricPropertiesUseCase
        self.getSpacesEffectPropertiesUseCase = getSpacesEffectPropertiesUseCase
        self.setSpacesEffectPropertiesUseCase = setSpacesEffectPropertiesUseCase
        self.getThemeModeUseCase = getThemeModeUseCase
        self.getThemePresetColorPropertiesUseCase = getThemePresetColorPropertiesUseCase
        self.getThemePresetGeometricPropertiesUseCase = getThemePresetGeometricPropertiesUseCase
        self.setThemePresetGeometricPropertiesUseCase = setThemePresetGeometricPropertiesUseCase
        self.getThemePresetEffectPropertiesUseCase = getThemePresetEffectPropertiesUseCase
        self.setThemePresetEffectPropertiesUseCase = setThemePresetEffectPropertiesUseCase
        self.getShowAppleButtonAsSpaceUseCase = getShowAppleButtonAsSpaceUseCase
        self.setShowAppleButtonAsSpaceUseCase = setShowAppleButtonAsSpaceUseCase
        self.getAppleButtonColorPropertiesUseCase = getAppleButtonColorPropertiesUseCase
        self.setAppleButtonColorPropertiesUseCase = setAppleButtonColorPropertiesUseCase
        self.getAppleButtonGeometricPropertiesUseCase = getAppleButtonGeometricPropertiesUseCase
        self.setAppleButtonGeometricPropertiesUseCase = setAppleButtonGeometricPropertiesUseCase
        self.getAppleButtonEffectPropertiesUseCase = getAppleButtonEffectPropertiesUseCase
        self.setAppleButtonEffectPropertiesUseCase = setAppleButtonEffectPropertiesUseCase
        self.getQuickHideTriggerKeyPressStateUseCase = getQuickHideTriggerKeyPressStateUseCase
        self.getQuickHideEnabledUseCase = getQuickHideEnabledUseCase

        // Load initial values from use cases
        isAeroSpaceRunning = getAeroSpaceStatusUseCase.execute().blockingFirst()
        wallpaper = getWallpaperUseCase.execute().blockingFirst()

        let initialSpaces = getSpacesUseCase.execute().blockingFirst()
        allSpaces = initialSpaces
        let initialShowEmptySpaces = getShowEmptySpacesUseCase.execute().blockingFirst()
        let initialHiddenSpaces = Set(getHiddenSpacesUseCase.execute().blockingFirst())
        spaces = initialSpaces.filter { space in
            guard !initialHiddenSpaces.contains(space.id) else { return false }

            return initialShowEmptySpaces || !space.windows.isEmpty || space.isFocused
        }

        menuBarHeight = getMenuBarHeightUseCase.execute().blockingFirst()
        showWindowTitles = getShowWindowTitlesUseCase.execute().blockingFirst()
        focusWindowOnClick = getFocusWindowOnClickUseCase.execute().blockingFirst()
        showEmptySpaces = getShowEmptySpacesUseCase.execute().blockingFirst()
        hiddenSpaces = Set(getHiddenSpacesUseCase.execute().blockingFirst())
        isMenuBarVisible = getMenuBarVisibilityUseCase.execute().blockingFirst()
        isSpacesEnabled = getFeatureFlagsUseCase.execute().blockingFirst().enableSpaces
        spacesAppearanceMode = getSpacesAppearanceModeUseCase.execute().blockingFirst()
        spatialWindowIconOrderEnabled = getWindowIconOrderUseCase.execute().blockingFirst() == .spatial
        globalSpacesColorProperties = getGlobalSpacesColorPropertiesUseCase.execute().blockingFirst()
        globalSpacesGeometricProperties = getGlobalSpacesGeometricPropertiesUseCase.execute().blockingFirst()
        globalSpacesEffectProperties = getGlobalSpacesEffectPropertiesUseCase.execute().blockingFirst()
        themeMode = getThemeModeUseCase.execute().blockingFirst()
        themePresetColorProperties = getThemePresetColorPropertiesUseCase.execute().blockingFirst()
        themePresetGeometricProperties = getThemePresetGeometricPropertiesUseCase.execute().blockingFirst()
        themePresetEffectProperties = getThemePresetEffectPropertiesUseCase.execute().blockingFirst()
        showAppleButtonAsSpace = getShowAppleButtonAsSpaceUseCase.execute().blockingFirst()
        appleButtonColorProperties = getAppleButtonColorPropertiesUseCase.execute().blockingFirst()
        appleButtonGeometricProperties = getAppleButtonGeometricPropertiesUseCase.execute().blockingFirst()
        appleButtonEffectProperties = getAppleButtonEffectPropertiesUseCase.execute().blockingFirst()
        isQuickHideEnabled = getQuickHideEnabledUseCase.execute().blockingFirst()

        setupReactiveSubscriptions()

        // Auto-start AeroSpace if not running
        Task {
            await checkAndStartAeroSpace()
        }
    }

    // MARK: - Public Methods

    /// Switches to a specific space.
    ///
    /// This method sends a command to focus the specified space and optionally
    /// focus a window within that space.
    /// - Parameters:
    ///   - space: The space to switch to
    ///   - needWindowFocus: Whether to also focus a window in the space
    func switchToSpace(_ space: Space, needWindowFocus: Bool = false) {
        guard isSpacesEnabled else { return }

        Task {
            await focusSpace(space, needWindowFocus: needWindowFocus)
        }
    }

    /// Switches to a specific window.
    ///
    /// This method sends a command to focus the specified window.
    /// - Parameter window: The window to switch to
    func switchToWindow(_ window: Domain.Window) {
        guard isSpacesEnabled else { return }

        Task {
            await focusWindow(window)
        }
    }

    // MARK: - Private Methods

    /// Checks if AeroSpace is running and starts it if not.
    ///
    /// This method is called during initialization to ensure AeroSpace is available
    /// when the app starts up. It will only attempt to start AeroSpace if it's not already running.
    private func checkAndStartAeroSpace() async {
        // Check if AeroSpace is already running
        if isAeroSpaceRunning {
            Logger.info("AeroSpace is already running, no need to start", category: Logger.spaces)
            return
        }

        Logger.info("AeroSpace not running, attempting to start", category: Logger.spaces)

        do {
            try await startAeroSpaceUseCase.execute()
            Logger.info("Successfully started AeroSpace", category: Logger.spaces)
        } catch {
            Logger.error("Failed to start AeroSpace", error: error, category: Logger.spaces)
            // Don't throw - we want the app to continue working even if AeroSpace can't be started
        }
    }

    /// Sets up reactive bindings for state changes.
    ///
    /// This method establishes Combine subscriptions to monitor changes
    /// in UI configuration and wallpaper, responding accordingly.
    private func setupReactiveSubscriptions() {
        // Monitor AeroSpace running status changes
        getAeroSpaceStatusUseCase.execute()
            .sink { [weak self] newValue in
                self?.isAeroSpaceRunning = newValue
            }
            .store(in: &cancellables)

        // Monitor wallpaper changes
        getWallpaperUseCase.execute()
            .sink { [weak self] newValue in
                self?.wallpaper = newValue
            }
            .store(in: &cancellables)

        // Monitor spaces changes
        getSpacesUseCase.execute()
            .sink { [weak self] allSpacesData in
                let sortedAllSpaces = allSpacesData.sorted { $0.id < $1.id }
                self?.allSpaces = sortedAllSpaces

                // Update filtered spaces based on showEmptySpaces setting
                self?.updateFilteredSpaces()
            }
            .store(in: &cancellables)

        // Monitor UI configuration changes
        getMenuBarHeightUseCase.execute()
            .sink { [weak self] newValue in
                self?.menuBarHeight = newValue
            }
            .store(in: &cancellables)

        getShowWindowTitlesUseCase.execute()
            .sink { [weak self] newValue in
                self?.showWindowTitles = newValue
            }
            .store(in: &cancellables)

        getFocusWindowOnClickUseCase.execute()
            .sink { [weak self] newValue in
                self?.focusWindowOnClick = newValue
            }
            .store(in: &cancellables)

        getShowEmptySpacesUseCase.execute()
            .sink { [weak self] showEmpty in
                self?.showEmptySpaces = showEmpty
                self?.updateFilteredSpaces()
            }
            .store(in: &cancellables)

        getHiddenSpacesUseCase.execute()
            .sink { [weak self] hidden in
                self?.hiddenSpaces = Set(hidden)
                self?.updateFilteredSpaces()
            }
            .store(in: &cancellables)

        // Monitor system menu bar visibility changes
        getMenuBarVisibilityUseCase.execute()
            .sink { [weak self] newValue in
                self?.isMenuBarVisible = newValue
            }
            .store(in: &cancellables)

        // Subscribe to feature flags changes
        getFeatureFlagsUseCase.execute()
            .sink { [weak self] featureFlags in
                if self?.isSpacesEnabled != featureFlags.enableSpaces {
                    self?.isSpacesEnabled = featureFlags.enableSpaces
                }
            }
            .store(in: &cancellables)

        getSpacesAppearanceModeUseCase.execute()
            .sink { [weak self] newValue in
                self?.spacesAppearanceMode = newValue
            }
            .store(in: &cancellables)

        getWindowIconOrderUseCase.execute()
            .sink { [weak self] newValue in
                self?.spatialWindowIconOrderEnabled = newValue == .spatial
            }
            .store(in: &cancellables)

        getGlobalSpacesColorPropertiesUseCase.execute()
            .sink { [weak self] newValue in
                self?.globalSpacesColorProperties = newValue
            }
            .store(in: &cancellables)

        getGlobalSpacesGeometricPropertiesUseCase.execute()
            .sink { [weak self] newValue in
                self?.globalSpacesGeometricProperties = newValue
            }
            .store(in: &cancellables)

        getGlobalSpacesEffectPropertiesUseCase.execute()
            .sink { [weak self] newValue in
                self?.globalSpacesEffectProperties = newValue
            }
            .store(in: &cancellables)

        getThemeModeUseCase.execute()
            .sink { [weak self] newValue in
                self?.themeMode = newValue
            }
            .store(in: &cancellables)

        getThemePresetColorPropertiesUseCase.execute()
            .sink { [weak self] newValue in
                self?.themePresetColorProperties = newValue
            }
            .store(in: &cancellables)

        getThemePresetGeometricPropertiesUseCase.execute()
            .sink { [weak self] newValue in
                self?.themePresetGeometricProperties = newValue
            }
            .store(in: &cancellables)

        getThemePresetEffectPropertiesUseCase.execute()
            .sink { [weak self] newValue in
                self?.themePresetEffectProperties = newValue
            }
            .store(in: &cancellables)

        getQuickHideTriggerKeyPressStateUseCase.execute()
            .sink { [weak self] newValue in
                self?.isQuickHideTriggerKeyPressed = newValue
            }
            .store(in: &cancellables)

        getQuickHideEnabledUseCase.execute()
            .sink { [weak self] newValue in
                self?.isQuickHideEnabled = newValue
            }
            .store(in: &cancellables)

        getShowAppleButtonAsSpaceUseCase.execute()
            .sink { [weak self] newValue in
                self?.showAppleButtonAsSpace = newValue
            }
            .store(in: &cancellables)

        getAppleButtonColorPropertiesUseCase.execute()
            .sink { [weak self] newValue in
                self?.appleButtonColorProperties = newValue
            }
            .store(in: &cancellables)

        getAppleButtonGeometricPropertiesUseCase.execute()
            .sink { [weak self] newValue in
                self?.appleButtonGeometricProperties = newValue
            }
            .store(in: &cancellables)

        getAppleButtonEffectPropertiesUseCase.execute()
            .sink { [weak self] newValue in
                self?.appleButtonEffectProperties = newValue
            }
            .store(in: &cancellables)
    }

    /// Focuses a specific space.
    ///
    /// This method sends a command to focus the specified space and
    /// refreshes the spaces data afterward.
    /// - Parameters:
    ///   - space: The space to focus
    ///   - needWindowFocus: Whether to also focus a window in the space
    private func focusSpace(_ space: Space, needWindowFocus: Bool) async {
        do {
            try await setFocusSpaceUseCase.execute(spaceId: space.id, needWindowFocus: needWindowFocus)
        } catch {
            Logger.error("Error focusing space", error: error, category: Logger.spaces)
        }
    }

    /// Focuses a specific window.
    ///
    /// This method sends a command to focus the specified window and
    /// refreshes the spaces data afterward.
    /// - Parameter window: The window to focus
    private func focusWindow(_ window: Domain.Window) async {
        do {
            try await setFocusWindowUseCase.execute(windowId: String(window.id))
        } catch {
            Logger.error("Error focusing window", error: error, category: Logger.spaces)
        }
    }

    /// Updates a specific space's color properties.
    ///
    /// This method updates the color properties for a space at the specified ID.
    /// It modifies the local spaces array and persists the changes via the configuration use case.
    /// - Parameters:
    ///   - spaceId: The ID of the space to update
    ///   - colorProperties: The new color properties for the space
    func updateSpaceColorProperties(spaceId: String, colorProperties: ColorProperties) {
        // Update the local spaces array
        if let index = allSpaces.firstIndex(where: { $0.id == spaceId }) {
            allSpaces[index].colorProperties = colorProperties

            // Persist the changes using the use case
            Task { @MainActor in
                let allSpaceColorProperties = allSpaces.map(\.colorProperties)
                await setSpacesColorPropertiesUseCase.execute(value: allSpaceColorProperties)
            }

            updateFilteredSpaces()
        }
    }

    /// Updates a specific space's effect properties.
    ///
    /// This method updates the effect properties for a space at the specified ID.
    /// It modifies the local spaces array and persists the changes via the configuration use case.
    /// - Parameters:
    ///   - spaceId: The ID of the space to update
    ///   - effectProperties: The new effect properties for the space
    func updateSpaceEffectProperties(spaceId: String, effectProperties: EffectProperties) {
        // Update the local spaces array
        if let index = allSpaces.firstIndex(where: { $0.id == spaceId }) {
            allSpaces[index].effectProperties = effectProperties

            // Persist the changes using the use case
            Task { @MainActor in
                let allSpaceEffectProperties = allSpaces.map(\.effectProperties)
                await setSpacesEffectPropertiesUseCase.execute(value: allSpaceEffectProperties)
            }

            updateFilteredSpaces()
        }
    }

    /// Updates the geometric properties for a specific space.
    ///
    /// - Parameters:
    ///   - spaceId: The identifier of the space to update
    ///   - geometricProperties: The new geometric properties to apply
    func updateSpaceGeometricProperties(spaceId: String, geometricProperties: GeometricProperties) {
        // Update the local spaces array
        if let index = allSpaces.firstIndex(where: { $0.id == spaceId }) {
            allSpaces[index].geometricProperties = geometricProperties

            // Persist the changes using the use case
            Task { @MainActor in
                let allSpaceGeometricProperties = allSpaces.map(\.geometricProperties)
                await setSpacesGeometricPropertiesUseCase.execute(value: allSpaceGeometricProperties)
            }

            updateFilteredSpaces()
        }
    }

    /// The list of all spaces with the Apple Button prepended when enabled in per-space mode.
    ///
    /// Used by SpacesSettingsView for the entities list in per-space mode.
    var spacesWithAppleButton: [Space] {
        guard showAppleButtonAsSpace else { return allSpaces }

        let appleButtonSpace = Space(
            id: Space.appleButtonId,
            isFocused: false,
            windows: [],
            colorProperties: appleButtonColorProperties,
            geometricProperties: appleButtonGeometricProperties,
            effectProperties: appleButtonEffectProperties
        )
        return [appleButtonSpace] + allSpaces
    }

    /// Updates the Apple Button color properties.
    /// - Parameter colorProperties: The new color properties for the Apple Button
    func updateAppleButtonColorProperties(_ colorProperties: ColorProperties) {
        appleButtonColorProperties = colorProperties
    }

    /// Updates the Apple Button geometric properties.
    /// - Parameter geometricProperties: The new geometric properties for the Apple Button
    func updateAppleButtonGeometricProperties(_ geometricProperties: GeometricProperties) {
        appleButtonGeometricProperties = geometricProperties
    }

    /// Updates the Apple Button effect properties.
    /// - Parameter effectProperties: The new effect properties for the Apple Button
    func updateAppleButtonEffectProperties(_ effectProperties: EffectProperties) {
        appleButtonEffectProperties = effectProperties
    }

    /// Resets all spaces-related settings to their default values.
    ///
    /// This method resets spaces color properties, appearance mode, and related UI settings
    /// to their default values as defined in ConfigurationDefaults.
    func resetSpacesToDefaults() async {
        await setSpacesColorPropertiesUseCase.execute(value: ConfigurationDefaults.spacesColorProperties)
        await setSpacesEffectPropertiesUseCase.execute(value: ConfigurationDefaults.spacesEffectProperties)
        await setSpacesGeometricPropertiesUseCase.execute(value: ConfigurationDefaults.spacesGeometricProperties)
        await setGlobalSpacesColorPropertiesUseCase.execute(value: ConfigurationDefaults.spaceColorProperties)
        await setGlobalSpacesEffectPropertiesUseCase.execute(value: ConfigurationDefaults.spaceEffectProperties)
        await setGlobalSpacesGeometricPropertiesUseCase.execute(
            value: ConfigurationDefaults.spaceGeometricProperties
        )

        await setThemePresetEffectPropertiesUseCase.execute(value: ConfigurationDefaults.themePresetEffectProperties)
        await setThemePresetGeometricPropertiesUseCase
            .execute(value: ConfigurationDefaults.themePresetGeometricProperties)

        await setSpacesAppearanceModeUseCase.execute(value: ConfigurationDefaults.spacesAppearanceMode)
        await setWindowIconOrderUseCase.execute(value: ConfigurationDefaults.windowIconOrder)
        await setShowWindowTitlesUseCase.execute(value: ConfigurationDefaults.showWindowTitles)
        await setShowEmptySpacesUseCase.execute(value: ConfigurationDefaults.showEmptySpaces)
        await setHiddenSpacesUseCase.execute(value: ConfigurationDefaults.hiddenSpaces)
        await setFocusWindowOnClickUseCase.execute(enabled: ConfigurationDefaults.focusWindowOnClick)

        await setShowAppleButtonAsSpaceUseCase.execute(value: ConfigurationDefaults.showAppleButtonAsSpace)
        await setAppleButtonColorPropertiesUseCase.execute(value: ConfigurationDefaults.appleButtonColorProperties)
        await setAppleButtonGeometricPropertiesUseCase.execute(
            value: ConfigurationDefaults.appleButtonGeometricProperties
        )
        await setAppleButtonEffectPropertiesUseCase.execute(value: ConfigurationDefaults.appleButtonEffectProperties)
    }

    /// Updates the filtered spaces list based on the showEmptySpaces setting.
    ///
    /// This method filters the allSpaces array based on the showEmptySpaces setting
    /// and updates the spaces property accordingly. The currently focused space is
    /// always included even when empty, so navigating to an empty workspace still
    /// surfaces it in the menu bar.
    private func updateFilteredSpaces() {
        spaces = allSpaces.filter { space in
            // Always exclude hidden spaces
            guard !hiddenSpaces.contains(space.id) else { return false }

            // Apply showEmptySpaces filter
            return showEmptySpaces || !space.windows.isEmpty || space.isFocused
        }
    }
}
