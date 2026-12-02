import 'package:crc/src/domain/jesse_tree.dart';
import 'package:crc/src/domain/liturgical_calendar.dart';
import 'package:flutter_test/flutter_test.dart';

/// The Jesse Tree's calendar (I-04, DESIGN §3.24, ADR-044).
void main() {
  test('every Advent: one day from its First Sunday to 24 December, every figure once', () {
    for (var year = 2020; year <= 2060; year++) {
      final days = jesseTreeDays(year);
      final first = firstSundayOfAdvent(year);
      expect(days.first.date, DateTime(first.year, first.month, first.day), reason: '$year');
      expect(days.last.date, DateTime(year, 12, 24), reason: '$year');
      expect(days.length, inInclusiveRange(22, 28));
      for (final (i, day) in days.indexed) {
        expect(day.number, i + 1);
        expect(day.date, DateTime(first.year, first.month, first.day + i));
        expect(day.figures.length, inInclusiveRange(1, 2));
      }
      expect([for (final d in days) ...d.figures], JesseFigure.values, reason: '$year');
    }
  });

  test('17 to 24 December follow the Gospels of the weekday Masses', () {
    for (final year in [2022, 2023, 2026]) {
      final late = jesseTreeDays(year)
          .where((d) => d.date.month == 12 && d.date.day >= 17)
          .toList();
      expect(
        [for (final d in late) d.figures.single],
        [
          JesseFigure.genealogy,
          JesseFigure.joseph,
          JesseFigure.zechariah,
          JesseFigure.mary,
          JesseFigure.elizabeth,
          JesseFigure.magnificat,
          JesseFigure.johnTheBaptist,
          JesseFigure.jesus,
        ],
      );
      expect(late.first.date, DateTime(year, 12, 17));
    }
  });

  test('the longest Advent shares no day, the shortest shares all six pairs', () {
    // 2022: Christmas on a Sunday, Advent starts 27 November.
    final long = jesseTreeDays(2022);
    expect(long.length, 28);
    expect(long.every((d) => d.figures.length == 1), isTrue);
    // 2023: Christmas on a Monday, Advent starts 3 December.
    final short = jesseTreeDays(2023);
    expect(short.length, 22);
    expect([
      for (final d in short)
        if (d.figures.length == 2) (d.figures.first, d.figures.last),
    ], unorderedEquals(sharedDays));
  });

  test('2026: the first two pairs share a day', () {
    final days = jesseTreeDays(2026);
    expect(days.length, 26);
    expect(jesseTreeDay(DateTime(2026, 12, 2, 18)), days[3]);
    expect(days[3].figures, [JesseFigure.abraham, JesseFigure.isaac]);
    expect(days[3].key, 'abraham+isaac');
    expect(days[6].figures, [JesseFigure.moses, JesseFigure.passover]);
    expect(days[7].figures, [JesseFigure.joshua]);
    expect(days[7].date, DateTime(2026, 12, 6));
    expect(days[3].toString(), contains('abraham'));
    expect(jesseTreeDays(2026)[3].hashCode, days[3].hashCode);
  });

  test('no Jesse Tree outside Advent', () {
    expect(jesseTreeDay(DateTime(2026, 11, 28)), isNull);
    expect(jesseTreeDay(DateTime(2026, 11, 29))?.number, 1);
    expect(jesseTreeDay(DateTime(2026, 12, 24, 23, 59))?.figures, [JesseFigure.jesus]);
    expect(jesseTreeDay(DateTime(2026, 12, 25)), isNull);
    expect(jesseTreeDay(DateTime(2026, 6, 1)), isNull);
  });

  test('figures have stable addresses', () {
    expect(JesseFigure.adamAndEve.slug, 'adam-and-eve');
    expect(JesseFigure.johnTheBaptist.slug, 'john-the-baptist');
    for (final f in JesseFigure.values) {
      expect(JesseFigure.fromSlug(f.slug), f);
    }
    expect(JesseFigure.fromSlug('nobody'), isNull);
    expect(possibleJesseDays.length, JesseFigure.values.length + sharedDays.length);
  });
}
