import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../audio/audio_catalog.dart';
import '../../audio/clip_player.dart';
import '../../audio/voice_guide.dart';
import '../../data/art_catalog.dart';
import '../../data/content_repository.dart';
import '../../data/device_profile.dart';
import '../../domain/clock.dart';
import '../../domain/mysteries.dart';
import '../../domain/rosary_sequence.dart';
import '../../domain/rosary_session.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../providers/journal_controller.dart';
import '../../providers/saved_session_controller.dart';
import '../../providers/settings_controller.dart';
import '../../providers/theme_manager.dart';
import '../../theme/app_theme.dart';
import '../../routes.dart';
import '../step_text.dart';
import '../widgets/rosary_beads.dart';
import 'journal_screen.dart';
import 'prayer_about_screen.dart';

/// The Rosary: bead drawing, prayer text and newcomer guidance; or, in
/// mysteries-only mode, the five mysteries between two summary cards.
class RosaryScreen extends StatefulWidget {
  const RosaryScreen({
    super.key,
    required MysterySet this.mysterySet,
    this.mode = RosaryMode.guided,
    this.startIndex = 0,
  }) : devotion = Devotion.rosary;

  /// A chaplet prayed on the rosary beads (I-01): no mysteries, not saved.
  const RosaryScreen.chaplet({super.key, required this.devotion})
    : mysterySet = null,
      mode = RosaryMode.guided,
      startIndex = 0;

  final MysterySet? mysterySet;
  final RosaryMode mode;
  final Devotion devotion;

  /// Step to start on, when resuming an unfinished Rosary.
  final int startIndex;

  @override
  State<RosaryScreen> createState() => _RosaryScreenState();
}

class _RosaryScreenState extends State<RosaryScreen> {
  late final SavedSessionController _saved = context.read<SavedSessionController>();
  late final SettingsController _settings = context.read<SettingsController>();
  // The ending chosen in Settings when this Rosary starts (F-23).
  late final RosarySession _session = RosarySession(
    mysterySet: widget.mysterySet,
    mode: widget.mode,
    devotion: widget.devotion,
    steps: widget.devotion == Devotion.rosary
        ? buildSequence(widget.mode, ending: _settings.ending)
        : null,
    startIndex: widget.startIndex,
  );
  VoiceGuide? _voice;

  /// This Rosary's journal entry, once finished (F-13): recorded once, even
  /// if the person goes back and finishes again.
  JournalEntry? _entry;

  @override
  void initState() {
    super.initState();
    _session.addListener(_persist);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Created once the locale is known: the voice follows the app language.
    _voice ??= VoiceGuide(
      session: _session,
      catalog: context.read<AudioCatalog>(),
      player: context.read<ClipPlayer Function()>()(),
      language: contentLanguage(context),
      enabled: _settings.voiceEnabled,
      speed: _settings.voiceSpeed,
      autoAdvance: _settings.autoAdvance,
      pause: Duration(seconds: _settings.pauseSeconds),
      withGuidance: _settings.readGuidanceAloud,
      onError: _voiceFailed,
    );
  }

