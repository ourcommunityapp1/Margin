import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:katekize/data/household.dart';
import 'package:katekize/data/store.dart';
import 'package:katekize/engine/content.dart';
import 'package:katekize/engine/lesson.dart' as lesson;
import 'package:katekize/engine/models.dart' show StepResult;
import 'package:katekize/engine/progress.dart';
import 'package:katekize/engine/types.dart';
import 'package:katekize/state/household.dart';

import 'fakes.dart';

void main() {
  testWidgets('Progress separates course learning from memorization and hides medals', (tester) async {
    await pumpApp(tester); // loads the content
    final item = getItem('wsc-1')!;
    final unit = lesson.unitsFor(item, Track.adult).first;
    final now = DateTime(2026, 11, 24, 13);
    final p = finishSession(
      emptyProgress(),
      results: [StepResult(itemId: item.id, kind: 'type', correct: true, hints: 0, ms: 9000, review: false, words: 11)],
      learned: [unit],
      courseId: 'westminster-shorter',
      now: now,
      grading: 'v2',
      keepRules: (tz: null),
    );
    final h = setPlan(addMember(emptyHousehold(), 'Ann', Track.adult, 'me', now), const Plan(course: 'westminster-shorter', minutes: 15));
    final store = MemoryStore({
      householdKey: householdToJson(h),
      progressKey: jsonEncode({'me': p.toJson()}),
    });
    await tester.pumpWidget(const SizedBox());
    await pumpApp(tester, store: store);

    await tester.tap(find.text('Progress'));
    await tester.pumpAndSettle();
    for (final title in ['Verses memorized', 'Catechism answers memorized', 'Time in the Word', 'Verse paintings', 'Westminster Shorter Catechism']) {
      expect(find.text(title, findRichText: true), findsOneWidget);
    }
    for (final title in ['Awards', 'Levels', 'Familiar', 'Silver', 'Gold', 'Expert']) {
      expect(find.text(title), findsNothing);
    }
    await tester.tap(find.text('See more'));
    await tester.pumpAndSettle();
    expect(find.text('Current streak'), findsOneWidget);
    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();
    final course = find.text('Westminster Shorter Catechism');
    await tester.ensureVisible(course);
    await tester.pumpAndSettle();
    await tester.tap(course);
    await tester.pumpAndSettle();
    expect(find.text('1 of 107 learned'), findsOneWidget);
    await tester.tap(find.text('Replay lighting'));
    await tester.pumpAndSettle();
    expect(find.text('In progress'), findsOneWidget);
  });
}
