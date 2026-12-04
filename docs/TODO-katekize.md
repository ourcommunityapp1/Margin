# Katekize TODO

Owner's list, added 2026-11-27. Each item says how big it is and what can be done next: **Fix** (small, can just be built), **Mockup** (a visual to react to first), **Plan** (a written plan first).

## Bugs and small fixes

1. **DONE 2026-11-28.** **Back goes to where you were.** Practising a verse from its page and pressing back (or finishing) lands on Today instead of the verse page. Cause: the lesson screen hard-codes `/heir` for its back arrow and its "Back to Today" button (`src/app/heir/ui/lesson.tsx`). Fix: every way into a lesson passes where it came from (`from=` in the link), and the lesson returns there, falling back to Today. *Fix, about an hour.*
2. **DONE 2026-11-28 (row says "opens 7 pm").** **Evening is locked until 7 pm: say so.** Today shows the "When you lie down" recall only from 7 pm (`EVENING_FROM`); before that the person gets no hint it exists. Show it as a row "This evening · opens at 7 pm". *Fix, small.* (Text decided with the owner; Today layout unchanged.)

## Progress tab

3. **Tall glass of communion wine.** The words arc becomes a tall glass that fills as words enter memory; remove the handles (the milestone arcs/ticks). *Mockup first.*
4. **DONE 2026-11-28.** **Remove the "This week" slice** (the four-box row). *Fix, tiny.*
5. **Rings that mean something.** "Min this week": ring full when the week's goal is hit. "Day streak" has no "complete", and Verses/Catechism rings do not either, so they should stop being rings (plain numbers, or a different shape). Decide with a mockup of the top row. *Mockup, then small build.*

## Courses tab becomes Learn

6. **BUILT 2026-11-28 (Learn tab).** **Rename** Courses to Learn (or similar) and make it the main place for self-directed learning: learn any verse, any time. *Plan + Mockup (the biggest item in this list).*
7. **PARTLY BUILT 2026-11-28 (shelves of single verses; recommended plans are the existing shelves; no "new" tags yet).** **Shelves of specific verses** (by theme, season, need), plus recommended plans and "new" tags on courses. *Plan, needs a content decision.*
8. **BUILT 2026-11-28 (search by words, reference or title; topics later).** **Search bar leading to a Discover page**; later search verses by topic. *Plan (search needs a topic index) + Mockup for the page.*
9. **BUILT 2026-11-28 (varied quick steps, then the whole verse typed; Learn it · 2 min for new verses).** **Practice means about 2 minutes**, not one question. From Learn, Practice builds a short session (several steps, or several verses). *Plan; touches the lesson builder.*
10. **DONE 2026-11-28.** **Plan button.** Replace "Remove from plan" with "Added to plan ⌄"; tapping opens the choice to remove, so removal takes two taps. *Fix, small.*

## Community (the Friends tab)

11. **DONE 2026-11-28.** **Friends becomes Community**; the leaderboard button looks like the app's other buttons. *Fix, small; part of the layout in 12.*
12. **DONE 2026-11-28.** **Top-right Invite becomes a share icon.** *Fix, tiny.*
13. **BUILT 2026-11-28.** **Friend requests and friends** become small boxes right under the search bar, out of the way. *Mockup.*
14. **Later: show contacts who are on the app.** *Plan (needs contacts permission and privacy design).*
15. **Feed:** when community members memorise or master verses or catechisms, or finish one of their plans. *Plan (data model, privacy: friends only, never answers, never children; what counts as an event).*

## Steps and learning

16. **More variety of steps**, chosen dynamically per verse: matching a verse to its reference, and others, depending on the verse's shape. *Plan (builds on `lesson.ts` and the weights in `observe.ts`).*
17. **Images tied to words.** Icons or real images directly relevant to words, phrases or clauses of a verse. *Plan + Mockup; needs rules for sourcing and licensing.*
18. **BUILT (plan 2026-11-28, owner decided the same day, 659 notes published 2026-11-29; the app shows them: after a right answer, now on their own "Something to think on" screen, and on the verse page; `docs/memory/ADR-007-meaning-notes.md`). Open: modern authors, Scripture-only notes for every item, a second pass for 39 thin items, the ledger syncing between devices.** **Learning, applying and connecting the meaning while memorising.** Short, meaningful stories, definitions, summaries and linked verses, which both deepen the memory and teach. Examples: a short relevant quote; a verse directly relevant to a catechism answer; short reputable commentary or paraphrase; a layman's definition of a hard term; a little context. One or two are learned at the lesson; others appear periodically beside or after the steps. **Needs clear rules so nothing erroneous gets in** (see the guideline draft below). *Plan first; content rules before any content.*