  void _voiceFailed() {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        key: const Key('voice-failed'),
        // Floats above Previous and Next, which stay usable.
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 96),
        content: Text(AppLocalizations.of(context).voiceFailed),
      ),
    );
  }

  void _toggleVoice() {
    final voice = _voice!;
    voice.toggle();
    unawaited(_settings.setVoiceEnabled(voice.enabled));
  }

  /// Remembers progress so the Rosary can be resumed later (F-06).
  void _persist() {
    final set = widget.mysterySet;
    // Only the Rosary is resumed; a chaplet is short and leaves it alone.
    if (set == null) return;
    if (_session.isFinished) {
      unawaited(_saved.clear());
      unawaited(_record(set));
    } else {
      unawaited(
        _saved.save(SavedSession(mysterySet: set, index: _session.index, mode: widget.mode)),
      );
    }
  }

  Future<void> _record(MysterySet set) async {
    if (_entry != null) return;
    final entry = JournalEntry(
      prayedAt: context.read<Clock>().now(),
      mysterySet: set,
      mode: widget.mode,
    );
    _entry = entry;
    final recorded = await context.read<JournalController>().record(entry);
    if (mounted && recorded == null) setState(() => _entry = null);
  }

  Future<void> _addIntention() async {
    final entry = _entry;
    if (entry == null) return;
    final text = await showIntentionDialog(context, initial: entry.intention);
    if (text == null || !mounted) return;
    final updated = await context.read<JournalController>().setIntention(entry, text);
    if (mounted) setState(() => _entry = updated);
  }

  void _prayAgain() {
    _entry = null;
    _session.restart();
  }

  @override
  void dispose() {
    _voice?.dispose();
    _session
      ..removeListener(_persist)
      ..dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    // Left/right arrows (keyboard, Android TV D-pad) move through the
    // sequence; Enter/Select activate the focused button (Next by default).
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.arrowRight): _session.next,
        const SingleActivator(LogicalKeyboardKey.arrowLeft): _session.previous,
        // TV remotes and keyboards: the play/pause key toggles the voice.
        const SingleActivator(LogicalKeyboardKey.mediaPlayPause): _toggleVoice,
      },
      // Holds the shortcuts when nothing else has focus (after a tap on the
      // text); never a stop for the D-pad, which would get stuck on it (T-05).
      child: Focus(
        skipTraversal: true,
        child: ListenableBuilder(
          listenable: Listenable.merge([_session, _voice]),
          builder: (context, _) => Scaffold(
            // In the app bar, left/right move between its buttons (back, voice).
            appBar: _AppBarArrows(
              child: AppBar(
                title: Text(switch (widget.mysterySet) {
                  final set? =>
                    context
                        .read<ContentRepository>()
                        .mysterySetTitle(set)
                        .of(contentLanguage(context)),
                  null => l10n.divineMercyChaplet,
                }),
                actions: [
                  if (_voice!.available)
                    IconButton(
                      key: const Key('voice-toggle'),
                      isSelected: _voice!.enabled,
                      icon: const Icon(Icons.volume_off_outlined),
                      selectedIcon: const Icon(Icons.volume_up),
                      tooltip: _voice!.enabled ? l10n.stopReadingAloud : l10n.readAloud,
                      onPressed: _toggleVoice,
                    ),
                ],
                bottom: PreferredSize(
                  preferredSize: const Size.fromHeight(4),
                  child: LinearProgressIndicator(
                    value: _session.progress,
                    semanticsLabel: l10n.rosaryProgress,
                  ),
                ),
              ),
            ),
            body: SafeArea(
              child: _session.isFinished
                  ? _CompletionView(
                      onPrayAgain: _prayAgain,
                      onBack: _session.previous,
                      entry: _entry,
                      onAddIntention: _addIntention,
                      chaplet: widget.devotion == Devotion.divineMercy,
                    )
                  : _StepLayout(session: _session, voice: _voice!, l10n: l10n),
            ),
          ),
        ),
      ),
    );
  }
}

/// Gives the app bar's buttons back their left/right arrows, which the rest
/// of the screen uses for Previous and Next.
class _AppBarArrows extends StatelessWidget implements PreferredSizeWidget {
  const _AppBarArrows({required this.child});

  final AppBar child;

  @override
  Size get preferredSize => child.preferredSize;

  @override
  Widget build(BuildContext context) => Shortcuts(
    shortcuts: const {
      SingleActivator(LogicalKeyboardKey.arrowLeft): DirectionalFocusIntent(
        TraversalDirection.left,
      ),
      SingleActivator(LogicalKeyboardKey.arrowRight): DirectionalFocusIntent(
        TraversalDirection.right,
      ),
    },
    child: child,
  );
}

class _StepLayout extends StatelessWidget {
  const _StepLayout({required this.session, required this.voice, required this.l10n});

