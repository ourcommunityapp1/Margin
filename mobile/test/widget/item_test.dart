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
import 'package:material_ui/material_ui.dart';

import '../engine/content_loader.dart';
import 'fakes.dart';

/// Ann has learned Shorter Catechism Q1 (Nov 20) and answered it twice since, missing a word once.
MemoryStore _phone() {
  final h = addMember(emptyHousehold(), 'Ann', Track.adult, 'me', DateTime.utc(2026, 11, 20));
  final plan = setPlan(h, const Plan(course: 'westminster-shorter', minutes: 15));
  final item = getItem('wsc-1')!;
  final part = unitsFor(item, Track.adult).first;
  var p = finishSession(emptyProgress(),
      results: [StepResult(itemId: item.id, kind: 'type', correct: true, hints: 0, ms: 1, review: false)],
      learned: unitsFor(item, Track.adult),
      courseId: 'westminster-shorter',
      now: DateTime(2026, 11, 20, 10));
  for (final (d, ok) in [(21, false), (22, true)]) {
    p = finishSession(p,
        results: [StepResult(itemId: item.id, kind: 'type', correct: ok, hints: 0, ms: 1, review: true, part: part.key, of: 1, misses: ok ? 0 : 1, words: 12, missed: ok ? const [] : const [3])],
        now: DateTime(2026, 11, d, 9));
  }
  return MemoryStore({householdKey: householdToJson(plan), progressKey: jsonEncode({'me': p.toJson()})});
}

void main() {
  loadTestContent();

  testWidgets('a learned question shows its strength, its stats, and Practice and Review', (tester) async {
    await pumpApp(tester, store: _phone());
    GoRouter.of(tester.element(find.byType(Navigator).first)).push('/item/wsc-1');
    await tester.pumpAndSettle();
    // Practice and Review straight under the passage, then one status card.
    expect(find.text('Practice'), findsOneWidget);
    expect(find.text('Review'), findsOneWidget);
    expect(find.bySemanticsLabel('Review: type or say the whole answer from memory'), findsOneWidget);
    // Strength a week out, in words, with no percentage on the ring (ADR-0012).
    expect(find.text('in a week'), findsOneWidget);
    expect(find.byWidgetPredicate((w) => w is Text && ['Solid', 'Getting there', 'Shaky'].contains(w.data)), findsOneWidget);
    final ring = tester.widget<StrengthRing>(find.byType(StrengthRing));
    expect(ring.label, matches(RegExp(r'^Q1, (solid for a week|getting there in a week|shaky in a week)$')));
    expect(ring.big, isNot(contains('%')));
    expect(find.text('recited perfectly'), findsOneWidget);
    expect(find.text('times practised'), findsOneWidget);
    expect(find.text('3'), findsOneWidget, reason: 'the lesson and two reviews');
    expect(find.text('next review'), findsNothing, reason: 'taken off the card');
    // The date learned sits beside the two numbers; no "Last time" row.
    expect(find.text('learned'), findsOneWidget);
    expect(find.text('Nov 20'), findsOneWidget);
    expect(find.text('Last time'), findsNothing);
    // The card comes before Practice and Review.
    expect(tester.getTopLeft(find.text('recited perfectly')).dy, lessThan(tester.getTopLeft(find.text('Practice')).dy));
    // The word missed once is coloured; the passage word by word and its strength line follow.
    await tester.scrollUntilVisible(find.text('Word by word'), 200);
    expect(find.text('Missed a lot'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Strength over time'), 200);
    expect(find.text('85% is the target'), findsOneWidget);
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

  testWidgets('the course page shows its three numbers, each question’s strength a week out in words, Not started before', (tester) async {
    await pumpApp(tester, store: _phone());
    GoRouter.of(tester.element(find.byType(Navigator).first)).push('/courses/westminster-shorter');
    await tester.pumpAndSettle();
    expect(find.text('1%'), findsOneWidget);
    expect(find.text('of the course done'), findsOneWidget);
    expect(find.text('learned of 107'), findsOneWidget);
    expect(find.text('in memory'), findsNothing);
    expect(find.text('Not started'), findsWidgets, reason: 'questions not started yet');
    expect(find.text('0%'), findsNothing);
    // Q1 was learned Nov 20 and missed once since: not solid for a week yet.
    expect(find.text('0 of 1'), findsOneWidget);
    expect(find.text('solid for a week'), findsOneWidget);
    expect(find.text('average strength'), findsNothing);
    expect(find.byWidgetPredicate((w) => w is Text && ['Getting there', 'Shaky'].contains(w.data)), findsOneWidget);
  });

  testWidgets('Learn: Up next first with the next questions of the course Ann has begun, then that course first on a shelf', (tester) async {
    await pumpApp(tester, store: _phone());
    GoRouter.of(tester.element(find.byType(Navigator).first)).go('/courses');
    await tester.pumpAndSettle();
    final next = find.text('Up next');
    expect(next, findsOneWidget);
    expect(find.text('Learn · 2 min'), findsWidgets);
    expect(find.text('In your plan'), findsNothing, reason: 'one plan course joins the first shelf, no row of one');
    final wsc = find.text('Westminster Shorter Catechism');
    // Once as the kicker on each Up next card, and once as its own course card (not again on its usual shelf).
    expect(wsc.evaluate().length, 3);
  });
}
