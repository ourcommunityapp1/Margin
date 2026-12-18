// A passage: consecutive verses already in Katekize, memorized as one item, still learned line by line (passages.test.ts).
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:katekize/data/household.dart';
import 'package:katekize/engine/content.dart';
import 'package:katekize/engine/dayplan.dart';
import 'package:katekize/engine/lesson.dart';
import 'package:katekize/engine/progress.dart';
import 'package:katekize/engine/types.dart';
import 'package:katekize/features/discover/discover_screen.dart' show discover, passageFor;

import 'content_loader.dart';

void main() {
  setUpAll(loadTestContent);

  test('a passage is one item made of consecutive verses, in one chapter', () {
    final p = getItem('psg.ps23-1.3')!;
    expect(p.prompt, 'Psalm 23:1–3');
    expect(p.text, ['ps23-1', 'ps23-2', 'ps23-3'].map((id) => getItem(id)!.text).join(' '));
    expect(p.chunks[Track.adult], [for (final id in ['ps23-1', 'ps23-2', 'ps23-3']) ...getItem(id)!.chunks[Track.adult]!]);
    expect(passageId([getItem('ps23-1')!, getItem('ps23-2')!, getItem('ps23-3')!]), 'psg.ps23-1.3');
    expect(passageId([getItem('ps23-2')!]), 'ps23-2');
  });

  test('it is learned line by line, in parts like any long item', () {
    final p = getItem('psg.ps23-1.3')!;
    final units = unitsFor(p, Track.adult);
    expect(units.length, greaterThanOrEqualTo(2));
    expect(units.fold<int>(0, (n, u) => n + u.end - u.start), p.chunks[Track.adult]!.length);
    expect(units.every((u) => u.key.startsWith('psg.ps23-1.3#')), isTrue);
  });

  test('only real runs, of at most eight verses, make a passage', () {
    expect(getItem('psg.ps23-5.3'), isNull);
    expect(getItem('psg.nope.2'), isNull);
    expect(getItem('psg.ps23-1.1'), isNull);
    expect(chapterRun(getItem('ps23-3')!).map((i) => i.id), ['ps23-1', 'ps23-2', 'ps23-3', 'ps23-4', 'ps23-5', 'ps23-6']);
    expect(runVerseCount(chapterRun(getItem('lp-1')!)), 5);
  });

  test('a passage in the plan comes up on Today and counts among all items, without starting its course', () {
    final h = parseHousehold(jsonEncode({
      'members': [{'id': 'm', 'name': 'A', 'track': 'adult'}],
      'activeMemberId': 'm',
      'plan': {'course': 'first-verses', 'verses': ['psg.lp-1.3']},
    }));
    expect(allItems().any((i) => i.id == 'psg.lp-1.3'), isTrue);
    expect(homeCourse('psg.lp-1.3')?.id, 'lords-prayer');
    final p = emptyProgress();
    expect(startedCourses(p, Track.adult, 'first-verses', const [], h.plan!.verses).any((c) => c.id == 'lords-prayer'), isFalse);
    final cards = planDay(p: p, track: Track.adult, started: const [], focus: null, goal: 15, now: DateTime.parse('2026-12-03T15:00:00Z'), verses: h.plan!.verses);
    final lesson = cards.firstWhere((c) => c.kind == 'lesson');
    expect(lesson.item, 'psg.lp-1.3');
    expect(lesson.course, 'lords-prayer');
  });

  test('typing a range in search finds the passage', () {
    expect(passageFor('Psalm 23:1-3')?.id, 'psg.ps23-1.3');
    expect(passageFor('psalm 23 : 2–4')?.id, 'psg.ps23-2.3');
    expect(passageFor('Psalm 23:5-9'), isNull, reason: 'no verse 7 to 9');
    expect(passageFor('Psalm 23:1'), isNull, reason: 'one verse is the verse itself');
    expect(discover('Psalm 23:1-3').items.first.id, 'psg.ps23-1.3');
  });
}
