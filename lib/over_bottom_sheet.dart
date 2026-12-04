/// A Flutter widget that provides an always-visible, draggable bottom sheet.
///
/// ## Features
///
/// - Always visible bottom sheet with customizable size
/// - Multiple snap points for positioning
/// - Nested scroll support for scrollable content
/// - Programmatic control via controller
/// - Material 3 theming support via `package:material_ui`
///
/// ## Usage
///
/// ```dart
/// import 'package:over_bottom_sheet/over_bottom_sheet.dart';
///
/// final controller = OverBottomSheetController();
///
/// OverBottomSheet(
///   controller: controller,
///   snapPoints: const [0.0, 0.5, 1.0],
///   maxHeight: 0.8,  // 80% of parent (ratio ≤1.0)
///   minHeight: 100,  // 100px (fixed >1.0)
///   content: ListView.builder(...),
///   child: const Center(child: Text('Background')),
/// )
/// ```
library;

import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

// region Controller

/// Type definition for animation handler callback.
typedef AnimationHandler = Future<void> Function(
  double ratio, {
  Duration? duration,
  Curve? curve,
});

/// Controller that manages the ratio of [OverBottomSheet] being displayed.
///
/// The ratio value ranges from 0.0 (closed) to 1.0 (fully open).
/// Use [animateTo], [open], and [close] to animate the sheet position.
///
/// Example:
/// ```dart
/// final controller = OverBottomSheetController();
///
/// // Listen to value changes
/// controller.addListener(() => print(controller.value));
///
/// // Animate to specific position
/// controller.animateTo(0.5);
///
/// // Open/close shortcuts
/// controller.open();
/// controller.close();
/// ```
class OverBottomSheetController extends ValueNotifier<double> {
  /// Creates a controller with the given initial [ratio].
  ///
  /// The ratio is clamped between 0.0 and 1.0.
  OverBottomSheetController({double ratio = 1.0})
    : super(ratio.clamp(0.0, 1.0));

  AnimationHandler? _animationHandler;

  /// Updates the ratio value immediately (no animation).
  ///
  /// The value is clamped between 0.0 and 1.0.
  void updateRatio(double ratio) {
    value = ratio.clamp(0.0, 1.0);
  }

  /// Sets the animation handler callback.
  ///
  /// This is called internally by [OverBottomSheet] when the widget is mounted.
  /// **Do not call this directly** - it is exposed for testing purposes only.
  @visibleForTesting
  void setAnimationHandler(AnimationHandler? handler) {
    _animationHandler = handler;
  }

  /// Animates to a specific [ratio].
  ///
  /// If no animation handler is attached (widget not mounted),
  /// the ratio is updated immediately without animation.
  ///
  /// The returned future completes when the animation finishes, and also
  /// when it is interrupted by another animation or by a user drag.
  Future<void> animateTo(
    double ratio, {
    Duration? duration,
    Curve? curve,
  }) async {
    final handler = _animationHandler;
    if (handler != null) {
      await handler(ratio, duration: duration, curve: curve);
    } else {
      updateRatio(ratio);
    }
  }

  /// Opens the sheet to the maximum size (ratio 1.0).
  Future<void> open({Duration? duration, Curve? curve}) async {
    await animateTo(1.0, duration: duration, curve: curve);
  }

  /// Closes the sheet to the minimum size (ratio 0.0).
  Future<void> close({Duration? duration, Curve? curve}) async {
    await animateTo(0.0, duration: duration, curve: curve);
  }
}

// endregion

// region Widget

/// Function to create a widget using the display ratio of [OverBottomSheet].
typedef RatioWidgetBuilder = Widget Function(
  BuildContext context,
  double ratio,
);

