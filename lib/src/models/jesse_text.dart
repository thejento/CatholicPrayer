import '../domain/jesse_tree.dart';
import 'learn_page.dart';
import 'localized_text.dart';

/// What the Jesse Tree says about one figure (DESIGN §3.24). The name and
/// reference are for display; the passage itself is in the scripture files.
class JesseFigureText {
  const JesseFigureText({
    required this.name,
    required this.reference,
    required this.reflection,
    required this.prayer,
  });

  final LocalizedText name;

  /// Where the passage is, e.g. "Genesis 1:1-5".
  final LocalizedText reference;

  /// A few sentences on the figure, the app's own writing.
  final LocalizedText reflection;

  /// A one-line prayer.
  final LocalizedText prayer;
}

/// The Jesse Tree: its introduction and its figures.
class JesseTreeText {
  const JesseTreeText({
    required this.title,
    required this.summary,
    required this.sections,
    required this.figures,
  });

  final LocalizedText title;

  /// One line, shown in lists.
  final LocalizedText summary;

  /// Where the name comes from, the custom, how to use it.
  final List<LearnSection> sections;
  final Map<JesseFigure, JesseFigureText> figures;

  JesseFigureText figure(JesseFigure figure) => figures[figure]!;
}