  final RosarySession session;
  final VoiceGuide voice;
  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    final step = session.current;
    final visited = {
      for (var i = 0; i < session.index; i++) ...[
        session.steps[i].bead,
        ...session.steps[i].covers,
      ],
    };
    final beads = RosaryBeads(
      current: step.bead,
      visited: visited,
      span: step.covers,
      onCurrentBeadTap: session.next,
      semanticLabel: l10n.beadSemantics(step.bead + 1, beadCount),
    );
    final panel = _StepPanel(session: session, voice: voice, l10n: l10n);
    final controls = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (voice.enabled) _VoiceBar(voice: voice, l10n: l10n),
        _Controls(session: session, l10n: l10n),
      ],
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 600 && !context.read<DeviceProfile>().isTelevision) {
          return Column(
            children: [
              SizedBox(height: constraints.maxHeight * 0.32, child: beads),
              Expanded(child: panel),
              controls,
            ],
          );
        }
        // 10-foot UI on TV (T-04) and on very wide windows.
        final large = constraints.maxWidth >= 1200 || context.read<DeviceProfile>().isTelevision;
        return MediaQuery(
          data: large
              ? MediaQuery.of(context).copyWith(
                  textScaler: TextScaler.linear(MediaQuery.textScalerOf(context).scale(1.3)),
                )
              : MediaQuery.of(context),
          child: Row(
            children: [
              Expanded(
                flex: 2,
                child: Padding(padding: const EdgeInsets.all(16), child: beads),
              ),
              Expanded(
                flex: 3,
                child: Column(
                  children: [
                    Expanded(child: panel),
                    controls,
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _StepPanel extends StatelessWidget {
  const _StepPanel({required this.session, required this.voice, required this.l10n});

  final RosarySession session;
  final VoiceGuide voice;
  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final content = context.read<ContentRepository>();
    final lang = contentLanguage(context);
    final step = session.current;
    // Mysteries only is for people who know the prayers: no "what to do" line.
    final guidance =
        context.watch<SettingsController>().showGuidance && session.mode == RosaryMode.guided
        ? guidanceFor(l10n, step)
        : null;

    final String title;
    final List<Widget> body;
    Artwork? artwork;
    if (step.kind == StepKind.announceMystery) {
      // Paintings belong to the classic theme only, not the kid-friendly one.
      if (context.watch<ThemeManager>().mode == AppThemeMode.classic) {
        artwork = context.read<ArtCatalog>().artwork(session.mysterySet!, step.decade!);
      }
      final mystery = content.mystery(session.mysterySet!, step.decade!);
      title = mystery.title.of(lang);
      body = [
        Text(l10n.scriptureLabel(mystery.scripture.of(lang)), style: theme.textTheme.titleMedium),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TextButton.icon(
            key: const Key('read-passage'),
            icon: const Icon(Icons.menu_book_outlined),
            label: Text(l10n.readPassage),
            onPressed: () =>
                context.push(Routes.passage(session.mysterySet!, session.mode, step.decade!)),
          ),
        ),
        const SizedBox(height: 8),
        Text(l10n.fruitLabel(mystery.fruit.of(lang)), style: theme.textTheme.titleMedium),
        const SizedBox(height: 16),
        Text(l10n.meditateHint, style: theme.textTheme.bodyLarge),
        if (session.mode == RosaryMode.mysteriesOnly) ...[
          const SizedBox(height: 12),
          Text(
            l10n.prayTheDecade,
            key: const Key('pray-the-decade'),
            style: theme.textTheme.bodyLarge,
          ),
        ],
      ];
    } else if (step.kind case StepKind.openingPrayers || StepKind.closingPrayers) {
      final opening = step.kind == StepKind.openingPrayers;
      title = opening ? l10n.openingPrayers : l10n.closingPrayers;
      body = [
        Text(l10n.summaryHint, style: theme.textTheme.bodyLarge),
        const SizedBox(height: 8),
        for (final id in step.summary)
          if (content.prayer(id) case final prayer?)
            ListTile(
              key: Key('summary-$id'),
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.chevron_right),
              title: Text(
                // The three Hail Marys for faith, hope and charity.
                id == 'hail_mary' ? '${prayer.titleFor(lang)} × 3' : prayer.titleFor(lang),
                style: theme.textTheme.titleMedium,
              ),
              onTap: () => context.push(Routes.prayer(id)),
            ),
      ];
    } else {
      final prayer = content.prayer(step.prayerId!)!;
      final count = step.count;
      // Three Hail Marys (or Holy Gods) outside the decades, ten in each.
      final total = step.part == RosaryPart.decade ? 10 : 3;
      title = count == null
          ? prayer.titleFor(lang)
          : '${prayer.titleFor(lang)} (${l10n.hailMaryCount(count, total)})';
      body = [
        SelectableText(
          prayer.textFor(lang),
          style: theme.textTheme.headlineSmall?.copyWith(height: 1.4),
        ),
        const SizedBox(height: 8),
        AboutPrayerButton(prayer: prayer),
      ];
    }

    return _ScrollWithVoice(
      // A fresh scroll position for each step, so it always opens at the top.
      key: ValueKey(session.index),
      voice: voice,
      enabled: context.watch<SettingsController>().autoScroll,
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${partLabel(l10n, step)} · ${l10n.stepCounter(session.index + 1, session.length)}',
            style: theme.textTheme.labelLarge?.copyWith(color: theme.colorScheme.primary),
          ),
          if (artwork != null) ...[const SizedBox(height: 12), _ArtworkCard(artwork: artwork)],
          const SizedBox(height: 8),
          // A live region, so screen readers announce each new step.
          Semantics(
            header: true,
            liveRegion: true,
            child: Text(title, key: const Key('step-title'), style: theme.textTheme.headlineMedium),
          ),
          if (guidance != null) ...[
            const SizedBox(height: 12),
            Container(
              key: const Key('step-guidance'),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: theme.colorScheme.secondaryContainer,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Icon(Icons.lightbulb_outline, color: theme.colorScheme.onSecondaryContainer),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      guidance,
                      style: theme.textTheme.bodyLarge?.copyWith(
                        color: theme.colorScheme.onSecondaryContainer,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 20),
          ...body,
        ],
      ),
    );
  }
}

class _Controls extends StatelessWidget {
  const _Controls({required this.session, required this.l10n});

  final RosarySession session;
  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
      child: Row(
        children: [
          Expanded(
            child: OutlinedButton.icon(
              icon: const Icon(Icons.chevron_left),
              label: Text(l10n.previous),
              style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(56)),
              // Always enabled so D-pad focus never lands on a disabled control.
              onPressed: session.previous,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            flex: 2,
            child: FilledButton.icon(
              autofocus: true,
              icon: const Icon(Icons.chevron_right),
              label: Text(l10n.next),
              style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(56)),
              onPressed: session.next,
            ),
          ),
        ],
      ),
    );
  }
}

