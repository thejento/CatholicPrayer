import 'package:crc/src/domain/mysteries.dart';
import 'package:crc/src/providers/saved_session_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/dpad.dart';
import '../helpers/test_app.dart';
import 'app_flow_test.dart' show pumpApp;

/// The TV remote reaches every control and never gets stuck (T-05, DESIGN §3.3).
void main() {
  const tv = Size(960, 540);

  String focused() => describe(FocusManager.instance.primaryFocus!);

  Future<void> press(WidgetTester tester, LogicalKeyboardKey key, [int times = 1]) async {
    for (var i = 0; i < times; i++) {
      await tester.sendKeyEvent(key);
      await tester.pumpAndSettle();
    }
  }

  const screens = [
    '/',
    '/settings',
    '/today',
    '/library',
    '/library/litany_of_loreto',
    '/library/hail_mary/about',
    '/pray',
    '/journal',
    '/chaplet/divine-mercy',
    '/learn',
    '/learn/rosary',
    '/jesse-tree',
    '/jesse-tree/noah',
    '/rosary/joyful',
    '/rosary/joyful/passage/1',
  ];
  for (final screen in screens) {
    testWidgets('on $screen the arrows reach every control and can always get back', (
      tester,
    ) async {
      tester.binding.platformDispatcher.defaultRouteNameTestValue = screen;
      addTearDown(tester.binding.platformDispatcher.clearDefaultRouteNameTestValue);
      await pumpApp(tester, TestApp(isTelevision: true), size: tv);
      final report = await exploreWithDpad(tester);
      expect(report.unreached, isEmpty, reason: '$report');
      expect(report.traps, isEmpty, reason: '$report');
      expect(report.hidden, isEmpty, reason: '$report');
      expect(
        report.lost.where((l) => !l.startsWith('<screen opened>')),
        isEmpty,
        reason: '$report',
      );
    });
  }

  testWidgets('the mystery picker: tiles, today\'s focused; Select starts that set', (
    tester,
  ) async {
    await pumpApp(tester, TestApp(isTelevision: true), size: tv); // a Monday: Joyful
    await press(tester, LogicalKeyboardKey.select); // Pray the Rosary
    expect(focused(), startsWith('set-joyful'));
    expect(find.text('Start'), findsNothing);

    // A grid: right past Joyful's ⓘ to Luminous, down to Glorious, left to
    // Sorrowful (past its ⓘ), up to Joyful, Learn more and the mode buttons.
    await press(tester, LogicalKeyboardKey.arrowRight);
    expect(focused(), 'learn-joyful');
    await press(tester, LogicalKeyboardKey.arrowRight);
    expect(focused(), startsWith('set-luminous'));
    await press(tester, LogicalKeyboardKey.arrowDown);
    expect(focused(), startsWith('set-glorious'));
    await press(tester, LogicalKeyboardKey.arrowLeft, 2);
    expect(focused(), startsWith('set-sorrowful'));
    await press(tester, LogicalKeyboardKey.arrowUp);
    expect(focused(), startsWith('set-joyful'));
    await press(tester, LogicalKeyboardKey.arrowUp);
    expect(focused(), 'learn-ways: Learn more');
    await press(tester, LogicalKeyboardKey.arrowUp);
    expect(focused(), startsWith('rosary-mode'));
    await press(tester, LogicalKeyboardKey.arrowDown, 3);
    expect(focused(), startsWith('set-sorrowful'));
    await press(tester, LogicalKeyboardKey.select);
    expect(find.text('Sorrowful Mysteries'), findsOneWidget);
    expect(find.textContaining('Step 1 of 80'), findsOneWidget);
  });

  testWidgets('each tile\'s ⓘ opens its Learn page', (tester) async {
    await pumpApp(tester, TestApp(isTelevision: true), size: tv);
    await press(tester, LogicalKeyboardKey.select);
    await press(tester, LogicalKeyboardKey.arrowRight);
    expect(focused(), 'learn-joyful');
    await press(tester, LogicalKeyboardKey.select);
    expect(find.text('The Joyful Mysteries'), findsOneWidget);
  });

  testWidgets('during the Rosary, up from Next reaches the voice; Select turns it on', (
    tester,
  ) async {
    final app = TestApp(isTelevision: true);
    await pumpApp(tester, app, size: tv);
    await press(tester, LogicalKeyboardKey.select);
    await press(tester, LogicalKeyboardKey.select); // Start
    expect(focused(), 'Next');

    for (var i = 0; i < 8 && focused() != 'voice-toggle'; i++) {
      await press(tester, LogicalKeyboardKey.arrowUp);
    }
    expect(focused(), 'voice-toggle');
    await press(tester, LogicalKeyboardKey.select);
    expect(app.settings.voiceEnabled, isTrue);

    // In the app bar, left/right move between its buttons, not through the steps.
    await press(tester, LogicalKeyboardKey.arrowLeft);
    var onBack = false;
    FocusManager.instance.primaryFocus!.context!.visitAncestorElements((e) {
      onBack = e.widget is BackButton;
      return !onBack;
    });
    expect(onBack, isTrue, reason: focused());
    expect(find.textContaining('Step 1 of 80'), findsOneWidget);
    await press(tester, LogicalKeyboardKey.arrowRight);
    expect(focused(), 'voice-toggle');

    // Down comes back to Next (the voice bar is below it); right moves on a step.
    for (var i = 0; i < 8 && focused() != 'Next'; i++) {
      await press(tester, LogicalKeyboardKey.arrowDown);
    }
    expect(focused(), 'Next');
    await press(tester, LogicalKeyboardKey.arrowRight);
    expect(find.textContaining('Step 2 of 80'), findsOneWidget);
  });

  testWidgets('Home in Advent with a Rosary in progress: every tile reachable', (tester) async {
    final app = TestApp(isTelevision: true, now: DateTime(2026, 12, 2, 9));
    await app.savedSession.save(const SavedSession(mysterySet: MysterySet.joyful, index: 3));
    await pumpApp(tester, app, size: tv);
    final report = await exploreWithDpad(tester);
    expect(report.reached.where((s) => s.startsWith('jesse-today')), hasLength(1));
    expect(report.reached.where((s) => s.startsWith('continue-rosary')), hasLength(1));
    expect(report.unreached, isEmpty, reason: '$report');
    expect(report.traps, isEmpty, reason: '$report');
    expect(report.hidden, isEmpty, reason: '$report');
  });

  testWidgets('Home with a Rosary in progress opens on Continue', (tester) async {
    final app = TestApp(isTelevision: true);
    await app.savedSession.save(const SavedSession(mysterySet: MysterySet.joyful, index: 3));
    await pumpApp(tester, app, size: tv);
    expect(focused(), startsWith('continue-rosary'));
  });
}
