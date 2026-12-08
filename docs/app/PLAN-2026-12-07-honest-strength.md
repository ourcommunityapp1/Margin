# Plan: honest strength (app only)

**Status (Dec 8, 2026): steps 1 to 3 built (commit 8a81a02). The two checks by hand on a phone are still to do.**

Decision: `docs/app/adr/0012-honest-strength.md`. The Mac session builds this in `mobile/`. No server or website change.
It can ship in the same build as onboarding (ADR-0011) or the one after.

## 1. First letters: fair grading in the step (`features/lesson/steps.dart`, `LettersStep`)

- **Ignore the rest of a word.** Keep the letters of the word just completed that haven't been typed yet (its tail, from
  `normalizeWord`).
  - A keystroke that matches the current word's first letter advances, as now. This wins over everything else.
  - Otherwise, a keystroke that matches the next letter of that tail is consumed silently: no miss, no shake, no haptic.
  - Spaces and punctuation are always ignored.
  - The tail clears when a keystroke advances or misses.
  - Example: typing "the lord" for "the Lord" gives t (advance), h (tail), e (tail), space (ignored), l (advance).
    No misses.
- **Count words, not keystrokes.** `misses` reports the number of distinct words with a wrong key (`_slips.toSet().length`),
  not every wrong press.
  - `ok` is `wordsMissed + hints <= max(1, words ~/ 10)` (same allowance as now).
  - `slip` and `close` stay as they are, using words.
  - `missedAt` is unchanged (already distinct positions).
  - The note under the step says "1 word wrong" / "2 words wrong" instead of letters.
- **One-time tip.** After the second tail keystroke ever (store key `hr-letters-tip`), show a small line above the words:
  "Just the first letter of each word." Hide it after 3 lessons or once the step is finished with no tail keystrokes.
- Nothing changes in `engine/` (grading rules, `markOf`, FSRS, fixtures) or in the answer row format.
- Optional analytics: add `letters_whole_word {count}` to `_plan` in `platform/analytics.dart` (the number of tail
  keystrokes in the step) and to the Mixpanel plan. This shows whether the tip works. Never send which letters were typed.

## 2. Strength a week out (`state/item_stats.dart`, `features/item/item_screen.dart`, `features/courses/course_screen.dart`)

- **New in `state/item_stats.dart`:**
  ```dart
  /// The chance of still recalling it a week from now: the same curve as itemStrength, 7 days on.
  double? itemStrengthAhead(MemberProgress p, String itemId, DateTime now, Map<String, PartMem> parts, {int days = 7}) =>
      itemStrength(p, itemId, now.add(Duration(days: days)), parts);
  String bandWord(Band b) => switch (b) { Band.strong => 'Solid', Band.fading => 'Getting there', Band.weak => 'Shaky' };
  ```
  `itemStrength` already computes the chance at any time from the last review and stability. Passing a later `now` is
  the forecast; no engine change.
- **What the bands mean in stability terms** (FSRS-6 defaults, no calibration): Solid a week out needs a stability of about
  3.7 days or more on every line; Shaky is under about 1.2 days. A verse that has lapsed recently sits well below Solid
  after one good session.
- **Verse page (`item_screen.dart`):**
  - The ring shows `itemStrengthAhead`.
  - The big text is the band word, not a percentage. The small line under it says "in a week".
  - The ring's fill and colour use the same value and band.
  - The "Strength over time" chart stays as it is (it's history), but its last label changes from "Now" to "Today".
  - Add one line under the ring: "Right <r> of your last <n>" (last 10 typed, said or first-letters answers for this
    verse, from the log). Shown only when n is 3 or more.
- **Course page (`course_screen.dart`):**
  - Each verse row shows the band word in its band colour instead of the percentage. "Not started" stays grey.
  - The "average strength" stat becomes "<k> of <m> solid for a week" (items whose week-ahead band is strong).
- **Unchanged:** Today, review choice, "in your count", `whyNow`'s "strength N%" on Today, the progress screen, the
  85% scheduling target. Planning still uses the chance now.
- **Accessibility labels** use the words: "John 3:16, solid for a week" or "Shaky in a week".

## 3. Tests (Mac session)

- `test/`: unit tests for the letters tail logic:
  - "the Lord" typed in full gives 0 misses;
  - a real wrong first letter gives 1 word missed;
  - three wrong presses on one word count as 1 word;
  - a tail letter equal to the next word's first letter advances and self-corrects ("as so").
- `itemStrengthAhead`:
  - a verse with high stability reviewed today reads Solid;
  - a verse with low stability reviewed today reads Shaky or Getting there, not Solid;
  - a verse never reviewed returns null ("Not started").
- Widget tests: the verse page shows a band word and no "%"; the course page stat reads "k of m solid for a week".
- `flutter analyze` and `flutter test` clean. Engine fixtures must still pass unchanged (`TZ=America/Chicago flutter test`).
  If they don't, something in `engine/` was touched by mistake.
- By hand on a phone:
  - In a first-letters step, type whole words: no shakes, no misses.
  - Open a verse you've missed a lot, practise it well, and reopen it: it should not jump to Solid.

## After release

- Two weeks on, compare first-letters review accuracy and the words 1–3 miss rate in `analytics.step_friction` and
  `analytics.answers`, before and after (by `app_version`).
- Watch `analytics.recall_by_gap` for the first 7+ day answers. When there are 100+ and predicted and actual are within
  5 points, show percentages again next to the band words.
