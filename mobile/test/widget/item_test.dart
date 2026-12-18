import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:katekize/data/household.dart';
import 'package:katekize/data/store.dart';
import 'package:katekize/engine/content.dart';
import 'package:katekize/engine/lesson.dart' show unitsFor;
import 'package:katekize/engine/models.dart' show StepResult;
import 'package:katekize/engine/progress.dart';
import 'package:katekize/engine/types.dart';
import 'package:katekize/features/item/item_screen.dart' show StrengthRing;
import 'package:katekize/state/household.dart';
import 'package:katekize/features/lesson/session_screen.dart';
import 'package:katekize/features/courses/course_screen.dart';
import 'package:material_ui/material_ui.dart';

import '../engine/content_loader.dart';
import 'fakes.dart';

/// Ann has learned Shorter Catechism Q1 (Nov 20) and answered it twice since, missing a word once.
MemoryStore _phone({bool verse = false, int attempts = 3}) {
  final course = verse ? 'first-verses' : 'westminster-shorter';
  final h = addMember(emptyHousehold(), 'Ann', Track.adult, 'me', DateTime.utc(2026, 11, 20));
  final plan = setPlan(h, Plan(course: course, minutes: 15));
  final item = courseItems(getCourse(course)!).first;
  final part = unitsFor(item, Track.adult).first;
  var p = finishSession(emptyProgress(),
      results: [StepResult(itemId: item.id, kind: attempts == 0 ? 'intro' : 'type', correct: true, hints: 0, ms: 1, review: false)],
      learned: unitsFor(item, Track.adult),
      courseId: course,
      now: DateTime(2026, 11, 20, 10));
  for (final (d, ok) in [(21, false), (22, true)].take(attempts > 0 ? attempts - 1 : 0)) {
    p = finishSession(p,
        results: [StepResult(itemId: item.id, kind: 'type', correct: ok, hints: 0, ms: 1, review: true, part: part.key, of: 1, misses: ok ? 0 : 1, words: 12, missed: ok ? const [] : const [3])],
        now: DateTime(2026, 11, d, 9));
  }
  return MemoryStore({householdKey: householdToJson(plan), progressKey: jsonEncode({'me': p.toJson()})});
}

