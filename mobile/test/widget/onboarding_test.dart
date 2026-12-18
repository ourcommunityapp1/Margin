// Onboarding with one account moment (ADR-0011, docs/app/PLAN-2026-12-06-onboarding.md, Checks).
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:katekize/data/household.dart';
import 'package:katekize/data/store.dart';
import 'package:katekize/engine/progress.dart';
import 'package:katekize/engine/types.dart';
import 'package:katekize/features/onboarding/keep_card.dart';
import 'package:katekize/features/onboarding/ready_screen.dart' show suggestedUsername;
import 'package:katekize/state/auth.dart';
import 'package:katekize/state/household.dart';
import 'package:katekize/ui/theme.dart';
import 'package:katekize/ui/widgets.dart' show KButton, KPage;
import 'package:material_ui/material_ui.dart';

import 'fakes.dart';

MemoryStore _phone({String name = 'Ann', List<String> days = const ['2026-11-24'], bool child = false}) {
  var h = addMember(emptyHousehold(), name, Track.adult, 'ann', DateTime(2026, 11, 1));
  if (child) h = addMember(h, 'Ireland', Track.child, 'kid', DateTime(2026, 11, 1));
  h = setPlan(h, const Plan(course: 'first-verses', minutes: 15));
  if (child) h = Household(members: h.members, activeMemberId: 'kid', plan: h.plan);
  return MemoryStore({
    householdKey: householdToJson(h),
    progressKey: jsonEncode({'ann': MemberProgress(days: days).toJson()}),
  });
}

Future<void> _go(WidgetTester tester, String path) async {
  GoRouter.of(tester.element(find.byType(KPage).first)).go(path);
  await tester.pumpAndSettle();
}

/// The finish-screen card alone, as the first lesson's finish screen shows it.
Future<void> _finishCard(WidgetTester tester, MemoryStore store, {String? email}) async {
  await tester.pumpWidget(ProviderScope(
    overrides: [storeProvider.overrideWithValue(store), authProvider.overrideWithValue(FakeAuth(email: email))],
    child: MaterialApp(theme: katekizeTheme(), home: const Scaffold(body: SingleChildScrollView(child: KeepFinishCard()))),
  ));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('Welcome shows Get started and I have an account', (tester) async {
    await pumpApp(tester);
    expect(find.text('Get started'), findsOneWidget);
    expect(find.text('I have an account'), findsOneWidget);
    expect(find.text('No account needed to start.'), findsOneWidget);
    await tester.ensureVisible(find.text('I have an account'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('I have an account'));
    await tester.pumpAndSettle();
    expect(find.textContaining('One account for the family'), findsOneWidget);
  });

  testWidgets('the keep card shows on the first finished lesson only, and Not now hides it for good', (tester) async {
    final store = _phone();
    await _finishCard(tester, store);
    expect(find.text('Keep what you learned'), findsOneWidget);
    expect(find.text('Email me a code'), findsOneWidget);
    await tester.tap(find.text('Not now'));
    await tester.pumpAndSettle();
    expect(find.text('Keep what you learned'), findsNothing);
    expect(store.read(keepAskedKey), 'lesson');
    // The next finish screen: not again.
    await tester.pumpWidget(const SizedBox());
    await _finishCard(tester, store);
    expect(find.text('Keep what you learned'), findsNothing);
  });

  testWidgets('the keep card never shows after the first day, or when signed in', (tester) async {
    await _finishCard(tester, _phone(days: const ['2026-11-20', '2026-11-24']));
    expect(find.text('Keep what you learned'), findsNothing);
    await tester.pumpWidget(const SizedBox());
    await _finishCard(tester, _phone(), email: 'ann@example.com');
    expect(find.text('Keep what you learned'), findsNothing);
  });

  testWidgets('a signed-in person who needs a profile is sent to You’re set; Done waits for a last name', (tester) async {
    final social = FakeSocial(needsProfile: true);
    await pumpApp(tester, store: _phone(), auth: FakeAuth(email: 'ann@example.com'), social: social);
    expect(find.text('You’re set.'), findsOneWidget);
    expect(social.neededCalls, greaterThan(0));
    final done = find.widgetWithText(KButton, 'Done');
    expect(tester.widget<KButton>(done).onPressed, isNull, reason: 'no last name yet');
    await tester.enterText(find.byType(TextField).at(1), 'Smith');
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();
    expect(tester.widget<KButton>(done).onPressed, isNotNull);
    await tester.tap(done);
    await tester.pumpAndSettle();
    expect(social.saved.single.last, 'Smith');
    expect(social.saved.single.username, 'anns');
    expect(social.saved.single.discoverable, isTrue);
    expect(find.text('You’re set.'), findsNothing, reason: 'once saved, never again');
    await _go(tester, '/progress');
    expect(find.text('You’re set.'), findsNothing);
  });

  testWidgets('never while a child is the active family member', (tester) async {
    await pumpApp(tester, store: _phone(child: true), auth: FakeAuth(email: 'ann@example.com'), social: FakeSocial(needsProfile: true));
    expect(find.text('You’re set.'), findsNothing);
  });

  testWidgets('signed out, Community shows one sign-in card', (tester) async {
    await pumpApp(tester, store: _phone(), auth: FakeAuth());
    await tester.tap(find.bySemanticsLabel(RegExp('^Community')));
    await tester.pumpAndSettle();
    expect(find.text('Find friends and keep your progress on every phone'), findsOneWidget);
    expect(find.text('Sign in'), findsOneWidget);
  });

  testWidgets('a friend’s invite opened signed out shows who invited you and the join form', (tester) async {
    await pumpApp(tester, store: _phone(), auth: FakeAuth(), social: FakeSocial());
    await _go(tester, '/invite?code=abc');
    expect(find.text('Dan invited you'), findsOneWidget);
    expect(find.text('Join Dan'), findsOneWidget);
    expect(find.text('I have an account'), findsOneWidget);
  });

  test('keep thresholds: 3, then 10, never a third time', () {
    expect(keepThreshold(2, null), isNull);
    expect(keepThreshold(3, null), 3);
    expect(keepThreshold(5, '3'), isNull);
    expect(keepThreshold(10, '3'), 10);
    expect(keepThreshold(12, '10'), isNull);
    expect(suggestedUsername('Ann', 'Smith'), 'anns');
    expect(suggestedUsername('Jo', ''), 'jokz');
  });
}
