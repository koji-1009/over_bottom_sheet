import 'dart:async';

import 'package:flutter/gestures.dart' show kTouchSlop;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:over_bottom_sheet/over_bottom_sheet.dart';

const _red = Color(0xFFFF0000);
const _blue = Color(0xFF0000FF);

/// Places [child] as the body of a [Scaffold] in a [MaterialApp].
Widget _app(Widget child, {ThemeData? theme}) {
  return MaterialApp(
    theme: theme,
    home: Scaffold(body: child),
  );
}

/// Finds the [Material] that draws the sheet.
Finder _sheetMaterial() {
  return find.descendant(
    of: find.byType(OverBottomSheet),
    matching: find.byType(Material),
  );
}

/// Finds the drag handle of the sheet.
Finder _dragHandle() {
  return find.descendant(
    of: find.byType(OverBottomSheet),
    matching: find.byType(Container),
  );
}

void main() {
  group('calculateTargetSnap', () {
    const snaps = [0.0, 0.5, 1.0];
    const threshold = 300.0;

    test('fling down at min position returns first snap', () {
      // This is the edge case: currentValue = 0.0, fling down -> orElse
      final result = calculateTargetSnap(
        currentValue: 0.0,
        velocity: 500.0, // Positive = down
        velocityThreshold: threshold,
        sortedSnaps: snaps,
      );
      expect(result, 0.0);
    });

    test('fling up at max position returns last snap', () {
      final result = calculateTargetSnap(
        currentValue: 1.0,
        velocity: -500.0, // Negative = up
        velocityThreshold: threshold,
        sortedSnaps: snaps,
      );
      expect(result, 1.0);
    });

    test('fling down from middle returns lower snap', () {
      final result = calculateTargetSnap(
        currentValue: 0.5,
        velocity: 500.0,
        velocityThreshold: threshold,
        sortedSnaps: snaps,
      );
      expect(result, 0.0);
    });

    test('fling up from middle returns higher snap', () {
      final result = calculateTargetSnap(
        currentValue: 0.5,
        velocity: -500.0,
        velocityThreshold: threshold,
        sortedSnaps: snaps,
      );
      expect(result, 1.0);
    });

    test('low velocity snaps to nearest', () {
      final result = calculateTargetSnap(
        currentValue: 0.6,
        velocity: 100.0, // Below threshold
        velocityThreshold: threshold,
        sortedSnaps: snaps,
      );
      expect(result, 0.5); // Nearest to 0.6
    });
  });

  group('OverBottomSheetController', () {
    test('initializes with default ratio', () {
      final controller = OverBottomSheetController();
      expect(controller.value, 1.0);
    });

    test('initializes with custom ratio', () {
      final controller = OverBottomSheetController(ratio: 0.5);
      expect(controller.value, 0.5);
    });

    test('updateRatio clamps value between 0.0 and 1.0', () {
      final controller = OverBottomSheetController();

      controller.updateRatio(1.5);
      expect(controller.value, 1.0);

      controller.updateRatio(-0.5);
      expect(controller.value, 0.0);

      controller.updateRatio(0.7);
      expect(controller.value, 0.7);
    });

    test('notifies listeners on value change', () {
      final controller = OverBottomSheetController(ratio: 0.0);
      var notified = false;
      controller.addListener(() => notified = true);

      controller.updateRatio(0.5);
      expect(notified, true);
    });

    test(
      'animateTo falls back to updateRatio when no handler is set',
      () async {
        final controller = OverBottomSheetController(ratio: 0.0);
        // animation handler は未設定（widget にマウントされていない）
        await controller.animateTo(0.75);
        expect(controller.value, 0.75);
      },
    );
  });

  group('OverBottomSheet Widget', () {
    testWidgets('renders correctly', (tester) async {
      final controller = OverBottomSheetController();
      await tester.pumpWidget(
        _app(
          OverBottomSheet(
            controller: controller,
            maxHeight: 500,
            minHeight: 100,
            header: const Text('Header'),
            content: const Text('Sheet Content'),
            child: const Text('Main Content'),
          ),
        ),
      );

      expect(find.text('Main Content'), findsOneWidget);
      expect(find.text('Header'), findsOneWidget);
      expect(find.text('Sheet Content'), findsOneWidget);
    });

    testWidgets('drag updates ratio', (tester) async {
      final controller = OverBottomSheetController(ratio: 1.0);
      await tester.pumpWidget(
        _app(
          OverBottomSheet(
            controller: controller,
            maxHeight: 500,
            minHeight: 100,
            header: Container(height: 50, color: _red),
            content: Container(height: 450, color: _blue),
            child: const SizedBox(height: 800, width: 400),
          ),
        ),
      );

      expect(controller.value, 1.0);

      // Base: 500 - 100 = 400. Drag 200px -> ratio = 1.0 - (200/400) = 0.5
      await tester.drag(find.byType(OverBottomSheet), const Offset(0, 200));
      await tester.pump();

      expect(controller.value, closeTo(0.5, 0.05));
    });

    testWidgets('controller.open/close animates', (tester) async {
      final controller = OverBottomSheetController(ratio: 0.0);
      await tester.pumpWidget(
        _app(
          OverBottomSheet(
            controller: controller,
            maxHeight: 500,
            minHeight: 100,
            header: const SizedBox(height: 50),
            content: const SizedBox(),
            child: const SizedBox(),
          ),
        ),
      );

      expect(controller.value, 0.0);

      unawaited(controller.open());
      await tester.pumpAndSettle();
      expect(controller.value, 1.0);

      unawaited(controller.close());
      await tester.pumpAndSettle();
      expect(controller.value, 0.0);
    });

    testWidgets('animateTo moves to specific ratio', (tester) async {
      final controller = OverBottomSheetController(ratio: 0.0);
      await tester.pumpWidget(
        _app(
          OverBottomSheet(
            controller: controller,
            maxHeight: 500,
            minHeight: 100,
            snapPoints: const [0.0, 0.3, 0.7, 1.0],
            header: const SizedBox(height: 50),
            content: const SizedBox(),
            child: const SizedBox(),
          ),
        ),
      );

      unawaited(controller.animateTo(0.7));
      await tester.pumpAndSettle();
      expect(controller.value, 0.7);

      unawaited(controller.animateTo(0.3));
      await tester.pumpAndSettle();
      expect(controller.value, 0.3);
    });

    testWidgets('fixed height values work correctly', (tester) async {
      final controller = OverBottomSheetController(ratio: 1.0);
      await tester.pumpWidget(
        _app(
          SizedBox(
            height: 800,
            width: 400,
            child: OverBottomSheet(
              controller: controller,
              maxHeight: 300, // Fixed pixels
              minHeight: 100, // Fixed pixels
              header: const SizedBox(height: 50),
              content: const SizedBox(),
              child: const SizedBox(),
            ),
          ),
        ),
      );

      // Base = 300 - 100 = 200. Drag 100px -> ratio = 1.0 - (100/200) = 0.5
      await tester.drag(find.byType(OverBottomSheet), const Offset(0, 100));
      await tester.pump();

      expect(controller.value, closeTo(0.5, 0.05));
    });

    testWidgets('ratio height values calculate correctly', (tester) async {
      tester.view.physicalSize = const Size(400, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final controller = OverBottomSheetController(ratio: 1.0);
      await tester.pumpWidget(
        _app(
          OverBottomSheet(
            controller: controller,
            maxHeight: 0.5, // 800 * 0.5 = 400
            minHeight: 0.1, // 800 * 0.1 = 80
            header: const SizedBox(height: 50),
            content: const SizedBox(),
            child: const SizedBox(),
          ),
        ),
      );

      final constrainedBox = tester.widget<ConstrainedBox>(
        find.descendant(
          of: find.byType(OverBottomSheet),
          matching: find.byType(ConstrainedBox),
        ),
      );
      expect(constrainedBox.constraints.maxHeight, closeTo(400, 50));
      expect(constrainedBox.constraints.minHeight, closeTo(80, 20));
    });

    testWidgets('width property constrains sheet width', (tester) async {
      tester.view.physicalSize = const Size(800, 600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        _app(
          const OverBottomSheet(
            maxHeight: 400,
            minHeight: 100,
            width: 400, // Fixed 400px
            header: SizedBox(height: 50),
            content: SizedBox(),
            child: SizedBox(),
          ),
        ),
      );

      final constrainedBox = tester.widget<ConstrainedBox>(
        find.descendant(
          of: find.byType(OverBottomSheet),
          matching: find.byType(ConstrainedBox),
        ),
      );
      expect(constrainedBox.constraints.maxWidth, 400);
    });

    testWidgets('width ratio value works correctly', (tester) async {
      tester.view.physicalSize = const Size(800, 600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        _app(
          const OverBottomSheet(
            maxHeight: 400,
            minHeight: 100,
            width: 0.5, // 50% of parent -> 400
            header: SizedBox(height: 50),
            content: SizedBox(),
            child: SizedBox(),
          ),
        ),
      );

      final constrainedBox = tester.widget<ConstrainedBox>(
        find.descendant(
          of: find.byType(OverBottomSheet),
          matching: find.byType(ConstrainedBox),
        ),
      );
      expect(constrainedBox.constraints.maxWidth, closeTo(400, 50));
    });

    testWidgets('mixed height values (ratio + fixed) work correctly', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(400, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final controller = OverBottomSheetController(ratio: 1.0);
      await tester.pumpWidget(
        _app(
          OverBottomSheet(
            controller: controller,
            maxHeight: 0.5, // Ratio -> 800 * 0.5 = 400
            minHeight: 100, // Fixed -> 100
            header: const SizedBox(height: 50),
            content: const SizedBox(),
            child: const SizedBox(),
          ),
        ),
      );

      final constrainedBox = tester.widget<ConstrainedBox>(
        find.descendant(
          of: find.byType(OverBottomSheet),
          matching: find.byType(ConstrainedBox),
        ),
      );
      expect(constrainedBox.constraints.maxHeight, closeTo(400, 50));
      expect(constrainedBox.constraints.minHeight, 100);
    });

    testWidgets('fling up snaps to next higher position', (tester) async {
      final controller = OverBottomSheetController(ratio: 0.5);

      await tester.pumpWidget(
        _app(
          OverBottomSheet(
            controller: controller,
            snapPoints: const [0.0, 0.5, 1.0],
            maxHeight: 500,
            minHeight: 100,
            header: const SizedBox(height: 50),
            content: const SizedBox(),
            child: const SizedBox(),
          ),
        ),
      );

      await tester.fling(
        find.byType(OverBottomSheet),
        const Offset(0, -50),
        500,
      );
      await tester.pumpAndSettle();

      expect(controller.value, 1.0);
    });

    testWidgets('fling down snaps to next lower position', (tester) async {
      final controller = OverBottomSheetController(ratio: 0.5);

      await tester.pumpWidget(
        _app(
          OverBottomSheet(
            controller: controller,
            snapPoints: const [0.0, 0.5, 1.0],
            maxHeight: 500,
            minHeight: 100,
            header: const SizedBox(height: 50),
            content: const SizedBox(),
            child: const SizedBox(),
          ),
        ),
      );

      await tester.fling(
        find.byType(OverBottomSheet),
        const Offset(0, 50),
        500,
      );
      await tester.pumpAndSettle();

      expect(controller.value, 0.0);
    });

    testWidgets('headerBuilder receives ratio updates', (tester) async {
      final controller = OverBottomSheetController(ratio: 1.0);
      final receivedRatios = <double>[];

      await tester.pumpWidget(
        _app(
          OverBottomSheet(
            controller: controller,
            maxHeight: 500,
            minHeight: 100,
            headerBuilder: (context, ratio) {
              receivedRatios.add(ratio);
              return Container(height: 50, color: _red);
            },
            content: const SizedBox(),
            child: const SizedBox(),
          ),
        ),
      );

      // Clear initial build ratios
      receivedRatios.clear();

      // Drag to change ratio
      await tester.drag(find.byType(OverBottomSheet), const Offset(0, 200));
      await tester.pump();

      expect(receivedRatios, isNotEmpty);
      expect(receivedRatios.last, closeTo(0.5, 0.1));
    });

    testWidgets('contentBuilder receives ratio updates', (tester) async {
      final controller = OverBottomSheetController(ratio: 1.0);
      final receivedRatios = <double>[];

      await tester.pumpWidget(
        _app(
          OverBottomSheet(
            controller: controller,
            maxHeight: 500,
            minHeight: 100,
            header: const SizedBox(height: 50),
            contentBuilder: (context, ratio) {
              receivedRatios.add(ratio);
              return Container(color: _blue);
            },
            child: const SizedBox(),
          ),
        ),
      );

      // Clear initial build ratios
      receivedRatios.clear();

      // Drag to change ratio
      await tester.drag(find.byType(OverBottomSheet), const Offset(0, 200));
      await tester.pump();

      expect(receivedRatios, isNotEmpty);
      expect(receivedRatios.last, closeTo(0.5, 0.1));
    });

    testWidgets('fling up at max position stays at max', (tester) async {
      final controller = OverBottomSheetController(ratio: 1.0);

      await tester.pumpWidget(
        _app(
          OverBottomSheet(
            controller: controller,
            snapPoints: const [0.0, 0.5, 1.0],
            maxHeight: 500,
            minHeight: 100,
            header: const SizedBox(height: 50),
            content: const SizedBox(),
            child: const SizedBox(),
          ),
        ),
      );

      await tester.fling(
        find.byType(OverBottomSheet),
        const Offset(0, -50),
        500,
      );
      await tester.pumpAndSettle();

      expect(controller.value, 1.0);
    });

    testWidgets('fling down at min position stays at min', (tester) async {
      final controller = OverBottomSheetController(ratio: 0.0);

      await tester.pumpWidget(
        _app(
          OverBottomSheet(
            controller: controller,
            snapPoints: const [0.0, 0.5, 1.0],
            maxHeight: 500,
            minHeight: 100,
            header: Container(height: 50, color: _red),
            content: const SizedBox(),
            child: const SizedBox(),
          ),
        ),
      );

      await tester.fling(
        find.byType(OverBottomSheet),
        const Offset(0, 50),
        500,
        warnIfMissed: false,
      );
      await tester.pumpAndSettle();

      expect(controller.value, 0.0);
    });

    testWidgets('snap to nearest when velocity is low', (tester) async {
      final controller = OverBottomSheetController(ratio: 0.6);

      await tester.pumpWidget(
        _app(
          OverBottomSheet(
            controller: controller,
            snapPoints: const [0.0, 0.5, 1.0],
            velocityThreshold: 500, // High threshold
            maxHeight: 500,
            minHeight: 100,
            header: const SizedBox(height: 50),
            content: const SizedBox(),
            child: const SizedBox(),
          ),
        ),
      );

      // Low velocity drag down
      await tester.drag(find.byType(OverBottomSheet), const Offset(0, 10));
      await tester.pumpAndSettle();

      // Should snap to nearest (0.5)
      expect(controller.value, closeTo(0.5, 0.1));
    });

    testWidgets('onDragStart callback is called', (tester) async {
      var dragStarted = false;
      final controller = OverBottomSheetController(ratio: 1.0);

      await tester.pumpWidget(
        _app(
          OverBottomSheet(
            controller: controller,
            maxHeight: 500,
            minHeight: 100,
            onDragStart: () => dragStarted = true,
            header: const SizedBox(height: 50),
            content: const SizedBox(),
            child: const SizedBox(),
          ),
        ),
      );

      await tester.drag(find.byType(OverBottomSheet), const Offset(0, 100));
      await tester.pump();

      expect(dragStarted, true);
    });

    testWidgets('onDragEnd callback is called with target ratio', (
      tester,
    ) async {
      double? targetRatio;
      final controller = OverBottomSheetController(ratio: 1.0);

      await tester.pumpWidget(
        _app(
          OverBottomSheet(
            controller: controller,
            maxHeight: 500,
            minHeight: 100,
            snapPoints: const [0.0, 0.5, 1.0],
            onDragEnd: (ratio) => targetRatio = ratio,
            header: const SizedBox(height: 50),
            content: const SizedBox(),
            child: const SizedBox(),
          ),
        ),
      );

      await tester.fling(
        find.byType(OverBottomSheet),
        const Offset(0, 100),
        500,
      );
      await tester.pump();

      expect(targetRatio, 0.5);
    });

    testWidgets('onSnapComplete callback is called after animation', (
      tester,
    ) async {
      double? snapRatio;
      final controller = OverBottomSheetController(ratio: 1.0);

      await tester.pumpWidget(
        _app(
          OverBottomSheet(
            controller: controller,
            maxHeight: 500,
            minHeight: 100,
            snapPoints: const [0.0, 0.5, 1.0],
            onSnapComplete: (ratio) => snapRatio = ratio,
            header: const SizedBox(height: 50),
            content: const SizedBox(),
            child: const SizedBox(),
          ),
        ),
      );

      await tester.fling(
        find.byType(OverBottomSheet),
        const Offset(0, 100),
        500,
      );
      await tester.pumpAndSettle();

      expect(snapRatio, 0.5);
    });

    testWidgets('sheet returns child only when base is zero', (tester) async {
      await tester.pumpWidget(
        _app(
          const OverBottomSheet(
            maxHeight: 100,
            minHeight: 100, // Same as maxHeight -> base = 0
            header: SizedBox(height: 50),
            content: SizedBox(),
            child: Text('Only Child'),
          ),
        ),
      );

      // Sheet should not be rendered when base is 0
      // Only the child widget should be displayed
      final overBottomSheet = find.byType(OverBottomSheet);
      expect(overBottomSheet, findsOneWidget);
      // ConstrainedBox should not exist inside OverBottomSheet (sheet not rendered)
      expect(
        find.descendant(
          of: overBottomSheet,
          matching: find.byType(ConstrainedBox),
        ),
        findsNothing,
      );
    });

    testWidgets('showDragHandle displays drag handle', (tester) async {
      await tester.pumpWidget(
        _app(
          const OverBottomSheet(
            maxHeight: 500,
            minHeight: 100,
            showDragHandle: true,
            header: SizedBox(height: 50),
            content: SizedBox(),
            child: SizedBox(),
          ),
        ),
      );

      // Find the drag handle container
      final dragHandle = find.descendant(
        of: find.byType(OverBottomSheet),
        matching: find.byWidgetPredicate(
          (widget) =>
              widget is Container &&
              widget.decoration is BoxDecoration &&
              (widget.decoration! as BoxDecoration).borderRadius != null,
        ),
      );

      expect(dragHandle, findsOneWidget);

      final theme = Theme.of(tester.element(dragHandle));
      final decoration =
          tester.widget<Container>(dragHandle).decoration! as BoxDecoration;
      expect(
        decoration.color,
        theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.4),
      );
      expect(tester.getSize(dragHandle), const Size(32, 4));
    });

    testWidgets('drag handle is hidden by default', (tester) async {
      await tester.pumpWidget(
        _app(
          const OverBottomSheet(
            maxHeight: 500,
            minHeight: 100,
            header: SizedBox(height: 50),
            content: SizedBox(),
            child: SizedBox(),
          ),
        ),
      );

      expect(_dragHandle(), findsNothing);
    });

    testWidgets('custom drag handle color and size are applied', (
      tester,
    ) async {
      await tester.pumpWidget(
        _app(
          const OverBottomSheet(
            maxHeight: 500,
            minHeight: 100,
            showDragHandle: true,
            dragHandleColor: _red,
            dragHandleSize: Size(48, 6),
            header: SizedBox(height: 50),
            content: SizedBox(),
            child: SizedBox(),
          ),
        ),
      );

      final decoration =
          tester.widget<Container>(_dragHandle()).decoration! as BoxDecoration;

      expect(decoration.color, _red);
      expect(decoration.borderRadius, BorderRadius.circular(3));
      expect(tester.getSize(_dragHandle()), const Size(48, 6));
    });

    testWidgets('default appearance follows the color scheme', (tester) async {
      await tester.pumpWidget(
        _app(
          const OverBottomSheet(
            maxHeight: 500,
            minHeight: 100,
            header: SizedBox(height: 50),
            content: SizedBox(),
            child: SizedBox(),
          ),
        ),
      );

      final theme = Theme.of(tester.element(find.byType(OverBottomSheet)));
      final material = tester.widget<Material>(_sheetMaterial());

      expect(material.color, theme.colorScheme.surfaceContainerLow);
      expect(material.elevation, 1.0);
      expect(material.shadowColor, Colors.transparent);
      expect(material.surfaceTintColor, Colors.transparent);
      expect(material.shape, isNull);
      expect(material.clipBehavior, Clip.none);
    });

    testWidgets('bottomSheetTheme of material_ui is applied', (tester) async {
      const shape = RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      );

      await tester.pumpWidget(
        _app(
          const OverBottomSheet(
            maxHeight: 500,
            minHeight: 100,
            header: SizedBox(height: 50),
            content: SizedBox(),
            child: SizedBox(),
          ),
          theme: ThemeData(
            bottomSheetTheme: const BottomSheetThemeData(
              backgroundColor: _red,
              elevation: 6,
              shadowColor: _blue,
              surfaceTintColor: _blue,
              shape: shape,
              clipBehavior: Clip.antiAlias,
              showDragHandle: true,
              dragHandleColor: _blue,
              dragHandleSize: Size(40, 6),
            ),
          ),
        ),
      );

      final material = tester.widget<Material>(_sheetMaterial());
      expect(material.color, _red);
      expect(material.elevation, 6);
      expect(material.shadowColor, _blue);
      expect(material.surfaceTintColor, _blue);
      expect(material.shape, shape);
      expect(material.clipBehavior, Clip.antiAlias);

      final decoration =
          tester.widget<Container>(_dragHandle()).decoration! as BoxDecoration;
      expect(decoration.color, _blue);
      expect(tester.getSize(_dragHandle()), const Size(40, 6));
    });

    testWidgets('widget values take priority over bottomSheetTheme', (
      tester,
    ) async {
      const shape = StadiumBorder();

      await tester.pumpWidget(
        _app(
          const OverBottomSheet(
            maxHeight: 500,
            minHeight: 100,
            backgroundColor: _blue,
            elevation: 10,
            shadowColor: _red,
            surfaceTintColor: _red,
            shape: shape,
            clipBehavior: Clip.hardEdge,
            showDragHandle: false,
            header: SizedBox(height: 50),
            content: SizedBox(),
            child: SizedBox(),
          ),
          theme: ThemeData(
            bottomSheetTheme: const BottomSheetThemeData(
              backgroundColor: _red,
              elevation: 6,
              shadowColor: _blue,
              surfaceTintColor: _blue,
              shape: RoundedRectangleBorder(),
              clipBehavior: Clip.antiAlias,
              showDragHandle: true,
            ),
          ),
        ),
      );

      final material = tester.widget<Material>(_sheetMaterial());
      expect(material.color, _blue);
      expect(material.elevation, 10);
      expect(material.shadowColor, _red);
      expect(material.surfaceTintColor, _red);
      expect(material.shape, shape);
      expect(material.clipBehavior, Clip.hardEdge);
      expect(_dragHandle(), findsNothing);
    });

    testWidgets('controller can be changed dynamically', (tester) async {
      final controller1 = OverBottomSheetController(ratio: 0.5);
      final controller2 = OverBottomSheetController(ratio: 1.0);

      await tester.pumpWidget(
        _app(
          OverBottomSheet(
            controller: controller1,
            maxHeight: 500,
            minHeight: 100,
            header: const SizedBox(height: 50),
            content: const SizedBox(),
            child: const SizedBox(),
          ),
        ),
      );

      expect(controller1.value, 0.5);

      await tester.pumpWidget(
        _app(
          OverBottomSheet(
            controller: controller2,
            maxHeight: 500,
            minHeight: 100,
            header: const SizedBox(height: 50),
            content: const SizedBox(),
            child: const SizedBox(),
          ),
        ),
      );

      // New controller animateTo should work
      unawaited(controller2.animateTo(0.3));
      await tester.pumpAndSettle();
      expect(controller2.value, 0.3);
    });

    testWidgets('snapPoints can be updated dynamically', (tester) async {
      final controller = OverBottomSheetController(ratio: 0.5);

      await tester.pumpWidget(
        _app(
          OverBottomSheet(
            controller: controller,
            snapPoints: const [0.0, 1.0],
            maxHeight: 500,
            minHeight: 100,
            header: const SizedBox(height: 50),
            content: const SizedBox(),
            child: const SizedBox(),
          ),
        ),
      );

      await tester.pumpWidget(
        _app(
          OverBottomSheet(
            controller: controller,
            snapPoints: const [0.0, 0.25, 0.5, 0.75, 1.0],
            maxHeight: 500,
            minHeight: 100,
            header: const SizedBox(height: 50),
            content: const SizedBox(),
            child: const SizedBox(),
          ),
        ),
      );

      // Should snap to nearest from new snap points
      await tester.fling(
        find.byType(OverBottomSheet),
        const Offset(0, 40),
        500,
      );
      await tester.pumpAndSettle();

      expect(controller.value, closeTo(0.25, 0.30));
    });

    testWidgets('internal controller is created when none provided', (
      tester,
    ) async {
      await tester.pumpWidget(
        _app(
          const OverBottomSheet(
            maxHeight: 500,
            minHeight: 100,
            header: SizedBox(height: 50),
            content: SizedBox(),
            child: SizedBox(),
          ),
        ),
      );

      // Widget should render correctly
      expect(find.byType(OverBottomSheet), findsOneWidget);
    });

    testWidgets('animateTo future completes when interrupted by animation', (
      tester,
    ) async {
      final controller = OverBottomSheetController(ratio: 0.0);

      await tester.pumpWidget(
        _app(
          OverBottomSheet(
            controller: controller,
            maxHeight: 500,
            minHeight: 100,
            header: const SizedBox(height: 50),
            content: const SizedBox(),
            child: const SizedBox(),
          ),
        ),
      );

      var completed = false;
      unawaited(controller.open().then((_) => completed = true));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      // Interrupt the running animation with another one.
      unawaited(controller.animateTo(0.5));
      await tester.pumpAndSettle();
      await tester.pump();

      expect(completed, true);
      expect(controller.value, 0.5);
    });

    testWidgets('animateTo future completes when interrupted by drag', (
      tester,
    ) async {
      final controller = OverBottomSheetController(ratio: 0.0);

      await tester.pumpWidget(
        _app(
          OverBottomSheet(
            controller: controller,
            maxHeight: 500,
            minHeight: 100,
            header: const SizedBox(height: 50),
            content: const SizedBox(),
            child: const SizedBox(),
          ),
        ),
      );

      var completed = false;
      unawaited(controller.open().then((_) => completed = true));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      // The sheet is still near the bottom, so drag from a point inside it.
      // Base: 500 - 100 = 400. The bottom 100px always belong to the sheet.
      final sheetPoint =
          tester.getBottomLeft(find.byType(OverBottomSheet)) +
          const Offset(200, -50);
      final ratioBeforeDrag = controller.value;
      expect(ratioBeforeDrag, greaterThan(0.0));
      expect(ratioBeforeDrag, lessThan(0.5));

      // Interrupt the running animation with a drag.
      await tester.dragFrom(sheetPoint, const Offset(0, 40));
      await tester.pumpAndSettle();
      await tester.pump();

      expect(completed, true);
      // The drag stopped the opening animation: the sheet snaps back to the
      // nearest snap point instead of finishing at 1.0.
      expect(controller.value, 0.0);
    });

    testWidgets('onSnapComplete is not called when the animation is '
        'interrupted', (tester) async {
      double? snapRatio;
      final controller = OverBottomSheetController(ratio: 1.0);

      await tester.pumpWidget(
        _app(
          OverBottomSheet(
            controller: controller,
            maxHeight: 500,
            minHeight: 100,
            snapPoints: const [0.0, 0.5, 1.0],
            onSnapComplete: (ratio) => snapRatio = ratio,
            header: const SizedBox(height: 50),
            content: const SizedBox(),
            child: const SizedBox(),
          ),
        ),
      );

      await tester.fling(
        find.byType(OverBottomSheet),
        const Offset(0, 100),
        500,
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      // Interrupt the snap animation before it finishes.
      unawaited(controller.animateTo(1.0));
      await tester.pumpAndSettle();
      await tester.pump();

      expect(snapRatio, isNull);
      expect(controller.value, 1.0);
    });

    testWidgets('header drag moves the sheet even when content is not at top', (
      tester,
    ) async {
      final controller = OverBottomSheetController(ratio: 1.0);
      final scrollController = ScrollController();
      addTearDown(scrollController.dispose);

      await tester.pumpWidget(
        _app(
          OverBottomSheet(
            controller: controller,
            handleNestedScroll: true,
            maxHeight: 500,
            minHeight: 100,
            header: const SizedBox(height: 50, child: Text('HEADER')),
            content: ListView.builder(
              controller: scrollController,
              itemCount: 50,
              itemBuilder: (context, index) =>
                  SizedBox(height: 40, child: Text('item$index')),
            ),
            child: const SizedBox(),
          ),
        ),
      );

      // Scroll the content away from the top.
      scrollController.jumpTo(120);
      await tester.pump();

      // Base: 500 - 100 = 400. Drag 200px -> ratio = 1.0 - (200/400) = 0.5
      await tester.drag(find.text('HEADER'), const Offset(0, 200));
      await tester.pump();

      expect(controller.value, closeTo(0.5, 0.05));
    });

    testWidgets('snapPoints outside 0.0-1.0 are rejected', (tester) async {
      await tester.pumpWidget(
        _app(
          const OverBottomSheet(
            snapPoints: [0.0, 1.5],
            maxHeight: 500,
            minHeight: 100,
            header: SizedBox(height: 50),
            content: SizedBox(),
            child: SizedBox(),
          ),
        ),
      );

      expect(tester.takeException(), isAssertionError);
    });

    testWidgets('snapPoints with fewer than 2 values are rejected', (
      tester,
    ) async {
      await tester.pumpWidget(
        _app(
          const OverBottomSheet(
            snapPoints: [0.5],
            maxHeight: 500,
            minHeight: 100,
            header: SizedBox(height: 50),
            content: SizedBox(),
            child: SizedBox(),
          ),
        ),
      );

      expect(tester.takeException(), isAssertionError);
    });

    test('OverBottomSheet can be created as a const value', () {
      const sheet = OverBottomSheet(
        maxHeight: 500,
        minHeight: 100,
        child: SizedBox(),
      );
      expect(sheet.snapPoints, const [0.0, 1.0]);
    });

    testWidgets('ratio height inside an unbounded parent reports an error', (
      tester,
    ) async {
      final errors = <String>[];
      final previousOnError = FlutterError.onError;
      FlutterError.onError = (details) =>
          errors.add(details.exception.toString());

      await tester.pumpWidget(
        _app(
          const Column(
            children: [
              OverBottomSheet(
                maxHeight: 0.5, // Ratio inside an unbounded height
                minHeight: 0.1,
                header: SizedBox(height: 50),
                content: SizedBox(),
                child: SizedBox(),
              ),
            ],
          ),
        ),
      );

      FlutterError.onError = previousOnError;

      expect(errors.first, contains('unbounded height'));
    });

    testWidgets('width ratio inside an unbounded parent reports an error', (
      tester,
    ) async {
      final errors = <String>[];
      final previousOnError = FlutterError.onError;
      FlutterError.onError = (details) =>
          errors.add(details.exception.toString());

      await tester.pumpWidget(
        _app(
          const Row(
            children: [
              OverBottomSheet(
                maxHeight: 500,
                minHeight: 100,
                width: 0.5, // Ratio inside an unbounded width
                header: SizedBox(height: 50),
                content: SizedBox(),
                child: SizedBox(),
              ),
            ],
          ),
        ),
      );

      FlutterError.onError = previousOnError;

      expect(errors.first, contains('unbounded width'));
    });
  });

  group('handleNestedScroll', () {
    // Base: 500 - 100 = 400, so 100px of drag moves the sheet by 0.25.

    testWidgets(
      'dragging the content down at its top moves the sheet',
      (tester) async {
        final controller = OverBottomSheetController(ratio: 1.0);
        await tester.pumpWidget(_scrollableSheet(controller: controller));

        final gesture = await _startContentDrag(tester);
        await gesture.moveBy(const Offset(0, 100));
        await tester.pump();

        expect(controller.value, closeTo(0.75, 1e-6));
        expect(_contentPosition(tester).pixels, 0.0);
        await gesture.up();
      },
      // Covers both the clamping and the bouncing scroll physics.
      variant: const TargetPlatformVariant({
        TargetPlatform.android,
        TargetPlatform.iOS,
      }),
    );

    testWidgets('dragging the content up opens the sheet before scrolling', (
      tester,
    ) async {
      final controller = OverBottomSheetController(ratio: 0.5);
      await tester.pumpWidget(_scrollableSheet(controller: controller));

      final gesture = await _startContentDrag(tester, up: true);
      final ratioAfterSlop = controller.value;
      expect(_contentPosition(tester).pixels, 0.0);

      // The sheet takes 100px of the drag.
      await gesture.moveBy(const Offset(0, -100));
      await tester.pump();
      expect(controller.value, closeTo(ratioAfterSlop + 0.25, 1e-6));
      expect(_contentPosition(tester).pixels, 0.0);

      // The sheet takes what it can, and the content scrolls by the rest.
      final roomInPixels = (1.0 - controller.value) * 400;
      await gesture.moveBy(const Offset(0, -200));
      await tester.pump();
      expect(controller.value, 1.0);
      expect(
        _contentPosition(tester).pixels,
        closeTo(200 - roomInPixels, 1e-6),
      );
      await gesture.up();
    });

    testWidgets('dragging the content down scrolls it back to its top first', (
      tester,
    ) async {
      final controller = OverBottomSheetController(ratio: 1.0);
      await tester.pumpWidget(_scrollableSheet(controller: controller));

      _contentPosition(tester).jumpTo(300);
      await tester.pump();

      final gesture = await _startContentDrag(tester);
      final pixelsAfterSlop = _contentPosition(tester).pixels;

      // The content scrolls, and the sheet stays open.
      await gesture.moveBy(const Offset(0, 100));
      await tester.pump();
      expect(controller.value, 1.0);
      expect(_contentPosition(tester).pixels, pixelsAfterSlop - 100);

      // The content reaches its top, and the sheet moves by the rest.
      final toTop = _contentPosition(tester).pixels;
      await gesture.moveBy(Offset(0, toTop + 100));
      await tester.pump();
      expect(_contentPosition(tester).pixels, 0.0);
      expect(controller.value, closeTo(0.75, 1e-6));
      await gesture.up();
    });

    testWidgets('a fling down on the content snaps the sheet', (tester) async {
      var dragStarts = 0;
      final dragEnds = <double>[];
      final snaps = <double>[];
      final controller = OverBottomSheetController(ratio: 1.0);
      await tester.pumpWidget(
        _scrollableSheet(
          controller: controller,
          snapPoints: const [0.0, 0.5, 1.0],
          onDragStart: () => dragStarts++,
          onDragEnd: dragEnds.add,
          onSnapComplete: snaps.add,
        ),
      );

      await tester.fling(find.text('item2'), const Offset(0, 60), 1000);
      await tester.pumpAndSettle();

      expect(controller.value, 0.5);
      expect(_contentPosition(tester).pixels, 0.0);
      expect(dragStarts, 1);
      expect(dragEnds, [0.5]);
      expect(snaps, [0.5]);
    });

    testWidgets('a slow drag on the content snaps the sheet to the nearest '
        'point', (tester) async {
      final controller = OverBottomSheetController(ratio: 1.0);
      await tester.pumpWidget(
        _scrollableSheet(
          controller: controller,
          snapPoints: const [0.0, 0.5, 1.0],
        ),
      );

      final gesture = await _startContentDrag(tester);
      await gesture.moveBy(const Offset(0, 150));
      await tester.pump(const Duration(seconds: 1));
      await gesture.up();
      await tester.pumpAndSettle();

      expect(controller.value, 0.5);
    });

    testWidgets(
      'a fling up continues into the content once the sheet is open',
      (tester) async {
        final controller = OverBottomSheetController(ratio: 0.9);
        await tester.pumpWidget(_scrollableSheet(controller: controller));

        await tester.fling(find.text('item2'), const Offset(0, -200), 2000);
        await tester.pump();
        expect(controller.value, 1.0);
        final pixelsAtRelease = _contentPosition(tester).pixels;
        expect(pixelsAtRelease, greaterThan(0.0));

        await tester.pumpAndSettle();
        expect(controller.value, 1.0);
        expect(_contentPosition(tester).pixels, greaterThan(pixelsAtRelease));
      },
    );

    testWidgets('scrolling the content alone does not call the callbacks', (
      tester,
    ) async {
      var dragStarts = 0;
      final dragEnds = <double>[];
      final controller = OverBottomSheetController(ratio: 1.0);
      await tester.pumpWidget(
        _scrollableSheet(
          controller: controller,
          onDragStart: () => dragStarts++,
          onDragEnd: dragEnds.add,
        ),
      );

      await tester.fling(find.text('item2'), const Offset(0, -200), 2000);
      await tester.pumpAndSettle();

      expect(controller.value, 1.0);
      expect(_contentPosition(tester).pixels, greaterThan(0.0));
      expect(dragStarts, 0);
      expect(dragEnds, isEmpty);
    });

    testWidgets('a drag keeps moving the sheet when the content position is '
        'replaced', (tester) async {
      final dragEnds = <double>[];
      final controller = OverBottomSheetController(ratio: 1.0);
      await tester.pumpWidget(
        _scrollableSheet(controller: controller, onDragEnd: dragEnds.add),
      );

      final gesture = await _startContentDrag(tester);
      await gesture.moveBy(const Offset(0, 100));
      await tester.pump();
      final oldPosition = _contentPosition(tester);

      // A new physics type makes the scrollable replace its position.
      await tester.pumpWidget(
        _scrollableSheet(
          controller: controller,
          onDragEnd: dragEnds.add,
          physics: const BouncingScrollPhysics(),
        ),
      );
      expect(_contentPosition(tester), isNot(same(oldPosition)));

      // 150px more brings the sheet to 0.375, closer to 0.0 than to 1.0.
      await gesture.moveBy(const Offset(0, 150));
      await tester.pump();
      expect(controller.value, closeTo(0.375, 1e-6));

      await gesture.up();
      await tester.pumpAndSettle();
      expect(dragEnds, hasLength(1));
      expect(controller.value, 0.0);
    });

    testWidgets('a reversed list scrolls on its own', (tester) async {
      final controller = OverBottomSheetController(ratio: 1.0);
      await tester.pumpWidget(
        _app(
          OverBottomSheet(
            controller: controller,
            handleNestedScroll: true,
            maxHeight: 500,
            minHeight: 100,
            header: const SizedBox(height: 50),
            content: ListView.builder(
              reverse: true,
              itemCount: 50,
              itemBuilder: (context, index) =>
                  SizedBox(height: 40, child: Text('item$index')),
            ),
            child: const SizedBox.expand(),
          ),
        ),
      );

      final gesture = await _startContentDrag(tester);
      await gesture.moveBy(const Offset(0, 100));
      await tester.pump();

      expect(controller.value, 1.0);
      expect(_contentPosition(tester).pixels, greaterThan(0.0));
      await gesture.up();
    });

    testWidgets('the content scrolls on its own when disabled', (tester) async {
      final controller = OverBottomSheetController(ratio: 0.5);
      await tester.pumpWidget(
        _scrollableSheet(controller: controller, handleNestedScroll: false),
      );

      await tester.drag(find.text('item2'), const Offset(0, -200));
      await tester.pumpAndSettle();

      expect(controller.value, 0.5);
      expect(_contentPosition(tester).pixels, greaterThan(0.0));
    });

    testWidgets('toggling the flag attaches and detaches the content', (
      tester,
    ) async {
      final controller = OverBottomSheetController(ratio: 1.0);

      // A slow drag of 300px leaves the sheet near 0.25, which snaps to 0.0.
      Future<void> dragContentDown() async {
        final gesture = await _startContentDrag(tester);
        await gesture.moveBy(const Offset(0, 300));
        await tester.pump(const Duration(seconds: 1));
        await gesture.up();
        await tester.pumpAndSettle();
      }

      await tester.pumpWidget(_scrollableSheet(controller: controller));
      await dragContentDown();
      expect(controller.value, 0.0);

      await tester.pumpWidget(
        _scrollableSheet(controller: controller, handleNestedScroll: false),
      );
      unawaited(controller.open());
      await tester.pumpAndSettle();
      await dragContentDown();
      expect(controller.value, 1.0);

      await tester.pumpWidget(_scrollableSheet(controller: controller));
      await dragContentDown();
      expect(controller.value, 0.0);
    });

    testWidgets('content that does not scroll moves the sheet', (tester) async {
      final controller = OverBottomSheetController(ratio: 1.0);
      await tester.pumpWidget(
        _app(
          OverBottomSheet(
            controller: controller,
            handleNestedScroll: true,
            maxHeight: 500,
            minHeight: 100,
            header: const SizedBox(height: 50),
            content: const Center(child: Text('STATIC')),
            child: const SizedBox.expand(),
          ),
        ),
      );

      await tester.drag(find.text('STATIC'), const Offset(0, 200));
      await tester.pump();

      expect(controller.value, closeTo(0.5, 0.05));
    });

    testWidgets('a vertical drag on a horizontal list moves the sheet', (
      tester,
    ) async {
      final controller = OverBottomSheetController(ratio: 1.0);
      await tester.pumpWidget(
        _app(
          OverBottomSheet(
            controller: controller,
            handleNestedScroll: true,
            maxHeight: 500,
            minHeight: 100,
            header: const SizedBox(height: 50),
            content: SizedBox(
              height: 100,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                itemCount: 50,
                itemBuilder: (context, index) =>
                    SizedBox(width: 100, child: Text('column$index')),
              ),
            ),
            child: const SizedBox.expand(),
          ),
        ),
      );

      await tester.drag(find.text('column1'), const Offset(0, 200));
      await tester.pump();

      // The touch slop is not applied to the sheet.
      expect(controller.value, closeTo(0.5, 0.1));
    });
  });

  _semanticsTests();
}

