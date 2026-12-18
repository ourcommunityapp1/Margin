import 'dart:math' as math;

import 'package:flutter/physics.dart';
import 'package:flutter/widgets.dart';

/// The viewport owns normal scrolling and the return spring. At an edge we
/// cancel just its overscroll, then give each slice a share of that motion.
class TodayPull extends ChangeNotifier {
  TodayPull(TickerProvider vsync) {
    scroll.addListener(_follow);
    for (final stiffness in [390.0, 245.0, 170.0, 130.0]) {
      _links.add((
        lag: AnimationController.unbounded(vsync: vsync)..addListener(notifyListeners),
        spring: SpringDescription.withDampingRatio(mass: 1, stiffness: stiffness, ratio: .85),
      ));
    }
  }

  final scroll = ScrollController();
  final _links = <({AnimationController lag, SpringDescription spring})>[];
  double _edge = 0;
  double _pull = 0;
  int _leader = 0;
  int? _hit;

  // Descendants receive the down event before the enclosing viewport. A
  // gesture in the blank area below the plan starts at the last slice.
  void begin(PointerDownEvent event, int last) {
    _leader = _hit ?? (event.localPosition.dy < 190 ? 0 : last);
    _hit = null;
  }

  void _follow() {
    final p = scroll.position;
    final edge = p.pixels.clamp(p.minScrollExtent, p.maxScrollExtent) - p.pixels;
    if (edge == _edge) return;
    _edge = edge;
    // Less room to compress against the greeting than to open below it.
    final limit = edge < 0 && p.maxScrollExtent < 100 ? 26.0 : 94.0;
    final next = edge / (1 + edge.abs() / limit);
    final delta = next - _pull;
    _pull = next;
    for (final link in _links) {
      final lag = link.lag;
      final start = (lag.value + delta).clamp(-45.0, 45.0);
      lag.animateWith(SpringSimulation(link.spring, start, 0, lag.velocity, snapToEnd: true));
    }
    // The viewport can retarget the springs before their next tick during a fling.
    notifyListeners();
  }

  double _shift(int index) {
    if (index == -2) return -_edge;
    if (index == -1) return -_edge + _pull * (_pull < 0 ? .50 : .09);
    final distance = math.min(_links.length, (index - _leader).abs());
    // Each intervening link stretches with speed, then relaxes to a small
    // resting tension. Keep compression within the padding between rows.
    double trail = 0;
    for (var i = 0; i < distance; i++) {
      final tension = _links[i].lag.value + .28 * _pull;
      final span = const [13.0, 11.0, 8.0, 6.0][i];
      trail += span * tension / (15 + tension.abs());
    }
    final movement = _pull - trail.clamp(-_pull.abs() * .85, _pull.abs() * .85);
    return -_edge + math.max(-26.0, movement);
  }

  Widget slice(int index, Widget child) => AnimatedBuilder(
    animation: this,
    builder: (_, child) => Transform.translate(offset: Offset(0, _shift(index)), child: child),
    child: Listener(behavior: HitTestBehavior.opaque, onPointerDown: (_) => _hit = math.max(0, index), child: child),
  );

  @override
  void dispose() {
    scroll.dispose();
    for (final link in _links) {
      link.lag.dispose();
    }
    super.dispose();
  }
}
