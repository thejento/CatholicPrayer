@Tags(['golden'])
library;

import 'package:crc/src/domain/rosary_sequence.dart';
import 'package:crc/src/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/test_app.dart';
import '../ui/app_flow_test.dart' show pumpApp, startRosary;

/// Regenerate after an intentional UI change with:
///   flutter test --update-goldens test/goldens
void main() {
  const formFactors = {
    'phone': (Size(400, 800), false),
    'tablet': (Size(1024, 768), false),
    'tv': (Size(960, 540), true),
  };

  for (final theme in AppThemeMode.values) {
    for (final MapEntry(key: name, value: (size, tv)) in formFactors.entries) {
      testWidgets('home · ${theme.name} · $name', (tester) async {
        final app = TestApp(isTelevision: tv);
        await app.themeManager.setMode(theme);
        await pumpApp(tester, app, size: size);
        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile('goldens/home_${theme.name}_$name.png'),
        );
      });

      testWidgets('rosary · ${theme.name} · $name', (tester) async {
        final app = TestApp(isTelevision: tv);
        await app.themeManager.setMode(theme);
        await pumpApp(tester, app, size: size);
        await startRosary(tester);
        // Fourth Hail Mary of the first decade.
        for (var i = 0; i < 12; i++) {
          await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
        }
        await tester.pumpAndSettle();
        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile('goldens/rosary_${theme.name}_$name.png'),
        );
      });

      testWidgets('picker · ${theme.name} · $name', (tester) async {
        final app = TestApp(isTelevision: tv);
        await app.themeManager.setMode(theme);
        await pumpApp(tester, app, size: size);
        await tester.tap(find.text('Pray the Rosary'));
        await tester.pumpAndSettle();
        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile('goldens/picker_${theme.name}_$name.png'),
        );
      });

      testWidgets('mysteries only · ${theme.name} · $name', (tester) async {
        final app = TestApp(isTelevision: tv);
        await app.themeManager.setMode(theme);
        await app.settings.setRosaryMode(RosaryMode.mysteriesOnly);
        await pumpApp(tester, app, size: size);
        await tester.tap(find.text('Pray the Rosary'));
        await tester.pumpAndSettle();
        // On TV the picker's tiles start the Rosary themselves (T-05).
        await tester.tap(tv ? find.byKey(const Key('set-joyful')) : find.text('Start'));
        await tester.pumpAndSettle();
        // The third mystery: two decades done, the third highlighted.
        for (var i = 0; i < 3; i++) {
          await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
        }
        await tester.pumpAndSettle();
        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile('goldens/mysteries_only_${theme.name}_$name.png'),
        );
      });

      // 2 December 2026: Abraham and Isaac share the fourth day (I-04).
      testWidgets('jesse tree · ${theme.name} · $name', (tester) async {
        final app = TestApp(isTelevision: tv, now: DateTime(2026, 12, 2, 9));
        await app.themeManager.setMode(theme);
        await pumpApp(tester, app, size: size);
        await tester.tap(find.byKey(const Key('jesse-today')));
        await tester.pumpAndSettle();
        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile('goldens/jesse_figure_${theme.name}_$name.png'),
        );
        final wholeTree = find.byKey(const Key('jesse-whole-tree'));
        await tester.scrollUntilVisible(wholeTree, 200, scrollable: find.byType(Scrollable).last);
        await tester.pumpAndSettle();
        await tester.tap(wholeTree);
        await tester.pumpAndSettle();
        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile('goldens/jesse_tree_${theme.name}_$name.png'),
        );
      });
    }
  }
}
