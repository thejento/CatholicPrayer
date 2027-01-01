import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// What a TV remote's D-pad can reach on the current screen (T-05).
class DpadReport {
  DpadReport(this.start, this.reached, this.unreached, this.lost, this.traps, this.hidden);

  /// The control that has focus when the screen opens, or null.
  final String? start;

  /// Every control the arrows reach, starting from [start].
  final Set<String> reached;

  /// Focusable controls on the screen that no arrow press reaches.
  final Set<String> unreached;

  /// Arrow presses after which no control has focus ("from → direction").
  final Set<String> lost;

  /// Controls from which the arrows can't get back to every other control:
  /// once there, part of the screen is out of reach ("control ↛ missing").
  final Map<String, Set<String>> traps;

  /// Controls that got focus while off screen ("from → direction → control"):
  /// the ring is there but can't be seen.
  final Set<String> hidden;

  @override
  String toString() =>
      'start: $start\nreached: $reached\nunreached: $unreached\nlost: $lost\ntraps: $traps\nhidden: $hidden';
}

/// Prints every move, to debug a screen.
bool debugDpad = false;

const _arrows = [
  LogicalKeyboardKey.arrowUp,
  LogicalKeyboardKey.arrowDown,
  LogicalKeyboardKey.arrowLeft,
  LogicalKeyboardKey.arrowRight,
];

/// The focusable controls of the current route that arrows may land on.
List<FocusNode> _controls() => [
  for (final node in FocusManager.instance.rootScope.descendants)
    if (node is! FocusScopeNode &&
        node.canRequestFocus &&
        !node.skipTraversal &&
        node.context != null &&
        node.context!.mounted &&
        ModalRoute.of(node.context!)?.isCurrent != false &&
        node.rect.width > 0)
      node,
];

/// A readable name for a control: its key, or the texts and tooltip inside it.
String describe(FocusNode node) {
  final context = node.context!;
  String? name;
  context.visitAncestorElements((e) {
    final key = e.widget.key;
    if (key is ValueKey<String>) name = key.value;
    if (key is ValueKey<String> || e.widget is Scaffold) return false;
    return true;
  });
  final texts = <String>[];
  void visit(Element e) {
    final w = e.widget;
    if (w is Text) texts.add(w.data ?? w.textSpan!.toPlainText());
    if (w is Tooltip && w.message != null) texts.add(w.message!);
    if (texts.length < 2) e.visitChildren(visit);
  }

  (context as Element).visitChildren(visit);
  final label = texts.isEmpty ? null : texts.join(' / ');
  return [?name, ?label].join(': ').ifEmpty('${context.widget.runtimeType}@${node.rect.center}');
}

extension on String {
  String ifEmpty(String other) => this == '' ? other : this;
}

/// Walks the screen with the four arrows from the focused control, as a
/// remote would, and reports what it can and can't reach.
///
/// Arrow presses may change the screen (the Rosary's left/right move a step);
/// the walk keeps going from whatever is then on screen.
Future<DpadReport> exploreWithDpad(WidgetTester tester) async {
  final first = FocusManager.instance.primaryFocus;
  final controls = _controls();
  final start = controls.contains(first) ? describe(first!) : null;
  final seen = <String>{?start};
  final lost = <String>{};
  final queue = <String>[?start];
  final edges = <String, Set<String>>{};
  final hidden = <String>{};
  final screen = Offset.zero & tester.view.physicalSize / tester.view.devicePixelRatio;
  if (start == null && controls.isNotEmpty) {
    // Nothing focused: a remote's first press goes to the first control.
    queue.add(describe(controls.first));
    seen.add(queue.first);
    lost.add('<screen opened> → nothing focused');
  }
  while (queue.isNotEmpty) {
    final name = queue.removeAt(0);
    for (final arrow in _arrows) {
      final node = _controls().where((n) => describe(n) == name).firstOrNull;
      if (node == null) {
        if (debugDpad) debugPrint('  $name gone');
        break;
      }
      node.requestFocus();
      // On screen, as it would be when reached with the remote.
      await Scrollable.ensureVisible(node.context!);
      await tester.pumpAndSettle();
      // Forget the last moves: going back the way focus came uses them.
      FocusTraversalGroup.maybeOf(node.context!)?.invalidateScopeData(node.nearestScope!);
      // Pressed again while the page scrolls towards the next control.
      FocusNode? now;
      for (var i = 0; i < 12; i++) {
        await tester.sendKeyEvent(arrow);
        await tester.pumpAndSettle();
        now = FocusManager.instance.primaryFocus;
        if (now != node) break;
      }
      if (now == null || !_controls().contains(now)) {
        lost.add('$name → ${arrow.keyLabel}');
        if (debugDpad && now?.context != null) {
          final chain = <String>[];
          now!.context!.visitAncestorElements((e) {
            chain.add(e.widget.runtimeType.toString());
            return chain.length < 12;
          });
          debugPrint(
            '  $name --${arrow.keyLabel}--> LOST skip=${now.skipTraversal} '
            'can=${now.canRequestFocus} rect=${now.rect} ${chain.join(' < ')}',
          );
        }
        continue;
      }
      final reached = describe(now);
      final visible = screen.intersect(now.rect);
      if (visible.height < now.rect.height / 2 || visible.width < now.rect.width / 2) {
        hidden.add('$name → ${arrow.keyLabel} → $reached');
      }
      (edges[name] ??= {}).add(reached);
      if (debugDpad) debugPrint('  $name --${arrow.keyLabel}--> $reached');
      if (seen.add(reached)) queue.add(reached);
    }
  }
  final all = {for (final n in _controls()) describe(n)};
  final traps = <String, Set<String>>{};
  for (final from in seen) {
    final out = <String>{from};
    final todo = [from];
    while (todo.isNotEmpty) {
      for (final to in edges[todo.removeLast()] ?? const <String>{}) {
        if (out.add(to)) todo.add(to);
      }
    }
    final missing = seen.difference(out);
    if (missing.isNotEmpty) traps[from] = missing;
  }
  return DpadReport(start, seen, all.difference(seen), lost, traps, hidden);
}
