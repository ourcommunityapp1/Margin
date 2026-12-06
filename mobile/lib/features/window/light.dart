// How much of a part's window is lit (a port of src/app/heir/ui/glass/light.ts): each question owns an equal share of
// the glass, lit in proportion to how many of its parts have been learned. Overdue reviews do not dim a pane (they show on the stones).
// Each part of a course has its own round window; the one you see is the part you're working in.
//
// A window is never lit more than has been earned: its lit share never exceeds the share of parts learned.

import 'dart:math' as math;

import '../../engine/content.dart';
import '../../engine/lesson.dart' show unitsFor;
import '../../engine/progress.dart';
import '../../engine/types.dart';

// Each course has its own window, one round panel per part.
// Shorter Catechism: the Good Shepherd (St Barnabas, Mount Eden). Larger Catechism: the north rose of Chartres Cathedral.
// The Creeds: two medallions of the Good Samaritan window at Chartres. First Verses: Jesus and the children; Christmas:
// the Nativity (Sacred Heart Church, New Philadelphia, Ohio). The other Bible courses are credited in pieces.json.
const _windows = <String, List<String>>{
  'first-verses': ['sh-children'],
  'christmas': ['sh-nativity'],
  'psalm-23': ['psalm-23'],
  'lords-prayer': ['lords-prayer'],
  'shema': ['shema'],
  'ten-commandments': ['ten-commandments'],
  'fear-peace': ['fear-peace'],
  'gospel': ['gospel'],
  'who-god-is': ['who-god-is'],
  'easter': ['easter'],
  'westminster-shorter': ['gsc-a', 'gsc-b', 'gsc-c'],
  'westminster-larger': ['rose-chartres'],
  'creeds': ['chartres-m1', 'chartres-m2'],
};

/// The name of the window folder for a course's part (`assets/glass/NAME`).
String windowBase(String courseId, int partIndex) {
  final list = _windows[courseId] ?? _windows['westminster-shorter']!;
  return list[partIndex % list.length];
}

class Light {
  const Light(this.lit, this.dusty, this.share);

  /// Per item: the share of its parts learned (0 to 1).
  final List<double> lit;

  /// Per item: learned, but due for a refresh.
  final List<bool> dusty;

  /// The share of the whole window lit, 0 to 1.
  final double share;
}

Light windowLight(List<Item> items, Track track, MemberProgress p, DateTime now) {
  final learned = p.units.toSet();
  final lit = [
    for (final item in items)
      () {
        final units = unitsFor(item, track);
        return units.isEmpty ? 0.0 : units.where((u) => learned.contains(u.key)).length / units.length;
      }(),
  ];
  // A learned pane stays lit: overdue reviews show on the stones (which fade), not as dimmer panes (owner, 2026-12-03).
  final dusty = List<bool>.filled(items.length, false);
  final share = lit.fold<double>(0, (a, b) => a + b) / (items.isEmpty ? 1 : items.length);
  return Light(lit, dusty, share);
}

class PartWindow {
  const PartWindow({required this.index, required this.count, required this.title, required this.base, required this.items, required this.light, required this.started});
  final int index, count;

  /// Any part of the course has been learned: its window holds still (nothing moves behind it).
  final bool started;
  final String title, base;
  final List<Item> items;
  final Light light;

  List<double> get lit => light.lit;
  List<bool> get dusty => light.dusty;
  double get share => light.share;
}

/// The window for one part, or for the part you're working in: the first with a question not yet fully lit.
PartWindow partWindow(Course course, Track track, MemberProgress p, DateTime now, [int? index]) {
  final parts = courseParts(course);
  final lights = [for (final part in parts) windowLight(part.items, track, p, now)];
  final open = lights.indexWhere((l) => l.lit.any((f) => f < 1));
  final at = (index ?? (open == -1 ? parts.length - 1 : open)).clamp(0, parts.length - 1);
  final learned = p.units.toSet();
  final started = courseItems(course).any((i) => unitsFor(i, track).any((u) => learned.contains(u.key)));
  return PartWindow(index: at, count: parts.length, title: parts[at].title, base: windowBase(course.id, at), items: parts[at].items, light: lights[at], started: started);
}

/// Which part an item is in.
int partOf(Course course, String itemId) {
  final i = courseParts(course).indexWhere((part) => part.items.any((x) => x.id == itemId));
  return i < 0 ? 0 : i;
}

/// The window a Today card shows: for a review, the part holding most of what's due; otherwise the part you're in.
PartWindow windowFor(Course course, String kind, Track track, MemberProgress p, DateTime now) {
  if (kind == 'review' || kind == 'fix') {
    final ids = courseItems(course).map((i) => i.id).toSet();
    final counts = <int, int>{};
    for (final d in dueCards(p, now, ids)) {
      final at = partOf(course, d.itemId);
      counts[at] = (counts[at] ?? 0) + 1;
    }
    if (counts.isNotEmpty) {
      final best = counts.entries.reduce((a, b) => b.value > a.value ? b : a);
      return partWindow(course, track, p, now, best.key);
    }
  }
  return partWindow(course, track, p, now);
}

final _sweepCache = Expando<Map<String, List<int>>>('sweepOrder');

