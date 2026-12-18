import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:katekize/data/household.dart';
import 'package:katekize/data/store.dart';
import 'package:katekize/engine/content.dart';
import 'package:katekize/engine/dayplan.dart';
import 'package:katekize/engine/lesson.dart' show unitsFor;
import 'package:katekize/engine/models.dart' show StepResult;
import 'package:katekize/engine/models.dart' show iso;
import 'package:katekize/engine/progress.dart';
import 'package:katekize/engine/types.dart';
import 'package:katekize/state/household.dart';
import 'package:katekize/features/today/today_glass.dart';
import 'package:katekize/features/today/today_screen.dart' show heroRefs, refList;

import '../engine/content_loader.dart';
import 'fakes.dart';

/// A phone with one person who has chosen First Verses, and today's record as given. [learned] verses were learned two days
/// before, so there is something to recall in the morning and the evening.
MemoryStore _phone(Today? Function(String day) today, {int learned = 0}) {
  final h = addMember(emptyHousehold(), 'Ann', Track.adult, 'me', DateTime.utc(2026, 11, 20));
  final plan = setPlan(h, const Plan(course: 'first-verses', minutes: 15));
  const day = '2026-11-24';
  var p = emptyProgress();
  final verses = learned == 0 ? const <Item>[] : courseItems(getCourse('first-verses')!).take(learned).toList();
  if (verses.isNotEmpty) {
    p = finishSession(
      p,
      results: [for (final v in verses) StepResult(itemId: v.id, kind: 'type', correct: true, hints: 0, ms: 1, review: false)],
      learned: [for (final v in verses) ...unitsFor(v, Track.adult)],
      courseId: 'first-verses',
      now: DateTime(2026, 11, 22, 10),
    );
  }
  final progress = {'me': p.copyWith(today: today(day))};
  return MemoryStore({
    householdKey: householdToJson(plan),
    progressKey: jsonEncode({for (final e in progress.entries) e.key: e.value.toJson()}),
  });
}