void main() {
  loadTestContent();

  testWidgets('a learned question shows its recent recall, its stats, and Practice and Review', (tester) async {
    await pumpApp(tester, store: _phone());
    GoRouter.of(tester.element(find.byType(Navigator).first)).push('/item/wsc-1');
    await tester.pumpAndSettle();
    // Practice and Review follow the status card.
    expect(find.text('Practice'), findsOneWidget);
    expect(find.text('Review'), findsOneWidget);
    expect(find.bySemanticsLabel('Review: type or say the whole answer from memory'), findsOneWidget);
    expect(find.text('Recent recall'), findsOneWidget);
    expect(find.text('2 of 3 correct'), findsOneWidget);
    final ring = tester.widget<StrengthRing>(find.byType(StrengthRing));
    expect(ring.label, 'Q1, recent recall, 67%, 2 of 3 correct');
    expect(ring.value, closeTo(2 / 3, 1e-9));
    expect(ring.big, '67%');
    expect(find.text('recited perfectly'), findsOneWidget);
    expect(find.text('times practised'), findsOneWidget);
    expect(find.text('3'), findsOneWidget, reason: 'the lesson and two reviews');
    expect(find.text('next review'), findsNothing, reason: 'taken off the card');
    // The first logged date sits beside the two numbers; no "Last time" row.
    expect(find.text('first seen'), findsOneWidget);
    expect(find.text('Nov 20'), findsOneWidget);
    expect(find.text('Last time'), findsNothing);
    // The card comes before Practice and Review.
    expect(tester.getTopLeft(find.text('recited perfectly')).dy, lessThan(tester.getTopLeft(find.text('Practice')).dy));
    // The word missed once is coloured; the passage word by word and its strength line follow.
    await tester.scrollUntilVisible(find.text('Word by word'), 200);
    expect(find.text('Missed a lot'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Estimated recall'), 200);
    expect(find.text('85% target'), findsOneWidget);
    expect(find.text('Today'), findsOneWidget, reason: 'the chart ends on Today, not Now');
  });

  testWidgets('the answer page lists its meaning notes under Worth knowing, each with its source', (tester) async {
    await pumpApp(tester, store: _phone());
    GoRouter.of(tester.element(find.byType(Navigator).first)).push('/item/wsc-12');
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Worth knowing'), 300);
    expect(find.text('Worth knowing'), findsOneWidget);
    expect(find.textContaining('“'), findsWidgets);
  });

  testWidgets('the course distinguishes completion, recent recall and untouched questions', (tester) async {
    await pumpApp(tester, store: _phone());
    GoRouter.of(tester.element(find.byType(Navigator).first)).push('/courses/westminster-shorter');
    await tester.pumpAndSettle();
    expect(find.text('1%'), findsOneWidget);
    expect(find.text('of the course done'), findsOneWidget);
    expect(find.text('learned of 107'), findsOneWidget);
    expect(find.text('in memory'), findsNothing);
    expect(find.text('Not started'), findsWidgets, reason: 'questions not started yet');
    expect(find.text('0%'), findsNothing);
    expect(find.text('0 of 1'), findsOneWidget);
    expect(find.text('at 85%+ recall'), findsOneWidget);
    expect(find.text('67%'), findsOneWidget);
    expect(find.text('2 of 3'), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp(r'Q1, .*recent recall, 67%, 2 of 3 correct')), findsOneWidget);
  });

  testWidgets('verse list and detail agree, including after a tap with large text', (tester) async {
    await pumpApp(tester, store: _phone(verse: true));
    tester.view.physicalSize = const Size(1125, 2001);
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    GoRouter.of(tester.element(find.byType(Navigator).first)).push('/courses/first-verses');
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('67%'), 350);
    await tester.tap(find.text('67%'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.byType(StrengthRing), 200);
    expect(find.text('2 of 3 correct'), findsOneWidget);
    expect(tester.widget<StrengthRing>(find.byType(StrengthRing)).big, '67%');
  });

  for (final n in [0, 1, 2]) {
    testWidgets('a learned verse after $n recall steps shows no premature percentage', (tester) async {
      await pumpApp(tester, store: _phone(verse: true, attempts: n));
      final verse = courseItems(getCourse('first-verses')!).first;
      GoRouter.of(tester.element(find.byType(Navigator).first)).push('/item/${verse.id}');
      await tester.pumpAndSettle();
      expect(find.byType(StrengthRing), findsNothing);
      expect(find.text(n == 0 ? 'No recent attempts' : '1 of $n correct'), findsOneWidget);
    });
  }

  testWidgets('Learn: Up next first with the next questions of the course Ann has begun, then that course first on a shelf', (tester) async {
    await pumpApp(tester, store: _phone());
    GoRouter.of(tester.element(find.byType(Navigator).first)).go('/courses');
    await tester.pumpAndSettle();
    final next = find.text('Up next');
    expect(next, findsOneWidget);
    expect(find.text('Start lesson'), findsNWidgets(2));
    expect(find.text('In your plan'), findsNothing, reason: 'one plan course joins the first shelf, no row of one');
    expect(find.text('Shorter Catechism'), findsOneWidget);
    expect(find.text('Shorter Catechism · Q2'), findsOneWidget);
    expect(find.text('Shorter Catechism · Q3'), findsOneWidget);
    expect(find.text('Practice'), findsNothing);
    final router = GoRouter.of(tester.element(find.byType(Navigator).first));
    await tester.tap(find.bySemanticsLabel(RegExp(r'^Start lesson, Shorter Catechism · Q2,')));
    await tester.pumpAndSettle();
    final lesson = tester.widget<SessionScreen>(find.byType(SessionScreen));
    expect(lesson.mode, 'learn');
    expect(lesson.itemId, 'wsc-2');
    expect(lesson.courseId, 'westminster-shorter');
    router.pop();
    await tester.pumpAndSettle();
    expect(find.text('Practice again'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel(RegExp(r'^Shorter Catechism · Q1,')));
    await tester.pumpAndSettle();
    final practice = tester.widget<SessionScreen>(find.byType(SessionScreen));
    expect(practice.mode, 'item');
    expect(practice.itemId, 'wsc-1');
  });

  testWidgets('All lessons can start a specific unlearned question from Learn', (tester) async {
    await pumpApp(tester, store: _phone());
    final router = GoRouter.of(tester.element(find.byType(Navigator).first));
    router.go('/courses');
    await tester.pumpAndSettle();
    await tester.tap(find.text('All lessons'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Q42');
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel(RegExp(r'^Shorter Catechism · Q42,')));
    await tester.pumpAndSettle();
    expect(tester.widget<SessionScreen>(find.byType(SessionScreen)).itemId, 'wsc-42');
    router.pop();
    await tester.pumpAndSettle();
    expect(find.text('Up next'), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
  });

  testWidgets('Learn shows three recent items and can start an older verse or open a course', (tester) async {
    final h = addMember(emptyHousehold(), 'Ann', Track.adult, 'me', DateTime(2026, 11, 20));
    final plan = setPlan(h, const Plan(course: 'psalm-23', minutes: 15));
    final verses = courseItems(getCourse('psalm-23')!).take(4);
    final p = finishSession(emptyProgress(),
        results: [for (final item in verses) StepResult(itemId: item.id, kind: 'type', correct: true, hints: 0, ms: 1, review: false)],
        learned: [for (final item in verses) ...unitsFor(item, Track.adult)],
        courseId: 'psalm-23', now: DateTime(2026, 11, 23, 9));
    final store = MemoryStore({householdKey: householdToJson(plan), progressKey: jsonEncode({'me': p.toJson()})});
    await pumpApp(tester, store: store);
    final router = GoRouter.of(tester.element(find.byType(Navigator).first));
    router.go('/courses');
    await tester.pumpAndSettle();
    expect(find.text('Psalm 23:5'), findsOneWidget);
    expect(find.text('Psalm 23:4'), findsOneWidget);
    expect(find.text('Psalm 23:1'), findsNothing);
    await tester.tap(find.text('See all'));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel(RegExp(r'^Psalm 23:1,')));
    await tester.pumpAndSettle();
    final practice = tester.widget<SessionScreen>(find.byType(SessionScreen));
    expect(practice.mode, 'item');
    expect(practice.itemId, 'ps23-1');
    router.pop();
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('All courses'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('All courses'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Christmas');
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel(RegExp(r'^Christmas,')).last);
    await tester.pumpAndSettle();
    expect(tester.widget<CourseScreen>(find.byType(CourseScreen)).id, 'christmas');
  });
}
