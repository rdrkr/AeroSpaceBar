<!-- Copyright (c) 2026 AeroSpaceBar by Ronen Druker. -->

<!-- markdownlint-disable-next-line MD041 -->
<div align="center">
<img src="Docs/Assets/AeroSpaceBar-macOS-Default-512x512@1x.png" alt="AeroSpaceBar App Icon" width="128" height="128">
</div>

<h1 align="center">🚀 AeroSpaceBar</h1>

<div align="center">

[![License: AGPL v3](https://img.shields.io/badge/License-AGPL%20v3-blue.svg)](LICENSE)
[![macOS](https://img.shields.io/badge/macOS-15.0+-gold.svg)](https://www.apple.com/macos/)
![Downloads](https://img.shields.io/github/downloads/rdrkr/AeroSpaceBar/total)
[![Swift](https://img.shields.io/badge/Swift-6.2+-purple.svg)](https://swift.org)
[![Architecture](https://img.shields.io/badge/Architecture-MVVM%20Clean%20Architecture-red.svg)](https://github.com/kudoleh/iOS-Clean-Architecture-MVVM)
[![Release](https://github.com/rdrkr/AeroSpaceBar/actions/workflows/release.yaml/badge.svg)](https://github.com/rdrkr/AeroSpaceBar/actions/workflows/release.yaml)

**A modern macOS menu bar application for managing AeroSpace window manager spaces and windows with a beautiful
SwiftUI interface**

  <img src="Docs/Assets/demo.gif" alt="Demo">
</div>

## 📖 Overview

AeroSpaceBar is a macOS menu bar application that provides seamless integration with
the [AeroSpace window manager](https://github.com/nikitabobko/aerospace). Built with modern SwiftUI and following Clean
Architecture principles, it offers an intuitive interface for managing your workspace spaces and windows directly from
the menu bar.

### ✨ Key Features

- 🎨 **Beautiful UI**: Modern SwiftUI interface with smooth animations and hover effects
- ⚡ **Lightning Fast**: Optimized performance with efficient data refresh and icon caching
- 🔒 **Privacy Focused**: Runs entirely locally, no data sent to external servers
- 🔧 **Spaces & Groups**: Organize and manage workspace windows and menubar groups with custom ranges and settings
- 🧭 **Spatial Window Icons**: Optionally order each workspace clockwise from the top left, outside in,
  with stable per-workspace caching and window-ID fallback
- 🎨 **Advanced Theming**: Comprehensive theme system with presets and per-space customization
- 🌐 **System Integration**: Automatic menu bar visibility matching and wallpaper detection
- 🖥️ **Multiple Displays**: Show spaces and groups on the primary display, all displays, or selected displays
- 📡 **Event-Driven**: Subscribes to AeroSpace's native event stream (v0.21.0+) instead of polling,
  and leaves your AeroSpace config untouched
- 🔄 **Software Updates**: Automatic update checking and installation via Sparkle
- ⚙️ **TOML Configuration**: Native support for AeroSpace TOML configuration file monitoring
- ⌨️ **Keyboard Shortcuts**: Global key detection and shortcut support

## 🚀 Installation

### Prerequisites

- **macOS 15.0+** (Sequoia or later)
- **[AeroSpace window manager](https://github.com/nikitabobko/aerospace)** installed and running
  - **v0.21.0-Beta or newer recommended.** From this version AeroSpaceBar subscribes to AeroSpace's
    event stream over its unix socket, so the UI updates the moment something changes and the app
    never modifies your `aerospace.toml`. On older versions it falls back to the legacy path, which
    installs `on-focus-changed` / `exec-on-workspace-change` callbacks into your config and polls.
- **Accessibility permission** (macOS 27+, needed for menu bar groups): macOS 27 no longer exposes
  menu bar status items as windows, so AeroSpaceBar reads their positions through the Accessibility
  API. The app asks once when groups are enabled; you can also grant it later in
  System Settings → Privacy & Security → Accessibility.
- **Screen Recording permission** (optional): used to capture the wallpaper behind the menu bar.

> [!NOTE]
> By using AeroSpaceBar, you acknowledge that it's
> not [notarized](https://developer.apple.com/documentation/security/notarizing_macos_software_before_distribution).
>
> Notarization is a "security" feature by Apple. You send binaries to Apple,
> and they either approve them or not. In reality, notarization is about
> building binaries the way Apple likes it.
>
> The [Homebrew installation script](https://github.com/rdrkr/homebrew-tap/blob/main/Casks/aerospacebar.rb) is configured to
> automatically delete the `com.apple.quarantine` attribute, that's why when installed via Homebrew the app should work out of
> the box, without any warnings that "Apple cannot check AeroSpaceBar for malicious software".
>
> If you install manually and macOS blocks the app from launching:
>
> - Right-click the app in Finder and choose "Open", then click "Open" again in the dialog
> - Or go to System Settings → Privacy & Security → click "Allow Anyway" for AeroSpaceBar
> - Or run: `xattr -dr com.apple.quarantine "/Applications/AeroSpaceBar.app"`

### Option 1: Homebrew (Recommended)

```bash
brew tap rdrkr/tap
brew install --cask aerospacebar
```

Or in one command:

```bash
brew install --cask rdrkr/tap/aerospacebar
```

### Option 2: Download Release

1. Visit the [Releases page](https://github.com/rdrkr/AeroSpaceBar/releases/latest)
2. Download the latest `.zip` file
3. Extract and drag `AeroSpaceBar.app` to your Applications folder

### Option 3: Build from Source

```bash
git clone https://github.com/rdrkr/AeroSpaceBar.git
cd AeroSpaceBar
./Scripts/build.sh
```

The built app will be at `build/Build/Products/Release/AeroSpaceBar.app`.

You can also open `AeroSpaceBar.xcodeproj` in Xcode and build with `Cmd + R`.

## 🎮 Usage

1. **Ensure AeroSpace is running** (`aerospace start`)
2. **Launch AeroSpaceBar** - the app icon appears in your menu bar
3. **Click the menu bar icon** to see all available spaces
4. **Click any space** to switch to it, or **hover** to preview its windows
5. **Access Settings** via the app menu (`Cmd + ,`)

### Settings

- **General**: Appearance, behavior, and basic settings
- **Groups**: Display selection, menu bar group organization, and per-group visual customization
- **Spaces**: Display selection, window icon ordering, per-space visual properties, and appearance
- **Advanced**: Theme presets, TOML configuration, and software updates
- **Developer**: Logging, performance metrics, and feature flags

> [!NOTE]
> **Enable Optimized Performance** (Settings → Advanced) only affects the legacy polling path. On
> AeroSpace v0.21.0-Beta and newer the app is driven by AeroSpace events, so the toggle is disabled.

### Window Icon Order

Window icons use **Window ID** order by default, preserving the original behavior. Enable
**Settings → Spaces → Order Window Icons by Position** to order every workspace clockwise from the top-left
window, moving around the outer ring before inner windows. Rows read left to right, columns top to bottom,
and a large left window precedes a stacked right column. Multiple windows from the same app remain separate.

The preference is stored as `window-icon-order = "spatial"` in AeroSpaceBar's TOML configuration; use
`"window-id"` to restore the default. AeroSpace supplies window identity, visibility, and events, while a
single batched CoreGraphics query supplies native window bounds. Older AeroSpace versions and invalid native
IDs fall back to legacy window IDs. Hidden workspaces retain their last complete spatial order; missing,
overlapping, or transitional coordinates never drop windows or replace that reliable cache. On AeroSpace
v0.21.0-Beta and newer, focus and workspace events publish immediately, and keyboard bindings trigger a
debounced geometry-only refresh without a full CLI refresh. Geometry refreshes merge with the latest full
snapshot without cancelling concurrent window additions or removals. Low-frequency polling remains as a
compatibility and close/title-change fallback.

Spatial ordering currently targets tiled single-display layouts. It does not add monitor-specific ordering,
floating/accordion layout interpretation, previews, or drag reordering.

### Spaces on Multiple Displays

In **Settings → Spaces → Show Spaces On**, choose **Primary Display** (default), **All Displays**, or
**Selected Displays**. Each selected display gets its own spaces bar, wallpaper background, and menu bar visibility
tracking. To show menu bars on secondary displays, enable macOS **Displays have separate Spaces** under
System Settings → Desktop & Dock → Mission Control (macOS may require logging out).

All bars show the same workspace list, including the existing hidden/empty-space preferences; workspaces are not
filtered by monitor. The **Show Apple Button as Space** background follows the same display selection.

**Settings → Groups → Show Groups On** works the same way, independently of the spaces selection. macOS shows the same
status items on every menu bar, so groups are positioned from the right edge of each display. Items hidden behind a
camera housing are left out of their group's background.

Display selections are saved locally using display UUIDs, separately from the TOML configuration. Disconnected
selections are retained and restored when those displays reconnect. Selecting no connected displays hides the spaces
bars; use Settings to select a display again. **Forget Disconnected Displays** removes saved disconnected selections.

Spaces, groups, and the Apple Button background hide on a display while it shows a fullscreen app, and return when
you leave fullscreen. This also works on displays with a camera housing, where macOS keeps the menu bar window on
screen in fullscreen. While fullscreen, they stay hidden even when you reveal the menu bar by moving the pointer to the
top of the screen.

For the best background match, grant **Screen Recording** access to the running app and reopen it. Without access,
the wallpaper-only fallback can leave a visible strip on some displays. The half-screen wallpaper mask is intentional:
it hides native application menus behind the spaces bar.

### Keyboard Shortcuts

- `Cmd + ,`: Open settings window
- `Cmd + Q`: Quit application

### Pro Tip: Raycast Integration

For keyboard-driven workflow, use [Raycast](https://www.raycast.com) (free for personal use):
press `Cmd + Space`, type "Search Menu Items", and search for "AeroSpaceBar" to quickly access menu options.

## 🔄 Updating

### Via Homebrew

```bash
brew update
brew upgrade --cask aerospacebar
```

### Via App

AeroSpaceBar checks for updates automatically (configurable in Settings → Advanced → Software Updates). You'll be
notified when a new version is available.

### Manual Update

Download the latest release from the [Releases page](https://github.com/rdrkr/AeroSpaceBar/releases/latest) and
replace the existing app in your Applications folder.

## 🗑️ Uninstallation

### Uninstall via Homebrew

```bash
# Uninstall the app
brew uninstall --cask aerospacebar

# Remove all application data (optional)
brew uninstall --cask --zap aerospacebar
```

### Manual Uninstallation

```bash
# Delete the app
rm -rf /Applications/AeroSpaceBar.app

# Remove application data (optional)
rm -rf ~/Library/Application\ Support/com.rdrkr.AeroSpaceBar
rm -rf ~/Library/Caches/com.rdrkr.AeroSpaceBar
rm ~/Library/Preferences/com.rdrkr.AeroSpaceBar.plist
```

## 🛠️ Development

### Dev Prerequisites

- **Xcode 16.3+** with **Swift 6.2+**
- **SwiftFormat** and **SwiftLint**: `brew install swiftformat swiftlint`
- **pre-commit** (optional): `brew install pre-commit && pre-commit install`

### Architecture

AeroSpaceBar follows the **MVVM Clean Architecture** pattern with three SPM packages:

- **Domain** (`Packages/Domain`): Business logic, entities, use cases, and gateway protocols. No external dependencies.
- **Data** (`Packages/Data`): Repository implementations, AeroSpace CLI client, AeroSpace event-socket
  client, and data models.
- **Presentation** (`Packages/Presentation`): SwiftUI Views and MVVM ViewModels using Combine.

**Architecture Benefits:**

- **Separation of Concerns**: Clear boundaries between business logic, data access, and UI
- **Testability**: Each layer can be tested independently
- **Dependency Injection**: Centralized dependency management through DependencyContainer
- **Protocol-Oriented Design**: Interface segregation and dependency inversion
- **Use Case Pattern**: Each business operation isolated in its own use case class

### Project Structure

```
AeroSpaceBar/
├── 📁 AeroSpaceBar/                      # Main application target
│   ├── 📄 AeroSpaceBarApp.swift          # SwiftUI app entry point
│   ├── 📄 Info.plist                     # App customizations
│   ├── 📄 AeroSpaceBar.entitlements      # App entitlements
│   └── 📁 Resources/                     # App-specific resources
├── 📁 Packages/                          # Swift Package Manager packages
│   ├── 📁 Data/                          # Data Access Layer
│   ├── 📁 Domain/                        # Business Logic Layer
│   └── 📁 Presentation/                  # UI Layer
├── 📁 AeroSpaceBar.xcodeproj/            # Xcode Project
├── 📁 Scripts/                           # Build, release, and automation scripts
├── 📁 Docs/                              # Documentation and assets
├── 📄 appcast.xml                        # Sparkle update feed
├── 📄 CHANGELOG.md                       # Release notes and version history
└── 📄 README.md                          # This file
```

### Building

```bash
./Scripts/build.sh                     # Build Release
./Scripts/build.sh -c Debug            # Build Debug
./Scripts/build.sh --clean             # Clean and build
```

The Xcode project includes a pre-build script that automatically runs SwiftFormat and SwiftLint. If linting fails,
the build fails.

#### Build on GitHub without installing Xcode locally

The **Build** workflow (`.github/workflows/build.yaml`) runs on pushes, pull requests, and manual dispatches.
It builds the full Debug app on a macOS runner with Xcode, without developer certificates or release secrets.
The existing **Release** workflow is unchanged.

1. Push your branch to your fork with GitHub Actions enabled.
2. Open **Actions → Build** and select the run for your branch.
3. Download **AeroSpaceBar-macos-arm64-debug.zip** from the run's artifacts and extract **AeroSpaceBar CI.app**.
4. Move the test app to Applications, quit any other AeroSpaceBar instance, and launch the test app.
5. Grant **AeroSpaceBar CI** Screen Recording access under **System Settings → Privacy & Security →
   Screen & System Audio Recording**, then quit and reopen it. The app's **Settings → General → Permissions** section
   should report that screen capture permissions are granted.

Artifacts expire after seven days. This is an Apple Silicon test build, ad-hoc signed but **not notarized**.
macOS may require approval under **System Settings → Privacy & Security → Open Anyway**.

CI builds use the separate bundle identifier `com.rdrkr.AeroSpaceBar.CI`. The installed release's privacy permissions
expect its developer signature and cannot authorize an ad-hoc-signed test build with the same identity. Display
selections and other UserDefaults preferences are separate for CI builds; the TOML configuration file is still shared.
Permissions may need to be granted again after replacing a CI build because its ad-hoc signing identity can change.
Do not reset the release app's permissions just to authorize a test build.

A successful CI build does not replace testing the feature with multiple physical displays.

### Testing

```bash
# Run all tests
xcodebuild test -project AeroSpaceBar.xcodeproj -scheme AeroSpaceBar

# Run specific test targets
xcodebuild test -project AeroSpaceBar.xcodeproj -scheme AeroSpaceBar -only-testing:DomainTests
xcodebuild test -project AeroSpaceBar.xcodeproj -scheme AeroSpaceBar -only-testing:DataTests
xcodebuild test -project AeroSpaceBar.xcodeproj -scheme AeroSpaceBar -only-testing:PresentationTests
```

Or press `Cmd + U` in Xcode.

### Dependencies

- **[TOMLKit](https://github.com/LebJe/TOMLKit)**: TOML configuration file parsing
- **[AsyncFileMonitor](https://github.com/rdrkr/AsyncFileMonitor)**: Async file system monitoring
- **[Sparkle](https://github.com/sparkle-project/Sparkle)**: Software update framework
- **[LemonSqueezy](https://github.com/lmsqueezy/lemonsqueezy-swift)**: License management SDK

`Package.resolved` is committed so builds are reproducible. One pin is deliberate:
**swift-collections is held at 1.2.1** (pulled in transitively by AsyncFileMonitor).
Releases from 1.3.0 onward use the experimental `@_lifetime` attribute, whose parameter
syntax the current Swift toolchain rejects when the package is built through Xcode, which
fails the app build. Re-test before running `swift package update` on it.

### Releasing

Releases are automated via `./Scripts/release.sh` or GitHub Actions.

The app checks for updates via Sparkle at:

```
https://raw.githubusercontent.com/rdrkr/AeroSpaceBar/main/appcast.xml
```

#### Sparkle Update Signing

AeroSpaceBar uses [Sparkle 2](https://sparkle-project.org/) for automatic software updates. Updates are signed with
EdDSA signatures to ensure authenticity.

1. **Generate EdDSA Signing Keys** (one-time setup)

   ```bash
   # Download Sparkle tools from https://github.com/sparkle-project/Sparkle/releases/latest
   # Extract and run:
   ./Sparkle-2.x.x/bin/generate_keys
   ```

   This outputs a **private key** (keep SECRET) and a **public key** (set as `SUPublicEDKey` in Info.plist).

2. **Store Credentials**

   **macOS Keychain (recommended for local development):**

   ```bash
   # Store Sparkle private key
   security add-generic-password \
     -s "sparkle-private-key" \
     -a "sparkle" \
     -w "YOUR_SPARKLE_PRIVATE_KEY_HERE"

   # Store GitHub token
   security add-generic-password \
     -s "AeroSpaceBar-github-token" \
     -a "github" \
     -w "YOUR_GITHUB_TOKEN_HERE"
   ```

   Release scripts check macOS Keychain first, then fall back to environment variables.

   **GitHub Secrets (required for CI/CD):**

   | Secret                  | Description                                         |
   | ----------------------- | --------------------------------------------------- |
   | `CERTIFICATES_P12`      | Base64-encoded Apple Developer ID certificate (P12) |
   | `CERTIFICATES_PASSWORD` | Password for the P12 certificate                    |
   | `NOTARIZATION_APPLE_ID` | Apple Developer account email                       |
   | `NOTARIZATION_PASSWORD` | App-specific password from appleid.apple.com        |
   | `NOTARIZATION_TEAM_ID`  | Apple Developer Team ID (10-character code)         |
   | `SPARKLE_PRIVATE_KEY`   | Sparkle EdDSA private key for signing updates       |

#### Creating a Release

**Automated (recommended):**

```bash
./Scripts/release.sh --version 1.0.1
```

This validates pre-flight checks, builds, signs, notarizes, creates a GitHub release, updates appcast.xml, and pushes.

**Via GitHub Actions:**

1. Go to Actions → Release → Run workflow
2. Enter the version number

**Available Scripts:**

| Script                 | Purpose                                 |
| ---------------------- | --------------------------------------- |
| `version.sh`           | Get current version from Xcode project  |
| `bump-version.sh`      | Update version in Xcode project         |
| `build.sh`             | Build app using xcodebuild              |
| `preflight-check.sh`   | Validate release readiness              |
| `release.sh`           | Complete automated release workflow     |
| `sign-and-notarize.sh` | Code signing and Apple notarization     |
| `create-dmg.sh`        | Create distributable DMG                |
| `update-appcast.sh`    | Update appcast with new release entry   |
| `update-cask.sh`       | Update Homebrew cask formula            |
| `verify-appcast.sh`    | Validate appcast XML structure          |
| `generate-appcast.sh`  | Regenerate appcast from GitHub releases |
| `changelog-to-html.sh` | Convert CHANGELOG.md section to HTML    |

## 🤝 Contributing

We welcome contributions! Here's how:

1. **Fork** the repository
2. **Create a feature branch**: `git checkout -b feature/amazing-feature`
3. **Make your changes** and add tests for new functionality
4. **Ensure code is formatted and tests pass**:

   ```bash
   swiftformat .
   swiftlint --fix
   ./Scripts/build.sh --clean
   xcodebuild test -project AeroSpaceBar.xcodeproj -scheme AeroSpaceBar
   ```

5. **Submit a pull request** with a clear description of changes

### Guidelines

- Follow SwiftLint rules and Clean Architecture principles
- Write unit tests for new functionality
- Document public APIs using Swift documentation markup
- Include screenshots for UI changes
- Use meaningful commit messages

## 💬 Community & Support

- 📖 **Documentation**: Check this README and [Wiki](https://github.com/rdrkr/AeroSpaceBar/wiki)
- 💬 **Discussions**: Ask questions and share ideas in [GitHub Discussions](https://github.com/rdrkr/AeroSpaceBar/discussions)
- 🐛 **Bug Reports**: Report issues on [GitHub Issues](https://github.com/rdrkr/AeroSpaceBar/issues)
- 💡 **Feature Requests**: Suggest new features in [GitHub Issues](https://github.com/rdrkr/AeroSpaceBar/issues/new)
- ⭐ **Star the Project**: Show your support!

### Community Guidelines

- Be respectful and constructive
- Search existing issues before creating new ones
- Provide detailed information when reporting bugs

## 🙏 Acknowledgments

- **[AeroSpace](https://github.com/nikitabobko/aerospace)**: The amazing window manager that makes this possible
- **[VibeMeter](https://github.com/steipete/VibeMeter)**: Inspiration for build and release automation scripts
- **[Clean Architecture MVVM](https://github.com/kudoleh/iOS-Clean-Architecture-MVVM)**: Architecture inspiration
- **[TOMLKit](https://github.com/LebJe/TOMLKit)**: TOML parsing library for AeroSpace configuration files
- **[AsyncFileMonitor](https://github.com/rdrkr/AsyncFileMonitor)**: Async file monitoring for configuration changes
- **[Sparkle](https://github.com/sparkle-project/Sparkle)**: Software update framework
- **[LemonSqueezy](https://github.com/lmsqueezy/lemonsqueezy-swift)**: License management SDK

---

<div align="center">

**Made with ❤️ by [Ronen Druker](https://github.com/rdrkr)**

[⭐ Star this repo](https://github.com/rdrkr/AeroSpaceBar/stargazers) | [🐛 Report a bug](https://github.com/rdrkr/AeroSpaceBar/issues) | [💡 Request a feature](https://github.com/rdrkr/AeroSpaceBar/issues/new) | [💬 Discussions](https://github.com/rdrkr/AeroSpaceBar/discussions)

</div>
