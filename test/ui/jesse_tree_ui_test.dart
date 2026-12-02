import 'package:crc/src/domain/jesse_tree.dart';
import 'package:crc/src/ui/widgets/jesse_symbol.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/test_app.dart';
import 'app_flow_test.dart' show pumpApp;
import 'routing_test.dart' show address, openAt;

/// The Jesse Tree (I-04, DESIGN §3.24).
void main() {
  const size = Size(400, 4000);

  /// Wednesday 2 December 2026, the fourth day: Abraham and Isaac.
  final advent = DateTime(2026, 12, 2, 9);

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  testWidgets('during Advent, Home shows today\'s figures and opens the first', (tester) async {
    await pumpApp(tester, TestApp(now: advent), size: size);
    expect(find.text('Today on the Jesse Tree'), findsOneWidget);
    expect(find.text('Day 4 · Abraham and Isaac'), findsOneWidget);

    await tap(tester, find.byKey(const Key('jesse-today')));
    expect(find.byKey(const Key('jesse-figure-name')), findsOneWidget);
    expect(find.text('Abraham'), findsOneWidget);
    expect(find.text('Day 4 · Wednesday, December 2'), findsOneWidget);
    expect(find.text('Reading · Genesis 15:1-6'), findsOneWidget);
    final passage = tester.widget<Text>(find.byKey(const Key('jesse-passage'))).textSpan!;
    expect(passage.toPlainText(), contains('the word of the Lord came to Abram'));
    expect(
      find.text('God of Abraham, give me a faith that trusts you even when I cannot see the way.'),
      findsOneWidget,
    );

    // Next goes to Isaac, on the same day, and stops there: the tree fills up day by day.
    await tap(tester, find.byKey(const Key('jesse-next')));
    expect(find.text('Isaac'), findsOneWidget);
    expect(find.byKey(const Key('jesse-next')), findsNothing);
    await tap(tester, find.byKey(const Key('jesse-previous')));
    expect(find.text('Abraham'), findsOneWidget);
  });

  testWidgets('outside Advent, Home has no Jesse Tree card', (tester) async {
    await pumpApp(tester, TestApp(), size: size);
    expect(find.byKey(const Key('jesse-today')), findsNothing);
  });

  testWidgets('the tree shows the days so far and keeps the rest for later', (tester) async {
    await pumpApp(tester, TestApp(now: advent), size: size);
    await tap(tester, find.byKey(const Key('jesse-today')));
    await tap(tester, find.byKey(const Key('jesse-whole-tree')));

    expect(find.text('Day 4 of 26'), findsOneWidget);
    expect(find.text('Noah'), findsOneWidget);
    expect(find.text('Day 3 · December 1'), findsOneWidget);
    // Day 5 is still to come: its date, but not its figure.
    expect(find.text('Jacob'), findsNothing);
    expect(find.text('Day 5 · December 3'), findsOneWidget);
    await tester.tap(find.text('Day 5 · December 3'));
    await tester.pumpAndSettle();
    expect(find.text('Day 4 of 26'), findsOneWidget, reason: 'a future day does not open');

    await tap(tester, find.text('Noah'));
    expect(find.byKey(const Key('jesse-figure-name')), findsOneWidget);
    expect(find.text('Reading · Genesis 9:8-13'), findsOneWidget);
    expect(find.byKey(const Key('jesse-next')), findsOneWidget);
  });

  testWidgets('screen readers hear the day, and that a coming day is not open yet', (tester) async {
    final handle = tester.ensureSemantics();
    await pumpApp(tester, TestApp(now: advent), size: size);
    await tap(tester, find.byKey(const Key('jesse-today')));
    await tap(tester, find.byKey(const Key('jesse-whole-tree')));
    expect(
      find.semantics.byLabel('Day 3 · December 1, Noah').evaluate().single,
      isSemantics(isButton: true, hasTapAction: true),
    );
    expect(
      find.semantics.byLabel('Day 5 · December 3, still to come').evaluate().single,
      isNot(isSemantics(isButton: true)),
    );
    handle.dispose();
  });

  testWidgets('outside Advent, Learn opens the whole tree, every figure open', (tester) async {
    await pumpApp(tester, TestApp(), size: size);
    await tap(tester, find.byKey(const Key('open-learn')));
    expect(find.text('Through the Church year'), findsOneWidget);
    await tap(tester, find.byKey(const Key('topic-jesse-tree')));
    expect(find.text('The Jesse Tree'), findsOneWidget);
    expect(find.byKey(const Key('jesse-day-of')), findsNothing);
    for (final name in ['Creation', 'Ruth', 'Jesse', 'John the Baptist', 'Jesus']) {
      expect(find.text(name), findsOneWidget, reason: name);
    }
    expect(find.text('Where the name comes from'), findsOneWidget);

    await tap(tester, find.text('Jesus'));
    expect(find.text('Reading · Luke 1:76-79'), findsOneWidget);
    expect(find.byKey(const Key('jesse-next')), findsNothing, reason: 'the last figure');
    await tap(tester, find.byKey(const Key('jesse-previous')));
    expect(find.text('John the Baptist'), findsOneWidget);
    expect(find.byKey(const Key('jesse-next')), findsOneWidget);
  });

  testWidgets('in Spanish, the Old Testament reading credits its translation', (tester) async {
    await pumpApp(
      tester,
      TestApp(now: advent, locale: const Locale('es')),
      size: size,
    );
    expect(find.text('Hoy en el árbol de Jesé'), findsOneWidget);
    expect(find.text('Día 4 · Abraham e Isaac'), findsNothing);
    expect(find.text('Día 4 · Abraham y Isaac'), findsOneWidget);
    await tap(tester, find.byKey(const Key('jesse-today')));
    expect(find.text('Lectura · Génesis 15,1-6'), findsOneWidget);
    expect(find.textContaining('libre para el mundo'), findsOneWidget);
  });

  testWidgets('during Advent the daily reminder names the day\'s figures', (tester) async {
    final app = TestApp(now: DateTime(2026, 11, 30, 9), isAndroid: true);
    await pumpApp(tester, app);
    await app.reminder.setEnabled(true);
    final bodies = {
      for (final r in app.reminders.scheduled) DateTime(r.at.year, r.at.month, r.at.day): r.body,
    };
    expect(
      bodies[DateTime(2026, 11, 30)],
      'Today: the Joyful Mysteries. On the Jesse Tree: Adam and Eve.',
    );
    expect(
      bodies[DateTime(2026, 12, 2)],
      'Today: the Glorious Mysteries. On the Jesse Tree: Abraham and Isaac.',
    );
    expect(
      bodies[DateTime(2026, 12, 24)],
      'Today: the Luminous Mysteries. On the Jesse Tree: Jesus.',
    );
    expect(bodies[DateTime(2026, 12, 26)], 'Today: the Joyful Mysteries.');
  });

  test('every figure has a symbol, and the path parser reads every command', () {
    for (final f in JesseFigure.values) {
      expect(jesseSymbols[f], isNotEmpty, reason: f.slug);
      for (final shape in jesseSymbols[f]!) {
        final bounds = parseSvgPath(shape.d).getBounds();
        expect(bounds.left, greaterThanOrEqualTo(0), reason: f.slug);
        expect(bounds.right, lessThanOrEqualTo(48), reason: f.slug);
        expect(bounds.bottom, lessThanOrEqualTo(48), reason: f.slug);
      }
    }
    final path = parseSvgPath('M0 0 l10 0 h5 v5 H0 V10 c1 1 2 2 3 3 s4 4 5 5 S1 1 2 2 q1 1 2 2 z');
    final bounds = path.getBounds();
    expect([bounds.left, bounds.top, bounds.right], [0, 0, 15]);
    expect(bounds.bottom, greaterThanOrEqualTo(18));
    expect(() => parseSvgPath('M0 0 T1 1'), throwsFormatException);
  });

  testWidgets('a symbol repaints only when it changes', (tester) async {
    final a = JesseSymbolPainter(JesseFigure.noah, Colors.black);
    expect(a.shouldRepaint(JesseSymbolPainter(JesseFigure.noah, Colors.black)), isFalse);
    expect(a.shouldRepaint(JesseSymbolPainter(JesseFigure.noah, Colors.white)), isTrue);
    expect(a.shouldRepaint(JesseSymbolPainter(JesseFigure.ruth, Colors.black)), isTrue);
  });

  testWidgets('a link opens a figure', (tester) async {
    await openAt(tester, TestApp(), '/jesse-tree/noah');
    expect(find.text('Noah'), findsOneWidget);
    expect(find.text('Reading · Genesis 9:8-13'), findsOneWidget);
  });

  testWidgets('an unknown figure address opens the tree', (tester) async {
    await openAt(tester, TestApp(), '/jesse-tree/nobody');
    expect(address(tester), '/jesse-tree');
    expect(find.byKey(const Key('jesse-figure-name')), findsNothing);
  });
}
