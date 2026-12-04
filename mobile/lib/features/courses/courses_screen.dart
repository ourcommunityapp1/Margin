// Learn (src/app/heir/courses/page.tsx, owner 2026-12-01): a search bar (opens Discover), Up next (the next verse or
// question of each course in the plan), In your plan, then every other course on its shelf. Every shelf is a row of big
// cards that snaps one card at a time: one whole card and a quarter of the next show. Each card has the course's own
// window, dim, with the soft moving light crossing it, and the window's colours blurred behind.

import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/household.dart' show dailyCourse;
import '../../engine/content.dart';
import '../../engine/dayplan.dart' show startedCourses;
import '../../engine/lesson.dart' show unitsFor;
import '../../engine/path.dart';
import '../../engine/types.dart';
import '../../state/clock.dart';
import '../../state/household.dart';
import '../../engine/memory.dart' show partMemories;
import '../../state/item_stats.dart' show itemStrength;
import '../../state/learn_shelves.dart';
import 'course_screen.dart' show ItemRow;
import '../window/appear_window.dart';
import '../window/glass_window.dart';
import '../window/light.dart';
import '../../ui/screen_parts.dart';
import '../../ui/theme.dart';
import '../../ui/widgets.dart';

class CoursesScreen extends ConsumerWidget {
  const CoursesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final k = context.k;
    final track = ref.watch(meProvider)?.track ?? Track.adult;
    final mine = ref.watch(myProgressProvider);
    final now = ref.watch(clockProvider)();
    final plan = ref.watch(householdProvider).plan;
    final daily = courseFor(dailyCourse(plan));
    final mineCourses = startedCourses(mine, track, daily?.id, plan?.removed ?? const [], plan?.verses ?? const []);
    final s = learnShelves(mineCourses: mineCourses, planVerses: plan?.verses ?? const [], mine: mine, track: track);
    final myVerses = [for (final id in plan?.verses ?? const <String>[]) ?getItem(id)];
    final mems = partMemories(mine.log, mine.partSnap);
    var n = 0; // keeps neighbouring windows' lights out of step

    Widget courseCard(Course c) {
      final w = partWindow(c, track, mine, now);
      final items = courseItems(c);
      final stats = courseStats(items, track, mine);
      final started = items.any((i) => unitsFor(i, track).any((u) => mine.units.contains(u.key)));
      final status = stats.learned >= stats.total
          ? 'Finished'
          : started
          ? '${stats.learned} of ${stats.total} learned'
          : '';
      return _ShelfCard(
        w: w,
        label: '${c.title} window',
        title: c.title,
        sub: status.isNotEmpty ? status : c.short,
        share: started ? stats.learned / stats.total : null,
        delay: (n++) * 0.37,
        onTap: () => context.push('/courses/${c.id}'),
      );
    }

