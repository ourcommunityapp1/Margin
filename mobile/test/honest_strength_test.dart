// Honest strength (ADR-0012, docs/app/PLAN-2026-12-07-honest-strength.md §3): fair first-letters grading, and strength
// shown a week out. Nothing here is in engine/; the engine fixtures are untouched.
import 'package:flutter_test/flutter_test.dart';
import 'package:katekize/engine/models.dart' show PartMem;
import 'package:katekize/engine/progress.dart';
import 'package:katekize/features/lesson/letters_grader.dart';
import 'package:katekize/state/item_stats.dart';

List<LetterKey> _type(LettersGrader g, String keys) => [for (final ch in keys.split('')) g.press(ch)];

void main() {
  group('first letters', () {
    test('"the Lord" typed in full: no misses', () {
      final g = LettersGrader(['the', 'Lord']);
      // The step ends on "l"; anything typed after that is ignored.
      expect(_type(g, 'the lord'), [LetterKey.advance, LetterKey.tail, LetterKey.tail, LetterKey.ignored, LetterKey.advance, LetterKey.ignored, LetterKey.ignored, LetterKey.ignored]);
      expect(g.done, isTrue);
      expect(g.wordsMissed, 0);
      expect(g.tailKeys, 2);
      expect(g.ok, isTrue);
    });

    test('a real wrong first letter is one word missed', () {
      final g = LettersGrader(['The', 'Lord', 'is', 'my', 'shepherd']);
      _type(g, 'txlims');
      expect(g.wordsMissed, 1);
      expect(g.missedAt, [1]);
      expect(g.done, isTrue);
    });

    test('three wrong presses on one word count as one word', () {
      final g = LettersGrader(['The', 'Lord', 'is', 'my', 'shepherd']);
      _type(g, 'txyzlims');
      expect(g.wrongKeys, [1, 1, 1]);
      expect(g.wordsMissed, 1);
      expect(g.ok, isTrue, reason: 'within the allowance of one word');
    });

    test('a tail letter that is also the next word’s first letter moves on ("as so")', () {
      final g = LettersGrader(['as', 'so', 'it']);
      expect(_type(g, 'asi'), [LetterKey.advance, LetterKey.advance, LetterKey.advance]);
      expect(g.wordsMissed, 0);
    });

    test('punctuation is ignored, and a wrong key clears the tail', () {
      final g = LettersGrader(['the', 'Lord']);
      expect(_type(g, 't,x'), [LetterKey.advance, LetterKey.ignored, LetterKey.miss]);
      expect(g.press('h'), LetterKey.miss, reason: 'the tail of "the" is gone after a miss');
      expect(g.wordsMissed, 1);
    });

    test('a shown word counts toward the allowance and the missed positions', () {
      final g = LettersGrader(['the', 'Lord']);
      g.showNext();
      g.press('x');
      expect(g.hints, 1);
      expect(g.missedAt, [0, 1]);
      expect(g.ok, isFalse);
    });

    test('the tip appears after two tail keys and stops after three steps or a clean step', () {
      var t = const LettersTip();
      expect(t.show, isFalse);
      t = t.addTail().addTail();
      expect(t.show, isTrue);
      expect(LettersTip.parse(t.encode()).show, isTrue);
      expect(t.finished(shown: true, tailKeys: 0).show, isFalse, reason: 'a step with the tip and no whole words');
      t = t.finished(shown: true, tailKeys: 2).finished(shown: true, tailKeys: 1);
      expect(t.show, isTrue);
      expect(t.finished(shown: true, tailKeys: 3).show, isFalse, reason: 'shown in three steps');
    });
  });

  group('strength a week out', () {
    final now = DateTime.utc(2026, 12, 8, 15);
    Map<String, PartMem> parts(double s) =>
        {'v1#1': PartMem(s: s, d: 5, last: now.toIso8601String(), reps: 4, lapses: s < 2 ? 3 : 0, state: 2)};

    test('high stability, reviewed today: Solid', () {
      final s = itemStrengthAhead(emptyProgress(), 'v1', now, parts(30))!;
      expect(strengthBand(s), Band.strong);
      expect(bandWord(strengthBand(s)), 'Solid');
    });

    test('low stability, reviewed today: not Solid, though the chance now is near 100%', () {
      final p = emptyProgress();
      expect(itemStrength(p, 'v1', now, parts(1))!, greaterThan(0.95));
      final s = itemStrengthAhead(p, 'v1', now, parts(1))!;
      expect(strengthBand(s), isNot(Band.strong));
      expect(bandWord(strengthBand(s)), anyOf('Shaky', 'Getting there'));
    });

    test('never reviewed: no strength (Not started)', () {
      expect(itemStrengthAhead(emptyProgress(), 'v1', now, const {}), isNull);
    });
  });
}
