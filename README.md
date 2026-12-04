# OverBottomSheet

[![pub package](https://img.shields.io/pub/v/over_bottom_sheet.svg)](https://pub.dev/packages/over_bottom_sheet)
[![GitHub license](https://img.shields.io/github/license/koji-1009/over_bottom_sheet)](https://github.com/koji-1009/over_bottom_sheet/blob/main/LICENSE)
[![CI](https://github.com/koji-1009/over_bottom_sheet/actions/workflows/analyze.yml/badge.svg)](https://github.com/koji-1009/over_bottom_sheet/actions/workflows/analyze.yml)
[![codecov](https://codecov.io/gh/koji-1009/over_bottom_sheet/branch/main/graph/badge.svg)](https://codecov.io/gh/koji-1009/over_bottom_sheet)

A Flutter widget that provides an always-visible, draggable bottom sheet with multiple snap points and nested scroll support.

## Features

* Always-visible bottom sheet overlay
* Multiple snap points (e.g., closed, half-open, full)
* Velocity-based fling gestures
* Nested scroll handling (scrollable content inside sheet)
* State callbacks (`onDragStart`, `onDragEnd`, `onSnapComplete`)
* Flexible height/width constraints with auto-detect (>1.0 = pixels, ≤1.0 = ratio)
* Material 3 theming support via `package:material_ui`: follows `BottomSheetThemeData` and the color scheme, with a standard drag handle
* `ValueNotifier`-based controller for reactive updates
* Screen reader support: the increase and decrease actions move the sheet between snap points

## Demo

[Live Demo](https://koji-1009.github.io/over_bottom_sheet/)

## Requirements

* Flutter 3.50.0 or later
* [`package:material_ui`](https://pub.dev/packages/material_ui): the sheet is built with its widgets and reads its theme

## Installation

```sh
flutter pub add over_bottom_sheet
```

## Usage

### Basic Example

```dart
import 'package:over_bottom_sheet/over_bottom_sheet.dart';

final controller = OverBottomSheetController();

OverBottomSheet(
  controller: controller,
  maxHeight: 0.8,   // 80% of parent height
  minHeight: 100,   // 100px fixed
  header: const Text('Header'),
  content: ListView.builder(
    itemCount: 20,
    itemBuilder: (context, index) => ListTile(title: Text('Item $index')),
  ),
  child: const Center(child: Text('Main Content')),
)
```

### Multiple Snap Points

```dart
OverBottomSheet(
  snapPoints: const [0.0, 0.5, 1.0], // closed, half, full
  // ...
)
```

### Width Constraint (PC/Tablet)

```dart
OverBottomSheet(
  maxHeight: 0.8,
  minHeight: 100,
  width: 600,       // Fixed 600px (clamped to parent)
  // or
  width: 0.5,       // 50% of parent width
  // ...
)
```

### Drag Handle

```dart
OverBottomSheet(
  showDragHandle: true,  // Material 3 standard drag handle
  // ...
)
```

### Nested Scroll Handling

With `handleNestedScroll: true`, a scrollable in `content` moves the sheet before it scrolls. While the content is at its top, dragging it moves the sheet between the lowest and the highest snap points; once the sheet reaches either end, the rest of the drag scrolls the content. Dragging down scrolls the content back to its top before the sheet starts to close. The header, the drag handle, and the parts of the content that do not scroll always move the sheet.

```dart
OverBottomSheet(
  handleNestedScroll: true,
  content: ListView.builder(...), // Scrollable content
  // ...
)
```

The sheet provides its scroll controller to `content` as the `PrimaryScrollController`, on every platform. A vertical scrollable picks it up when it has no `controller` and `primary` is left unset (or set to `true`). To build a scroll view that needs the controller explicitly, read it with `PrimaryScrollController.of(context)` inside `content`.

### State Callbacks

Monitor drag and snap events for UI synchronization (e.g., map camera):

```dart
OverBottomSheet(
  onDragStart: () {
    // User started dragging
  },
  onDragEnd: (targetRatio) {
    // User released, will snap to targetRatio
  },
  onSnapComplete: (ratio) {
    // Animation finished at ratio (after a drag or an accessibility action)
  },
  // ...
)
```

### Controller Methods

```dart
// Start at a specific position (default: 1.0, fully open)
final controller = OverBottomSheetController(ratio: 0.5);

// Animate to specific position
controller.animateTo(0.5);
controller.animateTo(0.5, duration: const Duration(milliseconds: 400), curve: Curves.easeInOut);

// Open/close shortcuts
controller.open();
controller.close();

// Jump to a position without animation
controller.updateRatio(0.3);

// Listen to value changes
controller.addListener(() => print(controller.value));
```

The futures returned by `animateTo`, `open`, and `close` complete when the animation finishes, and also when it is interrupted by another animation or by a drag. Ratios are clamped between 0.0 and 1.0.

## Size Constraints

Values are auto-detected:
- `> 1.0` → Fixed pixels
- `≤ 1.0` → Ratio of parent size

| Property    | Description                      |
| ----------- | -------------------------------- |
| `maxHeight` | Maximum sheet height (required)  |
| `minHeight` | Minimum sheet height (required)  |
| `width`     | Sheet width (optional, defaults to full width) |

A value of exactly `1.0` is a ratio, meaning 100% of the parent size. When `minHeight` resolves to the same height as `maxHeight` or more, the sheet is not shown and only `child` is rendered. A ratio requires a parent with a bounded size in that direction.

## API Reference

See the [API documentation](https://pub.dev/documentation/over_bottom_sheet/latest/) for detailed information.

### OverBottomSheet

| Property                     | Type                         | Description                                |
| ---------------------------- | ---------------------------- | ------------------------------------------ |
| `controller`                 | `OverBottomSheetController?` | Controls sheet position                    |
| `maxHeight`                  | `double`                     | Max height (required)                      |
| `minHeight`                  | `double`                     | Min height (required)                      |
| `width`                      | `double?`                    | Sheet width (optional)                     |
| `snapPoints`                 | `List<double>`               | Snap positions (default: `[0.0, 1.0]`)     |
| `handleNestedScroll`         | `bool`                       | Enable nested scroll handling              |
| `velocityThreshold`          | `double`                     | Fling detection threshold (default: 300.0) |
| `showDragHandle`             | `bool?`                      | Show Material 3 drag handle                |
| `dragHandleColor`            | `Color?`                     | Drag handle color                          |
| `dragHandleSize`             | `Size?`                      | Drag handle size (default: 32x4)           |
| `backgroundColor`            | `Color?`                     | Sheet background color                     |
| `elevation`                  | `double?`                    | Sheet elevation (default: 1.0)             |
| `shadowColor`                | `Color?`                     | Sheet shadow color                         |
| `surfaceTintColor`           | `Color?`                     | Material 3 surface tint                    |
| `shape`                      | `ShapeBorder?`               | Sheet shape (e.g., rounded top corners)    |
| `clipBehavior`               | `Clip?`                      | Sheet clip behavior (default: `Clip.none`) |
| `onDragStart`                | `VoidCallback?`              | Called when drag begins                    |
| `onDragEnd`                  | `void Function(double)?`     | Called with target snap ratio              |
| `onSnapComplete`             | `void Function(double)?`     | Called after snap animation completes      |
| `header` / `headerBuilder`   | `Widget` / `Function`        | Header widget                              |
| `content` / `contentBuilder` | `Widget` / `Function`        | Sheet content                              |
| `child`                      | `Widget`                     | Background content (required)              |

The appearance properties fall back to `BottomSheetThemeData` of the ambient theme, then to the defaults above; `backgroundColor` defaults to `ColorScheme.surfaceContainerLow`. When both `header` and `headerBuilder` (or `content` and `contentBuilder`) are given, the widget takes priority over the builder.

## License

MIT License - see [LICENSE](LICENSE) for details.
