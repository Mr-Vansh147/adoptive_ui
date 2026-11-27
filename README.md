# adoptive_ui

> **Write once, look native and balanced on every screen** — standard phones, tablets, foldables, and dual-screens.

---

## Why adoptive_ui?

Most responsive packages use **linear scaling** (e.g. `20 * screenH / 926`). On iPads, Surface Duos, or foldable outer screens, height shrinks by ~30%, making fonts and buttons microscopic.

`adoptive_ui` solves this with:
- 🛡️ **Smart Clamping**: Automatically protects scale factors (`0.85x – 1.25x`) so UI never shrinks or blows up.
- 📐 **Fold & Hinge Aware**: Built-in detection for folds and cutouts using Flutter's native `displayFeatures`.
- 📱 **Balanced Tablet Layouts**: Automatic max-width centering on tablets/iPads with optional full-stretch.
- ⚡ **Zero-Effort Migration**: Works with `.h`/`.w`/`.sp` and drop-in `size.height()` backwards compatibility.

---

## Quick Start

### 1. Add Dependency
```yaml
dependencies:
  adoptive_ui: ^0.0.1
```

### 2. Initialize in `main.dart`
```dart
import 'package:flutter/material.dart';
import 'package:adoptive_ui/adoptive_ui.dart';

void main() {
  AdoptiveScaler.init(
    design: const Size(428, 926), // Your design canvas
  );
  runApp(const MyApp());
}
```

---

## Core Features & Usage

### 1. Responsive Sizing & Spacing Shortcuts
```dart
Text('Title', style: TextStyle(fontSize: 18.sp)),

16.verticalSpace,    // SizedBox(height: 16.h)
12.horizontalSpace,  // SizedBox(width: 12.w)

Container(
  width: 120.w,
  height: 50.h,
  decoration: BoxDecoration(
    borderRadius: BorderRadius.circular(12.r),
  ),
);

// Viewport percentages:
Container(width: 50.sw, height: 25.sh); // 50% width, 25% height
```

### 2. Responsive Value Selector
Pick different values based on device type cleanly without messy `if/else`:
```dart
final columns = context.responsive<int>(
  compact: 1,  // Phones
  medium: 2,   // Small tablets / foldables
  expanded: 3, // Large tablets / desktop
);
```

### 3. Notch & Fold-Safe Containers
```dart
AdoptiveScaffold(
  appBar: AdoptiveAppBar(title: Text('Dashboard', style: TextStyle(fontSize: 18.sp))),
  body: AdoptiveSafeArea(
    child: AdoptiveBox(
      maxContentWidth: 580, // Centers content on tablets
      // allowStretch: true, // Set true if you want edge-to-edge stretching on tablets
      child: MyScreenContent(),
    ),
  ),
);
```

### 4. Foldable & Tablet Split-Pane (Master-Detail)
```dart
AdoptiveTwoPane(
  breakpoint: 600,
  primary: const ListPane(),
  secondary: const DetailPane(),
);
```

### 5. Context Helpers
```dart
context.isPhone      // true if compact screen
context.isTablet     // true if tablet / wide screen
context.hasFold      // true if physical fold/hinge exists
context.isSpanned    // true if app spans across dual screens
context.adaptivePadding() // insets respecting cutouts & minimum margins
```

### 6. Drop-in Migration (Old Codebases)
Keep legacy `size.height()` calls without refactoring hundreds of files:
```dart
// In your constants file:
import 'package:adoptive_ui/adoptive_ui.dart';

AdoptiveDynamicSize size = AdoptiveDynamicSize(926, 428);

// All existing size.height(20) and size.width(16) now use clamped scaling!
```

---

## Customization

Everything is customizable either globally in `AdoptiveScaler.init(...)` or per widget:

```dart
AdoptiveScaler.init(
  design: const Size(428, 926),
  defaultMinMargin: 16.0,
  defaultCompactBreakpoint: 600.0,
  defaultMaxContentWidth: 580.0,
);
```

---

## License
MIT License.