/// A widget that displays an always-visible, draggable bottom sheet.
///
/// Unlike the standard [BottomSheet], this widget is always visible and can be
/// dragged between multiple snap points. It supports nested scrolling within
/// the sheet content.
///
/// Size values use auto-detection:
/// - Values > 1.0 are treated as fixed pixels
/// - Values ≤ 1.0 are treated as ratios of the parent size
///
/// {@tool snippet}
/// ```dart
/// OverBottomSheet(
///   controller: controller,
///   snapPoints: const [0.0, 0.5, 1.0],
///   maxHeight: 0.8,   // 80% of parent
///   minHeight: 100,   // 100 pixels
///   showDragHandle: true,
///   content: ListView.builder(...),
///   child: const Center(child: Text('Background')),
/// )
/// ```
/// {@end-tool}
class OverBottomSheet extends StatefulWidget {
  /// Creates an always-visible bottom sheet.
  const OverBottomSheet({
    super.key,
    this.controller,
    required this.child,
    required this.maxHeight,
    required this.minHeight,
    this.width,
    this.header,
    this.headerBuilder,
    this.content,
    this.contentBuilder,
    this.backgroundColor,
    this.elevation,
    this.shadowColor,
    this.surfaceTintColor,
    this.shape,
    this.clipBehavior,
    this.showDragHandle,
    this.dragHandleColor,
    this.dragHandleSize,
    this.velocityThreshold = 300.0,
    this.snapPoints = const [0.0, 1.0],
    this.handleNestedScroll = false,
    this.onDragStart,
    this.onDragEnd,
    this.onSnapComplete,
  }) : assert(maxHeight > 0, 'maxHeight must be greater than 0'),
       assert(minHeight >= 0, 'minHeight must not be negative'),
       assert(width == null || width > 0, 'width must be greater than 0'),
       assert(velocityThreshold >= 0, 'velocityThreshold must not be negative');

  /// Controller for programmatic control of the sheet position.
  ///
  /// Use this to animate the sheet, listen to position changes, or read the
  /// current ratio. If not provided, an internal controller is used.
  final OverBottomSheetController? controller;

  /// The widget displayed behind the bottom sheet.
  final Widget child;

  /// Maximum height of the sheet (fully open position).
  ///
  /// Values > 1.0 are treated as fixed pixels.
  /// Values ≤ 1.0 are treated as ratios of the parent height.
  final double maxHeight;

  /// Minimum height of the sheet (closed position).
  ///
  /// Values > 1.0 are treated as fixed pixels.
  /// Values ≤ 1.0 are treated as ratios of the parent height.
  final double minHeight;

  /// Width of the sheet.
  ///
  /// If null, the sheet uses the full parent width.
  /// Values > 1.0 are treated as fixed pixels.
  /// Values ≤ 1.0 are treated as ratios of the parent width.
  final double? width;

  /// Static header widget displayed at the top of the sheet.
  ///
  /// If both [header] and [headerBuilder] are provided, [header] takes priority.
  final Widget? header;

  /// Builder for the header widget that receives the current ratio.
  final RatioWidgetBuilder? headerBuilder;

  /// Static content widget displayed in the sheet body.
  ///
  /// If both [content] and [contentBuilder] are provided, [content] takes priority.
  final Widget? content;

  /// Builder for the content widget that receives the current ratio.
  final RatioWidgetBuilder? contentBuilder;

  /// Background color of the bottom sheet.
  ///
  /// Defaults to [BottomSheetThemeData.backgroundColor],
  /// or [ColorScheme.surfaceContainerLow] if not specified.
  final Color? backgroundColor;

  /// Elevation of the bottom sheet.
  ///
  /// Defaults to [BottomSheetThemeData.elevation] or 1.0.
  final double? elevation;

  /// The color of the shadow below the sheet.
  ///
  /// Defaults to [BottomSheetThemeData.shadowColor] or transparent.
  final Color? shadowColor;

  /// The color used as an overlay on [backgroundColor] to indicate elevation.
  ///
  /// Defaults to [BottomSheetThemeData.surfaceTintColor] or transparent.
  final Color? surfaceTintColor;

