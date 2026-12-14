# ADR-0014 — Recent recall for verses and catechism questions

Prepared for review in the Flutter app. This revises the display decision in
[ADR-0012](0012-honest-strength.md). The first-letter rules still apply.

## What the number means

“67% · 2 of 3 correct” means the learner passed two of the three most recent
recorded recall steps for this item. Each step can ask for a single line.
A learner who got every first letter right can earn 100% here and still need
practice saying the whole passage. The separate perfect recitation count
helps answer that second question.

| Recorded steps for this item | What appears |
| --- | --- |
| None | No percentage. Distinguish untouched items from work in progress. |
| One or two | Count only, such as “1 of 2” |
| Three through ten | Rounded percentage and count |
| More than ten | Only the newest ten count |

The course summary counts how many items with a percentage meet the 85%
threshold. An unscored item stays out of that denominator. Completion still
counts fully learned items against the whole course.

## What the code records

- In `mobile/lib/features/lesson/lesson_screen.dart`, the first result for
  a step wins. A retry can help someone learn without replacing a miss.
- In `mobile/lib/engine/progress.dart`, finishing a session appends its
  results to the member's log. The log keeps up to 1,500 steps across items
  after trimming. A quiet item can lose older observations. No lifetime
  accuracy is implied.
- In `mobile/lib/state/item_stats.dart`, one reverse pass groups steps by
  item ID. Typing, speaking and first letters count. Fill-in-the-blanks,
  introductions and recognition activities do not. A pass with a small slip
  still counts as correct under the existing grading rules.
- Course and detail screens share the calculation and use the same fraction
  for the ring, text, color and accessibility labels. Session grades,
  earned stones and review dates continue to use their own rules.

## Why the forecast stays separate

A fresh review can make today's predicted recall nearly perfect even when
the learner missed several attempts. The previous seven-day forecast lacks
the validation described in ADR-0012. The recent score uses observed results
and makes no claim about next week. The history chart still estimates recall
for the weakest recorded line. It can fall even on a day without practice.

## Follow-up review

1. The website in this branch still uses current model strength in
   `src/app/heir/ui/item.tsx` and `course-list.tsx`. Align its display in a
   separate web change before asking learners to compare scores across devices.
2. A verse can have distinct item IDs in different courses. Keep their
   histories separate until translation, wording and track equivalence can
   be established. Matching on the reference alone could combine different texts.
3. Check the course list and detail card with VoiceOver and TalkBack on phones.
   Verify the empty state, a first miss, two passes after that miss, and a
   retry. Confirm that the first miss still counts and both views show 67%.
4. Before adding a retention forecast, revisit the delayed-review calibration
   criteria in ADR-0012. Recent practice accuracy alone cannot validate it.
