# Briefing for the Mac Claude Code session (Nov 26, 2026)

Copy everything in this file into Claude Code on the Mac, in the Katekize folder. It is complete on its own.

## Who and what
Katekize is a family app for memorizing Scripture, catechism and creeds (live at katekize.com; the website is Next.js in `src/`, the phone app is Flutter in `mobile/`).
The owner, Landon, is not technical: explain in plain words, ask before anything needing a password, never paste secrets in chat. The cloud session owns the
memory engine, the website and database; you own `mobile/` (screens, state, data, iOS, simulator). Branch: `claude/sleepy-goldberg-gjg4bh`. Start with
`git pull origin claude/sleepy-goldberg-gjg4bh`; if a push is rejected, `git fetch` and merge, never force-push or rebase.

## Rules that never bend
1. Never change the word of God: Scripture, catechism and creed text is copied exactly.
2. Never show a window more lit than earned.
3. The Dart engine (`mobile/lib/engine/`) stays identical to the TypeScript engine (`src/heir/`); you do not edit it, `mobile/test/engine/`, `fixtures/` or `scripts/export-*.ts`. New pure logic goes outside the engine folder (e.g. `lib/state/`) with a test.
4. Never name a top-level folder `app/` (Next.js reads it as pages); the Flutter folder is `mobile/`.
5. Words: plain and short, no jargon, never "pieces"; the evening recall is "When you lie down" (Deuteronomy 6:7), the morning one "When you rise".
6. Old app versions keep working: add to the API and data format, never break them.

## What the website did today, and where the app stands (from your own notes in `docs/app/CHANGES-2026-11-25.md`)
Done in the app already, no need to redo: Today as one big thing (rise / lesson / night / done) with quiet rows, photos and light-up windows; both recalls every day from 5 am
(`morningPicks`); "When you lie down" naming; strength on the Courses and question screens with Practice and Review; pane-by-pane window light-up and `sweepOrder`;
haptics; speech to text through ElevenLabs; the sign-in 13+ line and automatic profile; photo credits on About.
Still to do outside this file: the Apple Developer paperwork, real-phone checks, TestFlight, and the nine Unsplash photographers' names (the owner has not sent them; the About screen says "name to be added").

## The job: the new Progress screen

`git pull origin claude/sleepy-goldberg-gjg4bh` first. Read the heading "Nov 26 (late) · New Progress screen" at the end of
`docs/app/CHANGES-2026-11-25.md`. The website code to copy is `src/app/heir/progress/page.tsx` (look at `RingChip`, `Gauge`, `StepChart`
and the page body), `src/heir/memory-history.ts` with its test `src/heir/test/memory-history.test.ts`, and the `hr-pg-*` rules at the
end of `src/app/heir/heir.css`. Your current `mobile/lib/features/progress/progress_screen.dart` still has the old layout.

## Order of the screen (top to bottom)
1. Title "Progress" (serif 34).
2. **Row of four rings** (a ring 58 px, 3 px stroke, number inside in Inter 600 14.5, label under in muted 12):
   Words (the words in your memory, ring = progress from the last milestone to the next, full when every milestone is reached),
   Days kept (ring = days kept ÷ best), Stones (value = questions holding at least the first stone, ring = that ÷ recited),
   Windows (value = courses started, ring = learned items ÷ total items across those courses). Colours peach #F3D8B6, blue #9fb8e8,
   violet #b9a1e6, gold #e5b66a on a faint white 12% track, ring starts at 12 o'clock and runs clockwise.