/// Speed and auto-advance controls, shown while the voice is on.
/// The step's scroll view. While the voice reads the step's text, it scrolls
/// from top to bottom over the length of that clip: an approximation, as the
/// voice does not keep an even pace. Touching or scrolling the text stops it
/// for this step; stopping the voice stops it too (DESIGN §3.7).
class _ScrollWithVoice extends StatefulWidget {
  const _ScrollWithVoice({
    super.key,
    required this.voice,
    required this.enabled,
    required this.padding,
    required this.child,
  });

  final VoiceGuide voice;
  final bool enabled;
  final EdgeInsets padding;
  final Widget child;

  @override
  State<_ScrollWithVoice> createState() => _ScrollWithVoiceState();
}

class _ScrollWithVoiceState extends State<_ScrollWithVoice> {
  final _controller = ScrollController();
  bool _userScrolled = false;

  @override
  void initState() {
    super.initState();
    widget.voice.reading.addListener(_follow);
  }

  @override
  void dispose() {
    widget.voice.reading.removeListener(_follow);
    _controller.dispose();
    super.dispose();
  }

  void _follow() {
    if (!_controller.hasClients) return;
    final position = _controller.position;
    final length = widget.voice.reading.value;
    if (length == null) {
      // The voice stopped: stop where we are.
      if (position.isScrollingNotifier.value) position.jumpTo(position.pixels);
      return;
    }
    if (!widget.enabled || _userScrolled || position.maxScrollExtent <= 0) return;
    _controller.animateTo(position.maxScrollExtent, duration: length, curve: Curves.linear);
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      // Any touch, click or wheel on the text hands control to the person.
      onPointerDown: (_) => _userScrolled = true,
      onPointerSignal: (_) => _userScrolled = true,
      child: SingleChildScrollView(
        controller: _controller,
        padding: widget.padding,
        child: widget.child,
      ),
    );
  }
}

class _VoiceBar extends StatelessWidget {
  const _VoiceBar({required this.voice, required this.l10n});

  final VoiceGuide voice;
  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    final settings = context.read<SettingsController>();
    final speeds = VoiceGuide.speeds;
    final i = speeds.indexWhere((s) => s >= voice.speed - 0.001).clamp(0, speeds.length - 1);
    void setSpeed(double s) {
      voice.setSpeed(s);
      unawaited(settings.setVoiceSpeed(s));
    }