### Draft rules for meaning content (for the owner to edit)

- Every note is short (one to three sentences), plain, and about *this* verse or answer; if it would fit any verse, cut it.
- Every note has a stated source or is marked as our own plain paraphrase of the text itself; no unsourced quotes, no invented stories or attributions.
- Quotes and commentary only from named, reputable, public-domain or licensed sources, kept to the tradition the app teaches; each quote checked against its source.
- Definitions come from the verse's own context first, then a standard reference.
- Nothing is added without a review step (a second reading against the source), and every note records who reviewed it and when; a "not yet reviewed" note is never shown to people.
- A note that teaches something the verse does not say is rejected. Disputed doctrinal points are left out or marked as such.
- Notes never replace the recall steps; they come after the answer is shown.

## Already planned (not new)

- Five levels in the engine (ADR-005) and the one memory model (ADR-006, phases 1 onward).
- Mac session: port the engine changes, run the Dart tests, then the new screens.
- Reminders (email and push), "everything you know" page, focus courses, Larger Catechism, AI-taught understanding, Android and widget, TestFlight.

## Verse shelves (added 2026-11-28)

Two hand-picked shelves of single verses on the Learn tab ("Most-loved verses", "For hard days"), chosen on their own merits, not by course (`src/heir/content/verse-shelves.ts`). They use only verses already in the app, with their verified NASB 2020 text. **Next:** add well-loved verses that are in no course yet (for example Romans 8:28, Jeremiah 29:11, Joshua 1:9, Philippians 4:13, Isaiah 40:31, Psalm 46:1, Romans 12:2, 2 Timothy 3:16–17, Matthew 28:19–20). Each needs its exact NASB 2020 text checked against the publisher (the same check as the existing courses) and a meaning question, so it is a content task, not a code task.

## Development cycle after TestFlight (added 2026-12-03, owner's brief; audited, nothing built yet)

Owner's notes on the brief: **Rescue is set aside** (there is no Rescue feature in the app; ignore that item). **Stones: use the real stone photos we had before** (`docs/memory/awards/stones/`, removed from the site 2026-11-28). The audit is the Mac session's reply of 2026-12-03.

