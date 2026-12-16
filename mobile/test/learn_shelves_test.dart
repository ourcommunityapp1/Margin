import 'package:flutter_test/flutter_test.dart';
import 'package:katekize/engine/content.dart';
import 'package:katekize/engine/lesson.dart' show unitsFor;
import 'package:katekize/engine/models.dart' show StepResult;
import 'package:katekize/engine/progress.dart';
import 'package:katekize/engine/types.dart';
import 'package:katekize/state/learn_shelves.dart';

import 'engine/content_loader.dart';

void main() {
  loadTestContent();

  MemberProgress learned(List<String> ids) {
    var p = emptyProgress();
    for (final id in ids) {
      final us = unitsFor(getItem(id)!, Track.adult);
      p = finishSession(p,
          results: [for (final u in us) StepResult(itemId: id, kind: 'type', correct: true, hints: 0, ms: 1, review: false, part: u.key, of: us.length)],
          learned: us,
          courseId: courses.firstWhere((c) => courseItems(c).any((i) => i.id == id)).id,
          now: DateTime(2026, 11, 1, 9));
    }
    return p;
  }

  void everyRowHasTwo(LearnShelves s) {
    for (final r in s.rows) {
      expect(r.list.length, greaterThanOrEqualTo(2), reason: '${r.title} has one card');
    }
  }

  test('a new person: no Up next, no plan row, every course on a shelf of two or more', () {
    final s = learnShelves(mineCourses: const [], planVerses: const [], mine: emptyProgress(), track: Track.adult);
    expect(s.upNext, isEmpty);
    expect(s.plan, isEmpty);
    everyRowHasTwo(s);
    expect(s.rows.expand((r) => r.list).map((c) => c.id).toSet(), courses.map((c) => c.id).toSet());
  });

  test('one course in the plan: Up next shows its next two, and the course joins the first shelf', () {
    final wsc = getCourse('westminster-shorter')!;
    final s = learnShelves(mineCourses: [wsc], planVerses: const [], mine: learned(['wsc-1']), track: Track.adult);
    expect(s.upNext.map((x) => x.item.id), ['wsc-2', 'wsc-3']);
    expect(s.plan, isEmpty);
    expect(s.rows.first.list.first.id, wsc.id);
    expect(s.rows.expand((r) => r.list).where((c) => c.id == wsc.id), hasLength(1));
    everyRowHasTwo(s);
  });

  test('two courses in the plan: one card each in Up next, their own row, left off the shelves', () {
    final a = getCourse('westminster-shorter')!, b = getCourse('first-verses')!;
    final s = learnShelves(mineCourses: [a, b], planVerses: const [], mine: emptyProgress(), track: Track.adult);
    expect(s.upNext.map((x) => x.course?.id), [a.id, b.id]);
    expect(s.plan.map((c) => c.id), [a.id, b.id]);
    expect(s.rows.expand((r) => r.list).any((c) => c.id == a.id || c.id == b.id), isFalse);
    everyRowHasTwo(s);
  });

  test('a single verse added to the plan shows in Up next until it is learned', () {
    final a = getCourse('westminster-shorter')!;
    final verse = courseItems(getCourse('first-verses')!)[3];
    expect(learnShelves(mineCourses: [a], planVerses: [verse.id], mine: emptyProgress(), track: Track.adult).upNext.map((x) => x.item.id), ['wsc-1', verse.id]);
    final after = learnShelves(mineCourses: [a], planVerses: [verse.id], mine: learned([verse.id]), track: Track.adult);
    expect(after.upNext.any((x) => x.item.id == verse.id), isFalse);
  });

  test('practice keeps each learned item once, latest first, even after the log is trimmed', () {
    final p = learned(['fv-1', 'wsc-1', 'ps23-1', 'wsc-1']);
    expect(practiceItems(p, Track.adult).map((i) => i.id), ['wsc-1', 'ps23-1', 'fv-1']);
    final trimmed = p.copyWith(log: const []);
    expect(practiceItems(trimmed, Track.adult).map((i) => i.id), unorderedEquals(['fv-1', 'ps23-1', 'wsc-1']));
    final long = allItems().firstWhere((i) => unitsFor(i, Track.adult).length > 1);
    final partial = MemberProgress(units: [unitsFor(long, Track.adult).first.key]);
    expect(practiceItems(partial, Track.adult), isEmpty);
  });

  test('all lessons shows the next cards first, includes other courses and skips learned items', () {
    final mine = learned(['wsc-1']);
    final s = learnShelves(mineCourses: [getCourse('westminster-shorter')!], planVerses: const [], mine: mine, track: Track.adult);
    final ids = availableLessons(s.upNext, mine, Track.adult).map((card) => card.item.id).toList();
    expect(ids.take(2), ['wsc-2', 'wsc-3']);
    expect(ids, contains('ps23-1'));
    expect(ids, isNot(contains('wsc-1')));
    expect(ids.toSet(), hasLength(ids.length));
  });
}
