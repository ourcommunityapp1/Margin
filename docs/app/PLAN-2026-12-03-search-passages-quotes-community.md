# Plan for approval (2026-12-03): My verses and passages, quote screens, Community

**Owner's decisions, 2026-12-03 (later the same day):** a passage is one memorized item, still learned line by line; **at most 8 verses**; the quote screen as mocked; Community: make it look better first (mockup); window histories later. **Earlier:**  no email to Lockman or YouVersion, now or later (so verses outside Katekize's own passages stay out of reach); the Larger Catechism course waits.

Mockups: `docs/app/mockups/2026-12-03-passage-and-my-verses.png`, `docs/app/mockups/2026-12-03-quote-screen.png`. Nothing here is built.

## 1. My verses and passages (TODO 25, 26)
**Already built:** "Learn it" on any verse puts it in the plan on its own (`plan.verses`), on the same engine as course verses (strength, reviews, levels). Long items are already learned line by line (`PartMem`).

**Proposed:**
- A passage is **one item** with an id like `psa-23-1-3`, its reference, and its verses as the lines. It is learned in parts, then whole, exactly like a long verse today. Its strength is the average of its lines, like any long item. Nothing new in the engine.
- **My verses**: a shelf at the top of Learn with the single verses and passages the person chose (from `plan.verses`). They come up in Today's plan and reviews like course verses and light **no** window.
- **Passage length**: at most 8 verses (owner, 2026-12-03).
- **Data**: the plan keeps the passage's reference; the text is fetched (as today), never stored in the app.

**Blocked on the licence (TODO 24):** today the server only gives out verses that are already in Katekize, on purpose. Any reference in the Bible needs Lockman/YouVersion to confirm that's allowed. Until then, the passage picker works within passages already in the app (whole courses such as Psalm 23, the Lord's Prayer, the Shema). Searching words across the whole Bible is likely not possible (the text may not be stored and no search service is confirmed).

**Decisions:** (a) passages as one item: yes? (b) 8-verse limit? (c) build within the app's own passages now, and open to any reference once the licence answer comes?

## 2. Quote screens between steps (TODO 28)
**Already built:** 43 published quotes and definitions, each tied to one verse or answer and its source, shown beside a right answer and on the verse page (ADR-007 rules: verbatim, sourced, reviewed, nothing written by AI).

**Proposed:** at most one quote screen per lesson, after an answer (never during recall), headed with the theme of the item being learned ("Trusting God", "The glory of God", "Sin", "Grace"…). Each published quote gets one or two theme tags; a screen only shows a quote whose theme matches the item. New quotes for the themes in the owner's list come from public-domain works first (Calvin, Luther, Owen, Edwards, Henry, Spurgeon, Watson), each checked word for word against a scan of the source. Living authors (Sproul, Packer) are under copyright: short quotations may be fair use, but that is a legal call; leave them out unless the owner decides otherwise.

**Decisions:** (a) the screen as mocked? (b) one per lesson? (c) public-domain authors only?

## 3. Community (TODO 31): recommendation
**Built:** search by username; friend requests; friends list; profiles (streak, words in memory, stones, courses, friends; never answers); a leaderboard (you, friends and their friends, by words in memory, this month or all time); invite links; linked accounts (view-only progress); block and report. Children never appear.

**What's missing for accountability and encouragement:**
1. **Did my friends practise today?** Nothing shows it at a glance. Proposal: the Friends box lists each friend with a small mark for today and the week (kept / not yet), the same Sunday-to-Saturday week as Progress.
2. **A way to encourage.** Proposal: one tap on a friend sends a fixed encouragement ("Praying for you as you memorize", "Keep going!"), no free text, so there's nothing to moderate. It appears on their Today once.
3. **Milestones.** Proposal: a short "This week" list on Community: friends who finished a course, reached Memorized on a passage, or kept every day. Friends only, never children, never answers. Not a feed: it resets each week and has no likes or comments.
4. **The leaderboard** ranks by words in memory, which favours people who started early. Proposal: make "days kept this week" the default view, with words in memory as the second tab.

Not proposed now: groups, chat, public feeds, likes, comments.

**Decisions:** which of 1 to 4 to build (my order: 1, 2, 4, 3).
