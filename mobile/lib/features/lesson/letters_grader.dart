// Fair grading for the first-letters step (ADR-0012, docs/app/PLAN-2026-12-07-honest-strength.md §1). Not part of the
// engine: it only decides the step's `correct` and `misses`, which the engine already stores and replays unchanged.
//
// - A key that matches the current word's first letter moves on. This wins over everything else.
// - Otherwise a key that matches the next letter of the word just completed (its "tail") is someone typing the whole word:
//   it is ignored, with no miss and no shake.
// - Spaces and punctuation are always ignored.
// - The tail clears when a key moves on or misses.
// - Misses count words with a wrong key, not wrong keys.

import '../../engine/grade.dart' show firstLetter;
import '../../engine/words.dart' show normalizeWord;

enum LetterKey { advance, tail, miss, ignored }

class LettersGrader {
  LettersGrader(this.tokens);
  final List<String> tokens;

  /// How many words are done (typed or shown).
  int shown = 0;

  /// Words shown with "Show the next word".
  int hints = 0;

  /// Keys ignored because they finished the word just done (for the one-time tip).
  int tailKeys = 0;

  /// Each wrong key's word, in order (a word appears once per wrong key).
  final List<int> wrongKeys = [];

  /// Words that needed help: a wrong key or a shown word (the answer row's `missed`).
  final Set<int> _helped = {};

  String _tail = '';

  bool get done => shown >= tokens.length;

  /// Words with at least one wrong key.
  int get wordsMissed => wrongKeys.toSet().length;

  List<int> get missedAt => _helped.toList()..sort();

  /// The step's allowance: one word, or one in ten.
  int get allowed => tokens.length ~/ 10 < 1 ? 1 : tokens.length ~/ 10;

  bool get ok => wordsMissed + hints <= allowed;

  LetterKey press(String ch) {
    if (done) return LetterKey.ignored;
    final c = normalizeWord(ch).replaceAll("'", '');
    if (c.isEmpty) return LetterKey.ignored;
    final key = c[0];
    final word = tokens[shown];
    if (key == firstLetter(word)) {
      _tail = normalizeWord(word).replaceAll("'", '');
      _tail = _tail.isEmpty ? '' : _tail.substring(1);
      shown++;
      return LetterKey.advance;
    }
    if (_tail.isNotEmpty && key == _tail[0]) {
      _tail = _tail.substring(1);
      tailKeys++;
      return LetterKey.tail;
    }
    _tail = '';
    wrongKeys.add(shown);
    _helped.add(shown);
    return LetterKey.miss;
  }

  /// "Show the next word".
  void showNext() {
    if (done) return;
    _tail = '';
    _helped.add(shown);
    hints++;
    shown++;
  }
}

// ---- The one-time tip, "Just the first letter of each word." Kept on the phone under [lettersTipKey].
// It appears once someone has typed past a word twice (two tail keys, ever). It stops after it has been shown in 3 steps,
// or once a step it was shown in is finished with no tail keys.

const lettersTipKey = 'hr-letters-tip';

class LettersTip {
  const LettersTip({this.tails = 0, this.steps = 0, this.off = false});
  final int tails, steps;
  final bool off;

  static LettersTip parse(String? raw) {
    final m = RegExp(r'^(\d+),(\d+),([01])$').firstMatch(raw ?? '');
    return m == null ? const LettersTip() : LettersTip(tails: int.parse(m[1]!), steps: int.parse(m[2]!), off: m[3] == '1');
  }

  String encode() => '$tails,$steps,${off ? 1 : 0}';

  bool get show => !off && tails >= 2;

  LettersTip addTail() => LettersTip(tails: tails + 1, steps: steps, off: off);

  /// A step is finished: [shown] says whether the tip was on screen in it.
  LettersTip finished({required bool shown, required int tailKeys}) {
    if (!shown || off) return this;
    final n = steps + 1;
    return LettersTip(tails: tails, steps: n, off: n >= 3 || tailKeys == 0);
  }
}