void _semanticsTests() {
  group('semantics', () {
    Widget buildSheet(
      OverBottomSheetController controller, {
      void Function(double)? onSnapComplete,
    }) {
      return _app(
        OverBottomSheet(
          controller: controller,
          snapPoints: const [0.0, 0.5, 1.0],
          maxHeight: 500,
          minHeight: 100,
          onSnapComplete: onSnapComplete,
          header: const SizedBox(height: 50),
          content: const SizedBox(),
          child: const SizedBox.expand(),
        ),
      );
    }

    Finder sheetSemantics() => find.bySemanticsLabel('Bottom Sheet');

    testWidgets('exposes the position and the next snap points', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      final controller = OverBottomSheetController(ratio: 0.5);
      await tester.pumpWidget(buildSheet(controller));

      expect(
        tester.getSemantics(sheetSemantics()),
        matchesSemantics(
          label: 'Bottom Sheet',
          value: '50%',
          increasedValue: '100%',
          decreasedValue: '0%',
          hasIncreaseAction: true,
          hasDecreaseAction: true,
        ),
      );
      handle.dispose();
    });

    testWidgets('has no increase action at the highest snap point', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      final controller = OverBottomSheetController(ratio: 1.0);
      await tester.pumpWidget(buildSheet(controller));

      expect(
        tester.getSemantics(sheetSemantics()),
        matchesSemantics(
          label: 'Bottom Sheet',
          value: '100%',
          decreasedValue: '50%',
          hasDecreaseAction: true,
        ),
      );
      handle.dispose();
    });

    testWidgets('has no decrease action at the lowest snap point', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      final controller = OverBottomSheetController(ratio: 0.0);
      await tester.pumpWidget(buildSheet(controller));

      expect(
        tester.getSemantics(sheetSemantics()),
        matchesSemantics(
          label: 'Bottom Sheet',
          value: '0%',
          increasedValue: '50%',
          hasIncreaseAction: true,
        ),
      );
      handle.dispose();
    });

    testWidgets('increase and decrease move to the next snap point', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      final snaps = <double>[];
      final controller = OverBottomSheetController(ratio: 0.0);
      await tester.pumpWidget(
        buildSheet(controller, onSnapComplete: snaps.add),
      );

      final sheetNode = find.semantics.byLabel('Bottom Sheet');

      tester.semantics.increase(sheetNode);
      await tester.pumpAndSettle();
      expect(controller.value, 0.5);

      tester.semantics.increase(sheetNode);
      await tester.pumpAndSettle();
      expect(controller.value, 1.0);

      tester.semantics.decrease(sheetNode);
      await tester.pumpAndSettle();
      expect(controller.value, 0.5);

      expect(snaps, [0.5, 1.0, 0.5]);
      handle.dispose();
    });

    testWidgets('has no label without MaterialLocalizations', (tester) async {
      final handle = tester.ensureSemantics();
      final controller = OverBottomSheetController(ratio: 0.5);
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: Theme(
            data: ThemeData(),
            child: OverBottomSheet(
              controller: controller,
              maxHeight: 500,
              minHeight: 100,
              child: const SizedBox.expand(),
            ),
          ),
        ),
      );

      final semantics = tester.widget<Semantics>(
        find.byWidgetPredicate(
          (widget) => widget is Semantics && widget.properties.value == '50%',
        ),
      );
      expect(semantics.properties.label, isNull);
      handle.dispose();
    });
  });
}

