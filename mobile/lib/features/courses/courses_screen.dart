// Learn opens a lesson or a practice session directly. Course covers still open the course.
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/household.dart' show dailyCourse;
import '../../data/photos.dart';
import '../../engine/content.dart';
import '../../engine/dayplan.dart' show startedCourses;
import '../../engine/types.dart';
import '../../platform/haptics.dart';
import '../../state/clock.dart';
import '../../state/household.dart';
import '../../state/learn_shelves.dart';
import '../../ui/screen_parts.dart';
import '../../ui/theme.dart';
import '../../ui/widgets.dart';
import '../window/appear_window.dart';
import '../window/glass_window.dart';
import '../window/light.dart';

const _peach = Color(0xFFF3D8B6);
const _chevron = '<path d="m9 5 7 7-7 7"/>';
const _play = '<path d="M6 3v18l14-9z" fill="black"/>';

String _courseName(Course c) => c.title.replaceFirst('Westminster ', '');
String _reference(Item item) {
  final collection = getCollection(item.collection);
  if (collection?.unit != 'Question') return itemLabel(item);
  return '${collection!.title.replaceFirst('Westminster ', '')} · Q${item.number}';
}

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
    final verses = plan?.verses ?? const <String>[];
    final s = learnShelves(mineCourses: mineCourses, planVerses: verses, mine: mine, track: track);
    final recent = practiceItems(mine, track);
    final lessons = availableLessons(s.upNext, mine, track);
    final featuredCourses = <String>{};
    final featured = s.upNext.isEmpty && mineCourses.isEmpty && verses.isEmpty
        ? lessons.where((card) => card.course != null && featuredCourses.add(card.course!.id)).take(2).toList()
        : s.upNext;
    final windows = <String, PartWindow>{};
    Widget glass(Course? course, double size) {
      if (course == null) {
        return SizedBox.square(
          dimension: size,
          child: const Center(child: KIcon(KIcons.courses, color: _peach)),
        );
      }
      final w = windows.putIfAbsent(course.id, () => partWindow(course, track, mine, now));
      return ExcludeSemantics(
        child: AppearWindow(
          key: ValueKey(w.base),
          mini: true,
          glow: true,
          base: w.base,
          lit: w.lit,
          dusty: w.dusty,
          share: w.share,
          size: size,
          started: w.started,
          beam: size > 60 ? CircleMotion(delay: courses.indexOf(course) * .37) : null,
        ),
      );
    }

    void open(String route) {
      Haptics.select();
      context.push(route);
    }

    String lesson(UpNextCard card) {
      final owner = card.course ?? homeCourse(card.item.id);
      return Uri(path: '/lesson', queryParameters: {'mode': 'learn', 'item': card.item.id, if (owner != null) 'course': owner.id}).toString();
    }

    String practice(Item item) => '/lesson?mode=item&item=${Uri.encodeQueryComponent(item.id)}';
    String coursePath(Course course) => '/courses/${course.id}';
    _Entry itemEntry(Item i, String path) => _Entry(_reference(i), itemSubtitle(i), path, homeCourse(i.id), play: true);
    _Entry courseEntry(Course c) => _Entry(c.title, c.short, coursePath(c), c);

    Widget row(_Entry e, VoidCallback onTap) => _ListRow(entry: e, image: glass(e.course, e.play ? 46 : 54), onTap: onTap);
    Future<void> showList(String title, List<_Entry> entries) async {
      final route = await showModalBottomSheet<String>(
        context: context,
        useRootNavigator: true,
        useSafeArea: true,
        isScrollControlled: true,
        backgroundColor: k.card,
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
        builder: (context) => _LibrarySheet(title: title, entries: entries, row: row),
      );
      if (context.mounted && route != null) open(route);
    }

    void allCourses() => showList('All courses', courses.map(courseEntry).toList());
    void allLessons() => showList('All lessons', [for (final card in lessons) itemEntry(card.item, lesson(card))]);

    Widget shelf(CourseRow shelf, {bool showAll = false}) {
      final wide = shelf.id == 'seasons';
      final list = shelf.id == 'church';
      return _Section(
        title: list ? 'Church essentials' : shelf.title,
        link: showAll ? 'All courses' : null,
        onTap: showAll ? allCourses : null,
        child: list
            ? Column(children: [for (final c in shelf.list) row(courseEntry(c), () => open(coursePath(c)))])
            : _SnapRow(
                key: PageStorageKey('learn-${shelf.id}'),
                fraction: wide ? .82 : .42,
                cards: [for (final c in shelf.list) _CourseCover(course: c, wide: wide, onTap: () => open(coursePath(c)))],
              ),
      );
    }

    final rows = [...s.rows];
    final life = rows.indexWhere((r) => r.id == 'life');
    if (life > 0 && s.upNext.isNotEmpty && s.plan.isNotEmpty) rows.insert(0, rows.removeAt(life));
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFF202B33), KColors.frame], stops: [0, .55]),
      ),
      child: KPage(
        top: 0,
        children: [
          const KTitle('Learn', size: 37),
          _Action(
            label: 'Search verses, topics and courses',
            onTap: () => open('/discover'),
            radius: 15,
            child: Container(
              color: k.well,
              constraints: const BoxConstraints(minHeight: 48),
              padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 10),
              child: Row(
                children: [
                  KIcon('<circle cx="11" cy="11" r="7"/><path d="M20 20l-4-4"/>', size: 19, color: k.muted),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text('Search verses, topics, courses', style: sans(14.5, color: k.muted)),
                  ),
                ],
              ),
            ),
          ),
          if (featured.isNotEmpty)
            _Section(
              title: s.upNext.isEmpty ? 'Try a lesson' : 'Up next',
              link: 'All lessons',
              onTap: allLessons,
              child: _SnapRow(
                key: const PageStorageKey('learn-up-next'),
                fraction: featured.length == 1 ? 1 : .90,
                cards: [
                  for (final (i, card) in featured.indexed)
                    _LessonCover(item: card.item, photo: [dawnPhotos[4], dawnPhotos[2], duskPhotos[1], dawnPhotos[1]][i % 4], onTap: () => open(lesson(card))),
                ],
              ),
            ),
          if (s.plan.isNotEmpty)
            _Section(
              title: 'In your plan',
              link: 'All courses',
              onTap: allCourses,
              child: _SnapRow(
                key: const PageStorageKey('learn-plan'),
                fraction: 1 / 3,
                cards: [
                  for (final (i, c) in s.plan.indexed)
                    _Action(
                      label: c.title,
                      radius: 20,
                      onTap: () => open(coursePath(c)),
                      child: Column(
                        children: [
                          _Tile(index: i, size: 104, child: glass(c, 82)),
                          const SizedBox(height: 9),
                          Text(
                            _courseName(c),
                            textAlign: TextAlign.center,
                            style: sans(14, weight: FontWeight.w600, height: 1.25, color: k.ink),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          if (recent.isNotEmpty)
            _Section(
              title: 'Practice again',
              link: recent.length > 3 ? 'See all' : null,
              onTap: recent.length > 3 ? () => showList('Practice again', [for (final i in recent) itemEntry(i, practice(i))]) : null,
              child: Column(children: [for (final item in recent.take(3)) row(itemEntry(item, practice(item)), () => open(practice(item)))]),
            ),
          for (final (index, r) in rows.indexed) shelf(r, showAll: index == 0 && s.plan.isEmpty),
          KButton('Explore all courses', onPressed: allCourses, outline: true),
        ],
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.child, this.link, this.onTap});
  final String title;
  final Widget child;
  final String? link;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final heading = Semantics(
      header: true,
      child: Text(
        title,
        style: serif(25, color: context.k.ink, weight: FontWeight.w500, height: 1.15),
      ),
    );
    final action = link == null
        ? null
        : Semantics(
            button: true,
            child: InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: onTap,
              child: Container(
                constraints: const BoxConstraints(minHeight: 44),
                padding: const EdgeInsets.only(left: 6),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(
                      child: Text(
                        link!,
                        style: sans(14, color: _peach, weight: FontWeight.w500),
                      ),
                    ),
                    const KIcon(_chevron, size: 15, color: _peach),
                  ],
                ),
              ),
            ),
          );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(2, 0, 0, 6),
          child: MediaQuery.textScalerOf(context).scale(16) > 21
              ? Column(crossAxisAlignment: CrossAxisAlignment.start, children: [heading, ?action])
              : ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 44),
                  child: Row(
                    children: [
                      Expanded(child: heading),
                      ?action,
                    ],
                  ),
                ),
        ),
        child,
      ],
    );
  }
}

