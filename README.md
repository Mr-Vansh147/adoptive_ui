# adoptive_ui

Build adaptive Flutter layouts for phones, tablets, desktops, Android foldables, and iPhone Duo — with a native iOS hinge/region bridge, side-strip navigation, split-pane state preservation, and fold-aware dialogs.

---

## Installation

### 1. Add the package

```bash
flutter pub add adoptive_ui
```

Or add it to your `pubspec.yaml`:

```yaml
dependencies:
  adoptive_ui: ^0.0.9
```

### 2. Platform notes

- **Android / Web / Desktop**: Works automatically out of the box using Flutter's `DisplayFeature` and `MediaQuery` APIs.
- **iOS (iPhone Duo)**: Includes an iOS Swift bridge (`AdoptiveUiPlugin`, supporting both CocoaPods and Swift Package Manager). On iOS 27.1+, it streams `UIHingeInteraction`, `reservedRegions`, and `verticalBarEdge`; on older iOS SDKs/devices, it compiles and runs safely with no extra setup.

---

## Implementation

### Step 1: Wrap your app in `AdoptiveScope`

Place `AdoptiveScope` at the root of your app so routes, overlays, and dialogs share the same fold metrics and `MediaQueryData.displayFeatures`:

```dart
import 'package:adoptive_ui/adoptive_ui.dart';
import 'package:flutter/material.dart';

void main() {
  runApp(const AdoptiveScope(child: MyApp()));
}
```

Optionally override any breakpoint, padding, or strip threshold dynamically via `AdoptiveConfig`:

```dart
AdoptiveScope(
  config: const AdoptiveConfig(
    compactBreakpoint: 600,
    mediumBreakpoint: 840,
    expandedBreakpoint: 1200,
    maxContentWidth: 760,
  ),
  child: const MyApp(),
);
```

### Step 2: Adaptive navigation (`AdoptiveScaffold`)

`AdoptiveScaffold` moves navigation from the bottom edge into the side strip or side rail when space or a side strip is available, while keeping `body` state (scroll offsets, text fields, controllers) intact across every pose:

**Option A — Material 3 `navigationDestinations`:**

```dart
AdoptiveScaffold(
  selectedIndex: _index,
  onDestinationSelected: (i) => setState(() => _index = i),
  navigationDestinations: const [
    NavigationDestination(icon: Icon(Icons.home), label: 'Home'),
    NavigationDestination(icon: Icon(Icons.settings), label: 'Settings'),
  ],
  body: const HomeFeed(),
);
```

**Option B — Custom `navigationBuilder` (bring your own nav widget):**

```dart
AdoptiveScaffold(
  navigationBuilder: (context, placement) => MyNavBar(
    axis: placement.axis, // Axis.horizontal at bottom, Axis.vertical in strip
  ),
  body: const HomeFeed(),
);
```

### Step 3: Split-pane layout (`AdoptiveTwoPane`)

`AdoptiveTwoPane` splits `primary` and `secondary` across vertical or horizontal hinges (even inside an `AppBar` body, `Scrollable`, or `PageView`), preserves state in both panes, and automatically falls back to phone/tablet breakpoints when no fold crosses it:

```dart
AdoptiveTwoPane(
  primary: const ListPane(),
  secondary: const DetailPane(),
);
```

Want a custom layout when unfolded? Pass `unfoldedBuilder`:

```dart
AdoptiveTwoPane(
  primary: const ListPane(),
  secondary: const DetailPane(),
  unfoldedBuilder: (context, primary, secondary) => Row(
    children: [
      SizedBox(width: 320, child: primary),
      Expanded(child: secondary),
    ],
  ),
);
```

### Step 4: Fold-aware dialogs & overlays

Keep dialogs inside one half when a device is partially open (and centered when flat or closed):

```dart
// With Flutter's showDialog / showModalBottomSheet:
showDialog<void>(
  context: context,
  anchorPoint: AdoptiveDialogRole.content.resolvePoint(context),
  builder: (context) => const AlertDialog(title: Text('Confirm')),
);

// Or with the built-in helper:
showAdoptivePaneDialog<void>(
  context: context,
  pane: AdoptiveTargetPane.auto,
  builder: (context) => const AlertDialog(title: Text('Single-Pane Dialog')),
);
```

### Step 5: Safe area & keyboard isolation

```dart
AdoptiveSafeArea(
  child: const MainContent(), // Consumes applied padding to prevent double insets
);

AdoptiveKeyboardGuard(
  pane: AdoptiveInsetPane.leading, // Keeps upper pane unobstructed on horizontal folds
  child: const TopPane(),
);
```

### Step 6: Context helpers & selective rebuilds

```dart
// Responsive value selector & grid columns
final columns = context.responsive<int>(compact: 1, medium: 2, expanded: 3);
final gridCols = context.gridColumns(compact: 1, medium: 2, expanded: 3, desktop: 4);

// Granular checks
context.isPhone;
context.isTablet;
context.isDesktop;
context.isLandscape;
context.isPortrait;
context.hasFold;
context.foldAxis;    // AdoptiveFoldAxis.none / vertical / horizontal
context.foldPosture; // AdoptivePosture.open / halfOpen / closed / unknown
context.stripEdge;   // AdoptiveStripEdge.none / leading / trailing

// Centered max-width content frame
AdoptiveContentFrame(
  child: const MyForm(),
);

// Rebuild only when specific AdoptiveAspects change
AdoptiveMetricsBuilder(
  aspects: const {AdoptiveAspect.fold, AdoptiveAspect.posture},
  builder: (context, metrics) =>
      metrics.isHalfOpen ? const TabletopView() : const NormalView(),
);
```

### Step 7: Clamped orientation-independent sizing (`.h`, `.w`, `.sp`, `.r`)

Uses `shortestSide` scaling by default (`Size(428, 926)`, `0.85x – 1.25x` clamps) so portrait and landscape stay consistent out of the box, or customize optionally via `AdoptiveScaler.init(...)`:

```dart
Text('Title', style: TextStyle(fontSize: 18.sp));
16.verticalSpace;   // SizedBox(height: 16.h)
12.horizontalSpace; // SizedBox(width: 12.w)
Container(width: 120.w, height: 50.h);
Container(width: 50.sw, height: 25.sh); // 50% width, 25% height
```
