// Course completion and recent recall for each verse or question.

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/social.dart' show siteOrigin;
import '../../engine/content.dart';
import '../../engine/levels.dart' show levelShown, needsRefresh;
import '../../engine/progress.dart' show MemberProgress;
import '../../platform/share.dart';
import '../../engine/lesson.dart' show unitsFor;
import '../../engine/path.dart';
import '../../engine/types.dart';
import '../../state/clock.dart';
import '../../state/household.dart';
import '../../state/item_stats.dart';
import 'plan_buttons.dart';
import '../../ui/stone.dart';
import '../window/appear_window.dart';
import '../window/glass_window.dart';
import '../window/light.dart';
import '../../ui/screen_parts.dart';
import '../../ui/theme.dart';
import '../../ui/widgets.dart';

class CourseScreen extends ConsumerWidget {
  const CourseScreen({super.key, required this.id});
  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final k = context.k;
    final course = getCourse(id);
    if (course == null) {
      return KPage(
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: KBack(label: 'Courses', onPressed: () => context.go('/courses')),
          ),
          const KComingCard('We couldn’t find that course.'),
        ],
      );
    }
    final items = courseItems(course);
    final parts = courseParts(course);
    final track = ref.watch(meProvider)?.track ?? Track.adult;
    final mine = ref.watch(myProgressProvider);
    final now = ref.watch(clockProvider)();
    final w = partWindow(course, track, mine, now);
    final stats = courseStats(items, track, mine);
    final learnedUnits = mine.units.toSet();
    final startedIds = {
      for (final item in items)
        if (unitsFor(item, track).any((u) => learnedUnits.contains(u.key))) item.id,
    };
    final started = startedIds.isNotEmpty;
    final scores = recentRecallByItem(mine.log);
    final rates = items.map((i) => scores[i.id]?.rate).whereType<double>().toList();
    final strong = rates.where((r) => strengthBand(r) == Band.strong).length;

    return KPage(
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Row(
            children: [
              KBack(label: 'Courses', onPressed: () => context.canPop() ? context.pop() : context.go('/courses')),
              const Spacer(),
              _ShareCourse(course),
            ],
          ),
        ),
        KCard.column(
          gap: 8,
          children: [
            ...[
              // Opening a course you have begun: its window (in a course of several windows, the one you're working on) lights
              // up pane by pane to where you are. Tapping it opens the window on its own, as from Progress.
              Center(
                child: GestureDetector(
                  onTap: () => context.push('/window/${course.id}?from=course${parts.length > 1 ? '&part=${w.index}' : ''}'),
                  child: AppearWindow(
                    base: w.base,
                    lit: w.lit,
                    dusty: w.dusty,
                    share: w.share,
                    size: 168,
                    feel: true,
                    started: started,
                    beam: const CircleMotion(),
                    label: parts.length > 1
                        ? '${course.title}, ${parts[w.index].title} window, the one you are on. Opens the window.'
                        : '${course.title} window, ${stats.learned} of ${stats.total} learned. Opens the window.',
                  ),
                ),
              ),
              if (parts.length > 1)
                Text(
                  parts[w.index].title,
                  textAlign: TextAlign.center,
                  style: sans(13, weight: FontWeight.w600, color: k.muted),
                ),
              const SizedBox(height: 8),
            ],
            Semantics(
              header: true,
              child: Text(
                course.title,
                textAlign: TextAlign.center,
                style: serif(30, weight: FontWeight.w500, color: k.ink, height: 1.15),
              ),
            ),
            Text(
              course.blurb,
              textAlign: TextAlign.center,
              style: sans(16, color: k.muted, height: 1.45),
            ),
            Text(
              '${items.length} ${itemNoun(items.isEmpty ? null : items.first, items.length)}${stats.learned > 0 ? ' · ${stats.learned} learned' : ''}',
              textAlign: TextAlign.center,
              style: sans(13, color: k.muted),
            ),
            const SizedBox(height: 6),
            PlanButtons(course: course),
            PlanNote(course: course),
          ],
        ),
        if (stats.learned > 0)
          Semantics(
            container: true,
            label: 'Where you are',
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _Stat('${(stats.learned / stats.total * 100).round()}%', 'of the course done'),
                  const SizedBox(width: 6),
                  _Stat('${stats.learned}', 'learned of ${stats.total}'),
                  if (rates.isNotEmpty) ...[
                    const SizedBox(width: 6),
                    _Stat('$strong of ${rates.length}', 'at 85%+ recall'),
                  ],
                ],
              ),
            ),
          ),
        if (parts.length > 1)
          KCard(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final (i, p) in parts.indexed)
                  Expanded(
                    child: Builder(
                      builder: (context) {
                        final pw = partWindow(course, track, mine, now, i);
                        final done = pw.lit.where((f) => f >= 1).length;
                        return GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () => context.push('/window/${course.id}?from=course&part=$i'),
                          child: Column(
                            children: [
                              AppearWindow(
                                mini: true,
                                base: pw.base,
                                lit: pw.lit,
                                dusty: pw.dusty,
                                share: pw.share,
                                size: 78,
                                started: started,
                                beam: CircleMotion(delay: i * 0.35),
                                label: '${p.title} window, $done of ${pw.items.length} learned. Opens the window.',
                              ),
                              const SizedBox(height: 8),
                              Text(
                                p.title,
                                textAlign: TextAlign.center,
                                style: sans(14, weight: FontWeight.w600, color: k.ink, height: 1.25),
                              ),
                              Text('$done of ${pw.items.length}', style: sans(12, color: k.muted)),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
              ],
            ),
          ),
        if (started || items.any((i) => scores.containsKey(i.id))) ...[
          const KLabel('Recent recall'),
          Text(
            'We count the first try on up to ${RecentRecall.limit} recent steps per item. Percentages appear after ${RecentRecall.minimum} steps.',
            style: sans(14, color: k.muted, height: 1.4),
          ),
        ],
        for (final p in parts)
          KCard(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (parts.length > 1)
                  Padding(
                    padding: const EdgeInsets.only(top: 14, bottom: 4),
                    child: Semantics(header: true, child: KLabel(p.title)),
                  ),
                for (final (n, item) in p.items.indexed)
                  ItemRow(
                    item: item,
                    first: n == 0 && parts.length <= 1,
                    mine: mine,
                    track: track,
                    now: now,
                    recall: scores[item.id],
                    started: startedIds.contains(item.id),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

/// One of the three numbers under the course card (heir.css .hr-cstats).
class _Stat extends StatelessWidget {
  const _Stat(this.value, this.label);
  final String value, label;

  @override
  Widget build(BuildContext context) {
    final k = context.k;
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 12),
        decoration: BoxDecoration(
          color: const Color(0x0DFFFFFF),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: const Color(0x14FFFFFF)),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              value,
              style: serif(21, weight: FontWeight.w500, color: k.ink, height: 1.1),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              textAlign: TextAlign.center,
              style: sans(11, color: k.muted),
            ),
          ],
        ),
      ),
    );
  }
}