/// Paint the touch feedback over photographs and give the entire card one accessible action.
class _Action extends StatelessWidget {
  const _Action({required this.label, required this.radius, required this.onTap, required this.child});
  final String label;
  final double radius;
  final VoidCallback onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) => Semantics(
    label: label,
    button: true,
    excludeSemantics: true,
    onTap: onTap,
    child: ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: Stack(
        fit: StackFit.passthrough,
        children: [
          child,
          Positioned.fill(
            child: Material(
              type: MaterialType.transparency,
              child: InkWell(onTap: onTap),
            ),
          ),
        ],
      ),
    ),
  );
}

class _PhotoCard extends StatelessWidget {
  const _PhotoCard({required this.photo, required this.child, required this.height, required this.lesson});
  final Photo photo;
  final Widget child;
  final double height;
  final bool lesson;

  @override
  Widget build(BuildContext context) => Container(
    constraints: BoxConstraints(minHeight: height),
    decoration: BoxDecoration(
      color: context.k.card,
      image: DecorationImage(image: AssetImage(photo.file), fit: BoxFit.cover),
    ),
    foregroundDecoration: BoxDecoration(
      border: Border.all(color: const Color(0x1AFFFFFF)),
      borderRadius: BorderRadius.circular(lesson ? 24 : 20),
    ),
    child: DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: lesson ? Alignment.topRight : Alignment.topCenter,
          end: lesson ? Alignment.centerLeft : Alignment.bottomCenter,
          colors: lesson ? const [Color(0x4411161C), Color(0xAF0A0C14)] : const [Color(0x0011161C), Color(0x3211161C), Color(0xEE0B0D16)],
        ),
      ),
      child: Padding(padding: EdgeInsets.all(lesson ? 21 : 14), child: child),
    ),
  );
}

