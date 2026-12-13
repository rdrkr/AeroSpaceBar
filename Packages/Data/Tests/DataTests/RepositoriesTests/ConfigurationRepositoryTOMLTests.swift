// Copyright (c) 2026 AeroSpaceBar by Ronen Druker.

@testable import Data
@testable import Domain
import Nimble
internal import TOMLKit
import XCTest

/// Verifies backward compatibility of the production TOML decoding path.
final class ConfigurationRepositoryTOMLTests: XCTestCase {
    func testMissingWindowIconOrderPreservesSettingsAndDefaultsToWindowID() throws {
        let oldConfiguration = try makeConfigurationWithoutWindowIconOrder()

        let decoded = try TOMLDecoder().decode(
            type: ConfigurationData<OptionalMode>.self,
            from: oldConfiguration,
            defaultValue: makeDefaultConfiguration()
        )

        expect(decoded.spaces.windowIconOrder) == WindowIconOrder.windowID.rawValue
        expect(decoded.spaces.showEmptySpaces) == true
        expect(decoded.general.themeMode) == .glass
        expect(decoded.groups.showGroups) == false
        expect(decoded.advanced.logLevel) == "debug"
    }

    func testExplicitSpatialWindowIconOrderIsPreserved() throws {
        let configuration = try TOMLEncoder().encode(
            makeDefaultConfiguration(windowIconOrder: .spatial)
        )

        let decoded = try TOMLDecoder().decode(
            type: ConfigurationData<OptionalMode>.self,
            from: configuration,
            defaultValue: makeDefaultConfiguration()
        )

        expect(decoded.spaces.windowIconOrder) == WindowIconOrder.spatial.rawValue
        expect(decoded.spaces.showEmptySpaces) == true
    }

    private func makeConfigurationWithoutWindowIconOrder() throws -> String {
        let encoded = try TOMLEncoder().encode(makeDefaultConfiguration())
        return encoded.split(separator: "\n")
            .filter { line in
                !line.hasPrefix("window-icon-order")
            }
            .joined(separator: "\n")
    }

    private func makeDefaultConfiguration(
        windowIconOrder: WindowIconOrder = .windowID
    ) -> ConfigurationData<RequiredMode> {
        ConfigurationData<RequiredMode>(
            general: GeneralSettings<RequiredMode>(
                showWindowTitles: ConfigurationDefaults.showWindowTitles,
                aeroSpacePath: "/opt/homebrew/bin/aerospace",
                themeMode: .glass,
                themePresetColorProperties: ConfigurationDefaults.themePresetColorProperties,
                themePresetGeometricProperties: ConfigurationDefaults.themePresetGeometricProperties,
                themePresetEffectProperties: ConfigurationDefaults.themePresetEffectProperties,
                quickHideEnabled: ConfigurationDefaults.quickHideEnabled,
                quickHideTriggerKey: ConfigurationDefaults.quickHideTriggerKey
            ),
            spaces: SpacesSettings<RequiredMode>(
                showEmptySpaces: true,
                hiddenSpaces: ConfigurationDefaults.hiddenSpaces,
                spacesColorProperties: ConfigurationDefaults.spacesColorProperties,
                spacesGeometricProperties: ConfigurationDefaults.spacesGeometricProperties,
                spacesEffectProperties: ConfigurationDefaults.spacesEffectProperties,
                spacesAppearanceMode: ConfigurationDefaults.spacesAppearanceMode.rawValue,
                windowIconOrder: windowIconOrder.rawValue,
                globalSpacesColorProperties: ConfigurationDefaults.spaceColorProperties,
                globalSpacesGeometricProperties: ConfigurationDefaults.spaceGeometricProperties,
                globalSpacesEffectProperties: ConfigurationDefaults.spaceEffectProperties,
                showAppleButtonAsSpace: ConfigurationDefaults.showAppleButtonAsSpace,
                appleButtonColorProperties: ConfigurationDefaults.appleButtonColorProperties,
                appleButtonGeometricProperties: ConfigurationDefaults.appleButtonGeometricProperties,
                appleButtonEffectProperties: ConfigurationDefaults.appleButtonEffectProperties
            ),
            groups: GroupsSettings<RequiredMode>(
                showGroups: false,
                showForegroundOverlay: ConfigurationDefaults.showForegroundOverlay,
                groups: ConfigurationDefaults.groups,
                groupsAppearanceMode: ConfigurationDefaults.groupsAppearanceMode.rawValue,
                globalGroupsColorProperties: ConfigurationDefaults.groupsGlobalColorProperties,
                globalGroupsGeometricProperties: ConfigurationDefaults.groupsGlobalGeometricProperties,
                globalGroupsEffectProperties: ConfigurationDefaults.groupsGlobalEffectProperties
            ),
            advanced: AdvancedSettings<RequiredMode>(
                focusWindowOnClick: ConfigurationDefaults.focusWindowOnClick,
                enablePerformanceMetrics: ConfigurationDefaults.enablePerformanceMetrics,
                isOptimizedPerformanceEnabled: ConfigurationDefaults.isOptimizedPerformanceEnabled,
                logLevel: "debug"
            )
        )
    }
}