void main() {
  loadTestContent();

  test('compact references include only uninterrupted verses from the same chapter', () {
    final psalm = courseItems(getCourse('psalm-23')!);
    expect(heroRefs(psalm.take(4).toList()), 'Psalm 23:1–4');
    expect(refList(psalm.take(2).toList()), 'Psalm 23:1–2');
    expect(heroRefs([psalm.first, psalm[2]]), 'Psalm 23:1, Psalm 23:3');
    expect(refList([psalm.first, psalm[2]]), 'Psalm 23:1, Psalm 23:3');
  });

  testWidgets('a short Today responds to long swipes in either direction without changing the plan', (tester) async {
    final store = _phone((day) => null);
    await pumpApp(tester, store: store);
    tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    final saved = store.read(progressKey);
    final button = find.textContaining('Begin · ');
    final home = tester.getCenter(button);
    final scroll = tester.state<ScrollableState>(find.ancestor(of: button, matching: find.byType(Scrollable)).first);
    expect(scroll.position.maxScrollExtent, 0);
    for (final direction in [1, -1]) {
      final drag = await tester.startGesture(const Offset(200, 610));
      await drag.moveBy(Offset(0, direction * 30));
      await tester.pump();
      await drag.moveBy(Offset(0, direction * 100));
      await tester.pump();
      await drag.moveBy(Offset(0, direction * 10));
      await tester.pump();
      expect((tester.getCenter(button).dy - home.dy) * direction, inInclusiveRange(3, 12));
      await drag.up();
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(tester.getCenter(button).dy, closeTo(home.dy, .5));
    }
    tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(disableAnimations: true);
    await tester.pumpAndSettle();
    expect(store.read(progressKey), saved);
  });

  testWidgets('small drags stay still and a large swipe moves the rows together with no rebound', (tester) async {
    await pumpApp(tester, store: _phone((day) => null, learned: 2));
    tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    final title = find.textContaining('November 24');
    final fields = [find.text('WHEN YOU RISE'), find.text('UP NEXT'), find.text('When you lie down')];
    final date = tester.getCenter(title);
    final home = fields.map((f) => tester.getCenter(f).dy).toList();
    double shift(int i) => tester.getCenter(fields[i]).dy - home[i];

    for (final index in [0, 2]) {
      final drag = await tester.startGesture(tester.getCenter(fields[index]));
      await drag.moveBy(const Offset(0, 30));
      await tester.pump();
      await drag.moveBy(const Offset(0, 34));
      await tester.pump();
      expect(shift(0), closeTo(0, .1));
      expect(shift(2), closeTo(0, .1));
      await drag.moveBy(const Offset(0, 220));
      await tester.pump();
      expect(tester.getCenter(title).dy, closeTo(date.dy, .1));
      expect(shift(0), closeTo(12, .1));
      expect(shift(1), closeTo(9.36, .1));
      expect(shift(2), closeTo(shift(1), .1));
      await tester.pump(const Duration(milliseconds: 450));
      expect(shift(0), closeTo(12, .1));
      await drag.up();
      await tester.pump();
      var previous = shift(0);
      for (var i = 0; i < 6; i++) {
        await tester.pump(const Duration(milliseconds: 50));
        expect(shift(0), inInclusiveRange(0, previous));
        previous = shift(0);
      }
      expect(shift(0), closeTo(0, .1));
    }
    tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(disableAnimations: true);
    await tester.pumpAndSettle();
  });

  testWidgets('when the plan is taller than the screen, the header scrolls normally inside the list', (tester) async {
    await pumpApp(tester, store: _phone((day) => null, learned: 2));
    tester.view.physicalSize = const Size(1050, 1400);
    tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    final title = find.textContaining('November 24');
    final card = find.text('WHEN YOU RISE');
    final home = tester.getCenter(title);
    final gap = tester.getCenter(card).dy - home.dy;
    final drag = await tester.startGesture(tester.getCenter(card));
    await drag.moveBy(const Offset(0, -25));
    await tester.pump();
    await drag.moveBy(const Offset(0, -48));
    await tester.pump();
    expect(tester.getCenter(title).dy, lessThan(home.dy - 30));
    expect(tester.getCenter(card).dy - tester.getCenter(title).dy, closeTo(gap, .1));
    await drag.up();
    tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(disableAnimations: true);
    await tester.pumpAndSettle();
  });

  testWidgets('Today sky moves separately on drag and respects changes to Reduce Motion', (tester) async {
    await pumpApp(tester, store: _phone((day) => null));
    final sky = find.byKey(const ValueKey('haze'));
    expect(sky, findsNothing);
    tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    Offset translation() => tester.widget<FractionalTranslation>(sky).translation;
    final initial = translation();
    final drag = await tester.startGesture(const Offset(200, 560));
    await drag.moveBy(const Offset(0, 40));
    await tester.pump();
    await drag.moveBy(const Offset(0, 110));
    await tester.pump();
    expect(translation().dy, greaterThan(initial.dy));
    await drag.up();
    tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(disableAnimations: true);
    await tester.pumpAndSettle();
    expect(sky, findsNothing);
  });

  testWidgets('high contrast keeps the primary action in place on a solid surface', (tester) async {
    await pumpApp(tester, store: _phone((day) => null));
    final card = find.byType(TodayGlass);
    final button = find.textContaining('Begin · ');
    final original = tester.getRect(button);
    expect(tester.widget<TodayGlass>(card).photo, isNotNull);
    tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(disableAnimations: true, highContrast: true);
    await tester.pumpAndSettle();
    final surface = find.descendant(of: card, matching: find.byType(DecoratedBox)).first;
    final decoration = tester.widget<DecoratedBox>(surface).decoration as BoxDecoration;
    expect(decoration.gradient!.colors.every((color) => color.a == 1), isTrue);
    expect(tester.getRect(button), original);
    expect(button.hitTestable(), findsOneWidget);
  });

  testWidgets('a finished day says so, with the minutes, and offers nothing more to start', (tester) async {
    final at = iso(DateTime(2026, 11, 24, 12));
    final store = _phone((day) => Today(day, cards: const [DayCard('c1', 'lesson', 'first-verses', 6)], sessions: [DaySession('s1', at, 400, 'first-verses', 'lesson', 'c1')]));
    await pumpApp(tester, store: store);
    expect(find.text('Done for today'), findsOneWidget);
    expect(tester.widget<TodayGlass>(find.byType(TodayGlass)).photo, isNull);
    expect(find.text('7 minutes'), findsOneWidget);
    expect(find.textContaining('Begin'), findsNothing);
    // The finished lesson gets its own checked card.
    expect(find.text('DONE'), findsOneWidget);
    expect(find.textContaining('First Verses'), findsWidgets);
    expect(find.bySemanticsLabel('Done'), findsOneWidget);
  });

  testWidgets('a fresh day is planned once, and a started card shows its button', (tester) async {
    final store = _phone((day) => null);
    await pumpApp(tester, store: store);
    expect(find.textContaining('Begin · '), findsOneWidget);
    // Nothing is a carousel any more, and there is no "N of M done" line.
    expect(find.byType(PageView), findsNothing);
    expect(find.textContaining('of 1 done'), findsNothing);
    final stored = jsonDecode(store.read(progressKey)!) as Map;
    final today = (stored['me'] as Map)['today'] as Map;
    expect(today['day'], '2026-11-24');
    expect((today['cards'] as List), hasLength(1), reason: 'the plan was saved');
  });

  testWidgets('in the morning the big card is "When you rise", with a sunrise and a peach Start', (tester) async {
    await pumpApp(tester, store: _phone((day) => null, learned: 3), now: DateTime(2026, 11, 24, 6, 30));
    expect(find.text('Tuesday, November 24'), findsOneWidget);
    expect(find.text('WHEN YOU RISE'), findsOneWidget);
    expect(find.textContaining('Start · '), findsOneWidget);
    // The day's lesson waits as a row, and the evening recall is there all day.
    expect(find.text('UP NEXT'), findsOneWidget);
    expect(find.text('THIS EVENING'), findsOneWidget);
    expect(find.bySemanticsLabel('Locked'), findsOneWidget);
    expect(find.textContaining('Opens at 7 PM'), findsOneWidget);
    expect(find.text('When you lie down'), findsOneWidget);
  });

  testWidgets('in the afternoon, "When you rise" not yet done is still the big card; the lesson waits as a row', (tester) async {
    await pumpApp(tester, store: _phone((day) => null, learned: 3), now: DateTime(2026, 11, 24, 14));
    expect(find.text('WHEN YOU RISE'), findsOneWidget, reason: 'until 7 pm, as on the website (Nov 26)');
    expect(find.text('UP NEXT'), findsOneWidget);
    expect(find.text('When you lie down'), findsOneWidget);
  });

  testWidgets('from 7 pm, with the day done, the big card is "When you lie down" with a pale blue Start', (tester) async {
    final at = iso(DateTime(2026, 11, 24, 12));
    final store = _phone(
      (day) => Today(day, cards: const [DayCard('c1', 'lesson', 'first-verses', 6)], sessions: [
        DaySession('s1', at, 400, 'first-verses', 'lesson', 'c1'),
        DaySession('s2', iso(DateTime(2026, 11, 24, 7)), 60, 'first-verses', 'rise'),
      ]),
      learned: 3,
    );
    await pumpApp(tester, store: store, now: DateTime(2026, 11, 24, 21));
    expect(find.text('WHEN YOU LIE DOWN'), findsOneWidget);
    expect(find.textContaining('Start · '), findsOneWidget);
    expect(find.text('THIS EVENING'), findsNothing, reason: 'it is the big card now, not a row');
    expect(find.bySemanticsLabel('Locked'), findsNothing);
    expect(find.text('DONE'), findsNWidgets(2), reason: 'Each completed activity has its own card.');
    expect(find.bySemanticsLabel('Done'), findsNWidgets(2));
    expect(find.textContaining('When you rise'), findsOneWidget, reason: 'this morning’s recall is done, under Done');
  });
}