class _LessonCover extends StatelessWidget {
  const _LessonCover({required this.item, required this.photo, required this.onTap});
  final Item item;
  final Photo photo;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final title = _reference(item);
    final excerpt = itemSubtitle(item);
    const ink = Color(0xFFF9F5EE);
    return _Action(
      label: 'Start lesson, $title, $excerpt',
      onTap: onTap,
      radius: 24,
      child: _PhotoCard(
        photo: photo,
        height: 208,
        lesson: true,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: serif(title.length > 18 ? 23 : 29, weight: FontWeight.w500, color: ink, height: 1.12),
            ),
            const SizedBox(height: 9),
            Text(
              excerpt,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: serif(18, color: ink, height: 1.27),
            ),
            const Spacer(),
            const SizedBox(height: 20),
            DecoratedBox(
              decoration: BoxDecoration(color: _peach, borderRadius: BorderRadius.circular(60)),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 17, vertical: 13),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const KIcon(_play, size: 14, color: KColors.frame),
                    const SizedBox(width: 7),
                    Flexible(
                      child: Text(
                        'Start lesson',
                        style: sans(14, weight: FontWeight.w700, color: KColors.frame),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CourseCover extends StatelessWidget {
  const _CourseCover({required this.course, required this.wide, required this.onTap});
  final Course course;
  final bool wide;
  final VoidCallback onTap;

  Photo get photo => switch (course.id) {
    'fear-peace' => dawnPhotos[3],
    'gospel' => dawnPhotos[1],
    'who-god-is' => duskPhotos[1],
    'christmas' => duskPhotos[2],
    'easter' => dawnPhotos[2],
    'westminster-shorter' => duskPhotos[3],
    'westminster-larger' => duskPhotos[0],
    'lords-prayer' => dawnPhotos[0],
    'psalm-23' => dawnPhotos[6],
    _ => dawnPhotos[5],
  };

  @override
  Widget build(BuildContext context) => _Action(
    label: '${course.title}, ${course.short}',
    radius: 20,
    onTap: onTap,
    child: _PhotoCard(
      photo: photo,
      lesson: false,
      height: wide ? 154 : 194,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 30),
          Text(
            _courseName(course),
            style: serif(wide ? 24 : 21, weight: FontWeight.w500, color: const Color(0xFFF9F5EE), height: 1.08),
          ),
          if (wide) ...[const SizedBox(height: 6), Text(course.short, style: sans(14, color: const Color(0xFFECEEF0), height: 1.25))],
        ],
      ),
    ),
  );
}

class _Tile extends StatelessWidget {
  const _Tile({required this.index, required this.size, required this.child});
  final int index;
  final double size;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    const colors = [Color(0xFF54483C), Color(0xFF3D3B50), Color(0xFF384943)];
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(size * .2),
        border: Border.all(color: const Color(0x19FFFFFF)),
        gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [colors[index % colors.length], context.k.card]),
      ),
      child: FittedBox(child: child),
    );
  }
}