/// One verse or answer in a list: its gem, label, opening words and recent recall. Opens its page. (the passage list too.)
class ItemRow extends StatelessWidget {
  const ItemRow({
    super.key,
    required this.item,
    required this.first,
    required this.mine,
    required this.track,
    required this.now,
    required this.recall,
    required this.started,
  });
  final Item item;
  final bool first, started;
  final MemberProgress mine;
  final Track track;
  final DateTime now;

  final RecentRecall? recall;

  @override
  Widget build(BuildContext context) {
    final k = context.k;
    final level = levelShown(mine, item, track);
    final dim = needsRefresh(mine, item.id, now);
    final result = recall;
    final rate = result?.rate;
    final empty = !started ? 'Not started' : level == 0 ? 'In progress' : 'No score yet';
    final score = result?.score ?? empty;
    final scoreColour = rate == null ? k.muted : bandColor(strengthBand(rate));
    final description = result == null ? empty : 'recent recall, ${result.description}';
    void openItem() => context.push('/item/${Uri.encodeComponent(item.id)}');
    return Semantics(
      button: true,
      label: '${itemLabel(item)}, ${itemSubtitle(item)}, $description',
      onTap: openItem,
      excludeSemantics: true,
      child: InkWell(
        onTap: openItem,
        child: Container(
          constraints: const BoxConstraints(minHeight: 80),
          decoration: BoxDecoration(
            border: first ? null : Border(top: BorderSide(color: k.line)),
          ),
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: Row(
            children: [
              // The gem (a dashed outline before it is learned); it fades when it needs a refresh.
              KStone(level: level, size: 30, dim: dim),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      itemLabel(item),
                      style: sans(16, weight: FontWeight.w600, color: k.ink),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      itemSubtitle(item),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: sans(14, color: k.muted, height: 1.35),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              // Keep room for the question on small screens.
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 92),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      score,
                      textAlign: TextAlign.right,
                      style: sans(rate == null ? 14 : 16, weight: FontWeight.w700, color: scoreColour, height: 1.15),
                    ),
                    if (result != null && rate != null) ...[
                      const SizedBox(height: 3),
                      Text(result.count, textAlign: TextAlign.right, style: sans(12, color: k.muted)),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 6),
              KIcon('<path d="M9 6l6 6-6 6"/>', size: 16, color: k.muted, strokeWidth: 2.2),
            ],
          ),
        ),
      ),
    );
  }
}

/// A round share button beside Back (ui/share-course.tsx ShareCourseIcon): the share sheet with a link to the course, or the
/// link copied (shown by a tick) where there is no share sheet.
class _ShareCourse extends ConsumerStatefulWidget {
  const _ShareCourse(this.course);
  final Course course;

  @override
  ConsumerState<_ShareCourse> createState() => _ShareCourseState();
}

class _ShareCourseState extends ConsumerState<_ShareCourse> {
  bool _copied = false;

  Future<void> _share() async {
    final c = widget.course;
    final note = await shareOrCopy(
      ref,
      title: c.title,
      text: 'Learn ${c.title} with me on Katekize:',
      url: '$siteOrigin/heir/courses/${c.id}',
      copiedNote: 'Link copied',
    );
    if (mounted && note != null) setState(() => _copied = true);
  }

  @override
  Widget build(BuildContext context) {
    final k = context.k;
    return Semantics(
      button: true,
      label: _copied ? 'Link copied' : 'Share ${widget.course.title}',
      excludeSemantics: true,
      child: Material(
        color: k.card,
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: _share,
          child: SizedBox(
            width: 44,
            height: 44,
            child: Center(
              child: KIcon(
                _copied
                    ? '<path d="M5 12.5l4.5 4.5L19 7.5"/>'
                    : '<path d="M12 3v12M7 8l5-5 5 5"/><path d="M5 12v7a2 2 0 0 0 2 2h10a2 2 0 0 0 2-2v-7"/>',
                size: 18,
                color: k.ink,
                strokeWidth: 2,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
