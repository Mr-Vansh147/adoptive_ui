# adoptive_ui

Adaptive Flutter layouts, clamped responsive scaling, and foldable/dual-display support for phones, tablets, desktops, and foldables — with zero required configuration.

---

## Highlights

- **Zero-Config Defaults**: Works out of the box across iOS, Android, iPad, and foldables with clamped scaling (`0.85x – 1.25x`) and `600 / 840` breakpoints.
- **Selective Rebuilds**: `AdoptiveScope` (`InheritedModel`) rebuilds widgets only when the specific `AdoptiveAspect` they read changes.
- **State Preservation**: `AdoptiveScaffold` and `AdoptiveTwoPane` keep scroll positions, text inputs, and controllers intact across fold, unfold, and rotation changes.
- **Seam & Cutout Aware**: Automatically splits along vertical or horizontal hinges, prevents double safe-area insets, isolates virtual keyboards to the lower pane, and keeps dialogs inside a single pane.
- **Pose Simulation**: Test fold postures and seam angles on any device with `AdoptiveLayoutController`.

---

## Installation

```bash
flutter pub add adoptive_ui
```

Wrap your app in `AdoptiveScope` (optional, recommended for granular rebuilds and pose simulation):

```dart
import 'package:flutter/material.dart';
import 'package:adoptive_ui/adoptive_ui.dart';

void main() {
  runApp(const AdoptiveScope(child: MyApp()));
}
```

---

## Usage

### Adaptive Navigation (`AdoptiveScaffold`)

Automatically shifts `navigationDestinations` from a bottom `NavigationBar` on phones to a side `NavigationRail` on tablets and unfolded screens while preserving `body` state:

```dart
AdoptiveScaffold(
  appBar: AdoptiveAppBar(title: Text('Home', style: TextStyle(fontSize: 18.sp))),
  selectedIndex: _index,
  onDestinationSelected: (i) => setState(() => _index = i),
  navigationDestinations: const [
    NavigationDestination(icon: Icon(Icons.home), label: 'Home'),
    NavigationDestination(icon: Icon(Icons.settings), label: 'Settings'),
  ],
  body: const FeedPage(),
);
```

### Split Layouts (`AdoptiveTwoPane`)

Splits automatically at physical hinges (vertical or horizontal) or adapts by breakpoint — no ratio required:

```dart
AdoptiveTwoPane(
  primary: const ListPane(),
  secondary: const DetailPane(),
);
```

### Pane-Scoped Dialogs & Overlays

Keep dialogs and floating controls inside a single unobstructed pane:

```dart
showAdoptivePaneDialog<void>(
  context: context,
  pane: AdoptiveTargetPane.auto, // .auto, .leading, or .trailing
  builder: (context) => const AlertDialog(title: Text('Single-Pane Dialog')),
);

AdoptivePaneOverlay(
  pane: AdoptiveTargetPane.trailing,
  alignment: Alignment.bottomCenter,
  child: const PlaybackBar(),
);
```

### Safe Area & Keyboard Isolation

```dart
AdoptiveSafeArea(
  child: const MainContent(), // Consumes applied padding to prevent double insets
);

AdoptiveKeyboardGuard(
  pane: AdoptiveInsetPane.leading, // Keeps upper pane unobstructed on horizontal folds
  child: const TopPane(),
);
```

### Responsive Sizing, Context Helpers & Builders

```dart
// Clamped units & spacing
Text('Title', style: TextStyle(fontSize: 18.sp));
16.verticalSpace;
12.horizontalSpace;
Container(width: 50.sw, height: 25.sh);

// Context selectors & fold queries
final cols = context.responsive<int>(compact: 1, medium: 2, expanded: 3);
context.isTablet;
context.hasFold;
context.foldAxis;     // AdoptiveFoldAxis.none / vertical / horizontal
context.foldPosture;  // AdoptivePosture.open / halfOpen / closed / unknown

// Aspect-filtered builder
AdoptiveMetricsBuilder(
  aspects: const {AdoptiveAspect.fold, AdoptiveAspect.posture},
  builder: (context, metrics) => metrics.isHalfOpen ? TabletopView() : NormalView(),
);
```

### Pose Simulation (Testing)

```dart
final controller = AdoptiveLayoutController(initialSeamAngle: 110.0);

AdoptiveScope(
  controller: controller,
  overrideSize: const Size(800, 840),
  child: const MyApp(),
);
```

### Optional Global Customization

Only needed if you want to override the built-in defaults:

```dart
AdoptiveScaler.init(
  design: const Size(428, 926),
  defaultCompactBreakpoint: 600.0,
  defaultExpandedBreakpoint: 840.0,
  defaultMaxContentWidth: 580.0,
);
```
