# Brief for the web app: what the phone app did on Nov 27–28

The phone app (Flutter, `mobile/`) now has everything in `MAC-BRIEFING-2026-11-26.md`. The owner then reviewed it on a phone and
asked for several screen changes. **Those changes are not on the website yet. Please match them** (section 2). Section 3 lists
bugs found in the app that the website has too, or might have.

Rules as always: never change Scripture, catechism or creed text; plain words; old app versions keep working; fetch and merge
(no force-push).

## 1. Ported from the website (no action needed; for reference)

- **Five levels (ADR-005).**
  - `level_scale.dart` and `tiers.dart`; `levels.dart` rules, `nextStep`, awards; keep, measures, stats, `foldStones`.
  - `levelScale: 2` is read and written. Parse and merge both migrate.
  - Engine fixtures `journeys.json` and `small.json` pass in Dart.
  - Level badges are now drawn gems, as on the website. The stone photos are gone from the app.
- **ADR-006 Phase 0:** `lightMark`, `dampedStep` and the same-day undo. The app now records `tested` on blanks and spot answers,
  and the wrong word's position as `missed` on a wrong spot answer.
- **Lighter reviews:**
  - The five feedback bands (`state/feedback.dart`, with a test). No red Continue; a perfect whole answer is celebrated.
  - "It'll come back once more at the end."
  - The effort chip on Today's big card, "✎" on rows, "Done for now", "opens 7 pm".
  - Default daily goal: 7 minutes.
- **Item stats:** `wordCards`, `recitedPerfectly`, `timesPracticed`, `strengthSeries` (`state/item_stats.dart`, with the website's
  test).
- **Progress:** the ring row (Verses, Catechism, Min this week, Day streak); a "Growing" chart with a point a day; the sections the
  website hides are hidden.
- **Plan:**
  - `removed[]`, `verses[]`, `dailyCourse`, `inPlan`, `removeFromPlan`, `addVerse` and `removeVerse` (with `plan.test.ts`
    ported).
  - `startedCourses(..., removed, verses)`; the `planDay` verse lesson (`DayCard.item`).
  - Today's "Your plan is empty" card; `mode=learn`.
- **Learn tab:** search, Discover, verse shelves (`lib/data/verse_shelves.dart` mirrors `verse-shelves.ts`), the season's course.
  `buildPractice` (two-minute practice).
- **Community:** the Requests and Friends boxes, the share icon, and plain buttons on the leaderboard card.
- **Not ported:** "This week" (the website dropped it). The season card is a plain course card, not the blurred-glass card.

## 2. Screen changes the owner asked for in the app (please mirror them on the website)

### Lesson / step screens (more room for the answer when the keyboard is up)
- **Top bar:**
  - The progress bar is **6 px** tall (was 10), with rounded ends.
  - The close button is **36 px** with a 16 px icon.
  - About **8 px** under the status bar, and **8 px** between the bar and the step.
- **Question:** **21 px** (was 25). While the keyboard is open:
  - the question is **18 px**;
  - the course label line ("Westminster Shorter Catechism · Q12") is hidden;
  - the space between the header items is tighter (10 px; 14 px otherwise).
- **Removed for good:** the "Last practiced yesterday · strength 85%" line on review steps (the `why` line).
- **First letters:** the passage line height is **1.55** (was 1.7).

