import 'package:flutter/foundation.dart';

import 'liturgical_calendar.dart';

/// The figures of the Jesse Tree (I-04, DESIGN §3.24), in the order they are
/// hung on the tree: from Creation to the birth of Jesus. Each one has a
/// symbol (`ui/widgets/jesse_symbol.dart`), texts in `assets/data/jesse_tree/`
/// and a Bible passage (`jesse_<name>` in `assets/data/scripture/`).
enum JesseFigure {
  creation,
  adamAndEve,
  noah,
  abraham,
  isaac,
  jacob,
  josephOfEgypt,
  moses,
  passover,
  joshua,
  ruth,
  samuel,
  jesse,
  david,
  solomon,
  elijah,
  jonah,
  isaiah,
  jeremiah,
  daniel,
  // 17-24 December: the Gospels of the weekday Masses of late Advent.
  genealogy,
  joseph,
  zechariah,
  mary,
  elizabeth,
  magnificat,
  johnTheBaptist,
  jesus;

  /// Its key in the content and scripture files, and its address:
  /// `#/jesse-tree/adam-and-eve`.
  String get slug => name.replaceAllMapped(RegExp('[A-Z]'), (m) => '-${m[0]!.toLowerCase()}');

  static JesseFigure? fromSlug(String? slug) => values.where((f) => f.slug == slug).firstOrNull;
}

/// The figures from the First Sunday of Advent to 16 December: 20, for 14 to
/// 20 days depending on the year.
const List<JesseFigure> earlyFigures = [
  JesseFigure.creation,
  JesseFigure.adamAndEve,
  JesseFigure.noah,
  JesseFigure.abraham,
  JesseFigure.isaac,
  JesseFigure.jacob,
  JesseFigure.josephOfEgypt,
  JesseFigure.moses,
  JesseFigure.passover,
  JesseFigure.joshua,
  JesseFigure.ruth,
  JesseFigure.samuel,
  JesseFigure.jesse,
  JesseFigure.david,
  JesseFigure.solomon,
  JesseFigure.elijah,
  JesseFigure.jonah,
  JesseFigure.isaiah,
  JesseFigure.jeremiah,
  JesseFigure.daniel,
];

/// When Advent is short, these pairs share a day, the first pair first
/// (ADR-044). Each pair is two neighbours with one story.
const List<(JesseFigure, JesseFigure)> sharedDays = [
  (JesseFigure.moses, JesseFigure.passover),
  (JesseFigure.abraham, JesseFigure.isaac),
  (JesseFigure.creation, JesseFigure.adamAndEve),
  (JesseFigure.jeremiah, JesseFigure.daniel),
  (JesseFigure.elijah, JesseFigure.jonah),
  (JesseFigure.jacob, JesseFigure.josephOfEgypt),
];

/// One day of the Jesse Tree: its number in Advent and its figures (two on a
/// shared day).
@immutable
class JesseDay {
  const JesseDay({required this.number, required this.date, required this.figures});

  /// 1 on the First Sunday of Advent.
  final int number;
  final DateTime date;
  final List<JesseFigure> figures;

  /// Names the figures of the day: `noah`, `moses+passover`.
  String get key => keyOf(figures);

  static String keyOf(List<JesseFigure> figures) => figures.map((f) => f.slug).join('+');

  @override
  bool operator ==(Object other) =>
      other is JesseDay &&
      other.number == number &&
      other.date == date &&
      listEquals(other.figures, figures);

  @override
  int get hashCode => Object.hash(number, date, Object.hashAll(figures));

  @override
  String toString() => 'JesseDay($number ${date.toIso8601String()} $figures)';
}

/// The days of the Jesse Tree of the Advent that starts in [year]: one per
/// day from the First Sunday of Advent to 24 December (22 to 28 days).
List<JesseDay> jesseTreeDays(int year) {
  final first = firstSundayOfAdvent(year);
  DateTime date(int i) => DateTime(first.year, first.month, first.day + i);
  // Days before 17 December, and how many pairs must share a day to fit.
  final early = DateTime.utc(year, 12, 17).difference(first).inDays;
  final shared = sharedDays.take(earlyFigures.length - early).toSet();
  final groups = <List<JesseFigure>>[];
  for (final figure in earlyFigures) {
    if (groups.isNotEmpty && shared.contains((groups.last.last, figure))) {
      groups.last.add(figure);
    } else {
      groups.add([figure]);
    }
  }
  final late = JesseFigure.values.sublist(earlyFigures.length);
  return [
    for (final (i, figures) in [
      ...groups,
      for (final f in late) [f],
    ].indexed)
      JesseDay(number: i + 1, date: date(i), figures: List.unmodifiable(figures)),
  ];
}

/// Every way the figures can fall on a day: each one alone, and the pairs
/// that share a day in a short Advent.
List<List<JesseFigure>> get possibleJesseDays => [
  for (final f in JesseFigure.values) [f],
  for (final (a, b) in sharedDays) [a, b],
];

/// The Jesse Tree day of [date], or null outside Advent.
JesseDay? jesseTreeDay(DateTime date) {
  final day = DateTime(date.year, date.month, date.day);
  return jesseTreeDays(date.year).where((d) => d.date == day).firstOrNull;
}