    final speedText = '${NumberFormat('0.0#', contentLanguage(context)).format(voice.speed)}×';
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Wrap(
        alignment: WrapAlignment.center,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 8,
        children: [
          IconButton(
            key: const Key('voice-slower'),
            icon: const Icon(Icons.remove),
            tooltip: l10n.slower,
            onPressed: i > 0 ? () => setSpeed(speeds[i - 1]) : null,
          ),
          Semantics(
            label: l10n.voiceSpeed,
            child: Text(
              speedText,
              key: const Key('voice-speed'),
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ),
          IconButton(
            key: const Key('voice-faster'),
            icon: const Icon(Icons.add),
            tooltip: l10n.faster,
            onPressed: i < speeds.length - 1 ? () => setSpeed(speeds[i + 1]) : null,
          ),
          if (voice.session.mode == RosaryMode.guided)
            FilterChip(
              key: const Key('auto-advance'),
              label: Text(l10n.autoAdvance),
              selected: voice.autoAdvance,
              onSelected: (v) {
                voice.setAutoAdvance(v);
                unawaited(settings.setAutoAdvance(v));
              },
            ),
          if (voice.waitsHere)
            Text(
              l10n.autoAdvanceWaits,
              key: const Key('auto-advance-waits'),
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
        ],
      ),
    );
  }
}

class _CompletionView extends StatelessWidget {
  const _CompletionView({
    required this.onPrayAgain,
    required this.onBack,
    required this.entry,
    required this.onAddIntention,
    required this.chaplet,
  });

  final bool chaplet;

  final VoidCallback onPrayAgain;
  final VoidCallback onBack;

  /// The journal entry for this Rosary, or `null` when the journal is off.
  final JournalEntry? entry;
  final VoidCallback onAddIntention;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Icon(Icons.favorite, size: 72, color: theme.colorScheme.secondary),
              const SizedBox(height: 16),
              Semantics(
                header: true,
                liveRegion: true,
                child: Text(
                  chaplet ? l10n.completeChapletTitle : l10n.completeTitle,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.headlineMedium,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                chaplet ? l10n.completeChapletMessage : l10n.completeMessage,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyLarge,
              ),
              if (entry case final entry?) ...[
                const SizedBox(height: 16),
                Text(
                  l10n.journalSaved,
                  key: const Key('journal-saved'),
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium,
                ),
                if (entry.intention.isNotEmpty)
                  Text(
                    entry.intention,
                    key: const Key('journal-intention'),
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium?.copyWith(fontStyle: FontStyle.italic),
                  ),
                TextButton.icon(
                  key: const Key('add-intention'),
                  icon: const Icon(Icons.edit_note),
                  label: Text(
                    entry.intention.isEmpty ? l10n.journalAddIntention : l10n.journalEditIntention,
                  ),
                  onPressed: onAddIntention,
                ),
              ],
              const SizedBox(height: 24),
              FilledButton(
                autofocus: true,
                onPressed: () => context.go(Routes.home),
                child: Text(l10n.backToHome),
              ),
              const SizedBox(height: 12),
              OutlinedButton(onPressed: onPrayAgain, child: Text(l10n.prayAgain)),
            ],
          ),
        ),
      ),
    );
  }
}

/// The painting of the mystery being announced, with its credit (DESIGN §3.13).
class _ArtworkCard extends StatelessWidget {
  const _ArtworkCard({required this.artwork});

  final Artwork artwork;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    // About a quarter of the screen, so the mystery's title stays in view.
    final maxHeight = (MediaQuery.sizeOf(context).height * 0.26).clamp(160.0, 360.0);
    return Card(
      key: const Key('mystery-artwork'),
      clipBehavior: Clip.antiAlias,
      margin: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ColoredBox(
            color: const Color(0xFF241A14),
            child: ConstrainedBox(
              constraints: BoxConstraints(maxHeight: maxHeight),
              child: Center(
                child: AspectRatio(
                  aspectRatio: artwork.aspectRatio,
                  child: Image.asset(
                    artwork.file,
                    fit: BoxFit.contain,
                    semanticLabel: l10n.artworkSemantics(artwork.title, artwork.artist),
                  ),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
            child: Text(
              '${artwork.title}, ${artwork.artist} · ${artwork.museum} (${artwork.license})',
              style: theme.textTheme.bodySmall,
            ),
          ),
        ],
      ),
    );
  }
}