### Outlined buttons
- The outline style (`.hr-btn-outline`, used by **Review** and **Add to plan**) was invisible on the blurred background with the
  `--edge` colour (#4b565e).
- The app now uses **1.5 px of the ink colour at 45% opacity**. Please do the same in dark mode.

### Course page (`/heir/courses/[id]`)
- **Boxes:** the "in memory" box is gone. The boxes are now **% of the course done · learned of total · average strength**.
- **Each verse or question row:**
  - the gem (a dashed outline before it's learned) on the left;
  - the title and two lines of text;
  - the strength **% large (20 px, bold)** in its band colour;
  - a **› arrow on every row**, so all of them look tappable.
  - No line under the % (no "Practised today", no level name, no "Needs a refresh"; the gem still fades when it needs a
    refresh).
- **A verse not started yet** shows **"0%" in grey** (muted at 60%) with the dashed outline.
- **Rows are roomier:** 16 px of padding top and bottom, 80 px minimum height.

### Verse / answer page (`/heir/item/[id]`)
- **Header:** for a **verse**, the back button sits beside the **reference alone** ("John 3:16"), not "Christmas · Verse 3". The
  small reference line above the verse text is removed, since the header now names it. Questions and creed parts keep
  "Course · Q12".
- **Less space** above the back button.
- **New order:**
  1. the verse;
  2. **Added to plan ▾** (or Add to plan), with its note;
  3. the status card;
  4. **Practice | Review** side by side;
  5. Word by word, Strength over time, meaning, and the rest.

  An unlearned verse: verse, Add to plan, then Learn it · 2 min.
- **The status card:**
  - the strength ring and "Stone · Familiar" (plus "Due for a refresh" when it applies);
  - then **one row of three numbers: recited perfectly · times practised · learned (date)**;
  - then "Often missed", only when there is one.
- **Removed from the card:**
  - the "Strength, practised today" caption;
  - "Strong until about …";
  - "next review";
  - the "Learned" and "Last time" rows;
  - "Next: Recalled, once you …".

## 3. Bugs found in the app; please check the website

1. **"Learn it" on a verse that's already learned** (a stale Today card from earlier in the day, or learned since):
   - The website's `mode=learn` falls through to the course's **next lesson**, and when it finishes, adds the verse to
     `plan.verses` anyway.
   - The app now gives a short practice on that verse instead.
   - The website needs the same guard in `LessonRunner`.
2. **Plan fields the website doesn't know are dropped.** `parseHousehold` keeps only `course`, `minutes`, `removed` and `verses`,
   so any field a newer app saves on the plan would be erased on the next save. The app now keeps unknown plan fields as they
   are (`Plan.extra`). Worth doing the same on the website.
3. **The onboarding text "What long-term memory means"** still describes the old Emerald rule ("recalled each answer correctly for
   six months, including after two months away"). Expert now needs three right whole answers in six months, one of them after two
   months away. Please check that the wording still fits.

## Where things live in the app

| What | Where |
|---|---|
| Lesson top bar and header | `mobile/lib/features/lesson/lesson_screen.dart` (`build`, `_header`), `step_frame.dart` |
| Outline buttons | `mobile/lib/ui/widgets.dart` (`KButton(outline: true)`) |
| Course page | `mobile/lib/features/courses/course_screen.dart` (`_ItemRow`, the boxes) |
| Verse page | `mobile/lib/features/item/item_screen.dart` (`ItemScreen`, `_Status`) |
| Plan buttons | `mobile/lib/features/courses/plan_buttons.dart` |

## Web status (done 2026-11-28, cloud session)
Section 2 is mirrored on the website: slimmer lesson top bar (6 px bar, 36 px close), 21 px question (18 px and no course line with the keyboard up), no "last practised" line, first-letters line height 1.55, outlined buttons at 1.5 px of the ink colour at 45%, course page (three boxes, bigger strength %, arrow on every row, grey 0% before a verse is started, roomier rows), verse page (reference alone in the header, new order, trimmed status card with three numbers). Section 3: `mode=learn` on an already-learned item is now a short practice and does not add it to the plan; unknown plan fields are kept (`parseHousehold`, `setPlan`, `removeFromPlan`, test in `plan.test.ts`); the long-term-memory wording now says three whole answers over six months, one after two months away.

## Update (later): the thinking verse no longer stops mid-thought
The one verse shown after a question's steps (`VERSES` in `src/heir/content/verses.ts`) stopped in the middle of a sentence for 14 questions (for example Genesis 2:16 alone, "…you may freely eat;", after the question about forbidding the tree). Those now run on to the end of the thought (Genesis 2:16–17, 2 Timothy 3:16–17, Deuteronomy 6:4–5, Colossians 1:13–14, Titus 3:5–6, 1 Corinthians 1:30–31, Romans 3:23–24, Ephesians 2:8–9, Philippians 1:23–24 and 2:7–8, 1 Corinthians 15:3–4). `mobile/assets/content/content.json` is regenerated: **the phone app needs a rebuild to pick it up** (the NASB text itself comes from the server). Still single verses that end on a colon: Matthew 28:19 (two verses would be too long), Ephesians 1:4, Ephesians 2:1, Deuteronomy 4:15, 1 Thessalonians 4:3, Zechariah 8:16.

## Update (later): two new shelves at the top of Learn
Under the search bar, before "In your plan": **Learn next from your plan** (the next unlearned verses or answers: 5 from the daily course, 2 from each other course in the plan, then planned single verses; at most 10; card says "Learn · 2 min" and opens the item page) and **Strengthen** (learned items in the plan with strength under 85%, weakest first, at most 10; card shows the % and "Review", opens the item page). Either shelf is hidden when empty. Code: `src/app/heir/courses/page.tsx`. Please mirror in the app's Learn tab.

## Update (2026-11-29): meaning notes are live on the web
660 published notes (direct quotes, definitions and Bible passages; none written by us), see `docs/memory/ADR-007-meaning-notes.md` sections 13 to 19. Port for the app: `src/heir/notes.ts` (`firstNotes`, `nextPeriodic`, `showVerseFirst`), the content in `src/heir/content/notes/` (export it into `content.json` or a notes file), a seen ledger, and three places: the lesson's done screen (1–2 notes after learning), beside a right answer in a review (one per session, never in lock-in checkpoints, morning or night), and a "Worth knowing" section on the verse page. A Bible passage's first showing is the verse (fetched in the NASB through `/api/heir/verse?ref=`), later showings are the reference with a tap to show it.

## Update (2026-11-30): "Learn it" teaches only that item
In `mode=learn` (Learn it on one verse or answer, and Today's single-verse lesson card) the lesson used to include practice on the other learned items of the same unit and reviews of anything due elsewhere. It now has only the item's own steps (and earlier parts of the same item, if it has several). The day's lesson (`mode=lesson`) is unchanged. Check `LessonRunner`/the app's lesson session for the same behaviour.

## Update (2026-12-01): the bundle ID is now `com.katekize.app`
The owner registered the App ID `com.katekize.app` (explicit; Associated Domains only; iOS only; Team ID DC2FVWP6BW, set on the website as `APPLE_TEAM_ID`). The website's link files (`src/heir/applinks.ts`) and the docs now use it. **Mac session, please change the app to match before any build is uploaded:**
- `mobile/ios/Runner.xcodeproj/project.pbxproj`: `PRODUCT_BUNDLE_IDENTIFIER = com.katekize.katekize` (and `.RunnerTests`) → `com.katekize.app` (and `com.katekize.app.RunnerTests`), six places.
- Android: `applicationId`/`namespace` in `mobile/android/app/build.gradle.kts`, and move `mobile/android/app/src/main/kotlin/com/katekize/katekize/MainActivity.kt` to `.../com/katekize/app/` with `package com.katekize.app`.
- Any other mention (search for `com.katekize.katekize`), then `flutter build ios --no-codesign` and the Android build to confirm.

## Update (2026-12-01): Today, no "Light" tag and a quieter Done list (app and website)
Changed in both `mobile/lib/features/today/today_screen.dart` and `src/app/heir/ui/today.tsx` + `heir.css` (cloud session; **not yet run through `flutter analyze` or a build: please check on the Mac**):
- The "Light" chip under the big card is gone (reviews, When you rise, When you lie down). Lessons and fixes keep their full-answer chip.
- More room between the big card and the list (14 px extra in the app; 28 px top margin on the web) and 36 px above the "Done" divider.
- Done rows: 38% opacity, 13 px regular text, 30 px windows, no lines between rows, a plain grey tick (no peach circle); the "Done" label and its line are fainter.

## Update (2026-12-01): Learn is now rows of big cards (owner approved a prototype; please mirror in the app)
Code: `src/app/heir/courses/page.tsx` (`ShelfCard`), CSS `.hr-sc*` at the end of `heir.css`, `MiniWindow`'s new `glow` prop.
- **Shelves, in order:** search; **Up next** (one card per course in the plan with only that course's next unlearned verse or question, then each unlearned single verse in `plan.verses`; card: course name, "Question 13" or the reference, the question or verse text in two lines, "Learn · 2 min"; opens the item page); **In your plan** (the plan's courses, with "x of y learned" and a thin bar); then the course shelves (`SHELVES`) without the plan's courses.
- **Every shelf has at least two cards.** A course shelf left with one card is folded into **More courses** at the end (or onto the last shelf if only one is left over). Up next with a single card shows the next two of that course instead. With one plan course, it goes first on the first shelf instead of an In your plan row of one.
- **Removed:** the "Learn next" list, "Strengthen", "Your verses", the verse shelves (Most-loved verses, For hard days; `VERSE_SHELVES` is no longer shown), the season card and the stacked course lists.
- **Card:** width = (row width − 12 px gap) / 1.25, so one whole card and a quarter of the next show; 12 px gap; 20 px side gutter; row scrolls sideways with snapping one card at a time (`scroll-snap-stop: always`, first card snaps to the start, last to the end, the rest to the centre). Dark card (#15181B, 26 px radius) with the window's own glass blurred (40 px), dark (brightness 0.42) and slowly drifting behind it; the course's real round window, 150 px, centred; text centred.
- **The light:** the window is dim (dark panes rest at 0.17 instead of near-black) and the app's soft moving light circles across the dark panes, even for a course that has begun; learned panes stay lit.

## Update (2026-12-01, Mac): no tags at all on Today's big card (owner)
The owner wants Today's big card to show only the window, the course name, the reference and the button. The app no longer shows the "Ends with one full answer" / "✎ Type it from memory" / "✎ Lock it in" chip, and the rows no longer put "✎" before the minutes. Please do the same in `src/app/heir/ui/today.tsx`.

## Update (2026-12-01, Mac): first run fits on one screen per step (owner: "simplify onboarding UX but keep those steps")
Same three steps (name, what to memorize, how long each day), each now fits on a phone screen without scrolling. App code: `mobile/lib/features/onboarding/start_screen.dart`, `StartCourseChoices` and `StartGoalChoices` in `choices.dart`. Please mirror in `src/app/heir/start/page.tsx`:
- **Name:** the box shows a faint "First name" placeholder (the owner typed an email there by mistake).
- **What to memorize:** four courses only (First Verses, Psalm 23, The Lord's Prayer, Westminster Shorter Catechism), each with its title and the course's `short` line (not the blurb plus count). A quiet "More courses" button shows the rest in the same list.
- **How long each day:** no line under the heading (owner); the four goals as a 2 × 2 grid: "7 min" and "Learned in about 10 days" (or "All learned"). Removed from first run: the "Everything in Katekize at…" line, the long-term dates and the "What long-term memory means" paragraph (they stay on the plan screen). The button stays "Start".

## Update (2026-12-01, Mac): the welcome screen quotes Deuteronomy 6:8–9 (owner)
In place of Romans 8:17, word for word as stored in the Shema course. Done in both the app and `src/app/heir/welcome/page.tsx`.

## Update (2026-12-01, Mac): windows light in one clockwise sweep from the top (owner, from TestFlight)
The owner found windows lighting "in odd places". The old rule gave each verse its own scattered share of panes and lit them nearest-first, so a window with one verse learned lit spots all over. **New rule (app: `mobile/lib/features/window/light.dart` `clockwiseOrder`, `panesLit`, `paneStates`; sweep in `sweep.dart`):**
- All panes are ordered by the angle of their centre, clockwise from 12 o'clock (nearest the middle first when two share an angle).
- A window lights the first N panes of that order, N = floor(sum of the items' fractions ÷ item count × pane count): one wedge from the top, the same way the gold arc grows. Never rounded up past what is earned.
- Dust (needs a refresh) goes to the panes of the item whose share they fall in (items taken in order).
- The light-up animation (dark, then pane by pane) sweeps the same order, and the arc grows with it.
Please mirror it in `glass/light-motion.ts` (`sweepOrder`) and the places that call it.

Other app fixes from the same report, in case the website has them: the light-up now plays **every time** a window comes into view (it used to play once per tab, and a page still sliding in could miss it); pushed pages paint their own background so the page behind no longer shows through on swipe-back; Learn's card rows centre every card; the lesson's done screen puts the buttons above the notes so a long note can't push them off the screen.

## Update (2026-12-03, Mac): the day starts at 4 am; one-review-a-day bug; calendar week; Perfect is green
Done on **both** sides (website files edited by the Mac session, all 203 website tests and the parity fixtures pass):
- `localDay` (progress.ts / util.dart) is now the **learning day**: the local date of the moment less 4 hours (`DAY_STARTS_AT`). New `dateKey` for plain calendar arithmetic (the day before, the Monday of a week); `levels.ts` and `days-kept.tsx` use it. `keep.ts dayKeyIn` shifts by 4 hours in a named zone too, so "put it right by" deadlines end at 3:59:59 am.
- **Bug fixed:** `replayParts` compared the last review's UTC date with the local day, so after an evening session (after about 6 pm in the U.S.) the next morning's first review was dropped. Both now compare learning days.
- `calendarWeek(day)` (Sunday to Saturday, with a "Nov 29 – Dec 5" label). Progress's "Min this week" uses it and shows the dates.
- "Perfect" feedback is bright green `#6FD69A` (heir.css), no longer gold. The window's gold arc is unchanged.

## Update (2026-12-03, Mac): passages (owner-approved)
A passage is consecutive verses already in Katekize, in one collection and chapter, at most 8 verses, memorized as **one item** and learned in parts like any long item. Id: `psg.<first item id>.<item count>` (e.g. `psg.ps23-1.3`), which fits the plan's id rule, so plans and progress need no new fields.
- **Engine (done on both sides, tested):** `content/index.ts` `getItem` resolves passage ids (`verseRange`, `chapterRun`, `runVerseCount`, `passageId`, `isPassageId`, `PASSAGE_MAX`, `baseItemId`, `homeCourse`); `allItems()` includes known passages; `knowItems()` is called from `parseProgress` and `parseHousehold` so the passages someone has are counted. `dayplan.ts` uses `homeCourse` for plan verses and `baseItemId` in `courseOfItem`. Tests: `src/heir/test/passages.test.ts`.
- **App screens (built):** "Make it a passage" on a verse's page (tap verses or − / +, up to 8 verses, "Open Psalm 23:1–3"); the passage's own page with "Add to My verses" and "Learn it"; **My verses** at the top of Learn (the plan's own verses, each with gem and strength); search finds a typed range ("Psalm 23:1-3").
- **Website screens: not built yet.** The website already shows a passage's page and plans it correctly (engine), but has no picker or My verses list. Please mirror the app.

## Community redesign (app, 2026-12-03): the website still needs it
Approved mockup: `docs/app/mockups/2026-12-03-community-look.png`. The data and rules do not change.
- **Community tab = the leaderboard**: This month / All time segmented control, the rows as before, "Words in memory · N people · How it's counted" under it. No second "leaderboard" screen; `/community` redirects to `/friends`. Old Progress preview card is removed.
- **A waiting friend request** shows as one line above the board ("Name wants to be friends", Not now, Accept), answered in place. Further requests stay on `/friends/requests`.
- **+ (top right)** opens "Add a friend": search plus "Send an invite" in one sheet (replaces the share icon, the search field, the Requests/Friends boxes and the hidden invite card). The sheet sits above the tab bar.
- **Under the board**, one card of rows: Your friends (count; opens `/friends/list`, the old friends list as its own page), Requests (only when there are some, gold dot for incoming), Invite someone to Katekize.
- **Just you so far**: your row, "Memorize alongside friends.", and an Add a friend button.

## Look up any verse (app, 2026-12-03): deploy the endpoint
The owner asked for looking up any verse by reference, "very simple", and removed the app's "My verses" section on Learn.
- **The app now uses the Supabase function `verse-lookup`** (`supabase/functions/verse-lookup/index.ts`, deployed 2026-12-03, no sign-in needed), not the website, so no website deploy is needed for the app. It needs the secret `YOUVERSION_APP_KEY` set on the Supabase project (the owner sets it). The website route below is kept for the website's own Look it up later; keep the two reference parsers the same.
- **Website route (in this repo, not needed by the app):** `GET /api/heir/verse?lookup=romans 8:28-30` → `{ ref: "Romans 8:28–30", usfm: "ROM.8.28-30", text, version: "NASB" }`. One chapter, at most 8 verses (`lookupRef` in `src/heir/usfm.ts`, tested in `src/heir/test/lookup.test.ts`); 404 with a plain `error` for anything that isn't a reference or isn't in the Bible.
- **App:** Discover shows "Look it up" when a typed reference isn't among the results; the verse opens on its own page with Add to plan and Learn it. Its id is `nasb.<USFM>`; its reference and text are kept in the plan as `plan.own[id] = { ref, text }` (the website keeps unknown plan fields, so nothing is lost). Lines to learn are made from the verse's punctuation (`chunkVerse`).
- **Planning (both engines, `dayplan`):** a verse with no course of its own is planned and reviewed with the daily course (`verseHome`, `versesHomedAt`); a course's review now includes the plan's verses planned with it. This also fixes passages, which were never reviewed through their course.
- **Website still to do:** register `plan.own` items when the household is read, a Look it up row on Discover, and the course's review session including `versesHomedAt` (as the app's `session_screen.dart` does).