3. **Hero**, a rounded card (radius 28) with the blurred glass image of the first started course behind it (blur 14, saturation 1.2,
   brightness 0.5) and a dark gradient over it (top 5%, 70% down 55%, bottom 90% of #11161c):
   - **Arc:** viewBox 320 × 100; centre (160, 184), radius 170, from -50° to +50° measured from 12 o'clock; track white 40% 1.4 px;
     lit part #F8EBD8 5 px round cap; three dots at 25, 50, 75% on a radius 14 px larger (2.2 px, white 70%); end labels the last
     milestone passed and the next one (11 px) just under the ends. With no next milestone: full arc, no labels.
   - Number: serif 62 px, tracking -0.02em. Kicker "WORDS IN YOUR MEMORY" (11 px, bold, 0.14em tracking).
   - A serif sentence (24 px): "A few to bring back" when anything needs another go today; else "Keep them strong" when anything needs a review
     soon; else "Your first words are coming" at zero words; else "Steady does it"; "Every milestone reached" when there is no next one.
   - One grey line (14 px, 85% opacity, 30 characters wide): "N need(s) another go today to stay in your count." / "Review N soon to keep it/them in your
     count." / "Recall a verse or answer on a later day and it counts here." (zero words) / **"Next milestone: 1,500 words. You're 216 words
     away."** / "Every word you've learned is holding."
   - A quiet pill (white 14% fill, 18% edge, 14 px bold): "Review N soon" or "Bring N back", linking to the keep screen; none when there is nothing to do.
4. **"Growing" card** (only with more than two weekly points): label "Growing", right side "since <month of the first words>", then the stepped chart.
5. A fold "How a word gets into your memory" (closed; explains the rule, plus how many more are recited but not yet recalled).
6. The keeping rows (try again today / review soon / out of memory), as today, in their own card.
7. Days kept: the existing week card as it is, then a fold "<Month>, day by day · best N" holding the month grid and the rest-day sentence.
8. Stones (unchanged content), Understanding (labs accounts only), Your windows (every window lights up when seen, tap to open), Awards. **No community card on Progress any more** (see below).

## The stepped chart ("Growing")
viewBox 320 × 170, margins left 6, right 46, top 16, bottom 30. Weekly points; x spreads them evenly; the line steps horizontally then
vertically (`H x V y`), peach #F3D8B6 2 px, filled under with a peach gradient (60% at the top to 4% at the bottom). Up to three faint dashed
lines at milestones that are at most 1.15 × today's number and at least an eighth of it, never closer than 22 px to the line above, labelled
on the right. The last point is a dot with today's number above it; two dark pills at the bottom: the first month's short name and "Now".
Top of the scale is 1.1 × the larger of today's number and the highest milestone line.

## The data: words in memory over time (new, pure Dart, outside the engine folder)
Port `src/heir/memory-history.ts` to `mobile/lib/state/memory_history.dart`, using the engine's `levelFromLog`, `itemWords` and `localDay`:
- `memoryDates(items, track, log)`: for each item with answers (ignoring `intro`), take its answer times on a later day than its first, in order;
  the first of those times at which `levelFromLog(item, track, entries up to that time, that time) >= 1` is the day it first counted.
- `wordsHistory(items, track, progress, now, current)`: weekly points ending today (`weeks = min(52, max(2, ceil((now - first) / 7 days) + 2))`),
  each the total words of items whose date is on or before that week's end; the last point is forced to `current` (the keep-adjusted number the hero shows);
  then walk back from the end so no point is larger than the one after it. Empty list when nothing counts yet.
Write the same test as `memory-history.test.ts` (one question: same-day recital does not count; a recall nine days later does; the series never goes down; ends at today's number; empty log gives an empty list).

## Done when
`flutter analyze` clean, `TZ=America/Chicago flutter test` green, simulator screenshots of Progress with a new account (zero words: no chart, "Your first words are coming")
and with a few weeks of answers; note it in the "App port notes" part of `docs/app/CHANGES-2026-11-25.md`; commit and push to the same branch (fetch and merge if rejected, never force-push).

## Two small things to leave as they are
- The website shows no "Keep going" on Today any more, and the app already matches; do not add it back.
- If the website and the app disagree on any screen or rule, the website is the reference: copy its behaviour, then tell the owner what you changed.

## Also: the community card moves to Friends
Remove `CommunityPreview` from `features/progress/progress_screen.dart` and show it at the top of the Friends screen, above "Friend requests" (hidden while a search is showing).
The small dot on the tab bar that says "your place on the leaderboard changed" moves from the Progress tab to the Friends tab. Nothing else about the card changes.

## Nov 26 (evening) · A day plan from the future made Today rebuild every second ❌ for the apps
At 18:04 UTC today something saved the owner's progress with `today.day = 2026-11-27` (most likely a simulator run with `--dart-define=NOW=…` signed in to the real account).
Because `mergeToday` keeps the later day, every website save merged that future plan back in, Today planned again, saved again, and so on about once a second; the big window was rebuilt each time (a black blink).
**Website fix:** `provider.tsx` drops a saved `today` whose day is after this device's local day before merging (`withoutFutureToday`), so this device's plan wins and is saved over the bad one.
**App:** do the same wherever saved progress is merged in (sync), and **never run the simulator with a fake `NOW` while signed in to a real account** (sign out, or use a test account).

**Order update (Nov 26, evening):** "When you rise" is now the big card whenever it is not done, at any hour until 7 pm (before: only until noon, then a row after the day's cards). Today is in time order: rise, then the lessons and reviews, then "This evening". Port the same rule.

## Nov 27 · Lighter reviews, light morning recall, gentler feedback ❌ for the apps (engine ✅ ported)
Plan and guard rails: `docs/memory/ADR-003-weekly-rhythm-and-grace.md` (read "Owner's corrections" and "Built").
- **Engine (done in Dart too, please run `TZ=America/Chicago flutter test test/engine`):** `_ladder` light at every strength (no type/say in reviews);
  no-chance fallback light; no second step unless under 75%; `buildRise` one light step per question (blanks / order in turn) then a verse. Fixtures regenerated.
- **App screens to match:** the five feedback bands and their colours (port `src/heir/feedback.ts` outside the engine folder with its test); no red Continue;
  "It'll come back once more at the end."; a celebration for a perfect whole answer; the effort chip on Today's big card and "✎" on rows with a full answer.
- **Unchanged on purpose:** the logged `correct`, the memory grade, stones, keeping rules, fixes and lock-ins (all still strict and whole).

## Nov 27 (later) · Light recall earns stones, 7-minute default, weekly pace, week line ❌ for the apps (engine ✅ ported, untested in Dart)
Plan: `docs/memory/ADR-003-weekly-rhythm-and-grace.md` ("Amendment to G4" and "Also built").
- **Engine, ported to Dart (please run `TZ=America/Chicago flutter test` and fix the Dart only if a fixture differs):** `levels.dart` light-recall rule for the first three stones
  (`lightWeight`, `_evidence`, `_countingSessions`, new `levelFromLog` and `nextStep`; the stone rule texts changed); `dayplan.dart` `reviewEst` (× 0.5) and `newPerWeek` (5 new lessons in 7 days → no new lesson);
  `planner.dart` `goals = [5, 7, 15, 25]` and `defaultGoal = 7`. `fixtures/engine/journeys.json` regenerated (a few simulated level-ups moved).
- **App screens:** default goal 7 (new accounts and anywhere the app falls back to 15); the "This week" row on Progress (learned / kept up / strengthened / days kept; port `src/heir/week.ts`
  to `lib/state/` with a test like `src/heir/test/week.test.ts`); the stone rule texts on the How-it-works screens.

## Nov 27 · Strength numbers always show (no more "Today" instead) ❌ for the apps
On the course page and the question page, a question's strength % is **always shown**, including on a day it was practised (before, it said "Today", which hid nearly every number once the daily recalls and light reviews started).
A question practised today shows "Practised today" under its number (course list) or "practised today" under the ring (question page). The course's average strength includes every learned question. This supersedes the line in `docs/app/HANDOFF.md` about not showing numbers on the day of practice, for these two screens.

## Nov 27 (night) · Progress ring row, a working "Growing" chart, word-by-word passages, richer course and question pages ❌ for the apps
- **Progress ring row** is now: **Verses** (learned, ring = of the verses in your courses), **Catechism** (answers and creed parts learned, same), **Min this week** (sum of answer times in the last 7 days, each capped at 2 min; ring against 6 days of the goal), **Day streak** (ring against your best). The arc stays on words. (Words, stones and windows left the ring row.)
- **"Growing" chart fixed** (`src/heir/memory-history.ts`): a point a day while the history is under two months (a week after), so a new learner sees a real climb; stones earned under an earlier rule that the current rules can't replay are dated to their first later answer. Port both changes in `lib/state/memory_history.dart`.
- **Question / verse page:** "Recited perfectly N times", "Practised in all N times", a **"Word by word"** card (every word its own chip, coloured by how reliably you recall it: red missed a lot, yellow often, light green pretty good, dark green consistent, grey not tried; newer answers weigh more) and **"Strength over time"** (a line, 85% target dashed). Pure functions in `src/heir/item-stats.ts` (`wordCards`, `recitedPerfectly`, `timesPracticed`, `strengthSeries`) with tests; port them to `lib/state/item_stats.dart` with matching tests. Word positions come from the logged `missed` positions of typed, said and first-letters answers (a clean answer marks every word right; an answer with misses but no positions is skipped; blanks only count misses).
- **Course page:** four boxes: "% of the course done", learned of total, in memory, average strength.

**Today wording (Nov 27):** when the day's cards are done but "When you lie down" is still to come, the big card says **"Done for now"** with "7 minutes · one light recall tonight"; it says "Done for today" only when the evening recall is done too (or there is none).

## Update 2026-11-27: five levels and a simpler Progress tab

See `docs/memory/ADR-004-five-levels-and-simpler-progress.md`. Display-only: Familiar (Stone), Recalled (Bronze), Memorized (Silver), Proficient (Gold), Expert (Diamond); engine levels 4–6 all show as Expert. Progress hides: how-a-word-gets-in fold, keeping rows, days-kept card, month calendar, Understanding, Awards, "Closest next"; the arc card loses its two sentences. Finish screen announces only new tiers. Mirror `src/heir/tiers.ts`; no engine/fixture change.


## Update 2026-11-27 (later): quick steps now feed memory and words (ADR-006 Phase 0)

A bug fix with an engine change: reviews made of quick steps (fill in, order, spot, match, next phrase) used to move nothing, so strong verses came back daily. Now each step moves the memory by what it shows (weights in `observe.ts`). See `docs/memory/ADR-006-one-memory-model.md`, section "Phase 0: built", for the exact Dart port list and the two fixtures (`lesson.json`, `memory.json`) to test against. Also record the new `tested` positions on blanks and spot answers.

## Update 2026-11-27 (evening): plan add/remove, and one call-to-action look

**Plan.** `Plan` gains `removed?: string[]` (courses taken out of the plan; progress is kept). Rules (see `src/heir/household.ts`, `dayplan.ts`, test `plan.test.ts`):
- the plan is the daily course plus every course begun and not removed; Today's new lessons come only from the daily course, reviews from all of them;
- `dailyCourse(plan)` is `plan.course` unless it is in `removed`; `startedCourses(p, track, focus, removed)` skips removed courses (the focus is always kept);
- Add to plan = `setPlan` (makes it the daily course, un-removes it, the others stay in for reviews); Remove from plan = `removeFromPlan(h, id, next)` (another course in the plan takes over as daily, else none); with nothing in the plan Today shows "Your plan is empty / Add a course".
- The household's `plan` JSON is synced, so keep `removed` when the app rewrites the plan (do not drop unknown fields).

**One CTA look.** Course page and plan screen use the same two words and nothing else: "Add to plan" and "Remove from plan" (no separate "make daily"; adding a course makes it the one new lessons come from). Two button styles only: on a dark card (Today hero, course, Progress) a cream pill (`hr-hero-btn`, same as Today's Start) and an outlined pill for the quieter choice; on a plain card `hr-btn` and `hr-btn quiet`. The old frosted button with the arrow chip is gone.

## Update 2026-11-27 (night): verse / answer page layout

The passage sits open on the page, then Practice (solid) and Review (outlined) side by side with no explanatory lines under them, then one status card (strength ring, level, three numbers: recited perfectly, times practised, next review; then Learned, Last time, Often missed; then "Next: <level>, once …"), then Word by word, Strength over time, meaning, related. No card inside a card. `nextStep` now names the five levels (Recalled, Memorized, Proficient, Expert; null at Expert).

## Update 2026-11-28: Learn, Discover, Community, two-minute practice

- Tab "Courses" is now **Learn**: search bar (opens Discover), "In your plan" cards with "Added ⌄" (tap to reveal Remove from plan) or "Add", the season's course, single-verse shelves ("Short and strong", then the "For life" verse courses; each card "Learn · 2 min"), then the course shelves. Discover (`/heir/discover`) searches every verse, answer and course by words, reference or title.
- **Practice** on a verse/answer page is now ~2 minutes: `buildPractice` in `lesson.ts` (first a step matched to how well it is known, then 3 more varied quick steps, then the whole thing typed). **Learn it · 2 min** on an unlearned verse page opens a new lesson mode (`mode=learn&item=&course=`) that teaches that item's next unlearned part. Dart: port `buildPractice`; the lesson fixture does not cover it.
- Community: tab renamed; Requests and Friends are two small boxes under the search bar (Friends expands the list); leaderboard card unchanged below them. The activity feed is not built (needs a server events table and privacy rules; see the TODO).
- Lessons take a `from` path and return there (back goes where it was started); Today shows "opens 7 pm" for the locked evening row.

## Update 2026-11-28 (later): single verses in the plan

`Plan.verses?: string[]` holds verses or answers added on their own (item ids). Rules (`household.ts`, `dayplan.ts`, tests in `plan.test.ts`):
- A verse is in the plan if its id is in `plan.verses` **or** its course is in the plan; the verse page shows which ("In your plan on its own" / "…through <course>") and offers the matching Remove.
- A course counts as started (so it is in the plan and reviewed as a whole) only for what was learned **outside** the single verses: `startedCourses(p, track, focus, removed, verses)`. Learning one verse with "Learn it" adds it to `plan.verses` when the lesson finishes, so its course does not join the plan.
- `planDay(... verses)` adds one lesson card per day for the first planned verse not yet learned (only when there is no other new lesson that day and the weekly brake is off); `DayCard.item` names the verse; card id `YYYY-MM-DD:lesson:<itemId>`; href `mode=learn&item=&course=&card=`. Learned planned verses in a course that is not in the plan get a review card for that course.
- Not built: removing a *learned* verse does not stop its reviews if another planned verse of the same course is still in the plan (the review card picks from the whole course).


## Update 2026-11-28 (night): the five levels are the engine's levels (ADR-005, built)

**Read `docs/memory/ADR-005-five-levels-for-real.md`, section "Built", first.** The engine's levels are now 0 to 5 (Familiar, Recalled, Memorized, Proficient, Expert) with `levelScale: 2` on the progress record. Port, in this order: `level-scale.dart` (`migrateLevel`: 0 to 0, else min(5, old+1); `onCurrentScale`), `levels.dart` (the rules; `isLearned`; `earnedLevels` gives Familiar to learned items; `nextStep`, `countsFor`, `shelf`, award thresholds), `keep.dart` (`windowDays`: 240 at level 5 else 90; held from level 2), `progress.dart` (parse and merge both go through `onCurrentScale`; `clampDue` from level 2), `measures.dart` (`atStage` has 6 entries, `inMemory` = `atStage[2]`), `stats.dart` (five counts) and the friend screen (`foldStones`: six entries are read as `[a0, a0, a1, a2, a3]`). Five gems (Stone, Bronze, Silver, Gold, Diamond), see `tiers.ts`. Regenerated fixtures: `journeys.json` and `small.json`; the others are unchanged. **Until your build has this, do not let it read progress the web has saved**: it would show every level one too high.

## Update 2026-12-01: what the app still needs (read this first; checked against `mobile/` on this date)

Details for each item are in `docs/app/WEB-BRIEFING-2026-11-28.md` (its "Update" sections at the end). In order:

1. **Bundle ID → `com.katekize.app` before any upload.** Not done yet: `mobile/ios/Runner.xcodeproj/project.pbxproj` still says `com.katekize.katekize` (six places, including `.RunnerTests`). Also Android `applicationId`/`namespace` in `mobile/android/app/build.gradle.kts`, and move `MainActivity.kt` to `kotlin/com/katekize/app/` with `package com.katekize.app`. The App ID `com.katekize.app` is registered (Team DC2FVWP6BW, Associated Domains only, iOS only) and the website's link files already use it.
1b. **Voice consent and privacy manifest (likely App Review rejection otherwise; Apple 5.1.2(i)).** Before a signed-in adult's recording is first sent to ElevenLabs, show a one-time consent sheet ("Check your answer with ElevenLabs?": **Allow** / **Use phone only**), remember it, add a switch for it in You, and use the phone's recognizer when it is off. Replace the two `Info.plist` strings (`NSMicrophoneUsageDescription`, `NSSpeechRecognitionUsageDescription`: they say "on your phone" and "Nothing is kept", which is not true for the cloud route). Add Audio Data (not linked, no tracking, App Functionality) and Analytics on Product Interaction to `ios/Runner/PrivacyInfo.xcprivacy`. Exact wording: `docs/app/SUBMISSION_GUIDE.md` section 6.
2. **Check my Today edit (cloud session, written without Flutter).** `mobile/lib/features/today/today_screen.dart`: no "Light" chip (lessons and fixes keep theirs), more space before the list, a quieter Done section. Run `flutter analyze`, fix anything, and look at it on a phone.
3. **Learn tab: rows of big snapping cards** (owner approved a prototype, live on the website). This **replaces** the "Learn next from your plan" and "Strengthen" shelves from Nov 28: don't build those. Spec: the 2026-12-01 Learn section of the web briefing. Code to mirror: `src/app/heir/courses/page.tsx` and the `.hr-sc*` rules at the end of `src/app/heir/heir.css`. Use `PageView(viewportFraction: 0.8)` with `padEnds: false`, or a snapping `ListView`. One whole card and a quarter of the next show, and each swipe moves one card. Every shelf has two or more cards. The verse shelves are gone. The window is dim (dark panes rest at 0.17) and has the moving light even after the course has begun.
4. **"Learn it" teaches only that item.** Not done yet: in `session.dart`, the `learn` plan still adds `mates` (other learned items of the unit), and probably reviews. In `mode == 'learn'` use `mates: const []` and `due: const []`. Earlier parts of the same item still count. The day's lesson is unchanged.
5. **Meaning notes.** Not ported. 660 published notes, all quoted (Bible passages, verbatim quotes, dictionary definitions; nothing written by us or by AI). Port `src/heir/notes.ts` (`shown`, `firstNotes`, `nextPeriodic`, `showVerseFirst`, the ledger rules) and the content in `src/heir/content/notes/` (export it into `content.json` or a `notes.json`). Keep a seen ledger on the device. Show notes in three places:
   - 1–2 notes on the done screen after learning something new;
   - one note per session beside a right answer in reviews (never in lock-in checkpoints or morning/night recalls, never after a wrong answer, 14 days before a repeat);
   - "Worth knowing" on the verse page.

   A Bible passage note shows the verse the first time (fetched through `/api/heir/verse?ref=`, NASB, never stored), then later the reference with "Show verse". Only `status: 'published'` notes are shown. Rules: `docs/memory/ADR-007-meaning-notes.md`.
6. **Rebuild** so the regenerated `mobile/assets/content/content.json` is picked up (the "thinking verses" now run to the end of the thought, e.g. Genesis 2:16–17).

Store side, for when the build is ready (every App Store Connect answer is in `docs/app/SUBMISSION_GUIDE.md`):
- The reviewer account `appreview@katekize.com` does **not** exist yet. The owner makes it in Supabase (`STORE_PACKAGE.md`). The review notes to paste are in `STORE_PACKAGE.md` (updated Dec 1; the Scripture line now names the Lockman licence).
- Listing text: `docs/app/APP_STORE_LISTING.md`. Support URL `https://katekize.com/support` (new). Header and search images: `docs/app/store/*.png`.
- Screenshots: capture the seven frames listed in the listing doc on a 6.9" simulator (1320×2868). Send them to the cloud session to put in the frames.

### Status 2026-12-01 (Mac session): items 1–6 done in the app
1. Bundle ID is `com.katekize.app` (iOS project, Android `applicationId`/`namespace`, `MainActivity.kt` moved). A simulator install under the new ID is a fresh app (sign in again).
2. Today edit checked: `flutter analyze` clean, looks right on a phone.
3. Learn is rows of big snapping cards (`features/courses/courses_screen.dart`; the rules in `state/learn_shelves.dart`, with a test). `MiniWindow(glow: true)` rests at 0.17 with the moving light. Verse shelves removed (`data/verse_shelves.dart` deleted). The wash behind each card is still (no slow drift), to keep the phone light.
4. "Learn it" teaches only that item: no neighbours, no reviews, no keep reviews (test in `session_test.dart`).
5. Meaning notes ported: `engine/notes.dart`, `assets/content/notes.json` (published only, written by `scripts/export-content.ts`), the seen list on the phone under `katekize.notes.v1`, `features/notes/note_card.dart`, shown on the done screen after learning, beside the first right answer of a session (not checkpoints, morning or night), and as "Worth knowing" on the verse page. Passages are fetched through `/api/heir/verse?ref=`.
6. Rebuilt with the new `content.json`; engine fixtures regenerated (the thinking verses changed `lesson.json`, `journeys.json`, `memory.json`).
Also: the onboarding "What long-term memory means" text now matches the website's.

### What is left to build and submit (as of Dec 1, late; this replaces the "Still open" note that was here)
Item 1b (voice consent, privacy manifest, `Info.plist` strings) is now **written** (see the next section) but **unchecked**. In order:
1. `git pull`, then `cd mobile && flutter analyze && flutter test`. Fix anything the cloud session got wrong (it has no Flutter). Try the voice consent on a phone: first mic tap asks; Allow sends to ElevenLabs; "Use my phone only" uses the phone; the switch in You changes it; children and signed-out never see it.
2. `flutter build ipa --release`, then upload with Xcode (Window > Organizer > Distribute App > App Store Connect). Raise the build number in `pubspec.yaml` if a build was already uploaded.
3. Capture the seven screenshots on a 6.9" simulator (list in `APP_STORE_LISTING.md`) and send them to the cloud session for the frames.
4. The owner makes the reviewer account (`appreview@katekize.com`, password box appears in the app for that one address; Supabase > Authentication > Users > Add user, tick Auto Confirm) and does the TestFlight check. All App Store Connect answers: `SUBMISSION_GUIDE.md`.

### Dec 1 (later), cloud session: item 1b written, and scroll keeping; please check on the Mac
Written without Flutter, so run `flutter analyze` and `flutter test`, then try it on a phone:
- **Voice consent:** `state/voice_consent.dart` (key `hr-voice-cloud`: yes/no/unset), `features/lesson/voice_consent_sheet.dart` (Allow / Use my phone only / closing asks again next time), `HybridSpeech.mayAsk` + `shouldAsk` (`useCloud` now also needs consent == yes), the check in `SayStep._toggle`, a switch in You ("Check spoken answers with ElevenLabs", signed-in adults only), two tests at the end of `test/cloud_speech_test.dart`.
- `Info.plist`: the microphone and speech strings no longer say "on your phone" or "Nothing is kept". `PrivacyInfo.xcprivacy`: Audio Data (not linked, no tracking, App Functionality) and Analytics on Product Interaction.
- **Scroll positions:** the app already keeps them (screens are pushed and popped; the tabs are an indexed stack). The Learn rows are now keyed by shelf (`PageStorageKey('learn-<title>')`), so a row keeps its own sideways position when shelves come and go. If you find a screen that loses its place on back, it is one reached with `context.go` instead of `push`.
- The website does the same now: the consent question before the first ElevenLabs recording (`katekize.voice-cloud` in the browser), and Back (arrow or browser) returns to the same scroll position and carousel positions (`ui/nav-track.tsx`, `data-keep-x`).

### Dec 1 (Mac): build 1.0.0 (1) uploaded to App Store Connect
Signed by Xcode (Apple Distribution, team DC2FVWP6BW) and uploaded with `xcodebuild -exportArchive … destination upload`; Apple reported "Upload succeeded". `pubspec.yaml` is now `1.0.0+2` for the next upload. To build again: `scripts/build-ios-release.sh` (builds only; uploads nothing). Screenshots: `docs/app/store/screens/`.

### Dec 4: Android closed test (owner has a Google Play Console account and wants testers started)
Please, in this order (details in `docs/app/ANDROID_SETUP.md` steps 3 and 4):
1. Make the upload key once (`keytool -genkey -v -keystore ~/katekize-upload.jks -keyalias upload -keyalg RSA -keysize 2048 -validity 10000`). The owner types and keeps the passwords (password manager); do not put them in the repo or in chat. Create `mobile/android/key.properties` (git-ignored).
2. `cd mobile && flutter analyze && flutter test`, then `flutter build appbundle --release`. Send the owner `build/app/outputs/bundle/release/app-release.aab` (it is about 70 MB; AirDrop or a shared folder, not git). Raise the number after `+` in `pubspec.yaml` for every later upload.
3. The voice consent (item 1b) is shared code, so it is in the Android build too. Check the microphone and speech permission flow on an Android emulator or phone.
The owner then does the Play Console steps (create the app, app content, closed test, 12 testers for 14 days).

## Dec 5: last name is optional (people with only a first name couldn't be found)

The first-run screen asks for a first name only, but a profile needed a last name too, so those accounts never got a profile and never showed in search (2 of 6 accounts). Fixed on the server (`supabase/migrations/20261206000000_heir_profile_first_name_only.sql`, already applied): a profile can have a first name alone, shows as "Nick", and the missed accounts got their profiles.

Edited from the cloud without Flutter, so please run `flutter analyze` and `flutter test`: `mobile/lib/features/you/profile_screen.dart` no longer requires a last name to save (`_ready`), labels it "Last name (optional)", and the preview line reads "Everyone sees Nick." when only a first name is given. Nothing else in the app changes; names shown to others come from the server.

## Dec 5 (later): analytics foundation (please build and check)

The plan is `docs/app/ANALYTICS.md`. Edited from the cloud without Flutter, so please run `flutter pub get`, `flutter analyze` and `flutter test`:

- `pubspec.yaml`: adds `mixpanel_flutter: ^2.4.0`. If that version doesn't resolve, use `flutter pub add mixpanel_flutter` and check the calls in `lib/platform/analytics.dart` against its API (`Mixpanel.init`, `setUseIpAddressForGeolocation`, `registerSuperProperties`, `identify`, `reset`, `getPeople().set`, `optInTracking`, `optOutTracking`, `flush`).
- New `lib/platform/analytics.dart`: the only place that talks to Mixpanel. It does nothing without `--dart-define=MIXPANEL_TOKEN=...`, so tests and plain builds send nothing.
- Wired: `main.dart` (init and `app_opened` cold), `app.dart` (`app_opened` on resume; child guard through `meProvider`), `lesson_screen.dart` (`lesson_started` in initState, `lesson_completed` in `_finish`, `lesson_abandoned` in a new `dispose`), `state/auth.dart` (sign-in started, completed, failed).
- `you_screen.dart`: new "Share usage to improve Katekize" switch (`_UsageRow`), hidden while a child is active.
- `data/account.dart` + `data/config.dart`: answers and Today events now send `platform` and `app_version` (the columns exist on the server). Keep `Config.appVersion`'s default equal to pubspec's `version:`, or pass `--dart-define=APP_VERSION=...`.

**Release build with analytics:** `flutter build ipa --dart-define=MIXPANEL_TOKEN=<token from Mixpanel, Project settings>`. The token never goes in the repo. Before submitting, the owner updates the App Store privacy label (Product Interaction + User ID, Analytics, linked, not tracking).

**Still to wire** (event names and properties are fixed in `analytics.dart`'s `_plan`; anything else is dropped):

| Event | Where |
| --- | --- |
| `setup_step_viewed`, `setup_completed` | `features/onboarding/welcome_screen.dart`, `start_screen.dart`, `choices.dart` |
| `today_viewed`, `today_completed` | `features/today/today_screen.dart`; completed where `engine/dayplan.dart` records `finished` for the last card |
| `speech_fell_back` | `platform/speech.dart` / `cloud_speech.dart` and `_cantSpeak` in `lesson_screen.dart` (`chose_type`) |
| `voice_choice_made` | `features/lesson/voice_consent_sheet.dart`, `_VoiceRow` |
| `level_reached`, `window_completed` | where `settle(...).ups` is read in `_finish`; `features/window/reveal_window.dart` |
| `progress_viewed`, `plan_changed`, `reminder_set` | progress, plan and reminders screens |
| `profile_saved`, `friend_request_sent`, `friend_request_answered`, `invite_shared`, `invite_accepted`, `family_member_added`, `account_deleted` | the matching calls in `data/social.dart` and the You and Friends screens |
| `Analytics.setPeople(...)` | after sync and plan changes: `daily_minutes`, `course_count`, `family_size`, `has_children`, `friends_count`, `reminders_on`, `voice_cloud`, `signup_day` |

## Dec 6: new onboarding (next app build)

Decision `docs/app/adr/0011-onboarding-one-account-moment.md`, build steps `docs/app/PLAN-2026-12-06-onboarding.md`.
Step 0 (server, website, Mixpanel plan) is done; build steps 1 to 9. Last name is required again for new profiles.

## Dec 7: honest strength (with or after onboarding)

Decision `docs/app/adr/0012-honest-strength.md`, build steps `docs/app/PLAN-2026-12-07-honest-strength.md`. App only:
the first-letters step stops counting whole-word typing as wrong and counts words missed, not keystrokes; the verse and
course pages show strength a week out as Solid / Getting there / Shaky. Nothing in `engine/` changes; fixtures must pass untouched.

## Dec 15: Reminder emails switch (ADR-0013)
On You, add a "Reminder emails" row, shown only when signed in. Subtitle: "Up to three short emails if you stop practicing for a while". It's a switch: read it with the RPC `heir_email_reminders_get()` (boolean), set it with `heir_email_reminders_set(p_on)`. If saving fails, flip it back and show "Couldn’t save. Try again." The website already has it. The emails themselves are sent by the server; the app sends nothing.
