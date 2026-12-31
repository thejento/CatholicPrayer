import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../data/content_repository.dart';
import '../../data/device_profile.dart';
import '../../data/scripture_repository.dart';
import '../../domain/clock.dart';
import '../../domain/jesse_tree.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../routes.dart';
import '../step_text.dart';
import '../tv_navigation.dart';
import '../widgets/jesse_symbol.dart';

/// The names of the figures of [day]: "Noah", or "Moses and The Passover lamb"
/// on a shared day.
String jesseDayNames(AppLocalizations l10n, ContentRepository content, JesseDay day, String lang) {
  final names = [for (final f in day.figures) content.jesseTree.figure(f).name.of(lang)];
  return names.length == 1 ? names.first : l10n.jesseFigurePair(names.first, names.last);
}

/// The day [figure] falls on this Advent, if [now] is in Advent.
JesseDay? _dayOf(JesseFigure figure, DateTime now) {
  if (jesseTreeDay(now) == null) return null;
  return jesseTreeDays(now.year).firstWhere((d) => d.figures.contains(figure));
}

/// The Jesse Tree (I-04, DESIGN §3.24): today's figure during Advent, the
/// tree so far, and what the custom is.
class JesseTreeScreen extends StatefulWidget {
  const JesseTreeScreen({super.key});

  @override
  State<JesseTreeScreen> createState() => _JesseTreeScreenState();
}

