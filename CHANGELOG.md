# Changelog

All notable changes to `adoptive_ui` will be documented in this file.

## 0.0.9

* Added `AdoptiveConfig` (customizable via `AdoptiveScope(config: ...)`) so breakpoints, `maxContentWidth`, strip thresholds, gutters, and default paddings are fully dynamic with zero static lock-in.
* Updated `AdoptiveScaler` to use orientation-independent `shortestSide` scaling by default (`orientationIndependent = true`).
* Added `AdoptiveContentFrame` for centered max-width framing on tablets, foldables, and desktops.
* Added `isLandscape`, `isPortrait`, `isDesktop`, `adoptiveConfig`, and `gridColumns(...)` helpers to `AdoptiveContext` and `AdoptiveMetrics`.

## 0.0.8

* Maintenance release bump for `adoptive_ui`.

## 0.0.7

* Restored `AdoptiveScaler` and `AdoptiveNum` (`.h`, `.w`, `.sp`, `.r`, `.sw`, `.sh`, `.verticalSpace`, `.horizontalSpace`) with zero-config clamped defaults (`0.85x – 1.25x`) alongside the foldable and iPhone Duo APIs.

## 0.0.6

* Upgraded `AdoptiveUiPlugin` on iOS with guarded iOS 27.1+ `UIHingeInteraction`, `reservedRegions`, and `verticalBarEdge` streaming plus host-view attach retries.
* Added `AdoptiveNativeState` posture gating in `AdoptiveScope`: fold divisions are published to `MediaQueryData.displayFeatures` only when `partiallyOpen` (or an active unknown division), keeping dialogs centered on flat or closed displays.
* Added `AdoptiveDialogRole` (`content`, `controls`) and `AdoptiveTargetPane.resolveAnchorPoint` for fold-aware `showDialog`/`showModalBottomSheet` routes, and removed the wide flat-screen split fallback in `AdoptivePaneOverlay`.
* Added window-origin tracking, RTL pane flipping, per-pane `MediaQuery` scoping, and `unfoldedBuilder` to `AdoptiveTwoPane`.
* Removed legacy scaling/sizing and compatibility shims (`AdoptiveScaler`, `AdoptiveConfig`, `AdoptiveDynamicSize`, `AdoptiveNum`, `AdoptiveBox`, `AdoptiveAppBar`, `AdoptiveDebugTools`) to keep the API focused on foldable and adaptive layouts.

## 0.0.5

* Added `CustomMultiChildLayout`-based `AdoptiveScaffold` with `navigationBuilder`, `AdoptiveNavigationPlacement`, RTL strip flipping, cutout clearances, and keyboard height reclamation.
* Added Split View edge-fold filtering and landscape camera-cutout filtering in `HardwareDetector`.

## 0.0.4

* Added Swift Package Manager (`Package.swift`) support for iOS.
* Declared all 6 Flutter platforms (`android`, `ios`, `linux`, `macos`, `web`, `windows`) for platform support.

## 0.0.3

* Added native iOS fold, hinge, and side-strip bridge (`AdoptiveUiPlugin`) integrated into `AdoptiveScope`.
* Added `AdoptiveStripEdge` detection and automatic right/left `NavigationRail` placement in `AdoptiveScaffold`.
* Added dual-screen side-strip fallback for `AdoptivePaneOverlay` and `showAdoptivePaneDialog`.

## 0.0.2

* Switched core, extension, and layout-only widgets to `package:flutter/widgets.dart` and resolved Flutter 3.47+ `material.dart` deprecation lints for pub.dev static analysis.

## 0.0.1

* Initial release of `adoptive_ui`.
* **Smart Clamping**: Clamped scaling (`0.85x - 1.25x`) for height, width, and font sizes to protect against extreme aspect-ratio distortions.
* **Responsive Extensions**: Added `.h`, `.w`, `.sp`, `.r`, `.sw`, `.sh`, `.verticalSpace`, and `.horizontalSpace`.
* **Hardware & Fold Awareness**: Built-in detection for foldable creases, hinges, and cutouts (`HardwareDetector`).
* **Adaptive Widgets**:
  * `AdoptiveScaffold`: Edge-safe, notch-safe, and fold-safe Scaffold wrapper.
  * `AdoptiveSafeArea`: Guarantees minimum edge & hinge padding.
  * `AdoptiveAppBar`: Edge-safe app bar preventing notch/cutout clipping.
  * `AdoptiveBox`: Centering & max-width container with optional `allowStretch`.
  * `AdoptiveTwoPane`: Master-detail layout with automatic fold gutter avoidance.
* **Context Extensions**: Added `context.responsive<T>()`, `context.isPhone`, `context.isTablet`, `context.hasFold`, and `context.adaptivePadding()`.
* **Backward Compatibility**: Added `AdoptiveDynamicSize` and `DynamicSize` typedef for zero-effort legacy migration.