class _Entry {
  const _Entry(this.title, this.sub, this.path, this.course, {this.play = false});
  final String title, sub, path;
  final Course? course;
  final bool play;
}

class _ListRow extends StatelessWidget {
  const _ListRow({required this.entry, required this.image, required this.onTap});
  final _Entry entry;
  final Widget image;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final k = context.k;
    return _Action(
      label: '${entry.title}, ${entry.sub}',
      onTap: onTap,
      radius: 10,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 11),
        decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: k.line.withValues(alpha: .65))),
        ),
        child: Row(
          children: [
            if (entry.play) image else _Tile(index: courses.indexOf(entry.course!), size: 66, child: image),
            const SizedBox(width: 13),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    entry.title,
                    style: sans(15, weight: FontWeight.w600, color: k.ink, height: 1.3),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    entry.sub,
                    maxLines: entry.play ? 1 : null,
                    overflow: entry.play ? TextOverflow.ellipsis : null,
                    style: sans(13.5, color: k.muted, height: 1.43),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            if (entry.play)
              Container(
                width: 34,
                height: 34,
                alignment: Alignment.center,
                decoration: BoxDecoration(color: k.well, shape: BoxShape.circle),
                child: const KIcon(_play, size: 15, color: _peach),
              )
            else
              KIcon(_chevron, size: 18, color: k.muted),
          ],
        ),
      ),
    );
  }
}

/// The three "all" links use the same searchable, dismissible list above the tab bar.
class _LibrarySheet extends StatefulWidget {
  const _LibrarySheet({required this.title, required this.entries, required this.row});
  final String title;
  final List<_Entry> entries;
  final Widget Function(_Entry entry, VoidCallback onTap) row;

  @override
  State<_LibrarySheet> createState() => _LibrarySheetState();
}

class _LibrarySheetState extends State<_LibrarySheet> {
  String query = '';

  @override
  Widget build(BuildContext context) {
    final matches = widget.entries.where((e) => '${e.title} ${e.sub} ${e.course?.title ?? ''}'.toLowerCase().contains(query)).toList();
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 0, 20, MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        top: false,
        child: FractionallySizedBox(
          heightFactor: .88,
          child: CustomScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            slivers: [
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  child: Row(
                    children: [
                      Expanded(
                        child: Semantics(
                          header: true,
                          child: Text(widget.title, style: serif(26, color: context.k.ink)),
                        ),
                      ),
                      _Action(
                        label: 'Close',
                        radius: 24,
                        onTap: () => Navigator.pop(context),
                        child: const SizedBox.square(dimension: 48, child: Center(child: KIcon('<path d="m6 6 12 12M6 18 18 6"/>'))),
                      ),
                    ],
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: KTextField(
                  label: 'Search ${widget.title.toLowerCase()}',
                  hint: 'Search',
                  onChanged: (text) => setState(() => query = text.trim().toLowerCase()),
                ),
              ),
              if (matches.isEmpty)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.only(top: 20),
                    child: Text('No matches found.', style: sans(16, color: context.k.muted)),
                  ),
                ),
              SliverList.builder(
                itemCount: matches.length,
                itemBuilder: (context, index) {
                  final entry = matches[index];
                  return widget.row(entry, () => Navigator.pop(context, entry.path));
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A row of cards that bleeds to the screen's edges and snaps one card at a time. The first card sits under the shelf's title;
/// the others settle in the middle of the screen, with the neighbours peeking in at the sides.
class _SnapRow extends StatelessWidget {
  const _SnapRow({super.key, required this.cards, required this.fraction});
  final List<Widget> cards;
  final double fraction;
  static const _gap = 12.0;

  @override
  Widget build(BuildContext context) {
    final pad = MediaQuery.paddingOf(context);
    final left = KSize.pageSide + pad.left, right = KSize.pageSide + pad.right;
    return LayoutBuilder(
      builder: (context, c) {
        final compact = fraction < .5;
        final cw = compact ? ((c.maxWidth + _gap) * fraction - _gap).floorToDouble() : (c.maxWidth * fraction).floorToDouble();
        final full = c.maxWidth + left + right;
        return _Bleed(
          left: left,
          right: right,
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            physics: compact || cards.length < 2 ? null : _SnapPhysics(count: cards.length, extent: cw + _gap, card: cw, lead: left),
            // Only the wide lesson and season cards centre on snap.
            padding: EdgeInsets.fromLTRB(left, 0, compact ? right : (full - cw) / 2, 4),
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
