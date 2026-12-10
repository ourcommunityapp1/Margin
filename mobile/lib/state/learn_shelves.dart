// What Learn shows, row by row (src/app/heir/courses/page.tsx, owner 2026-12-01): Up next (the next verse or question of
// each course in the plan, then each single verse added to the plan that isn't learned yet), In your plan, then every other
// course on its shelf. Every row has at least two cards.

import '../engine/content.dart';
import '../engine/lesson.dart' show unitsFor;
import '../engine/progress.dart';
import '../engine/types.dart';

typedef UpNextCard = ({Item item, Course? course});
typedef CourseRow = ({String id, String title, List<Course> list});

class LearnShelves {
  const LearnShelves({required this.upNext, required this.plan, required this.rows});
  final List<UpNextCard> upNext;

  /// The plan's courses as a row of their own (only when there are two or more).
  final List<Course> plan;
  final List<CourseRow> rows;
}

LearnShelves learnShelves({required List<Course> mineCourses, required List<String> planVerses, required MemberProgress mine, required Track track}) {
  final mineIds = mineCourses.map((c) => c.id).toSet();
  final learnedUnits = mine.units.toSet();
  bool isLearned(Item i) => unitsFor(i, track).every((u) => learnedUnits.contains(u.key));
  Course? courseOf(Item i) => courses.where((c) => courseItems(c).any((x) => x.id == i.id)).firstOrNull;
  List<Item> nextOf(Course c, [int n = 1]) => courseItems(c).where((i) => !isLearned(i)).take(n).toList();

  // Up next. Never a row of one: if only one card would show, that course's next two are shown.
  final seen = <String>{};
  var upNext = <UpNextCard>[
    for (final c in mineCourses)
      for (final item in nextOf(c)) (item: item, course: c),
    for (final id in planVerses)
      if (getItem(id) case final item? when !isLearned(item)) (item: item, course: courseOf(item)),
  ].where((x) => seen.add(x.item.id)).toList();
  if (upNext.length == 1 && upNext.first.course != null) {
    final c = upNext.first.course!;
    upNext = [for (final item in nextOf(c, 2)) (item: item, course: c)];
  }

  // Course shelves without the plan's courses. A shelf left with one card is folded into "More courses" at the end (or onto
  // the last shelf if only one is left over); with one plan course, it joins the first shelf rather than stand alone.
  final onShelves = <CourseRow>[
    for (final (id, title) in shelves)
      (id: id, title: title, list: courses.where((c) => c.shelf == id && !mineIds.contains(c.id)).toList()),
  ].where((r) => r.list.isNotEmpty).toList();
  var rows = onShelves.where((r) => r.list.length >= 2).toList();
  final loose = [for (final r in onShelves) if (r.list.length < 2) ...r.list];
  if (loose.length >= 2 || rows.isEmpty) {
    rows.add((id: 'more', title: 'More courses', list: loose));
  } else if (loose.isNotEmpty) {
    final last = rows.removeLast();
    rows.add((id: last.id, title: last.title, list: [...last.list, ...loose]));
  }
  final plan = mineCourses.length >= 2 ? mineCourses : const <Course>[];
  if (mineCourses.length == 1) {
    rows = rows.isNotEmpty
        ? [(id: rows.first.id, title: rows.first.title, list: [mineCourses.first, ...rows.first.list]), ...rows.skip(1)]
        : [(id: 'mine', title: 'In your plan', list: mineCourses)];
  }
  return LearnShelves(upNext: upNext, plan: plan, rows: rows.where((r) => r.list.isNotEmpty).toList());
}