  /// Shape of the bottom sheet (e.g., rounded corners).
  ///
  /// Defaults to [BottomSheetThemeData.shape].
  final ShapeBorder? shape;

  /// Clip behavior for the sheet content.
  ///
  /// Defaults to [BottomSheetThemeData.clipBehavior] or [Clip.none].
  final Clip? clipBehavior;

  /// Whether to show the standard drag handle at the top.
  ///
  /// Defaults to [BottomSheetThemeData.showDragHandle].
  final bool? showDragHandle;

  /// Color of the drag handle.
  ///
  /// Defaults to [BottomSheetThemeData.dragHandleColor] or onSurfaceVariant.
  final Color? dragHandleColor;

  /// Size of the drag handle.
  ///
  /// Defaults to [BottomSheetThemeData.dragHandleSize] or 32x4.
  final Size? dragHandleSize;

  /// Velocity threshold for fling gesture detection.
  ///
  /// When the drag velocity exceeds this threshold, the sheet will animate
  /// to the next snap point in the direction of the fling.
  /// Defaults to 300.0.
  final double velocityThreshold;

  /// Positions where the sheet can snap to.
  ///
  /// Values must be between 0.0 (closed) and 1.0 (fully open).
  /// Must contain at least 2 values. Defaults to `[0.0, 1.0]`.
  final List<double> snapPoints;

  /// Whether a scrollable in [content] moves the sheet.
  ///
  /// When true, the sheet provides a [PrimaryScrollController] to [content]
  /// on every platform. A vertical scrollable that uses it, such as a
  /// [ListView] without a `controller` and with `primary` left unset, first
  /// moves the sheet: while the content is at its top, dragging it moves the
  /// sheet between the lowest and the highest snap points, and once the sheet
  /// reaches either end, the rest of the drag scrolls the content.
  ///
  /// When false, a scrollable in [content] scrolls on its own and does not
  /// move the sheet.
  ///
  /// The header, the drag handle, and the parts of [content] that do not
  /// scroll always move the sheet, regardless of this flag.
  final bool handleNestedScroll;

  /// Called when the user starts dragging the sheet.
  final VoidCallback? onDragStart;

  /// Called when the user stops dragging the sheet.
  ///
  /// The parameter is the snap point that the sheet will animate to.
  final void Function(double targetRatio)? onDragEnd;

  /// Called when the sheet finishes animating to a snap point after a drag
  /// or an accessibility action.
  ///
  /// This is not called if the animation is interrupted by another drag
  /// or animation, nor for animations started from the [controller].
  final void Function(double ratio)? onSnapComplete;

  @override
  State<OverBottomSheet> createState() => _OverBottomSheetState();
}