/// Places a sheet whose content is a [ListView] of 50 items of 40px.
Widget _scrollableSheet({
  required OverBottomSheetController controller,
  bool handleNestedScroll = true,
  List<double> snapPoints = const [0.0, 1.0],
  ScrollPhysics? physics,
  VoidCallback? onDragStart,
  void Function(double)? onDragEnd,
  void Function(double)? onSnapComplete,
}) {
  return _app(
    OverBottomSheet(
      controller: controller,
      handleNestedScroll: handleNestedScroll,
      snapPoints: snapPoints,
      maxHeight: 500,
      minHeight: 100,
      onDragStart: onDragStart,
      onDragEnd: onDragEnd,
      onSnapComplete: onSnapComplete,
      header: const SizedBox(height: 50),
      content: ListView.builder(
        physics: physics,
        itemCount: 50,
        itemBuilder: (context, index) =>
            SizedBox(height: 40, child: Text('item$index')),
      ),
      child: const SizedBox.expand(),
    ),
  );
}

/// The scroll position of the content of the sheet.
ScrollPosition _contentPosition(WidgetTester tester) {
  return tester
      .state<ScrollableState>(
        find.descendant(
          of: find.byType(OverBottomSheet),
          matching: find.byType(Scrollable),
        ),
      )
      .position;
}

/// Starts a drag on the content and moves it past the touch slop, so that
/// later moves are applied in full.
Future<TestGesture> _startContentDrag(
  WidgetTester tester, {
  bool up = false,
}) async {
  final content = find.descendant(
    of: find.byType(OverBottomSheet),
    matching: find.byType(Scrollable),
  );
  final gesture = await tester.startGesture(
    tester.getTopLeft(content) + const Offset(100, 60),
  );
  await gesture.moveBy(Offset(0, up ? -kTouchSlop - 1 : kTouchSlop + 1));
  await tester.pump();
  return gesture;
}
