import 'package:flutter/widgets.dart';

/// Only a deliberate drag past a scroll boundary moves the plan. A fling
/// reaching the end of a long day doesn't count as a pull.
class TodayPull {
  TodayPull(TickerProvider vsync) : offset = AnimationController.unbounded(vsync: vsync);

  final AnimationController offset;
  double _drag = 0;

  bool onScroll(ScrollNotification event) {
    if (event.depth != 0) return false;
    if (event is OverscrollNotification && event.dragDetails != null) {
      _drag -= event.overscroll;
      // Ease in beyond the dead zone and flatten out at 12 logical pixels.
      final distance = (_drag.abs() - 64).clamp(0.0, 160.0);
      final progress = distance / 160;
      offset.value = _drag.sign * 12 * progress * progress * (3 - 2 * progress);
    } else if (event is ScrollEndNotification || event is ScrollUpdateNotification || event is ScrollStartNotification) {
      _drag = 0;
      if (offset.value != 0 && !offset.isAnimating) {
        offset.animateTo(0, duration: const Duration(milliseconds: 240), curve: Curves.easeOutCubic);
      }
    }
    return false;
  }

  Widget move(Widget child, {double amount = 1}) => AnimatedBuilder(
    animation: offset,
    builder: (_, child) => Transform.translate(offset: Offset(0, amount * offset.value), child: child),
    child: child,
  );

  void dispose() => offset.dispose();
}
