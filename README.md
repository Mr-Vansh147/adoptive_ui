# adoptive_ui

Adaptive Flutter layouts, iPhone Duo native bridge, and foldable/dual-display support for phones, tablets, desktops, and foldables.

---

## Highlights

- **iOS Native Bridge & Android `DisplayFeature` Support**: `AdoptiveScope` bridges iPhone Duo hinge state, reserved regions, and vertical bar edge into Flutter's `MediaQuery` and caches `AdoptiveMetrics` via `InheritedModel` so widgets only rebuild for the `AdoptiveAspect`s they read.
- **Posture-Accurate Fold Geometry**: Only emits an active fold division when the hinge is `partiallyOpen` (or an active unknown division), keeping dialogs centered on flat or closed screens.
- **Side-Strip & State-Preserving Scaffold**: `AdoptiveScaffold` moves navigation cleanly into the Duo side strip or side rail while preserving `body` state, cutout clearances, RTL directionality, and keyboard height reclamation.
- **Window-Origin Split View**: `AdoptiveTwoPane` tracks its window origin across scrolls and route transitions, splits across vertical/horizontal hinges, and isolates `MediaQuery` padding, `viewInsets`, and `displayFeatures` per pane.
- **Fold-Aware Dialogs & Overlays**: `AdoptiveDialogRole`, `AdoptiveTargetPane`, `AdoptivePaneOverlay`, and `showAdoptivePaneDialog` keep modals and overlays inside a single unobstructed pane.

---

## Installation

```bash
flutter pub add adoptive_ui
```

Wrap your root widget in `AdoptiveScope`:

```dart
import 'package:adoptive_ui/adoptive_ui.dart';
import 'package:flutter/material.dart';

void main() {
  runApp(const AdoptiveScope(child: MyApp()));
}
```

---

## Usage

### Side-Strip & Adaptive Navigation (`AdoptiveScaffold`)

```dart
AdoptiveScaffold(
  navigationBuilder: (context, placement) => MyNavBar(
    axis: placement.axis, // Axis.horizontal at bottom, Axis.vertical in strip
  ),
  body: const FeedPage(),
);
```

Or use Material 3 `navigationDestinations`:

```dart
AdoptiveScaffold(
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

```dart
AdoptiveTwoPane(
  primary: const ListPane(),
  secondary: const DetailPane(),
);
```

### Fold-Aware Dialogs & Overlays

```dart
// Using Flutter's showDialog with AdoptiveDialogRole
showDialog<void>(
  context: context,
  anchorPoint: AdoptiveDialogRole.content.resolvePoint(context),
  builder: (context) => const AlertDialog(title: Text('Confirm')),
);

// Or using showAdoptivePaneDialog / AdoptivePaneOverlay
showAdoptivePaneDialog<void>(
  context: context,
  pane: AdoptiveTargetPane.auto,
  builder: (context) => const AlertDialog(title: Text('Single-Pane Dialog')),
);
```

### Context Helpers & Aspect-Filtered Builder

```dart
context.isTablet;
context.hasFold;
context.foldAxis;     // AdoptiveFoldAxis.none / vertical / horizontal
context.foldPosture;  // AdoptivePosture.open / halfOpen / closed / unknown
context.stripEdge;    // AdoptiveStripEdge.none / leading / trailing

AdoptiveMetricsBuilder(
  aspects: const {AdoptiveAspect.fold, AdoptiveAspect.posture},
  builder: (context, metrics) =>
      metrics.isHalfOpen ? const TabletopView() : const NormalView(),
);
```
