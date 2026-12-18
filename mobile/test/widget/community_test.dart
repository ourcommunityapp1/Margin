import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:katekize/data/board.dart';
import 'package:katekize/data/household.dart';
import 'package:katekize/data/social.dart';
import 'package:katekize/data/store.dart';
import 'package:katekize/engine/types.dart';
import 'package:katekize/features/friends/community_screen.dart' show CommunityBoard;
import 'package:katekize/state/household.dart';
import 'package:katekize/ui/widgets.dart' show KPage;

import 'fakes.dart';

MemoryStore _phone() => MemoryStore({
  householdKey: householdToJson(
    setPlan(addMember(emptyHousehold(), 'Ann', Track.adult, 'ann', DateTime(2026, 11, 1)), const Plan(course: 'first-verses', minutes: 15)),
  ),
});

const _me = MyProfile(username: 'ann_s', firstName: 'Ann', lastName: 'Smith');

BoardRow _r(int idx, String u, {int? prev, String relation = 'friend', bool me = false, int words = 100, String? via}) => BoardRow(
  place: idx,
  prevPlace: prev,
  idx: idx,
  username: u,
  relation: me ? 'me' : relation,
  words: words,
  name: u[0].toUpperCase() + u.substring(1),
  isMe: me,
  via: via,
);

FakeSocial _social() => FakeSocial(profile: _me)
  ..board = Board(
    period: Period.all,
    total: 6,
    myPlace: 5,
    rows: [
      _r(1, 'bea', words: 5000),
      _r(2, 'cal', words: 4000, relation: 'fof', via: 'Bea'),
      _r(3, 'dan', words: 3000),
      _r(5, 'ann', words: 900, me: true, prev: 7),
    ],
  )
  ..boardStatus = const BoardStatus(moved: 2, place: 5, total: 6);

Future<void> _pump(WidgetTester tester, FakeSocial social) => pumpApp(
  tester,
  store: _phone(),
  auth: FakeAuth(email: 'ann@example.com'),
  social: social,
);

Future<void> _openFriends(WidgetTester tester) async {
  await tester.tap(find.bySemanticsLabel(RegExp('^Community')));
  await tester.pumpAndSettle();
}

Future<void> _tap(WidgetTester tester, String text) async {
  await tester.ensureVisible(find.text(text).first);
  await tester.pumpAndSettle();
  await tester.tap(find.text(text).first);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('your place opens and replays without another seen write', (tester) async {
    final s = _social();
    await _pump(tester, s);
    tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(disableAnimations: false);
    await tester.pump();
    await _openFriends(tester);
    await _tap(tester, 'You');
    expect(find.text('Your place'), findsOneWidget);
    expect(find.text('Up 2 places since your last visit'), findsOneWidget);
    await _tap(tester, 'Replay movement');
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(s.seenPeriods, ['all']);
  });
  testWidgets('drag switches periods and a nonfriend only sees the request action', (tester) async {
    final s = _social()..people = [const Person(username: 'cal', name: 'Cal W.', streak: 81, wordsInMemory: 9999)];
    await _pump(tester, s);
    await _openFriends(tester);
    await tester.drag(find.text('All time'), const Offset(-250, 0));
    await tester.pumpAndSettle();
    expect(s.lastBoardPeriod, Period.month);
    expect(find.text('Words added this month'), findsOneWidget);
    await _tap(tester, 'Cal');
    expect(find.text('9,999'), findsNothing);
    await _tap(tester, 'Add friend');
    expect(s.sent, ['cal']);
    expect(find.text('Request sent'), findsOneWidget);
  });
  testWidgets('friend preview shows completed courses and retains the full profile link', (tester) async {
    final s = _social()
      ..people = [
        const Person(
          username: 'bea',
          name: 'Bea Jones',
          relation: Relation.friend,
          courses: [(course: 'psalm-23', total: 6, learned: 6), (course: 'easter', total: 5, learned: 2)],
        ),
      ];
    await _pump(tester, s);
    await _openFriends(tester);
    await _tap(tester, 'Bea');
    expect(find.text('Psalm 23'), findsOneWidget);
    expect(find.text('Easter'), findsNothing);
    expect(find.text('View full profile'), findsOneWidget);
  });

  testWidgets('the Friends tab shows a dot when your place moved', (tester) async {
    await _pump(tester, _social());
    expect(find.bySemanticsLabel('Community. Your place on the leaderboard changed'), findsOneWidget);
  });

  testWidgets('no dot when nothing moved', (tester) async {
    final s = _social()..boardStatus = const BoardStatus(place: 5, total: 6);
    await _pump(tester, s);
    expect(find.bySemanticsLabel('Community. Your place on the leaderboard changed'), findsNothing);
  });

  testWidgets('the board sits on Community: rows, your move, marks it seen, switches to this month, explains', (tester) async {
    final s = _social();
    await _pump(tester, s);
    await _openFriends(tester);
    expect(find.text('Community'), findsWidgets, reason: 'the page title and its tab');
    expect(find.text('Bea'), findsOneWidget);
    expect(find.text('Cal'), findsOneWidget);
    expect(find.text('Dan'), findsOneWidget);
    expect(find.text('You'), findsOneWidget);
    expect(find.text('5,000'), findsOneWidget);
    expect(find.text('Bea’s friend'), findsOneWidget);
    expect(find.text('Words in memory'), findsOneWidget);
    expect(s.seenPeriods, ['all']);
    // Seen: the dot is gone.
    expect(find.bySemanticsLabel('Community. Your place on the leaderboard changed'), findsNothing);
    await _tap(tester, 'This month');
    expect(s.lastBoardPeriod, Period.month);
    expect(s.seenPeriods, ['all', 'month']);
    await _tap(tester, 'How words are counted');
    expect(find.textContaining('A word counts once you’ve typed or said'), findsOneWidget);
    await _tap(tester, 'Got it');
    expect(find.textContaining('A word counts once you’ve typed or said'), findsNothing);
  });

  testWidgets('just you so far: the board asks you to add a friend', (tester) async {
    final s = FakeSocial(profile: _me)..board = Board(period: Period.all, total: 1, rows: [_r(1, 'ann', me: true)]);
    await _pump(tester, s);
    await _openFriends(tester);
    expect(find.text('Just you so far'), findsOneWidget);
    await _tap(tester, 'Add a friend');
    expect(find.text('Not on Katekize yet?'), findsOneWidget);
  });

  testWidgets('with no profile, Community asks to make one; an old link to the board lands there', (tester) async {
    await _pump(tester, FakeSocial());
    await _openFriends(tester);
    expect(find.text('Make my profile'), findsOneWidget);
    expect(find.byType(CommunityBoard), findsNothing);
    GoRouter.of(tester.element(find.byType(KPage).first)).go('/community');
    await tester.pumpAndSettle();
    expect(find.text('Make my profile'), findsOneWidget);
  });

  testWidgets('tapping a friend on the board opens their page', (tester) async {
    final s = _social()..people = [const Person(username: 'bea', name: 'Bea Jones')];
    await _pump(tester, s);
    await _openFriends(tester);
    await tester.tap(find.text('Bea').first);
    await tester.pumpAndSettle();
    expect(find.text('Bea Jones'), findsOneWidget);
  });
}
