# ADR-0012: Honest strength (fair first letters, strength a week out)

- **Status:** Accepted (Dec 7, 2026). App only; the website follows later.
- **Build plan:** `docs/app/PLAN-2026-12-07-honest-strength.md`
- **Related:** ADR-001 (review engine), ADR-006 (one memory model), ADR-0011 (onboarding)

## Context

The owner saw a verse they usually get wrong read 87%, then 100% after one good lesson, as if the deficit was erased.

The number on a verse is "strength": the FSRS chance of recalling it **right now**, using the lower of the whole-verse
memory and the weakest line. Right after any practice that chance is near 100% for every verse, weak or strong. The
history is kept (a weak verse has low stability, fades faster and comes back sooner), but the number hides it on the
day you practise.

An audit of the model against real answers (Dec 7, 2026; 467 answers, 67 with a prediction, all from the owner) found:

1. **Typing fits the model.** Predicted 96% right, actually 94% (34 reviews).
2. **First letters doesn't.** Predicted 85%, actually 67% (21 reviews). Later in the same lesson it fell to 43% while
   the model said 95%.
   - Misses pile up on the first three words (31% vs 17–18% later in the verse). People type the whole word until they
     realise it's one letter per word.
   - Each wrong keystroke counts as a miss, so one confused word can use up the step's whole allowance.
   - A failed first-letters step marks the session "again", which FSRS reads as forgetting. Stability falls, then
     jumps back after a clean session. That's the swing the owner saw.
3. **The calibration has never run.**
   - The population correction needs 300 typed or spoken answers that carry a prediction. There are 38 so far.
   - So strength is FSRS's default model with no correction. The guard (300 and 400 minimums, shrinkage toward "no
     change", adopted only if it predicts the newest 20% better) is sound and stays.
4. **No answer yet has come more than 6 days after the last one.** Reviews are scheduled near 85% and people practise
   daily, so a forecast a week out runs the same curve further than our data has checked.

## Decision

1. **Grade first letters fairly, in the step itself.**
   - Typing the rest of a word you've just completed is ignored, not counted as wrong. Spaces are ignored too.
   - A one-time tip explains the step: "Just the first letter of each word."
   - Misses count **words** missed, not wrong keystrokes. The step's allowance (1 word, or 1 per 10 words) is
     unchanged.

   The memory engine, the grading rules and the stored answer format do not change. The step already decides
   `correct` and `misses`; this makes those two honest. The website replays the stored answers, so web and app still
   agree on every memory.
2. **Show strength a week out, in words.**
   - The verse page and the course page show the chance you'll still know it in **7 days**: the same FSRS curve, run 7
     days further, on the weakest line, as now.
   - It is shown as the existing three bands, each with a word:
     - **Solid** (85% and up in a week)
     - **Getting there** (70–85%)
     - **Shaky** (under 70%)
   - No percentage is shown until answers given 7+ days after the last one show the forecast is right.
   - A verse missed again and again has low stability, so one good day can't make it Solid.
   - Planning is unchanged. Today, reviews, "in your count" and the Today reason line still use the chance **now**.
     Only what the verse and course pages display changes.

## Not doing (considered, declined by the owner)

- Saving the displayed number (weakest line) with each answer alongside the whole-verse prediction.
- One update per day for the whole-verse memory, matching the line memories.

## Deferred (outside the app)

- Leave the test and App Review accounts out of the daily calibration fit. The fit runs in the website's code
  (`src/app/api/heir/stats/fit.ts`), so it waits for the website work.
- The same first-letters step fix on the website (`src/app/heir/ui/steps.tsx`).

## Consequences

- First-letters answers saved by the app after this build are graded more fairly than older answers and than the
  website's. The model version stamp stays `fsrs6-default-v1`: the calibration fits only typed and spoken answers, so
  it isn't affected.
- A verse page right after practice no longer reads 100% for a weak verse.
- When to show percentages again: once there are 100+ recall answers given 7+ days after the last one, and the
  analytics view shows predicted and actual within 5 points. `analytics.recall_by_gap` and `analytics.verses_kept`
  already measure this.
- Expected effect, checked two weeks after release in `analytics.step_friction`:
  - first-letters right on review rises from about 49%;
  - the words 1–3 miss rate falls to match the rest of the verse;
  - letters calibration moves toward the diagonal.