### Confirmed bugs
19. **DONE 2026-12-03 (app and website).** **A review the morning after an evening session doesn't count.** `replayParts` (`mobile/lib/engine/memory.dart`, and `src/heir/memory.ts`) compares the last review's **UTC** date (`m.last.substring(0, 10)`) with the session's **local** day. In U.S. time zones any session after about 6 pm is stamped with tomorrow's UTC date, so the next day's first review is skipped as "already reviewed today". Likely the main cause of "reviewing doesn't raise strength". *Fix: compare local days; test with a Central-time evening then morning.*
20. **DONE 2026-12-03: the day starts at 4 am** (owner's choice), everywhere, app and website; Today refreshes at 4 am and on return to the app. Was: **The day starts at midnight**. Today, "days kept", "one review per day" and the plan all use `localDay` (midnight), while the evening session already treats midnight–3 am as the night before, so they disagree. Also Today doesn't rebuild when the app is left open across the change of day. *Fix: one `dayOf(now)` = local date of (now − 3 h) used everywhere, website too; Today refreshes on resume and at the boundary.*
21. **DONE 2026-12-03.** "Min this week" is the calendar week, Sunday to Saturday, with its dates under it. (Owner: nothing more is to be built on the Sunday rest.)

### Requested fixes (small)
22. **DONE 2026-12-03: bright green `#6FD69A`** (owner chose green). Was: **"Perfect" isn't yellow.** Gold `#F1C46B` also means the Gold level. Proposal: the app's green (`#93D3B0`, brighter) with the star, so "perfect" reads as "right, fully". *Fix after the owner picks.*
23. **DONE 2026-12-03: photos of granite, bronze, cast silver, gold and diamond** (credits in `docs/memory/awards/stones/CREDITS.md` and on both About pages). **Stone level looks like Silver.** Those photos are gems (carnelian, topaz, sapphire, emerald, amethyst, rock crystal, diamond) from an earlier 7-gem scheme; only Diamond matches today's Stone/Bronze/Silver/Gold/Diamond. *Decision: bring back gem names with their photos, or find licensed photos of stone, bronze, silver, gold and diamond.*

### Features (need a decision or mockup first)
24. **BUILT in the app 2026-12-03 (owner chose it, knowing the licence was never asked about): look up any passage by reference on Discover (one chapter, at most 8 verses), NASB from the Supabase function `verse-lookup` (needs the secret YOUVERSION_APP_KEY on Supabase); its text is kept with the plan on the device; it is learned and reviewed like any verse, planned with the daily course. Word search across the whole Bible: still no.** Earlier: **NOT PURSUED (owner, 2026-12-03): no email to Lockman/YouVersion, ever.** **Any verse in the Bible.** The YouVersion API can return any NASB passage by reference; our `/api/heir/verse` only serves listed verses (by design, for the licence). Reference lookup ("John 3:16–18") is feasible once the licence question is answered. **Word search across the whole Bible is not**: the text may not be stored, and no YouVersion search endpoint is confirmed. *Ask Lockman/YouVersion (draft email in `docs/seo/research/bible-text-licensing.md`); then mockup.*
25. **REMOVED 2026-12-03 (owner did not like the My verses section on Learn; verses added on their own show in Today and on their pages).** **MOCKUP + PLAN 2026-12-03** (`docs/app/PLAN-2026-12-03-search-passages-quotes-community.md`). **Personal verses.** Mostly built: "Learn it" on any verse adds it to the plan on its own (`plan.verses`), and it uses the same engine. Missing: a "My verses" place on Learn, and verses from outside courses (needs 24). Window progress already ignores them? *Check, then mockup.*
26. **BUILT in the app 2026-12-03 (one item, learned in parts, at most 8 verses; engine on both sides).** **Passage as one unit (John 3:16–18).** The engine already learns long items in parts (`PartMem`), so a passage fits the model. *Mockups of the five screens first, as the brief asks.*
27. **ON HOLD (owner, 2026-12-03).** **Larger Catechism: 10 of 196 questions.** Text and proof texts from the 1647 printing (Creeds.json); each item needs chunks for adult and child, and meaning questions reviewed by the owner. *Content task, large; in batches.*
28. **BUILT in the app 2026-12-03 (the lesson's one note gets its own "Something to think on" screen after a right answer, with the verse or answer below it; themes later; website to do).** **MOCKUP + PLAN 2026-12-03.** **Quotes as their own screens between steps, by theme.** 43 published notes today, shown beside a right answer and on the verse page, each tied to its item. A theme index (glory, sin, grace…) and a standalone screen are new. *Mockup + content rules (ADR-007 already sets them).*
29. **DONE 2026-12-03.** **Westminster course: the current window above the title; windows tappable** to the existing Window Detail (`/window/:id?part=`). *Small; reuse.*
30. **LATER (owner, 2026-12-03).** **Window Detail history.** Each window already has place, photographer and licence (`pieces.json` credit). Note: the three Westminster windows are crops of **one** window (Good Shepherd, St Barnabas, Mount Eden, Auckland), and Psalm 23 is another Good Shepherd (Christ Church, Blacklands, Hastings). History must be researched and sourced; nothing invented. *Content task.*
31. **BUILT in the app 2026-12-03 (owner approved the mockup `docs/app/mockups/2026-12-03-community-look.png`: leaderboard first on the Community tab, one-line friend request, + opens "Add a friend" with search and invite together, "Your friends" is its own page; no podium; website to do).** **RECOMMENDATION 2026-12-03** (same plan doc). **Community.** Built: friends, requests, profiles, leaderboard, invite. Owner wants accountability and encouragement, not a feed. *Audit + recommendation before building.*