    Widget row(String title, List<Widget> cards) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Semantics(
            header: true,
            child: Text(
              title,
              style: serif(20, weight: FontWeight.w600, color: k.ink, height: 1.2),
            ),
          ),
        ),
        const SizedBox(height: 12),
        // Keyed by shelf, so each row keeps its own sideways position when shelves come and go (Up next empties, a course
        // joins the plan) and when you come back from a course or verse.
        _SnapRow(key: PageStorageKey<String>('learn-$title'), cards: cards),
      ],
    );

    return KPage(
      children: [
        const KTitle('Learn'),
        Semantics(
          button: true,
          label: 'Search verses, topics and courses',
          excludeSemantics: true,
          child: Material(
            color: k.card,
            shape: const StadiumBorder(),
            child: InkWell(
              customBorder: const StadiumBorder(),
              onTap: () => context.push('/discover'),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 48),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    children: [
                      KIcon('<circle cx="11" cy="11" r="7"/><path d="M20 20l-4-4"/>', size: 18, color: k.muted, strokeWidth: 2.2),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Search verses, topics, courses',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: sans(15, color: k.muted),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        // The verses and passages chosen one by one (the plan's own verses), each with its level and strength. They come up
        // in Today's plan and reviews like any course verse, and light no window.
        if (myVerses.isNotEmpty) ...[
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Semantics(header: true, child: Text('My verses', style: serif(20, weight: FontWeight.w600, color: k.ink, height: 1.2))),
          ),
          KCard(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final (i, item) in myVerses.indexed)
                  ItemRow(
                    item: item,
                    first: i == 0,
                    mine: mine,
                    track: track,
                    now: now,
                    strength: unitsFor(item, track).every((u) => mine.units.contains(u.key)) ? itemStrength(mine, item.id, now, mems) : null,
                    learned: unitsFor(item, track).every((u) => mine.units.contains(u.key)),
                  ),
              ],
            ),
          ),
        ],
        if (s.upNext.isNotEmpty)
          row('Up next', [
            for (final (:item, :course) in s.upNext)
              if (course ?? daily ?? courses.first case final c)
                _ShelfCard(
                  w: partWindow(c, track, mine, now),
                  label: '${c.title} window',
                  kicker: c.title,
                  title: getCollection(item.collection)?.unit == 'Question' ? 'Question ${item.number}' : itemLabel(item),
                  sub: getCollection(item.collection)?.unit == 'Question' ? item.prompt : item.text,
                  action: 'Learn · 2 min',
                  delay: (n++) * 0.37,
                  onTap: () => context.push('/item/${Uri.encodeComponent(item.id)}'),
                ),
          ]),
        if (s.plan.isNotEmpty) row('In your plan', [for (final c in s.plan) courseCard(c)]),
        for (final r in s.rows) row(r.title, [for (final c in r.list) courseCard(c)]),
      ],
    );
  }
}

/// A row of cards that bleeds to the screen's edges and snaps one card at a time. The first card sits under the shelf's title;
/// the others settle in the middle of the screen, with the neighbours peeking in at the sides. A card is (row width − 12) / 1.25 wide.
class _SnapRow extends StatelessWidget {
  const _SnapRow({super.key, required this.cards});
  final List<Widget> cards;
  static const _gap = 12.0;

