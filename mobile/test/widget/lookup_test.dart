// Looking up a verse that isn't in Katekize: type its reference on Discover, look it up, then add it or learn it.
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:katekize/data/household.dart';
import 'package:katekize/data/store.dart';
import 'package:katekize/engine/types.dart';
import 'package:katekize/state/household.dart';
import 'package:katekize/ui/widgets.dart' show KPage;
import 'package:material_ui/material_ui.dart' show TextField;

import 'fakes.dart';

// The KJV (public domain), standing in for the NASB the app gets from katekize.com.
const _text = 'And we know that all things work together for good to them that love God, to them who are the called according to his purpose.';

MemoryStore _phone() => MemoryStore({
      householdKey: householdToJson(setPlan(addMember(emptyHousehold(), 'Ann', Track.adult, 'ann', DateTime(2026, 11, 1)), const Plan(course: 'first-verses', minutes: 15))),
    });

Future<void> _search(WidgetTester tester, String q) async {
  GoRouter.of(tester.element(find.byType(KPage).first)).go('/discover');
  await tester.pumpAndSettle();
  await tester.enterText(find.byType(TextField).first, q);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('a reference not in Katekize is looked up, opens as a verse, and can be added to the plan', (tester) async {
    final verses = FakeVerses(const {}, {'romans 8:28': (ref: 'Romans 8:28', usfm: 'ROM.8.28', text: _text)});
    final store = _phone();
    await pumpApp(tester, store: store, verses: verses);
    await _search(tester, 'romans 8:28');
    expect(find.text('Not in Katekize yet. Look it up in the NASB to learn it.'), findsOneWidget);
    await tester.tap(find.text('Look it up'));
    await tester.pumpAndSettle();
    expect(verses.asked, ['lookup:romans 8:28']);
    expect(find.text('Romans 8:28'), findsWidgets);
    expect(find.text(_text), findsOneWidget);
    expect(find.text('Learn it · 2 min'), findsOneWidget);
    await tester.tap(find.text('Add to plan'));
    await tester.pumpAndSettle();
    expect(find.text('Added to plan ▾'), findsOneWidget);
    final saved = parseHousehold(store.read(householdKey));
    expect(saved.plan!.verses, contains('nasb.ROM.8.28'));
    expect(saved.plan!.extra['own'], {'nasb.ROM.8.28': {'ref': 'Romans 8:28', 'text': _text}});
  });

  testWidgets('a verse already in Katekize is found, not looked up', (tester) async {
    await pumpApp(tester, store: _phone());
    await _search(tester, 'Psalm 23:1');
    expect(find.text('Look it up'), findsNothing);
    expect(find.text('Psalm 23:1'), findsWidgets);
  });

  testWidgets('a lookup that fails says why', (tester) async {
    await pumpApp(tester, store: _phone());
    await _search(tester, 'Hezekiah 3:1');
    await tester.tap(find.text('Look it up'));
    await tester.pumpAndSettle();
    expect(find.text('We couldn’t find that reference.'), findsOneWidget);
  });
}
