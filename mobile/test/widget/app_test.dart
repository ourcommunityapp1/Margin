import 'package:flutter_test/flutter_test.dart';
import 'package:katekize/data/store.dart';
import 'package:katekize/ui/widgets.dart' show KButton;
import 'package:material_ui/material_ui.dart';

import 'fakes.dart';

Future<void> _tapVisible(WidgetTester tester, String text) async {
  await tester.ensureVisible(find.text(text));
  await tester.pumpAndSettle();
  await tester.tap(find.text(text));
  await tester.pumpAndSettle();
}

/// Welcome → name → course → daily goal → Today.
Future<void> setUpAccount(WidgetTester tester, {String name = 'Ann', String course = 'First Verses'}) async {
  await tester.tap(find.text('Get started'));
  await tester.pumpAndSettle();
  await tester.enterText(find.byType(TextField), name);
  await tester.pump();
  await tester.tap(find.text('Continue'));
  await tester.pumpAndSettle();
  await _tapVisible(tester, course);
  await _tapVisible(tester, 'Continue');
  await _tapVisible(tester, 'Start');
}

void main() {
  testWidgets('a new person starts at Welcome, says their name, and lands on Today', (tester) async {
    await pumpApp(tester);
    expect(find.text('Get started'), findsOneWidget);
    expect(find.textContaining('Scripture, catechisms and creeds'), findsOneWidget);
    expect(find.text('I have an account'), findsOneWidget);
    expect(find.text('No account needed to start.'), findsOneWidget);

    await tester.tap(find.text('Get started'));
    await tester.pumpAndSettle();
    expect(find.text('What’s your name?'), findsWidgets);

    await tester.enterText(find.byType(TextField), 'Landon Whitlock');
    await tester.pump();
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    // What to memorize, then how long each day.
    expect(find.text('What would you like to memorize?'), findsOneWidget);
    expect(find.text('Continue'), findsOneWidget);
    await _tapVisible(tester, 'First Verses');
    await _tapVisible(tester, 'Continue');
    expect(find.text('How long each day?'), findsOneWidget);
    expect(find.text('5 min'), findsOneWidget);
    expect(find.textContaining('long-term memory'), findsNothing, reason: 'first run keeps to one screen; the long version is on the plan screen');
    expect(find.text('15 min'), findsOneWidget);
    expect(find.text('25 min'), findsOneWidget);
    expect(find.textContaining('Learned in about'), findsWidgets);
    await _tapVisible(tester, '25 min');
    await _tapVisible(tester, 'Start');

    // Today: the day's card for the course, ready to begin.
    expect(find.text('Good afternoon,\nLandon.'), findsOneWidget);
    expect(find.text('First Verses'), findsWidgets);
    // One big thing: the course's window, its name, and the pill button with the minutes after a dot.
    expect(find.textContaining('Begin · '), findsOneWidget);
    expect(find.textContaining('min'), findsWidgets);
    expect(find.text('Today'), findsOneWidget);
    expect(find.text('Learn'), findsOneWidget);
    expect(find.text('Progress'), findsOneWidget);
    expect(find.text('Community'), findsOneWidget, reason: 'Community is always a tab (signed out it asks to sign in)');
  });

  testWidgets('Continue waits for a name', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.text('Get started'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    expect(find.text('What’s your name?'), findsWidgets);
  });

  testWidgets('the tabs switch screens', (tester) async {
    await pumpApp(tester);
    await setUpAccount(tester);

    await tester.tap(find.text('Learn'));
    await tester.pumpAndSettle();
    expect(find.text('Up next'), findsOneWidget);
    expect(find.text('Practice again'), findsNothing);
    expect(find.text('First Verses'), findsOneWidget);
    expect(find.text('Shorter Catechism'), findsOneWidget);

    await tester.tap(find.text('Progress'));
    await tester.pumpAndSettle();
    expect(find.text('Progress'), findsWidgets);
    expect(find.text('Verses memorized'), findsOneWidget);
    expect(find.text('Time in the Word'), findsOneWidget);
  });

  testWidgets('sign in by emailed code, then the Friends tab appears', (tester) async {
    final auth = FakeAuth();
    await pumpApp(tester, auth: auth);
    await setUpAccount(tester);

    await tester.tap(find.bySemanticsLabel(RegExp('^You: Ann')));
    await tester.pumpAndSettle();
    expect(find.text('Adult track · not signed in'), findsOneWidget);
    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Your progress on this phone will be saved'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'ann@example.com');
    await tester.pump();
    await tester.tap(find.text('Email me a code'));
    await tester.pumpAndSettle();
    expect(auth.sent, ['ann@example.com']);
    expect(find.text('The code we sent to ann@example.com'), findsOneWidget);

    await tester.enterText(find.byType(TextField), '000000');
    await tester.pump();
    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();
    expect(find.text('That code didn’t work. Check it, or send a new one.'), findsOneWidget);

    await tester.enterText(find.byType(TextField), '123456');
    await tester.pump();
    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();

    expect(find.text('Signed in as ann@example.com'), findsOneWidget);
    await tester.ensureVisible(find.text('Sign out'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sign out'));
    await tester.pumpAndSettle();
    // Signing out clears this phone's family, as on the website: back to Welcome.
    expect(find.text('Get started'), findsOneWidget);
  });

  testWidgets('a failed send says so', (tester) async {
    await pumpApp(tester, auth: FakeAuth(failSend: true));
    await tester.ensureVisible(find.text('I have an account'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('I have an account'));
    await tester.pumpAndSettle();
    expect(find.textContaining('One account for the family'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'ann@example.com');
    await tester.pump();
    await tester.tap(find.text('Email me a code'));
    await tester.pumpAndSettle();
    expect(find.text('We couldn’t send a code. Check the address and try again.'), findsOneWidget);
  });

  testWidgets('without accounts there is no sign-in', (tester) async {
    await pumpApp(tester, auth: FakeAuth(accounts: false));
    expect(find.text('I have an account'), findsNothing);
  });

  testWidgets('a course and an item show the text exactly as exported', (tester) async {
    await pumpApp(tester);
    await setUpAccount(tester);

    await tester.tap(find.text('Learn'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Shorter Catechism'));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel(RegExp(r'^Westminster Shorter Catechism,')));
    await tester.pumpAndSettle();
    expect(find.text('Q1'), findsOneWidget);
    expect(find.text('Learn'), findsWidgets, reason: 'the tab bar stays up on a course');

    await tester.ensureVisible(find.text('Q1'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Q1'));
    await tester.pumpAndSettle();
    expect(find.text('What is the chief end of man?'), findsOneWidget);
    expect(find.text('Man’s chief end is to glorify God, and to enjoy him forever.'), findsOneWidget);
    expect(find.text('What it means'), findsOneWidget);
    expect(find.text('1 Corinthians 10:31'), findsOneWidget);
  });

  testWidgets('reopening the app remembers who you are and what you chose', (tester) async {
    final store = MemoryStore();
    await pumpApp(tester, store: store);
    await setUpAccount(tester, name: 'Ann Lee', course: 'Psalm 23');
    expect(find.text('Good afternoon,\nAnn.'), findsOneWidget);

    // A fresh start of the app, with the same storage: straight to Today, no Welcome.
    await tester.pumpWidget(const SizedBox());
    await pumpApp(tester, store: store);
    expect(find.text('Get started'), findsNothing);
    expect(find.text('Good afternoon,\nAnn.'), findsOneWidget);
    expect(find.text('Psalm 23'), findsWidgets);
    expect(find.textContaining('Begin · '), findsOneWidget);
  });

  testWidgets('beginning a card opens its lesson', (tester) async {
    await pumpApp(tester);
    await setUpAccount(tester);
    await tester.tap(find.textContaining('Begin · '));
    await tester.pumpAndSettle();
    expect(find.text('Welcome'), findsWidgets);
    expect(find.text('Why learn verses by heart?'), findsOneWidget);
  });

  testWidgets('only the reviewers’ address is offered a password', (tester) async {
    final auth = FakeAuth();
    await pumpApp(tester, auth: auth);
    await tester.ensureVisible(find.text('I have an account'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('I have an account'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'ann@example.com');
    await tester.pump();
    expect(find.text('Password'), findsNothing);
    await tester.enterText(find.byType(TextField), 'appreview@katekize.com');
    await tester.pump();
    expect(find.text('Password'), findsOneWidget);
    expect(find.text('Email me a code'), findsNothing, reason: 'no code button to press by mistake');
    await tester.enterText(find.byType(TextField).last, 'wrong');
    await tester.pump();
    await tester.tap(find.widgetWithText(KButton, 'Sign in'));
    await tester.pumpAndSettle();
    expect(find.text('That password didn’t work.'), findsOneWidget);
    expect(auth.email, isNull);
    await tester.enterText(find.byType(TextField).last, 'review-pass');
    await tester.pump();
    await tester.tap(find.widgetWithText(KButton, 'Sign in'));
    await tester.pumpAndSettle();
    expect(auth.email, 'appreview@katekize.com');
  });
}