  @override
  Widget build(BuildContext context) {
    final pad = MediaQuery.paddingOf(context);
    final left = KSize.pageSide + pad.left, right = KSize.pageSide + pad.right;
    return LayoutBuilder(
      builder: (context, c) {
        final cw = ((c.maxWidth - _gap) / 1.25).floorToDouble();
        final full = c.maxWidth + left + right;
        return _Bleed(
          left: left,
          right: right,
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            physics: _SnapPhysics(count: cards.length, extent: cw + _gap, card: cw, lead: left + 4),
            // The first card starts under the shelf's title (the title has 4 px of its own); room at the end so the last card can centre.
            padding: EdgeInsets.fromLTRB(left + 4, 0, (full - cw) / 2, 4),
            clipBehavior: Clip.none,
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final (i, card) in cards.indexed) ...[if (i > 0) const SizedBox(width: _gap), SizedBox(width: cw, child: card)],
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Lays its child out wider than itself by [left] and [right], reaching past the page's side margins to the screen's edges,
/// and takes the child's height.
class _Bleed extends SingleChildRenderObjectWidget {
  const _Bleed({required this.left, required this.right, super.child});
  final double left, right;

  @override
  _RenderBleed createRenderObject(BuildContext context) => _RenderBleed(left, right);

  @override
  void updateRenderObject(BuildContext context, _RenderBleed r) => r
    ..left = left
    ..right = right;
}

class _RenderBleed extends RenderProxyBox {
  _RenderBleed(this._left, this._right);
  double _left, _right;
  set left(double v) {
    if (v == _left) return;
    _left = v;
    markNeedsLayout();
  }

  set right(double v) {
    if (v == _right) return;
    _right = v;
    markNeedsLayout();
  }

  @override
  void performLayout() {
    final w = constraints.maxWidth;
    child!.layout(BoxConstraints.tightFor(width: w + _left + _right), parentUsesSize: true);
    size = constraints.constrain(Size(w, child!.size.height));
  }

  @override
  double computeMinIntrinsicHeight(double width) => child?.getMinIntrinsicHeight(width + _left + _right) ?? 0;

  @override
  double computeMaxIntrinsicHeight(double width) => child?.getMaxIntrinsicHeight(width + _left + _right) ?? 0;

  @override
  void paint(PaintingContext context, Offset offset) => context.paintChild(child!, offset - Offset(_left, 0));

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) => result.addWithPaintOffset(
    offset: Offset(-_left, 0),
    position: position,
    hitTest: (r, p) => child!.hitTest(r, position: p),
  );

  @override
  bool hitTest(BoxHitTestResult result, {required Offset position}) {
    // The bled edges take touches too (swiping from the screen's edge).
    if (position.dx < -_left || position.dx > size.width + _right || position.dy < 0 || position.dy > size.height) return false;
    if (hitTestChildren(result, position: position)) {
      result.add(BoxHitTestEntry(this, position));
      return true;
    }
    return false;
  }

  @override
  void applyPaintTransform(RenderBox child, Matrix4 transform) => transform.translateByDouble(-_left, 0, 0, 1);
}

class _SnapPhysics extends ScrollPhysics {
  const _SnapPhysics({super.parent, required this.count, required this.extent, required this.card, required this.lead});
  final int count;
  final double extent, card, lead;

  @override
  _SnapPhysics applyTo(ScrollPhysics? ancestor) => _SnapPhysics(parent: buildParent(ancestor), count: count, extent: extent, card: card, lead: lead);

  /// The first card rests with its left edge under the shelf's title; every other card rests in the middle of the screen.
  List<double> _targets(ScrollMetrics m) => [
    for (var i = 0; i < count; i++)
      i == 0 ? m.minScrollExtent : (lead + i * extent + card / 2 - m.viewportDimension / 2).clamp(m.minScrollExtent, m.maxScrollExtent),
  ];

  @override
  Simulation? createBallisticSimulation(ScrollMetrics position, double velocity) {
    if (position.outOfRange || count < 2) return super.createBallisticSimulation(position, velocity);
    final tol = toleranceFor(position);
    final t = _targets(position);
    final x = position.pixels;
    double target;
    if (velocity > tol.velocity) {
      target = t.firstWhere((v) => v > x + 0.5, orElse: () => t.last);
    } else if (velocity < -tol.velocity) {
      target = t.lastWhere((v) => v < x - 0.5, orElse: () => t.first);
    } else {
      target = t.reduce((a, b) => (a - x).abs() <= (b - x).abs() ? a : b);
    }
    if ((target - x).abs() < tol.distance) return null;
    return ScrollSpringSimulation(spring, x, target, velocity, tolerance: tol);
  }

  @override
  bool get allowImplicitScrolling => false;
}

/// One big card: the course's window in the middle, dim, with the soft moving light crossing it, the window's colours
/// blurred and dark behind, then the words.
class _ShelfCard extends StatelessWidget {
  const _ShelfCard({
    required this.w,
    required this.label,
    required this.title,
    required this.onTap,
    required this.delay,
    this.kicker,
    this.sub,
    this.action,
    this.share,
  });
  final PartWindow w;
  final String label, title;
  final String? kicker, sub, action;
  final double? share;
  final double delay;
  final VoidCallback onTap;

  static const _ink = Color(0xFFF4EFE6), _cream = Color(0xFFF3D8B6);

  @override
  Widget build(BuildContext context) {
    final r = BorderRadius.circular(26);
    return Semantics(
      button: true,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: r,
          boxShadow: const [BoxShadow(color: Color(0x3814181C), blurRadius: 34, offset: Offset(0, 14))],
        ),
        child: ClipRRect(
          borderRadius: r,
          child: Material(
            color: const Color(0xFF15181B),
            child: InkWell(
              onTap: onTap,
              child: Stack(
                children: [
                  // The window's own colours, blurred and dark.
                  Positioned.fill(
                    child: ExcludeSemantics(
                      child: Transform.scale(
                        scale: 1.5,
                        child: Opacity(
                          opacity: 0.85,
                          child: ImageFiltered(
                            imageFilter: ui.ImageFilter.blur(sigmaX: 20, sigmaY: 20, tileMode: TileMode.decal),
                            child: ColorFiltered(
                              colorFilter: ColorFilter.matrix(_saturateDim(1.4, 0.42)),
                              child: Image.asset('assets/glass/${w.base}/glass-mini.webp', fit: BoxFit.cover, filterQuality: FilterQuality.low),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const Positioned.fill(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [Color(0x1A15181B), Color(0x8C15181B)],
                        ),
                      ),
                    ),
                  ),
                  Positioned.fill(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        borderRadius: r,
                        border: Border.all(color: const Color(0x0FFFFFFF)),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 24, 20, 22),
                    // Full width, so the column is centred on the card whatever its words: inside a Stack a column only
                    // as wide as its widest line is pinned to the left, and short cards sat off to one side.
                    child: SizedBox(
                      width: double.infinity,
                      child: Column(
                        children: [
                          const SizedBox(height: 2),
                          DecoratedBox(
                            decoration: const BoxDecoration(
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(color: Color(0xFF0B0D0F), spreadRadius: 4),
                                BoxShadow(color: Color(0x24FFC88C), blurRadius: 34),
                              ],
                            ),
                            child: AppearWindow(
                              mini: true,
                              glow: true,
                              base: w.base,
                              lit: w.lit,
                              dusty: w.dusty,
                              share: w.share,
                              size: 150,
                              started: w.started,
                              beam: CircleMotion(delay: delay),
                              label: label,
                            ),
                          ),
                          const SizedBox(height: 14),
                          if (kicker != null) ...[
                            Text(
                              kicker!,
                              textAlign: TextAlign.center,
                              style: sans(12.5, weight: FontWeight.w600, color: const Color(0xFFA9A196)),
                            ),
                            const SizedBox(height: 6),
                          ],
                          Text(
                            title,
                            textAlign: TextAlign.center,
                            style: serif(22, weight: FontWeight.w500, color: _ink, height: 1.2),
                          ),
                          if (sub != null) ...[
                            const SizedBox(height: 6),
                            // Two lines, always (the cards in a row line up).
                            ConstrainedBox(
                              constraints: BoxConstraints(minHeight: MediaQuery.textScalerOf(context).scale(14) * 1.45 * 2),
                              child: Text(
                                sub!,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                textAlign: TextAlign.center,
                                style: sans(14, color: const Color(0xFFCFC8BB), height: 1.45),
                              ),
                            ),
                          ],
                          const Spacer(),
                          if (share != null) ...[
                            const SizedBox(height: 8),
                            FractionallySizedBox(
                              widthFactor: 0.7,
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(9),
                                child: LinearProgressIndicator(
                                  value: share!.clamp(0, 1),
                                  minHeight: 5,
                                  backgroundColor: const Color(0x1FFFFFFF),
                                  color: _cream,
                                ),
                              ),
                            ),
                          ],
                          if (action != null) ...[
                            const SizedBox(height: 10),
                            DecoratedBox(
                              decoration: BoxDecoration(color: _cream, borderRadius: BorderRadius.circular(99)),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                                child: Text(
                                  action!,
                                  style: sans(14.5, weight: FontWeight.w700, color: const Color(0xFF15181B)),
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  static List<double> _saturateDim(double s, double b) {
    const lr = 0.2126, lg = 0.7152, lb = 0.0722;
    final sr = (1 - s) * lr, sg = (1 - s) * lg, sb = (1 - s) * lb;
    return [
      (sr + s) * b, sg * b, sb * b, 0, 0, //
      sr * b, (sg + s) * b, sb * b, 0, 0,
      sr * b, sg * b, (sb + s) * b, 0, 0,
      0, 0, 0, 1, 0,
    ];
  }
}
