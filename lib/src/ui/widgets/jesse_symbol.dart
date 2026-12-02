import 'package:flutter/material.dart';

import '../../domain/jesse_tree.dart';

/// One stroke or filled shape of a symbol, in SVG path syntax on a 48 × 48
/// grid.
typedef SymbolShape = ({String d, bool fill});

SymbolShape _line(String d) => (d: d, fill: false);
SymbolShape _solid(String d) => (d: d, fill: true);

/// The symbol hung on the Jesse Tree for each figure (DESIGN §3.24): simple
/// line drawings made for the app, in the theme's colours.
final Map<JesseFigure, List<SymbolShape>> jesseSymbols = {
  // The sun: light on the first day.
  JesseFigure.creation: [
    _line('M16 24a8 8 0 1 0 16 0a8 8 0 1 0 -16 0'),
    _line(
      'M24 4V10 M24 38V44 M4 24H10 M38 24H44 M9.9 9.9L14.1 14.1 M33.9 33.9L38.1 38.1 '
      'M9.9 38.1L14.1 33.9 M33.9 14.1L38.1 9.9',
    ),
  ],
  // The fruit of the tree, with its leaf.
  JesseFigure.adamAndEve: [
    _line(
      'M24 17C20 13 10 13 10 25C10 35 16 42 21 42C23 42 23 41 24 41C25 41 25 42 27 42'
      'C32 42 38 35 38 25C38 13 28 13 24 17Z',
    ),
    _line('M24 17C24 13 25 10 27 8'),
    _solid('M26 12C28 7 33 6 37 7C36 11 31 13 26 12Z'),
  ],
  // The ark on the waters.
  JesseFigure.noah: [
    _line('M5 29H43L37 38H11Z'),
    _line('M15 29V21H33V29 M13 21L24 14L35 21'),
    _solid('M21 23H27V27H21Z'),
    _line('M4 43c3 -2 5 -2 8 0s5 2 8 0s5 -2 8 0s5 2 8 0s5 -2 8 0'),
  ],
  // The stars of the sky: so many will your descendants be.
  JesseFigure.abraham: [
    _solid(
      'M24 5 L26 10.2 L31.6 10.5 L27.2 14.1 L28.7 19.5 L24 16.4 L19.3 19.5 L20.8 14.1 '
      'L16.4 10.5 L22 10.2Z',
    ),
    _line(
      'M12 26 L13.5 29.9 L17.7 30.1 L14.5 32.8 L15.5 36.9 L12 34.6 L8.5 36.9 L9.5 32.8 '
      'L6.3 30.1 L10.5 29.9Z',
    ),
    _line(
      'M36 27 L37.5 30.9 L41.7 31.1 L38.5 33.8 L39.5 37.9 L36 35.6 L32.5 37.9 L33.5 33.8 '
      'L30.3 31.1 L34.5 30.9Z',
    ),
  ],
  // The wood for the offering, stacked.
  JesseFigure.isaac: [
    _line(
      'M6 35a6 6 0 1 0 12 0a6 6 0 1 0 -12 0 M18 35a6 6 0 1 0 12 0a6 6 0 1 0 -12 0 M30 35a6 6 0 1 0 12 0a6 6 0 1 0 -12 0 '
      'M12 24.5a6 6 0 1 0 12 0a6 6 0 1 0 -12 0 M24 24.5a6 6 0 1 0 12 0a6 6 0 1 0 -12 0 M18 14a6 6 0 1 0 12 0a6 6 0 1 0 -12 0',
    ),
    _line(
      'M10 35a2 2 0 1 0 4 0a2 2 0 1 0 -4 0 M22 35a2 2 0 1 0 4 0a2 2 0 1 0 -4 0 M34 35a2 2 0 1 0 4 0a2 2 0 1 0 -4 0 M16 24.5a2 2 0 1 0 4 0a2 2 0 1 0 -4 0 M28 24.5a2 2 0 1 0 4 0a2 2 0 1 0 -4 0 M22 14a2 2 0 1 0 4 0a2 2 0 1 0 -4 0',
    ),
  ],
  // The ladder between earth and heaven.
  JesseFigure.jacob: [
    _line('M17 5L14 43 M31 5L34 43'),
    _line('M16.5 11H31.5 M16 18H32 M15.4 25H32.6 M14.9 32H33.1 M14.3 39H33.7'),
  ],
  // The coat of many colours.
  JesseFigure.josephOfEgypt: [
    _line('M17 8L8 14L11 22L15 20V42H33V20L37 22L40 14L31 8C29 11 19 11 17 8Z'),
    _line('M15 26H33 M15 32H33 M15 38H33'),
  ],
  // The tablets of the Law.
  JesseFigure.moses: [
    _line('M8 40V17a8 8 0 0 1 16 0V40Z M24 40V17a8 8 0 0 1 16 0V40'),
    _line('M12 22H20 M12 27H20 M12 32H20 M28 22H36 M28 27H36 M28 32H36'),
  ],
  // The door marked with the lamb's blood on its lintel and posts.
  JesseFigure.passover: [
    _solid('M10 8H38V13H10Z M10 13H15V42H10Z M33 13H38V42H33Z'),
    _line('M18 42V17H30V42'),
    _solid('M26 30a1.5 1.5 0 1 0 0.1 0Z'),
    _line('M6 42H42'),
  ],
  // The trumpet that brought down the walls.
  JesseFigure.joshua: [_line('M8 22H28L42 13V35L28 26H8Z'), _line('M4 20V28 M8 22V26 M18 22V26')],
  // A sheaf of wheat from the fields of Boaz.
  JesseFigure.ruth: [
    _line('M24 42L14 12 M24 42V8 M24 42L34 12 M18 33H30'),
    _solid(
      'M15.5 14.7 Q18.6 13 16.4 9.6 Q14 11 15.5 14.7Z M15.5 14.7 Q12.4 16.4 10.8 12.8 '
      'Q13.1 11.4 15.5 14.7Z M18 19.2 Q21.1 17.5 18.9 14.1 Q16.5 15.5 18 19.2Z '
      'M18 19.2 Q14.9 20.9 13.3 17.3 Q15.6 15.9 18 19.2Z M20.5 23.7 Q23.6 22 21.4 18.6 '
      'Q19 20 20.5 23.7Z M20.5 23.7 Q17.4 25.4 15.8 21.8 Q18.1 20.4 20.5 23.7Z '
      'M14 12 Q14.8 9.3 12.1 8.5 Q11.3 11.2 14 12Z M24 11.3 Q27.5 11.3 27.2 7.3 '
      'Q24.5 7.3 24 11.3Z M24 11.3 Q20.5 11.3 20.8 7.3 Q23.5 7.3 24 11.3Z '
      'M24 16.8 Q27.5 16.8 27.2 12.8 Q24.5 12.8 24 16.8Z M24 16.8 Q20.5 16.8 20.8 12.8 '
      'Q23.5 12.8 24 16.8Z M24 22.3 Q27.5 22.3 27.2 18.3 Q24.5 18.3 24 22.3Z '
      'M24 22.3 Q20.5 22.3 20.8 18.3 Q23.5 18.3 24 22.3Z M24 8 Q26 6 24 4 Q22 6 24 8Z '
      'M32.5 14.7 Q35.6 16.4 37.2 12.8 Q34.9 11.4 32.5 14.7Z M32.5 14.7 Q29.4 13 31.6 9.6 '
      'Q34 11 32.5 14.7Z M30 19.2 Q33.1 20.9 34.7 17.3 Q32.4 15.9 30 19.2Z '
      'M30 19.2 Q26.9 17.5 29.1 14.1 Q31.5 15.5 30 19.2Z M27.5 23.7 Q30.6 25.4 32.2 21.8 '
      'Q29.9 20.4 27.5 23.7Z M27.5 23.7 Q24.4 22 26.6 18.6 Q29 20 27.5 23.7Z '
      'M34 12 Q36.7 11.2 35.9 8.5 Q33.2 9.3 34 12Z',
    ),
  ],
  // The lamp of the temple, where the boy heard his name.
  JesseFigure.samuel: [
    _line('M10 30C10 36 18 38 26 36L38 30L26 28C20 26 12 26 10 30Z'),
    _line('M10 30C5 30 5 24 10 25 M19 37L17 42H29L27 36'),
    _solid('M38 26C35 21 37 17 40 13C42 18 43 22 38 26Z'),
  ],
  // The stump of Jesse, with its new shoot.
  JesseFigure.jesse: [
    _line('M12 42L15 27H33L36 42Z M15 27C15 24 33 24 33 27 M6 44L12 42 M42 44L36 42'),
    _line('M20 33L21 39 M28 31L27 38 M24 26C24 19 22 15 24 8'),
    _solid('M24 17C27 13 31 13 34 14C32 17 28 18 24 17Z M24 12C21 9 17 9 14 10C16 13 20 13 24 12Z'),
  ],
  // The harp of the shepherd king.
  JesseFigure.david: [
    _line('M12 6V42 M12 8L38 18L14 42'),
    _line('M17 10.9V38 M22 12.8V33 M27 14.8V28 M32 16.7V23'),
  ],
  // The Temple in Jerusalem.
  JesseFigure.solomon: [
    _line('M6 18L24 7L42 18Z M6 18H42V22H6Z M4 38H44V42H4Z'),
    _line('M11 22V38 M19 22V38 M29 22V38 M37 22V38'),
  ],
  // The fire on the altar.
  JesseFigure.elijah: [
    _line('M10 32H38V42H10Z M10 37H38 M18 32V37 M30 32V37 M24 37V42'),
    _solid(
      'M24 30C16 28 15 20 20 14C20 18 22 20 24 20C23 14 26 9 30 6C30 12 34 16 34 22'
      'C34 27 30 30 24 30Z',
    ),
  ],
  // The great fish.
  JesseFigure.jonah: [
    _line('M6 24C14 12 30 12 36 24C30 36 14 36 6 24Z M36 24L44 15V33Z'),
    _line('M18 17C21 21 21 27 18 31'),
    _solid('M13 22a1.6 1.6 0 1 0 0.1 0Z'),
  ],
  // The scroll of the prophet.
  JesseFigure.isaiah: [
    _line('M6 11a3 3 0 0 1 6 0V37a3 3 0 0 1 -6 0Z M36 11a3 3 0 0 1 6 0V37a3 3 0 0 1 -6 0Z'),
    _line('M12 12H36 M12 36H36 M16 18H32 M16 23H32 M16 28H28'),
  ],
  // The potter's jar: God can shape the clay anew.
  JesseFigure.jeremiah: [
    _line('M18 7H30 M20 7V12C12 16 10 24 12 32C14 41 34 41 36 32C38 24 36 16 28 12V7'),
    _line('M14 17C8 17 8 25 12 27 M34 17C40 17 40 25 36 27 M14 24H34'),
  ],
  // The lion.
  JesseFigure.daniel: [
    _line(
      'M24 7 Q30 1.8 32.5 9.3 Q40.3 7.7 38.7 15.5 Q46.2 18 41 24 Q46.2 30 38.7 32.5 '
      'Q40.3 40.3 32.5 38.7 Q30 46.2 24 41 Q18 46.2 15.5 38.7 Q7.7 40.3 9.3 32.5 '
      'Q1.8 30 7 24 Q1.8 18 9.3 15.5 Q7.7 7.7 15.5 9.3 Q18 1.8 24 7Z',
    ),
    _line('M14 24a10 10 0 1 0 20 0a10 10 0 1 0 -20 0 M21 29Q24 32 27 29'),
    _solid('M19.5 21a1.5 1.5 0 1 0 0.1 0Z M28.5 21a1.5 1.5 0 1 0 0.1 0Z M22 25H26L24 28Z'),
  ],
  // The family tree of Jesus.
  JesseFigure.genealogy: [
    _line(
      'M24 6C30 6 34 10 34 14C39 15 41 20 38 24C38 29 33 31 28 29C26 31 22 31 20 29'
      'C15 31 10 29 10 24C7 20 9 15 14 14C14 10 18 6 24 6Z',
    ),
    _line('M21 42L22.5 29 M27 42L25.5 29 M24 24L19 18 M24 22L29 16 M17 42H31'),
    _solid(
      'M17 21a1.6 1.6 0 1 0 0.1 0Z M30 14a1.6 1.6 0 1 0 0.1 0Z M33 23a1.6 1.6 0 1 0 0.1 0Z '
      'M15 13a1.6 1.6 0 1 0 0.1 0Z',
    ),
  ],
  // The carpenter's square and hammer.
  JesseFigure.joseph: [
    _line('M8 12V40H36V34H14V12Z'),
    _solid('M30 5L39 14L36 17L27 8Z'),
    _line('M32 13L20 25'),
  ],
  // The censer of the Temple.
  JesseFigure.zechariah: [
    _line('M14 27H34C34 34 30 38 24 38C18 38 14 34 14 27Z M16 27C16 21 32 21 32 27'),
    _line('M15 26L24 8L33 26 M24 8V21 M20 38L18 42H30L28 38'),
    _solid('M24 5a2 2 0 1 0 0.1 0Z'),
  ],
  // The lily.
  JesseFigure.mary: [
    _line('M24 44V24'),
    _line(
      'M24 24C20 18 20 10 24 6C28 10 28 18 24 24Z M24 24C18 24 12 20 10 14C16 14 22 18 24 24Z '
      'M24 24C30 24 36 20 38 14C32 14 26 18 24 24Z',
    ),
    _solid(
      'M24 37C20 33 16 33 13 34C16 38 20 39 24 37Z M24 33C28 29 32 29 35 30C32 34 28 35 24 33Z',
    ),
  ],
  // The house in the hill country of Judah.
  JesseFigure.elizabeth: [
    _line('M3 40C7 33 11 32 14 34 M34 34C37 32 41 33 45 40'),
    _line('M14 41V22L24 12L34 22V41Z M11 24L24 11L37 24'),
    _solid('M21 41V31H27V41Z'),
    _line('M4 41H44'),
  ],
  // The song.
  JesseFigure.magnificat: [
    _solid(
      'M10 36a4.5 3.2 -20 1 0 9 0a4.5 3.2 -20 1 0 -9 0Z '
      'M28 32a4.5 3.2 -20 1 0 9 0a4.5 3.2 -20 1 0 -9 0Z M18.5 12L36.5 8V13L18.5 17Z',
    ),
    _line('M18.5 35V13 M36.5 31V9'),
  ],
  // The shell of baptism.
  JesseFigure.johnTheBaptist: [
    _line('M24 40L8 18C14 8 34 8 40 18Z'),
    _line('M24 40L13 13 M24 40L18.5 10 M24 40L24 9 M24 40L29.5 10 M24 40L35 13'),
    _line('M20 40H28L26 44H22Z'),
  ],
  // The star of Bethlehem.
  JesseFigure.jesus: [
    _solid(
      'M24 4 L26.7 17.5 L38.1 9.9 L30.5 21.3 L44 24 L30.5 26.7 L38.1 38.1 L26.7 30.5 '
      'L24 44 L21.3 30.5 L9.9 38.1 L17.5 26.7 L4 24 L17.5 21.3 L9.9 9.9 L21.3 17.5Z',
    ),
  ],
};