class _JesseTreeScreenState extends State<JesseTreeScreen> {
  final _todayKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    // Bring today's place on the tree into view.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final today = _todayKey.currentContext;
      if (today != null && mounted) {
        Scrollable.ensureVisible(today, alignment: 0.3);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final lang = contentLanguage(context);
    final content = context.read<ContentRepository>();
    final tree = content.jesseTree;
    final now = context.read<Clock>().now();
    final today = jesseTreeDay(now);
    final days = today == null ? null : jesseTreeDays(now.year);
    final dateFormat = DateFormat.MMMMd(l10n.localeName);

    Widget row(JesseFigure figure, {JesseDay? day}) {
      final name = tree.figure(figure).name.of(lang);
      final future = day != null && day.number > today!.number;
      final isToday = day != null && day.number == today!.number;
      final when = day == null
          ? null
          : '${l10n.jesseDay(day.number)} · ${dateFormat.format(day.date)}';
      return _TreeRow(
        key: isToday && figure == day.figures.first ? _todayKey : Key('jesse-row-${figure.slug}'),
        figure: figure,
        title: future ? when! : name,
        subtitle: future ? null : when,
        highlighted: isToday,
        semanticLabel: [?when, future ? l10n.jesseNotYet : name].join(', '),
        onTap: future ? null : () => context.push(Routes.jesseFigure(figure)),
        // Today's figure, or the first one outside Advent (TV remotes).
        autofocus: isToday ? figure == day.figures.first : day == null && figure.index == 0,
      );
    }

    return Scaffold(
      appBar: AppBar(title: Text(tree.title.of(lang))),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: ListView(
            padding: const EdgeInsets.symmetric(vertical: 16),
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Text(
                  tree.summary.of(lang),
                  style: theme.textTheme.titleMedium?.copyWith(fontStyle: FontStyle.italic),
                ),
              ),
              if (today != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                  child: Text(
                    l10n.jesseDayOf(today.number, days!.length),
                    key: const Key('jesse-day-of'),
                    style: theme.textTheme.titleSmall?.copyWith(color: theme.colorScheme.primary),
                  ),
                ),
              const SizedBox(height: 12),
              if (days != null)
                for (final day in days)
                  for (final figure in day.figures) row(figure, day: day)
              else
                for (final figure in JesseFigure.values) row(figure),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 24, 20, 0),
                child: Semantics(
                  header: true,
                  child: Text(l10n.jesseAbout, style: theme.textTheme.titleLarge),
                ),
              ),
              for (final section in tree.sections)
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                  // On TV the D-pad reads on past the last figure (T-05).
                  child: TvReadable(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Semantics(
                          header: true,
                          child: Text(
                            section.heading.of(lang),
                            style: theme.textTheme.titleMedium?.copyWith(
                              color: theme.colorScheme.primary,
                            ),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          section.text.of(lang),
                          style: theme.textTheme.bodyLarge?.copyWith(height: 1.5),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// One figure on the tree: its medallion on the trunk, its name and day.
class _TreeRow extends StatelessWidget {
  const _TreeRow({
    super.key,
    required this.figure,
    required this.title,
    required this.semanticLabel,
    this.subtitle,
    this.onTap,
    this.highlighted = false,
    this.autofocus = false,
  });

  final JesseFigure figure;
  final String title;
  final String? subtitle;
  final String semanticLabel;

  /// Null for a day still to come.
  final VoidCallback? onTap;
  final bool highlighted;
  final bool autofocus;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Semantics(
      button: onTap != null,
      label: semanticLabel,
      onTap: onTap,
      excludeSemantics: true,
      child: Material(
        color: highlighted ? scheme.secondaryContainer : Colors.transparent,
        child: InkWell(
          autofocus: autofocus,
          onTap: onTap,
          child: IntrinsicHeight(
            child: Row(
              children: [
                SizedBox(
                  width: 88,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      // The trunk, from one medallion to the next.
                      Positioned(
                        top: 0,
                        bottom: 0,
                        child: Container(width: 4, color: scheme.outlineVariant),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        child: JesseSymbol(figure: figure, size: 56, dimmed: onTap == null),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(4, 8, 16, 8),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: onTap == null
                              ? theme.textTheme.bodyLarge?.copyWith(color: scheme.onSurfaceVariant)
                              : theme.textTheme.titleMedium,
                        ),
                        if (subtitle != null)
                          Text(
                            subtitle!,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                if (onTap != null)
                  Padding(
                    padding: const EdgeInsetsDirectional.only(end: 16),
                    child: Icon(Icons.chevron_right, color: scheme.onSurfaceVariant),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// One figure of the Jesse Tree: its symbol, what it means, the reading and a
/// short prayer.
class JesseFigureScreen extends StatelessWidget {
  const JesseFigureScreen({super.key, required this.figure});

  final JesseFigure figure;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final lang = contentLanguage(context);
    final tree = context.read<ContentRepository>().jesseTree;
    final text = tree.figure(figure);
    final passage = context.read<ScriptureRepository>().jessePassage(figure, lang)!;
    final now = context.read<Clock>().now();
    final day = _dayOf(figure, now);
    // On TV the D-pad moves from block to block, scrolling as it goes.
    final tv = context.read<DeviceProfile>().isTelevision;
    final index = figure.index;
    final previous = index > 0 ? JesseFigure.values[index - 1] : null;
    final next = index < JesseFigure.values.length - 1 ? JesseFigure.values[index + 1] : null;
    // During Advent, Next stops at today's figure: the tree fills up day by day.
    final nextOpen = next != null && (day == null || _dayOf(next, now)!.date.isBefore(now));
    final heading = theme.textTheme.titleMedium?.copyWith(color: theme.colorScheme.primary);

    Widget block(int i, List<Widget> children) => Focus(
      autofocus: tv && i == 0,
      canRequestFocus: tv,
      child: Builder(
        builder: (context) => Container(
          margin: const EdgeInsets.only(top: 16),
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: Focus.of(context).hasFocus ? theme.colorScheme.secondaryContainer : null,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: children),
        ),
      ),
    );

    return Scaffold(
      appBar: AppBar(title: Text(tree.title.of(lang))),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Center(child: JesseSymbol(figure: figure, size: 120)),
              const SizedBox(height: 16),
              Semantics(
                header: true,
                child: Text(
                  text.name.of(lang),
                  key: const Key('jesse-figure-name'),
                  textAlign: TextAlign.center,
                  style: theme.textTheme.headlineMedium,
                ),
              ),
              if (day != null)
                Text(
                  '${l10n.jesseDay(day.number)} · '
                  '${DateFormat.MMMMEEEEd(l10n.localeName).format(day.date)}',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              block(0, [
                Text(
                  text.reflection.of(lang),
                  style: theme.textTheme.bodyLarge?.copyWith(height: 1.5),
                ),
              ]),
              block(1, [
                Semantics(
                  header: true,
                  child: Text('${l10n.jesseReading} · ${text.reference.of(lang)}', style: heading),
                ),
                const SizedBox(height: 8),
                Text.rich(
                  key: const Key('jesse-passage'),
                  TextSpan(
                    children: [
                      for (final verse in passage.verses) ...[
                        TextSpan(
                          text: '${verse.number} ',
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: theme.colorScheme.primary,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        TextSpan(text: '${verse.text} '),
                      ],
                    ],
                  ),
                  style: theme.textTheme.titleMedium?.copyWith(height: 1.6),
                ),
                const SizedBox(height: 8),
                Text(passage.source, style: theme.textTheme.bodySmall),
              ]),
              block(2, [
                Semantics(header: true, child: Text(l10n.jessePrayer, style: heading)),
                const SizedBox(height: 8),
                Text(
                  text.prayer.of(lang),
                  key: const Key('jesse-prayer'),
                  style: theme.textTheme.titleLarge?.copyWith(fontStyle: FontStyle.italic),
                ),
              ]),
              const SizedBox(height: 24),
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                spacing: 12,
                runSpacing: 12,
                children: [
                  if (previous != null)
                    OutlinedButton.icon(
                      key: const Key('jesse-previous'),
                      icon: const Icon(Icons.chevron_left),
                      label: Text(l10n.jessePrevious),
                      onPressed: () => context.pushReplacement(Routes.jesseFigure(previous)),
                    ),
                  OutlinedButton(
                    key: const Key('jesse-whole-tree'),
                    onPressed: () => context.go(Routes.jesseTree),
                    child: Text(l10n.jesseWholeTree),
                  ),
                  if (nextOpen)
                    OutlinedButton.icon(
                      key: const Key('jesse-next'),
                      icon: const Icon(Icons.chevron_right),
                      label: Text(l10n.jesseNext),
                      onPressed: () => context.pushReplacement(Routes.jesseFigure(next)),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