/// A question's panes in the order the light should reach them (a port of `sweepOrder` in src/app/heir/ui/glass/light-motion.ts).
/// Panes are listed by id, which jumps all over the glass, so lighting them in that order looks like random panes. This order starts
/// at the pane that comes first going clockwise from the top (the way the gold arc runs), then always steps to the nearest pane not
/// yet lit, so a part-way fraction is one connected patch. [centres] is `pieces.json`'s list of pane centres (0 to 1), by id - 1.
List<int> sweepOrder(List<int> ids, List<List<double>>? centres) {
  if (centres == null || ids.length < 3) return ids;
  final key = ids.join(',');
  final byKey = _sweepCache[centres] ??= {};
  final hit = byKey[key];
  if (hit != null) return hit;
  const tau = math.pi * 2;
  List<double> at(int id) => id - 1 >= 0 && id - 1 < centres.length ? centres[id - 1] : const [0.5, 0.5];
  double angle(int id) => (math.atan2(at(id)[1] - 0.5, at(id)[0] - 0.5) + math.pi / 2 + tau) % tau;
  // The start: first clockwise after the widest gap between neighbouring angles.
  final byAngle = [for (final id in ids) (id: id, a: angle(id))]..sort((x, y) => x.a != y.a ? x.a.compareTo(y.a) : x.id.compareTo(y.id));
  var start = byAngle.first.id;
  var widest = -1.0;
  for (var i = 0; i < byAngle.length; i++) {
    final next = byAngle[(i + 1) % byAngle.length];
    var gap = (next.a - byAngle[i].a + tau) % tau;
    if (gap == 0) gap = tau;
    if (gap > widest) {
      widest = gap;
      start = next.id;
    }
  }
  final left = ids.toSet()..remove(start);
  final out = [start];
  var cur = start;
  while (left.isNotEmpty) {
    final c = at(cur);
    var best = -1;
    var bd = double.infinity;
    for (final id in left) {
      final p = at(id);
      final d = (p[0] - c[0]) * (p[0] - c[0]) + (p[1] - c[1]) * (p[1] - c[1]);
      if (d < bd || (d == bd && id < best)) {
        bd = d;
        best = id;
      }
    }
    out.add(best);
    left.remove(best);
    cur = best;
  }
  return byKey[key] = out;
}

final _clockCache = Expando<List<int>>('clockwiseOrder');

/// Every pane id, in the order a clockwise sweep from 12 o'clock reaches it (by the angle of the pane's centre, nearest the
/// middle first when two share an angle). A window lights its first N panes in this order, so the lit part is always one
/// wedge that starts at the top and runs clockwise, the same way the gold arc grows.
List<int> clockwiseOrder(int count, List<List<double>> centres) {
  final hit = _clockCache[centres];
  if (hit != null) return hit;
  const tau = math.pi * 2;
  final keyed = <({int id, double a, double r})>[
    for (var id = 1; id <= count && id - 1 < centres.length; id++)
      (
        id: id,
        a: (math.atan2(centres[id - 1][1] - 0.5, centres[id - 1][0] - 0.5) + math.pi / 2 + tau) % tau,
        r: math.pow(centres[id - 1][0] - 0.5, 2) + math.pow(centres[id - 1][1] - 0.5, 2) as double,
      ),
  ]..sort((x, y) => x.a != y.a ? x.a.compareTo(y.a) : x.r != y.r ? x.r.compareTo(y.r) : x.id.compareTo(y.id));
  return _clockCache[centres] = [for (final k in keyed) k.id];
}

/// How many panes a window with these item fractions has lit: the share earned, never rounded up past it.
int panesLit(int count, List<double> lit) {
  if (lit.isEmpty) return 0;
  final sum = lit.fold<double>(0, (t, f) => t + f.clamp(0.0, 1.0));
  return (sum / lit.length * count + 1e-9).floor().clamp(0, count);
}

/// Where each item's share of the lit panes ends, as a count of panes (cumulative), for giving each pane its item's dust.
List<int> _itemEnds(int count, List<double> lit) {
  var sum = 0.0;
  return [
    for (final f in lit) (sum += f.clamp(0.0, 1.0), (sum / lit.length * count + 1e-9).floor().clamp(0, count)).$2,
  ];
}

/// Which panes light, per pane id: 0 dark, 1 lit, 2 dusty (lit but due for a refresh). With [centres] the lit panes are the first
/// ones in [clockwiseOrder], as many as the window's total progress earns. Dust follows the item whose share a pane falls in.
/// Without [centres] (an old data file), item i of n owns an even share of [flat] and lights the first part of it.
List<int> paneStates({required int count, required List<int> flat, required List<double> lit, List<bool>? dusty, List<List<double>>? centres}) {
  final state = List<int>.filled(count + 1, 0);
  final n = lit.length;
  if (centres != null) {
    final order = clockwiseOrder(count, centres);
    final on = panesLit(count, lit).clamp(0, order.length);
    final ends = _itemEnds(count, lit);
    var item = 0;
    for (var k = 0; k < on; k++) {
      while (item < n - 1 && k >= ends[item]) {
        item++;
      }
      state[order[k]] = (dusty != null && item < dusty.length && dusty[item]) ? 2 : 1;
    }
    return state;
  }
  final p = flat.length;
  for (var i = 0; i < n; i++) {
    final own = sweepOrder(flat.sublist((i * p) ~/ n, ((i + 1) * p) ~/ n), centres);
    final on = (lit[i].clamp(0.0, 1.0) * own.length).round();
    for (var k = 0; k < on; k++) {
      state[own[k]] = (dusty != null && dusty[i]) ? 2 : 1;
    }
  }
  return state;
}