/// [figure]'s symbol in a round medallion, [size] wide. Silent for screen
/// readers: the figure's name is always shown or read next to it.
class JesseSymbol extends StatelessWidget {
  const JesseSymbol({super.key, required this.figure, this.size = 56, this.dimmed = false});

  final JesseFigure figure;
  final double size;

  /// A day still to come: an empty medallion.
  final bool dimmed;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: dimmed ? null : scheme.primaryContainer,
          border: Border.all(color: dimmed ? scheme.outlineVariant : scheme.primary, width: 2),
        ),
        padding: EdgeInsets.all(size * 0.16),
        child: dimmed
            ? null
            : CustomPaint(painter: JesseSymbolPainter(figure, scheme.onPrimaryContainer)),
      ),
    );
  }
}

/// Paints [figure]'s symbol, scaled to fit, in [color].
class JesseSymbolPainter extends CustomPainter {
  JesseSymbolPainter(this.figure, this.color);

  final JesseFigure figure;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.shortestSide / 48;
    canvas
      ..save()
      ..translate((size.width - 48 * scale) / 2, (size.height - 48 * scale) / 2)
      ..scale(scale);
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final fill = Paint()..color = color;
    for (final shape in jesseSymbols[figure]!) {
      canvas.drawPath(parseSvgPath(shape.d), shape.fill ? fill : stroke);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(JesseSymbolPainter old) => old.figure != figure || old.color != color;
}

/// A [Path] from SVG path data: the commands M L H V C S Q A Z, absolute
/// (upper case) or relative (lower case).
Path parseSvgPath(String d) {
  final tokens = RegExp(r'[A-Za-z]|-?(?:\d+\.?\d*|\.\d+)').allMatches(d).map((m) => m[0]!).toList();
  final path = Path();
  var i = 0;
  var command = '';
  var x = 0.0, y = 0.0, startX = 0.0, startY = 0.0;
  // Second control point of the last cubic, for S.
  double? lastCx, lastCy;
  double next() => double.parse(tokens[i++]);
  while (i < tokens.length) {
    if (RegExp('[A-Za-z]').hasMatch(tokens[i])) command = tokens[i++];
    final relative = command == command.toLowerCase();
    final dx = relative ? x : 0.0, dy = relative ? y : 0.0;
    double? cx, cy;
    switch (command.toUpperCase()) {
      case 'M':
        x = dx + next();
        y = dy + next();
        path.moveTo(x, y);
        (startX, startY) = (x, y);
        // Further pairs after a move are lines.
        command = relative ? 'l' : 'L';
      case 'L':
        x = dx + next();
        y = dy + next();
        path.lineTo(x, y);
      case 'H':
        x = dx + next();
        path.lineTo(x, y);
      case 'V':
        y = dy + next();
        path.lineTo(x, y);
      case 'C':
        final (x1, y1, x2, y2) = (dx + next(), dy + next(), dx + next(), dy + next());
        x = dx + next();
        y = dy + next();
        path.cubicTo(x1, y1, x2, y2, x, y);
        (cx, cy) = (x2, y2);
      case 'S':
        final x1 = lastCx == null ? x : 2 * x - lastCx;
        final y1 = lastCy == null ? y : 2 * y - lastCy;
        final (x2, y2) = (dx + next(), dy + next());
        x = dx + next();
        y = dy + next();
        path.cubicTo(x1, y1, x2, y2, x, y);
        (cx, cy) = (x2, y2);
      case 'Q':
        final (x1, y1) = (dx + next(), dy + next());
        x = dx + next();
        y = dy + next();
        path.quadraticBezierTo(x1, y1, x, y);
      case 'A':
        final (rx, ry, rotation) = (next(), next(), next());
        final (large, sweep) = (next() != 0, next() != 0);
        x = dx + next();
        y = dy + next();
        path.arcToPoint(
          Offset(x, y),
          radius: Radius.elliptical(rx, ry),
          rotation: rotation,
          largeArc: large,
          clockwise: sweep,
        );
      case 'Z':
        path.close();
        (x, y) = (startX, startY);
      default:
        throw FormatException('Unsupported path command "$command"', d);
    }
    (lastCx, lastCy) = (cx, cy);
  }
  return path;
}
