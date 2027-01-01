import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../data/content_repository.dart';
import '../../data/device_profile.dart';
import '../../data/saints_repository.dart';
import '../../domain/clock.dart';
import '../../domain/jesse_tree.dart';
import '../../domain/liturgical_calendar.dart';
import '../../domain/mysteries.dart';
import '../../domain/sanctoral.dart';
import '../../domain/rosary_sequence.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../providers/journal_controller.dart';
import '../../providers/settings_controller.dart';
import '../../providers/saved_session_controller.dart';
import '../../routes.dart';
import '../liturgy_text.dart';
import 'jesse_tree_screen.dart';
import '../step_text.dart';
import '../tv_navigation.dart';
import '../widgets/jesse_symbol.dart';
import '../widgets/saint_sheet.dart';
import '../widgets/web_footer.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final lang = contentLanguage(context);
    final today = context.read<Clock>().now();
    final suggested = suggestedMysterySet(today);
    final settings = context.watch<SettingsController>();
    final region = settings.calendarRegion;
    final liturgy = liturgicalDay(today, region);
    final note = sundayMysteriesNote(l10n, today, liturgy);
    final celebrations = celebrationsOn(today, region);
    final saints = context.read<SaintsRepository>();
    void openAbout() => context.push(Routes.today);
    final content = context.read<ContentRepository>();
    final setTitle = content.mysterySetTitle(suggested).of(lang);
    final saved = context.watch<SavedSessionController>().saved;
    // Steps in the saved Rosary with today's ending setting (F-23).
    final total = saved == null ? 0 : buildSequence(saved.mode, ending: settings.ending).length;
    // During Advent: today's figure of the Jesse Tree (I-04).
    final jesse = jesseTreeDay(today);

    final dayTile = ListTile(
      key: const Key('liturgical-day'),
      leading: ColorDot(color: liturgicalColor(liturgy.color)),
      title: Text(liturgicalDayName(l10n, liturgy, lang), style: theme.textTheme.titleMedium),
      trailing: const Icon(Icons.info_outline),
      onTap: () => openAbout(),
    );
    final saintTile = celebrations.isEmpty
        ? null
        : ListTile(
            key: const Key('saint-of-the-day'),
            leading: const Icon(Icons.auto_awesome_outlined),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => showSaintSheet(context, today, celebrations),
            title: Text(saints.name(celebrations.first.id, lang)),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(rankName(l10n, celebrations.first.rank)),
                for (final other in celebrations.skip(1))
                  Text(l10n.orSaint(saints.name(other.id, lang))),
              ],
            ),
          );
    final suggestedTile = ListTile(
      key: const Key('suggested-today'),
      leading: const Icon(Icons.today_outlined),
      trailing: const Icon(Icons.info_outline),
      onTap: () => openAbout(),
      title: Text(l10n.suggestedToday),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(setTitle, style: theme.textTheme.titleMedium),
          if (note != null) Text(note, key: const Key('sunday-note')),
        ],
      ),
    );

    if (context.read<DeviceProfile>().isTelevision) {
      return _TvHome(
        day: [dayTile, ?saintTile, suggestedTile],
        jesse: jesse,
        saved: saved,
        total: total,
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.appTitle),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings_outlined),
            tooltip: l10n.settings,
            onPressed: () => context.push(Routes.settings),
          ),
        ],
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Icon(Icons.brightness_7_outlined, size: 72, color: theme.colorScheme.secondary),
                const SizedBox(height: 16),
                Text(
                  l10n.homeWelcome,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.titleLarge,
                ),
                const SizedBox(height: 24),
                Card(
                  child: Column(
                    children: [
                      dayTile,
                      ?saintTile,
                      const Divider(height: 1, indent: 16, endIndent: 16),
                      suggestedTile,
                    ],
                  ),
                ),
                if (jesse != null) ...[
                  const SizedBox(height: 12),
                  Card(
                    child: ListTile(
                      key: const Key('jesse-today'),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                      leading: JesseSymbol(figure: jesse.figures.first, size: 48),
                      title: Text(l10n.jesseTreeToday),
                      subtitle: Text(
                        '${l10n.jesseDay(jesse.number)} · '
                        '${jesseDayNames(l10n, content, jesse, lang)}',
                        style: theme.textTheme.titleMedium,
                      ),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => context.push(Routes.jesseFigure(jesse.figures.first)),
                    ),
                  ),
                ],
                if (saved != null) ...[
                  const SizedBox(height: 12),
                  Card(
                    color: theme.colorScheme.secondaryContainer,
                    child: ListTile(
                      key: const Key('continue-rosary'),
                      // A remote's Select continues; Pray the Rosary is just below.
                      autofocus: true,
                      leading: const Icon(Icons.history),
                      title: Text(l10n.continueRosary),
                      subtitle: Text(
                        '${content.mysterySetTitle(saved.mysterySet).of(lang)} · '
                        '${saved.mode == RosaryMode.mysteriesOnly ? '${l10n.modeMysteriesOnly} · ' : ''}'
                        '${l10n.stepCounter(saved.indexWithin(total) + 1, total)}',
                      ),
                      trailing: const Icon(Icons.play_arrow_rounded),
                      onTap: () => context.push(
                        Routes.rosary(saved.mysterySet, saved.mode),
                        extra: saved.indexWithin(total),
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 24),
                FilledButton.icon(
                  autofocus: saved == null,
                  icon: const Icon(Icons.play_arrow_rounded),
                  label: Text(l10n.beginRosary),
                  style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(64)),
                  onPressed: () => context.push(Routes.pray),
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  icon: const Icon(Icons.menu_book_outlined),
                  label: Text(l10n.prayerLibrary),
                  style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(56)),
                  onPressed: () => context.push(Routes.library),
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  key: const Key('open-learn'),
                  icon: const Icon(Icons.school_outlined),
                  label: Text(l10n.learnTitle),
                  style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(56)),
                  onPressed: () => context.push(Routes.learn),
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  key: const Key('divine-mercy'),
                  icon: const Icon(Icons.volunteer_activism_outlined),
                  label: Text(l10n.divineMercyChaplet),
                  style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(56)),
                  onPressed: () => context.push(Routes.divineMercy),
                ),
                if (context.watch<JournalController>().enabled) ...[
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    key: const Key('open-journal'),
                    icon: const Icon(Icons.event_note_outlined),
                    label: Text(l10n.prayerJournal),
                    style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(56)),
                    onPressed: () => context.push(Routes.journal),
                  ),
                ],
                if (!context.read<DeviceProfile>().isAndroid) const WebFooter(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Home on TV (T-05, DESIGN §3.3): the day in one row, then tiles, so the
/// whole menu fits the screen and the remote moves across as well as down.
class _TvHome extends StatelessWidget {
  const _TvHome({required this.day, required this.jesse, required this.saved, required this.total});

  /// The day's tiles: season, saint (if any), suggested mysteries.
  final List<Widget> day;
  final JesseDay? jesse;
  final SavedSession? saved;
  final int total;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final lang = contentLanguage(context);
    final content = context.read<ContentRepository>();
    final journal = context.watch<JournalController>().enabled;
    final (saved, jesse) = (this.saved, this.jesse);

    Widget tile({
      Key? key,
      required Widget icon,
      required String label,
      String? detail,
      required VoidCallback onPressed,
      bool primary = false,
      bool autofocus = false,
      int span = 1,
    }) {
      // Shrinks rather than overflows with long labels or large text.
      final child = FittedBox(
        fit: BoxFit.scaleDown,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            IconTheme.merge(data: const IconThemeData(size: 32), child: icon),
            const SizedBox(height: 8),
            Text(label, textAlign: TextAlign.center, maxLines: 2),
            if (detail != null)
              Text(
                detail,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall,
              ),
          ],
        ),
      );
      final style = ButtonStyle(
        padding: const WidgetStatePropertyAll(EdgeInsets.all(12)),
        shape: WidgetStatePropertyAll(
          RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        ),
      );
      return Expanded(
        flex: span,
        child: Padding(
          padding: const EdgeInsets.all(6),
          child: SizedBox(
            height: 128,
            child: primary
                ? FilledButton(
                    key: key,
                    autofocus: autofocus,
                    style: style,
                    onPressed: onPressed,
                    child: child,
                  )
                : OutlinedButton(
                    key: key,
                    autofocus: autofocus,
                    style: style,
                    onPressed: onPressed,
                    child: child,
                  ),
          ),
        ),
      );
    }

    final tiles = <Widget>[
      tile(
        icon: const Icon(Icons.play_arrow_rounded),
        label: l10n.beginRosary,
        primary: true,
        autofocus: saved == null,
        span: 2,
        onPressed: () => context.push(Routes.pray),
      ),
      if (saved != null)
        tile(
          key: const Key('continue-rosary'),
          icon: const Icon(Icons.history),
          label: l10n.continueRosary,
          detail:
              '${content.mysterySetTitle(saved.mysterySet).of(lang)} · '
              '${l10n.stepCounter(saved.indexWithin(total) + 1, total)}',
          // A remote's Select continues where the person left off.
          autofocus: true,
          onPressed: () => context.push(
            Routes.rosary(saved.mysterySet, saved.mode),
            extra: saved.indexWithin(total),
          ),
        ),
      if (jesse != null)
        tile(
          key: const Key('jesse-today'),
          icon: JesseSymbol(figure: jesse.figures.first, size: 40),
          label: l10n.jesseTreeToday,
          detail: jesseDayNames(l10n, content, jesse, lang),
          onPressed: () => context.push(Routes.jesseFigure(jesse.figures.first)),
        ),
      tile(
        icon: const Icon(Icons.menu_book_outlined),
        label: l10n.prayerLibrary,
        onPressed: () => context.push(Routes.library),
      ),
      tile(
        key: const Key('open-learn'),
        icon: const Icon(Icons.school_outlined),
        label: l10n.learnTitle,
        onPressed: () => context.push(Routes.learn),
      ),
      tile(
        key: const Key('divine-mercy'),
        icon: const Icon(Icons.volunteer_activism_outlined),
        label: l10n.divineMercyChaplet,
        onPressed: () => context.push(Routes.divineMercy),
      ),
      if (journal)
        tile(
          key: const Key('open-journal'),
          icon: const Icon(Icons.event_note_outlined),
          label: l10n.prayerJournal,
          onPressed: () => context.push(Routes.journal),
        ),
    ];
    // Rows of four columns; the Rosary tile takes two.
    final rows = <List<Widget>>[[]];
    var used = 0;
    for (final (i, t) in tiles.indexed) {
      final span = i == 0 ? 2 : 1;
      if (used + span > 4) {
        rows.add([]);
        used = 0;
      }
      rows.last.add(t);
      used += span;
    }
    if (used < 4) rows.last.add(Spacer(flex: 4 - used));

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.appTitle),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings_outlined),
            tooltip: l10n.settings,
            onPressed: () => context.push(Routes.settings),
          ),
        ],
      ),
      body: TvGrid(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(18, 8, 18, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.all(6),
                child: Card(
                  margin: EdgeInsets.zero,
                  child: IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (final (i, t) in day.indexed) ...[
                          if (i > 0) const VerticalDivider(width: 1, indent: 12, endIndent: 12),
                          Expanded(child: Center(child: t)),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
              for (final row in rows) Row(children: row),
            ],
          ),
        ),
      ),
    );
  }
}
