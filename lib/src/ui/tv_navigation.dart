import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// How the app behaves under a TV remote (T-05, DESIGN §3.3, ADR-045).
///
/// * Up/down move through the screen's controls in reading order, one at a
///   time, and stop at the first and last: no geometry to get lost in, no
///   control out of reach (see [tvVerticalArrows]). Left/right keep moving
///   by position, for controls side by side.
/// * Directional navigation mode: sliders only take left/right, so up/down
///   always move on.
/// * A strong focus ring on every kind of control, visible from the sofa.
///
/// Long texts are read with [TvReadable] blocks, which the D-pad moves
/// through, scrolling as it goes.
class TvNavigation extends StatelessWidget {
  const TvNavigation({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => MediaQuery(
    data: MediaQuery.of(context).copyWith(navigationMode: NavigationMode.directional),
    child: Theme(
      data: tvTheme(Theme.of(context)),
      child: Shortcuts(
        shortcuts: tvVerticalArrows,
        child: Actions(
          actions: {
            TvMoveIntent: _TvMoveAction(),
            DirectionalFocusIntent: _RevealingDirectionalAction(),
          },
          child: child,
        ),
      ),
    ),
  );
}

/// Up/down on a TV remote. A control that keeps the arrows for itself (a
/// radio group) maps them back to these, so they still move on.
const tvVerticalArrows = <ShortcutActivator, Intent>{
  SingleActivator(LogicalKeyboardKey.arrowUp): TvMoveIntent(forward: false),
  SingleActivator(LogicalKeyboardKey.arrowDown): TvMoveIntent(forward: true),
};

/// A screen laid out in tiles that all fit (TV Home, the picker): there,
/// up/down move to the tile above or below, as left/right move across.
class TvGrid extends StatelessWidget {
  const TvGrid({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Shortcuts(
    shortcuts: const {
      SingleActivator(LogicalKeyboardKey.arrowUp): DirectionalFocusIntent(TraversalDirection.up),
      SingleActivator(LogicalKeyboardKey.arrowDown): DirectionalFocusIntent(
        TraversalDirection.down,
      ),
    },
    child: child,
  );
}

/// Moves focus to the next or previous control in reading order.
class TvMoveIntent extends Intent {
  const TvMoveIntent({required this.forward});

  final bool forward;
}

class _TvMoveAction extends Action<TvMoveIntent> {
  @override
  bool isEnabled(TvMoveIntent intent) {
    final node = primaryFocus;
    // Text fields keep their arrows.
    return node != null && node.context?.widget is! EditableText;
  }

  @override
  void invoke(TvMoveIntent intent) {
    final node = primaryFocus!;
    // Stop at the first and last control rather than wrap around.
    final scope = node is FocusScopeNode ? node : node.nearestScope;
    scope?.traversalEdgeBehavior = TraversalEdgeBehavior.stop;
    intent.forward ? node.nextFocus() : node.previousFocus();
    _reveal(node);
  }
}

/// Left/right as usual, then bring the control on screen like up/down.
class _RevealingDirectionalAction extends DirectionalFocusAction {
  @override
  void invoke(DirectionalFocusIntent intent) {
    final node = primaryFocus;
    super.invoke(intent);
    if (node != null) _reveal(node);
  }
}

/// Once focus has moved away from [from] (it moves in a microtask), scrolls
/// the newly focused control on screen: moving focus doesn't always scroll by
/// itself, and a ring below the fold shows nothing.
void _reveal(FocusNode from) => scheduleMicrotask(() {
  final focused = primaryFocus;
  final context = focused?.context;
  if (context == null || focused == from) return;
  final viewport = Scrollable.maybeOf(context)?.context.findRenderObject();
  if (viewport is! RenderBox || !viewport.hasSize) return;
  final top = viewport.localToGlobal(Offset.zero).dy;
  // Up from the bar below a list (the picker's Start) lands below it.
  final below = focused!.rect.bottom > top + viewport.size.height;
  final above = focused.rect.top < top;
  if (!below && !above) return;
  unawaited(
    Scrollable.ensureVisible(
      context,
      duration: const Duration(milliseconds: 150),
      alignmentPolicy: below
          ? ScrollPositionAlignmentPolicy.keepVisibleAtEnd
          : ScrollPositionAlignmentPolicy.keepVisibleAtStart,
    ),
  );
});

/// [theme] with a focus ring that reads at ten feet: a thick border in the
/// text colour and a stronger tint behind lists and tiles.
ThemeData tvTheme(ThemeData theme) {
  final c = theme.colorScheme;
  final ring = BorderSide(color: c.onSurface, width: 4);
  WidgetStateProperty<BorderSide?> side(BorderSide? normal) =>
      WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.focused) ? ring : normal);
  final tint = c.primary.withValues(alpha: 0.22);
  WidgetStateProperty<Color?> overlay() =>
      WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.focused) ? tint : null);
  ButtonStyle button(BorderSide? normal) =>
      ButtonStyle(side: side(normal), overlayColor: overlay());
  return theme.copyWith(
    focusColor: tint,
    filledButtonTheme: FilledButtonThemeData(style: button(null)),
    outlinedButtonTheme: OutlinedButtonThemeData(style: button(BorderSide(color: c.outline))),
    textButtonTheme: TextButtonThemeData(style: button(null)),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: button(null).merge(theme.elevatedButtonTheme.style),
    ),
    iconButtonTheme: IconButtonThemeData(style: button(null)),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: ButtonStyle(
        overlayColor: overlay(),
        side: side(BorderSide(color: c.outline)),
      ),
    ),
    radioTheme: RadioThemeData(overlayColor: overlay()),
    switchTheme: SwitchThemeData(overlayColor: overlay()),
    sliderTheme: theme.sliderTheme.copyWith(overlayColor: tint),
  );
}

/// A block of text the D-pad can stop on, on TV only, so a long page scrolls
/// as the remote moves down it. Highlighted while focused.
class TvReadable extends StatelessWidget {
  const TvReadable({super.key, required this.child, this.autofocus = false});

  final Widget child;

  /// Whether the block takes focus when its screen opens (on TV).
  final bool autofocus;

  @override
  Widget build(BuildContext context) {
    final tv = MediaQuery.navigationModeOf(context) == NavigationMode.directional;
    final theme = Theme.of(context);
    return Focus(
      autofocus: tv && autofocus,
      canRequestFocus: tv,
      skipTraversal: !tv,
      child: Builder(
        builder: (context) => Container(
          padding: tv ? const EdgeInsets.all(8) : EdgeInsets.zero,
          decoration: BoxDecoration(
            color: Focus.of(context).hasFocus ? theme.colorScheme.secondaryContainer : null,
            borderRadius: BorderRadius.circular(8),
          ),
          child: child,
        ),
      ),
    );
  }
}
