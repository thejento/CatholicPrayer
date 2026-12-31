import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../data/content_repository.dart';
import '../../domain/mysteries.dart';
import '../../domain/rosary_sequence.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../models/learn_page.dart';
import '../../providers/settings_controller.dart';
import '../../routes.dart';
import '../step_text.dart';
import '../tv_navigation.dart';
import 'learn_screen.dart';

/// Lets the person confirm today's suggested mysteries or choose another set.
class MysteryPickerScreen extends StatefulWidget {
  const MysteryPickerScreen({super.key, required this.initial});

  /// The suggested set, preselected and marked as such.
  final MysterySet initial;

  @override
  State<MysteryPickerScreen> createState() => _MysteryPickerScreenState();
}

class _MysteryPickerScreenState extends State<MysteryPickerScreen> {
  late MysterySet _selected = widget.initial;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final content = context.read<ContentRepository>();
    final lang = contentLanguage(context);
    final settings = context.watch<SettingsController>();
    final mode = settings.rosaryMode;
    if (MediaQuery.navigationModeOf(context) == NavigationMode.directional) {
      return _TvMysteryPicker(initial: widget.initial);
    }

    return Scaffold(
      appBar: AppBar(title: Text(l10n.chooseMysteries)),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(l10n.rosaryModeLabel, style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 8),
              SegmentedButton<RosaryMode>(
                key: const Key('rosary-mode'),
                segments: [
                  ButtonSegment(value: RosaryMode.guided, label: Text(l10n.modeGuided)),
                  ButtonSegment(
                    value: RosaryMode.mysteriesOnly,
                    label: Text(l10n.modeMysteriesOnly),
                  ),
                ],
                selected: {mode},
                onSelectionChanged: (s) => settings.setRosaryMode(s.first),
              ),
              const SizedBox(height: 8),
              Text(
                mode == RosaryMode.guided ? l10n.modeGuidedHint : l10n.modeMysteriesOnlyHint,
                key: const Key('rosary-mode-hint'),
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              LearnMoreButton(topic: LearnTopic.ways, subject: l10n.rosaryModeLabel),
              const SizedBox(height: 24),
              Text(l10n.chooseMysteriesHint, style: Theme.of(context).textTheme.bodyLarge),
              const SizedBox(height: 16),
              RadioGroup<MysterySet>(
                groupValue: _selected,
                onChanged: (v) => setState(() => _selected = v!),
                child: Column(
                  children: [
                    for (final set in MysterySet.values)
                      Card(
                        child: Column(
                          children: [
                            RadioListTile<MysterySet>(
                              value: set,
                              title: Text(content.mysterySetTitle(set).of(lang)),
                              subtitle: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  if (content.learnPage(LearnTopic.forSet(set)) case final page?)
                                    Text(
                                      page.summary.of(lang),
                                      key: Key('summary-${set.name}'),
                                      style: const TextStyle(fontStyle: FontStyle.italic),
                                    ),
                                  Text(
                                    content
                                        .mysteriesOf(set)
                                        .map((m) => m.title.of(lang))
                                        .join(' · '),
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ),
                              // A badge, not a control: no stop for the keyboard.
                              secondary: set == widget.initial
                                  ? ExcludeFocus(child: Chip(label: Text(l10n.suggestedBadge)))
                                  : null,
                            ),
                            Padding(
                              padding: const EdgeInsetsDirectional.only(start: 8, bottom: 4),
                              child: LearnMoreButton(
                                topic: LearnTopic.forSet(set),
                                subject: content.mysterySetTitle(set).of(lang),
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      // Kept outside the list so Start is always visible (TV, small screens).
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Center(
            heightFactor: 1,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: FilledButton.icon(
                autofocus: true,
                icon: const Icon(Icons.play_arrow_rounded),
                label: Text(l10n.start),
                style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(56)),
                onPressed: () => context.pushReplacement(Routes.rosary(_selected, mode), extra: 0),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The picker on TV (T-05, DESIGN §3.3): the four sets as tiles, today's
/// focused; Select starts that set, and each tile's ⓘ opens Learn more.
class _TvMysteryPicker extends StatelessWidget {
  const _TvMysteryPicker({required this.initial});

  final MysterySet initial;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final content = context.read<ContentRepository>();
    final lang = contentLanguage(context);
    final settings = context.watch<SettingsController>();
    final mode = settings.rosaryMode;

    Widget tile(MysterySet set) {
      final title = content.mysterySetTitle(set).of(lang);
      final topic = LearnTopic.forSet(set);
      return Expanded(
        child: _FocusRing(
          builder: (onFocusChange) => Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: InkWell(
                  key: Key('set-${set.name}'),
                  autofocus: set == initial,
                  onFocusChange: onFocusChange,
                  onTap: () => context.pushReplacement(Routes.rosary(set, mode), extra: 0),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(title, style: theme.textTheme.titleLarge),
                        if (set == initial)
                          Text(
                            l10n.suggestedBadge,
                            style: theme.textTheme.labelLarge?.copyWith(
                              color: theme.colorScheme.primary,
                            ),
                          ),
                        if (content.learnPage(topic) case final page?)
                          Text(
                            page.summary.of(lang),
                            style: const TextStyle(fontStyle: FontStyle.italic),
                          ),
                        const SizedBox(height: 4),
                        Text(
                          content.mysteriesOf(set).map((m) => m.title.of(lang)).join(' · '),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              // Beside the tile, so right reaches it before the next tile.
              Padding(
                padding: const EdgeInsets.all(4),
                child: IconButton(
                  key: Key('learn-${topic.slug}'),
                  icon: const Icon(Icons.info_outline),
                  tooltip: '${l10n.learnMore}: $title',
                  onPressed: () => context.push(Routes.learnTopic(topic)),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: Text(l10n.chooseMysteries)),
      body: TvGrid(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                spacing: 16,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  SegmentedButton<RosaryMode>(
                    key: const Key('rosary-mode'),
                    segments: [
                      ButtonSegment(value: RosaryMode.guided, label: Text(l10n.modeGuided)),
                      ButtonSegment(
                        value: RosaryMode.mysteriesOnly,
                        label: Text(l10n.modeMysteriesOnly),
                      ),
                    ],
                    selected: {mode},
                    onSelectionChanged: (s) => settings.setRosaryMode(s.first),
                  ),
                  LearnMoreButton(topic: LearnTopic.ways, subject: l10n.rosaryModeLabel),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                mode == RosaryMode.guided ? l10n.modeGuidedHint : l10n.modeMysteriesOnlyHint,
                key: const Key('rosary-mode-hint'),
              ),
              const SizedBox(height: 12),
              for (final row in [
                [MysterySet.joyful, MysterySet.luminous],
                [MysterySet.sorrowful, MysterySet.glorious],
              ])
                IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [for (final set in row) tile(set)],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A card with the TV focus ring (ADR-045) while its main control is focused.
class _FocusRing extends StatefulWidget {
  const _FocusRing({required this.builder});

  final Widget Function(ValueChanged<bool> onFocusChange) builder;

  @override
  State<_FocusRing> createState() => _FocusRingState();
}

class _FocusRingState extends State<_FocusRing> {
  var _focused = false;

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    return Card(
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: _focused ? BorderSide(color: c.onSurface, width: 4) : BorderSide.none,
      ),
      child: widget.builder((f) => setState(() => _focused = f)),
    );
  }
}