class _OverBottomSheetState extends State<OverBottomSheet>
    with SingleTickerProviderStateMixin {
  static const _defaultDuration = Duration(milliseconds: 250);
  static const _defaultCurve = Curves.easeOutQuad;

  /// Animation controller reused for every animation of this sheet.
  late final AnimationController _animationController;

  /// Created only when no controller is provided by the caller.
  OverBottomSheetController? _innerController;

  /// Cached sorted snap points to avoid sorting on every build.
  late List<double> _sortedSnaps;

  /// Scroll controller given to the content while
  /// [OverBottomSheet.handleNestedScroll] is enabled.
  late final _SheetScrollController _scrollController;

  /// Distance in pixels between the closed and the fully open positions.
  ///
  /// Updated on every layout.
  double _base = 0;

  OverBottomSheetController get _controller =>
      widget.controller ?? (_innerController ??= OverBottomSheetController());

  /// Header widget - recreated on each build to properly handle
  /// context-dependent builders.
  Widget get _header =>
      widget.header ??
      ValueListenableBuilder<double>(
        valueListenable: _controller,
        builder: (context, value, child) =>
            widget.headerBuilder?.call(context, value) ??
            const SizedBox.shrink(),
      );

  /// Content widget - recreated on each build to properly handle
  /// context-dependent builders.
  Widget get _content =>
      widget.content ??
      ValueListenableBuilder<double>(
        valueListenable: _controller,
        builder: (context, value, child) =>
            widget.contentBuilder?.call(context, value) ??
            const SizedBox.shrink(),
      );

  void _updateSortedSnaps() {
    // Checked here rather than in the constructor: a const constructor
    // cannot read the length of a list.
    assert(
      widget.snapPoints.length >= 2,
      'snapPoints must have at least 2 values, but got ${widget.snapPoints}',
    );
    assert(
      widget.snapPoints.every((snap) => snap >= 0.0 && snap <= 1.0),
      'snapPoints must be between 0.0 and 1.0, but got ${widget.snapPoints}',
    );
    _sortedSnaps = List<double>.from(widget.snapPoints)..sort();
  }

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: _defaultDuration,
      value: _controller.value,
    )..addListener(_onAnimationUpdate);
    _controller.setAnimationHandler(_animateTo);
    _scrollController = _SheetScrollController(this);
    _updateSortedSnaps();
  }

  @override
  void didUpdateWidget(covariant OverBottomSheet oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.controller != oldWidget.controller) {
      (oldWidget.controller ?? _innerController)?.setAnimationHandler(null);
      _controller.setAnimationHandler(_animateTo);
    }
    // Update cached snap points if changed
    if (!listEquals(widget.snapPoints, oldWidget.snapPoints)) {
      _updateSortedSnaps();
    }
  }

  @override
  void dispose() {
    _controller.setAnimationHandler(null);
    _scrollController.dispose();
    _animationController.dispose();
    _innerController?.dispose();
    super.dispose();
  }

  /// Runs the animation and reports whether it ran to completion.
  ///
  /// Returns false when the animation is interrupted by another animation,
  /// by a drag, or by the widget being disposed.
  Future<bool> _runAnimation(
    double ratio, {
    Duration? duration,
    Curve? curve,
  }) async {
    // Restart from the current ratio: a drag updates the controller directly.
    _animationController
      ..stop()
      ..duration = duration ?? _defaultDuration
      ..value = _controller.value;

    try {
      await _animationController
          .animateTo(ratio, curve: curve ?? _defaultCurve)
          .orCancel;
      return true;
    } on TickerCanceled {
      return false;
    }
  }

  Future<void> _animateTo(
    double ratio, {
    Duration? duration,
    Curve? curve,
  }) async {
    await _runAnimation(ratio, duration: duration, curve: curve);
  }

  void _onAnimationUpdate() {
    _controller.updateRatio(_animationController.value);
  }

  BoxConstraints _calculateConstraints(BoxConstraints constraints) {
    final maxH = widget.maxHeight > 1.0
        ? widget.maxHeight
        : constraints.maxHeight * widget.maxHeight;
    final minH = widget.minHeight > 1.0
        ? widget.minHeight
        : constraints.maxHeight * widget.minHeight;

    // Calculate width
    var maxW = constraints.maxWidth;
    if (widget.width != null) {
      maxW = widget.width! > 1.0
          ? widget.width!
          : constraints.maxWidth * widget.width!;
      // Clamp to parent width
      maxW = maxW.clamp(0.0, constraints.maxWidth);
    }

    return BoxConstraints(
      maxWidth: maxW,
      minWidth: maxW, // Use same value for fixed width
      maxHeight: maxH,
      minHeight: minH,
    );
  }

  /// Throws a descriptive error when a ratio based size is used inside an
  /// unbounded parent, where the ratio would resolve to infinity.
  bool _debugCheckConstraints(BoxConstraints constraints) {
    assert(() {
      final usesHeightRatio =
          widget.maxHeight <= 1.0 || widget.minHeight <= 1.0;
      if (!constraints.hasBoundedHeight && usesHeightRatio) {
        throw FlutterError(
          'OverBottomSheet was given unbounded height, but maxHeight or '
          'minHeight is a ratio (a value ≤ 1.0).\n'
          'Either place OverBottomSheet inside a widget that provides a '
          'bounded height, or use fixed pixel values (> 1.0).',
        );
      }
      final usesWidthRatio = widget.width != null && widget.width! <= 1.0;
      if (!constraints.hasBoundedWidth && usesWidthRatio) {
        throw FlutterError(
          'OverBottomSheet was given unbounded width, but width is a ratio '
          '(a value ≤ 1.0).\n'
          'Either place OverBottomSheet inside a widget that provides a '
          'bounded width, or use a fixed pixel value (> 1.0).',
        );
      }
      return true;
    }());
    return true;
  }

  Widget _buildDragHandle(BuildContext context) {
    final theme = Theme.of(context);
    final bottomSheetTheme = theme.bottomSheetTheme;

    final handleColor =
        widget.dragHandleColor ??
        bottomSheetTheme.dragHandleColor ??
        theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.4);

    final handleSize =
        widget.dragHandleSize ??
        bottomSheetTheme.dragHandleSize ??
        const Size(32, 4);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Center(
        child: Container(
          width: handleSize.width,
          height: handleSize.height,
          decoration: BoxDecoration(
            color: handleColor,
            borderRadius: BorderRadius.circular(handleSize.height / 2),
          ),
        ),
      ),
    );
  }

  void _handleDragStart() {
    // Interrupt the running animation, if any.
    _animationController.stop();
    widget.onDragStart?.call();
  }

  /// Moves the sheet by a vertical pointer movement of [delta] pixels.
  ///
  /// A positive [delta] moves the sheet down.
  void _handleDragUpdate(double delta) {
    _controller.updateRatio(_controller.value - delta / _base);
  }

  /// Snaps the sheet at the end of a drag.
  ///
  /// A positive [velocity], in pixels per second, is a fling down.
  void _handleDragEnd(double velocity) {
    final targetSnap = calculateTargetSnap(
      currentValue: _controller.value,
      velocity: velocity,
      velocityThreshold: widget.velocityThreshold,
      sortedSnaps: _sortedSnaps,
    );

    widget.onDragEnd?.call(targetSnap);
    _snapTo(targetSnap);
  }

  /// Animates to [snap] and reports it to [OverBottomSheet.onSnapComplete]
  /// unless the animation is interrupted.
  void _snapTo(double snap) {
    _runAnimation(snap).then((completed) {
      if (completed && mounted) {
        widget.onSnapComplete?.call(snap);
      }
    });
  }

  /// The closest snap point above [value], or null at the highest one.
  double? _nextSnapAbove(double value) {
    for (final snap in _sortedSnaps) {
      if (snap > value + precisionErrorTolerance) {
        return snap;
      }
    }
    return null;
  }

  /// The closest snap point below [value], or null at the lowest one.
  double? _nextSnapBelow(double value) {
    for (final snap in _sortedSnaps.reversed) {
      if (snap < value - precisionErrorTolerance) {
        return snap;
      }
    }
    return null;
  }

  /// Exposes the position of the sheet to assistive technologies, which can
  /// move it to the next snap point up or down.
  Widget _buildSemantics({
    required BuildContext context,
    required double value,
    required Widget child,
  }) {
    String percent(double ratio) => '${(ratio * 100).round()}%';

    final above = _nextSnapAbove(value);
    final below = _nextSnapBelow(value);
    return Semantics(
      container: true,
      label: Localizations.of<MaterialLocalizations>(
        context,
        MaterialLocalizations,
      )?.bottomSheetLabel,
      value: percent(value),
      increasedValue: above == null ? null : percent(above),
      decreasedValue: below == null ? null : percent(below),
      onIncrease: above == null ? null : () => _snapTo(above),
      onDecrease: below == null ? null : () => _snapTo(below),
      child: child,
    );
  }

  /// Wraps [child] with the vertical drag handling of the sheet.
  Widget _buildDragTarget({required Widget child}) {
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onVerticalDragStart: (_) => _handleDragStart(),
      onVerticalDragUpdate: (details) => _handleDragUpdate(details.delta.dy),
      onVerticalDragEnd: (details) =>
          _handleDragEnd(details.primaryVelocity ?? 0),
      child: child,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final bottomSheetTheme = theme.bottomSheetTheme;

    final showHandle =
        widget.showDragHandle ?? bottomSheetTheme.showDragHandle ?? false;

    return LayoutBuilder(
      builder: (context, constraints) {
        assert(_debugCheckConstraints(constraints));

        final sheetConstraints = _calculateConstraints(constraints);
        final base = sheetConstraints.maxHeight - sheetConstraints.minHeight;

        // Ensure base is not zero to avoid division by zero
        if (base <= 0) {
          return widget.child;
        }
        _base = base;

        Widget content = SizedBox.expand(child: _content);
        if (widget.handleNestedScroll) {
          content = PrimaryScrollController(
            controller: _scrollController,
            // Let the content inherit the controller on every platform, not
            // only on mobile platforms.
            automaticallyInheritForPlatforms: TargetPlatform.values.toSet(),
            child: content,
          );
        }

        return Stack(
          alignment: AlignmentDirectional.bottomCenter,
          children: [
            widget.child,
            ValueListenableBuilder<double>(
              valueListenable: _controller,
              builder: (context, value, child) => Transform.translate(
                offset: Offset(0, (1 - value) * base),
                child: _buildSemantics(
                  context: context,
                  value: value,
                  child: child!,
                ),
              ),
              child: Material(
                color:
                    widget.backgroundColor ??
                    bottomSheetTheme.backgroundColor ??
                    theme.colorScheme.surfaceContainerLow,
                elevation:
                    widget.elevation ?? bottomSheetTheme.elevation ?? 1.0,
                shadowColor:
                    widget.shadowColor ??
                    bottomSheetTheme.shadowColor ??
                    Colors.transparent,
                surfaceTintColor:
                    widget.surfaceTintColor ??
                    bottomSheetTheme.surfaceTintColor ??
                    Colors.transparent,
                shape: widget.shape ?? bottomSheetTheme.shape,
                clipBehavior:
                    widget.clipBehavior ??
                    bottomSheetTheme.clipBehavior ??
                    Clip.none,
                child: ConstrainedBox(
                  constraints: sheetConstraints,
                  child: Column(
                    children: [
                      // The handle and the header always drag the sheet.
                      // SizedBox keeps the drag area at the full sheet width
                      // even when the header does not fill it.
                      SizedBox(
                        width: double.infinity,
                        child: _buildDragTarget(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (showHandle) _buildDragHandle(context),
                              _header,
                            ],
                          ),
                        ),
                      ),
                      // A scrollable in the content claims its own drags, so
                      // this only handles the parts that do not scroll.
                      // Scrollables that use the primary scroll controller
                      // move the sheet through _SheetScrollPosition.
                      Expanded(child: _buildDragTarget(child: content)),
                    ],
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

/// Scroll controller that lets the content of [OverBottomSheet] move the sheet.
class _SheetScrollController extends ScrollController {
  _SheetScrollController(this._sheet);

  final _OverBottomSheetState _sheet;

  @override
  ScrollPosition createScrollPosition(
    ScrollPhysics physics,
    ScrollContext context,
    ScrollPosition? oldPosition,
  ) {
    return _SheetScrollPosition(
      sheet: _sheet,
      physics: physics,
      context: context,
      oldPosition: oldPosition,
    );
  }
}

/// Scroll position that moves the sheet before it scrolls the content.
///
/// While the content is at its top, a drag moves the sheet between its lowest
/// and highest snap points. Once the sheet reaches either end, the rest of the
/// drag scrolls the content.
class _SheetScrollPosition extends ScrollPositionWithSingleContext {
  _SheetScrollPosition({
    required this.sheet,
    required super.physics,
    required super.context,
    super.oldPosition,
  });

  final _OverBottomSheetState sheet;

  /// Whether the current drag has moved the sheet.
  bool _isDraggingSheet = false;

  @override
  void absorb(ScrollPosition other) {
    super.absorb(other);
    if (other is _SheetScrollPosition) {
      _isDraggingSheet = other._isDraggingSheet;
    }
  }

  @override
  void applyUserOffset(double delta) {
    // Only a scrollable whose top is its start lines up with the sheet.
    if (axisDirection != AxisDirection.down) {
      super.applyUserOffset(delta);
      return;
    }

    var remaining = delta;

    // A drag down scrolls the content back to its top before it moves the
    // sheet.
    final toTop = pixels - minScrollExtent;
    if (remaining > 0 && toTop > 0) {
      final scrolled = math.min(remaining, toTop);
      super.applyUserOffset(scrolled);
      remaining -= scrolled;
    }

    remaining = _moveSheet(remaining);
    if (remaining != 0) {
      super.applyUserOffset(remaining);
    }
  }

  /// Moves the sheet by as much of [delta] as it can take and returns the
  /// rest.
  ///
  /// A positive [delta] is a drag down. The sheet moves only while the
  /// content rests at its top.
  double _moveSheet(double delta) {
    if (delta == 0 ||
        (pixels - minScrollExtent).abs() > precisionErrorTolerance) {
      return delta;
    }

    final value = sheet._controller.value;
    final snaps = sheet._sortedSnaps;
    // Pixels the sheet can still move in the direction of the drag.
    final room =
        (delta < 0 ? snaps.last - value : value - snaps.first) * sheet._base;
    if (room <= precisionErrorTolerance) {
      return delta;
    }

    if (!_isDraggingSheet) {
      _isDraggingSheet = true;
      sheet._handleDragStart();
    }
    final consumed = delta.abs() <= room ? delta : room * delta.sign;
    sheet._handleDragUpdate(consumed);
    return delta - consumed;
  }

  @override
  void goBallistic(double velocity) {
    if (!_isDraggingSheet) {
      super.goBallistic(velocity);
      return;
    }
    _isDraggingSheet = false;

    // A scroll velocity is positive when the content scrolls forward, which
    // is a fling up.
    sheet._handleDragEnd(-velocity);

    // Pass a fling up on to the content once the sheet is fully open.
    final isSheetAtTop = sheet._controller.value >= sheet._sortedSnaps.last;
    super.goBallistic(isSheetAtTop && velocity > 0 ? velocity : 0);
  }
}

// endregion

/// Calculates the target snap point based on current value and velocity.
///
/// This is extracted as a top-level function for testability.
@visibleForTesting
double calculateTargetSnap({
  required double currentValue,
  required double velocity,
  required double velocityThreshold,
  required List<double> sortedSnaps,
}) {
  // If velocity is high enough, fling to next snap point
  if (velocity.abs() > velocityThreshold) {
    if (velocity < 0) {
      // Swiping up - find next higher snap point
      return sortedSnaps.firstWhere(
        (s) => s > currentValue,
        orElse: () => sortedSnaps.last,
      );
    } else {
      // Swiping down - find next lower snap point
      return sortedSnaps.lastWhere(
        (s) => s < currentValue,
        orElse: () => sortedSnaps.first,
      );
    }
  } else {
    // Snap to nearest
    return sortedSnaps.reduce((a, b) {
      return (currentValue - a).abs() < (currentValue - b).abs() ? a : b;
    });
  }
}
