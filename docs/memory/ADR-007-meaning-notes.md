# ADR-007: meaning notes, learning what a verse means while you memorize it (PLAN, nothing built)

Status: **plan, 2026-11-28; the owner has answered section 10 (see "Decisions" at the end).** This is TODO item 18. Nothing in this plan changes the Today engine, the memory model (ADR-006) or any Scripture, catechism or creed text.

## 1. What this is, and why

A **note** is one very short, checked piece of meaning attached to one verse or catechism answer. It does two jobs:

1. **Memory.** Linking the words to a meaning, a story, a connected verse, a plain definition (elaboration, "dual coding") makes the words easier to hold. It is the same reason the lesson already asks "what does this phrase mean?"
2. **Learning.** The person comes to understand what they are memorizing, a little at a time.

The risk is also the point of this plan: a wrong note teaches a wrong thing, in a church app, to families. So **notes are content with an editorial process, not a feature that generates text.** The rules in section 3 are the product; the code is small.

## 2. What exists today (so we build on it)

- `Item.meaning`: some items have multiple-choice meaning questions (`MeaningQuestion`: phrase, question, answer, distractors, one-sentence `explain`). Only the first set of Shorter Catechism questions and a few Bible verses have them; 97 items in `westminster-shorter-rest.ts` have none.
- `Item.connected`: Scripture references (the catechism's proof texts). `RelatedVerses` fetches their NASB text live; nothing is stored.
- `intros.ts`: a few welcome cards per course.
- `Item.reviewed`: a flag for "the owner has read and approved this item"; labs shows "Not yet reviewed".
- The "Thinking verse" after reviews (`VERSES`, KJV fallback, NASB live).

Notes are a new, separate layer. They do not replace meaning questions; a note can later feed one.

## 3. The rules (the guidelines; the owner edits these first)

### 3.1 Kinds of note, and the limit of each

| Kind | What it is | Limit | Must carry |
|---|---|---|---|
| **In short** | A plain paraphrase of the verse or answer in everyday words. | 1–2 sentences, 35 words | Marked "In plain words", never in quote marks, never a replacement for the text |
| **Plain words** | A layman's definition of one hard word or phrase **in the text** (covenant, justification, propitiation). | 1–2 sentences, 30 words | Anchor phrase (the words in the text it explains) |
| **Context** | Who is speaking, to whom, when, what has just happened. | 1–2 sentences, 35 words | The passage it comes from (checked) |
| **Connected verse** | A verse that directly says the same thing, or the catechism's own proof text, and one line on *how*. Shown in **two separate moments**, never together (section 12). | Reference plus 1 sentence, 25 words | Reference that resolves (`toUsfm`) and is in the item's `connected` list or a vetted cross-reference list; the verse text is fetched live in the NASB, never stored |
| **Quote** | A short quotation from a named, reputable author that is highly relevant. | 1–2 sentences, 40 words | Author, work, section or page; the exact words checked against the source text we hold (see 3.3) |
| **Commentary** | A short summary of what a named commentator or confession says about this text. | 2 sentences, 45 words | Author, work, section; says "X taught that…", never invented |
| **Story** | A very short narrative that illustrates the verse: **a Bible narrative** (a summary of what the passage itself records) or a **sourced** historical account. | 3 sentences, 60 words | Passage or source; no invented characters, dialogue or attributions, ever |

One idea per note. If it would fit any verse, cut it. If it teaches something the verse does not say, reject it. A note never contains a question, a command to the reader, or an application ("you should…"); applications are a later, separately reviewed kind.

### 3.2 What may be a source (approved list; the owner edits)

- **Scripture itself** (summarized, cross-referenced, or quoted in the NASB through the verse service; a note does not store Bible text).
- **The Westminster Standards** (Confession, Larger and Shorter Catechisms) and the **ecumenical creeds**: public domain.
- **Public-domain commentators and teachers** in the tradition the app teaches, for example Matthew Henry, John Calvin, Charles Spurgeon, J. C. Ryle, Charles Hodge, B. B. Warfield, Thomas Watson, Thomas Vincent, John Flavel. Only works we can read at the page or section we cite.
- **Our own plain-language wording** of the text itself, marked as ours ("In plain words"), checked by a reviewer against the verse.
- **Not allowed:** anything copyrighted without written permission (modern commentaries, study-Bible notes, the NASB text stored in a note); quote collections and quote websites (they misattribute constantly; we quote only from the work itself); anonymous or "attributed to" sayings; AI output that nobody checked against a source; contested speculation presented as fact.

### 3.3 Verification rules (mechanical where possible)

1. **Every note has a source record**: kind of source (`text`, `reference`, `work`, `ours`), the citation, and for a `work`, the file of the source text we hold in the repo (`research/sources/…`).
2. **A quote must match its source verbatim.** A test finds the quoted words in the stored source text (like `nasb-passages.json` does for Scripture). A quote that is not found fails the build. Ellipses are allowed only with `…` and both ends matching.
3. **A reference must resolve.** Every Scripture reference passes `toUsfm`, and the verse text must come back from the verse service in a one-time check (we keep the result's hash, not the text).
4. **A paraphrase or definition is checked by a person against the verse** and records who and when (3.4). No automated pass is accepted as the reviewer.
5. **Length, reading level (about grade 6–8), and banned patterns** are checked by a test (no "studies show", no "scholars say" without naming them, no superlatives like "the most important verse", no dates or numbers that are not in the source).
6. **No statement of fact that is not in the cited source.** A date, place, name, number or "the Greek word means…" must be in the cited source, or it is cut.
7. **Disputed points.** If faithful Reformed readers differ on it (for example the days of creation, the extent of the atonement, the mode of baptism), the note either says only what the text and the Standards say, or it is not written. A note never takes a side outside the Westminster Standards.

### 3.4 Review, and who may publish

States: `draft` → `checked` (a second person compared it with the source) → `approved` (the owner or the person they name) → `published`. Retired notes keep their id and are never reused.

- Every note stores `drafted_by`, `checked_by`, `checked_on`, `approved_on`, `version`.
- **The app only ever shows `published` notes.** `reviewed:false` content is never shown to ordinary users (labs only).
- Any wrong note found later is retired within a day: a `status: 'retired'` change ships like a content fix; a retired note disappears from every screen and from the periodic rotation.
- A change to wording resets it to `draft`.

### 3.5 Who may draft, and the use of AI

- **Humans may draft.** AI may be used **offline** as a drafting helper, given the source text and the rules, and **its output is a draft like any other**: it still needs the verbatim quote check, the reference check and a person's comparison with the source. The app never calls a model to produce a note, and never shows model output to a learner. (Same reasoning as ADR-006 section on the "understanding" track: keep generated text out of the learner's path.)
- AI drafts must come with the source passage they were written from; a note without a source passage is rejected before review.

### 3.6 Children (the child track)

Notes are written once for adults. A child version (shorter, simpler words) is a **separate note** with its own review, marked `track: 'child'`; if there is none, a child sees none. Stories and Quotes are not shown on the child track in phase 1.

### 3.7 Tone

Plain, warm, short. No jargon without a Plain-words note. No hedging filler. No guilt, fear or prosperity framing. Scripture is never described as "just" anything.

## 4. Data model

New content files, one per course, `src/heir/content/notes/<course>.ts`:

```ts
interface Note {
  id: string;                 // stable, never reused: 'wsc-12.ctx.1'
  itemId: string;             // the verse or answer it belongs to
  kind: 'short' | 'plain' | 'context' | 'verse' | 'quote' | 'commentary' | 'story';
  text: string;               // the note, within its kind's limit
  anchor?: string;            // the words in the item's text it explains (plain, short)
  ref?: string;               // for kind 'verse' (and 'context'): a Scripture reference
  source: { type: 'text' | 'reference' | 'work' | 'ours'; cite: string; file?: string };
  track?: 'adult' | 'child';  // default: adult
  first?: boolean;            // eligible to be shown when the item is first learned (at most two per item)
  status: 'draft' | 'checked' | 'approved' | 'published' | 'retired';
  by: { drafted: string; checked?: string; checkedOn?: string; approvedOn?: string };
  version: number;
}
```

- The phone app gets notes in `content.json` (as courses do), so it works offline. **Notes contain our words and references, never Bible text**, so NASB licensing is untouched.
- Progress adds one small synced field, `notes: Record<noteId, { seen: number; last: string }>` in `MemberProgress`: how many times and when a note was shown. Old versions ignore it; the merge takes the larger `seen` and the later `last` (the same safe merge as the rest).
- No note affects FSRS cards, levels, `tested` positions or the strength shown. **Seeing a note is not evidence of memory** (ADR-006). A later phase may let a note become a meaning question (the existing `meaning` step), and that step's grade is recorded as it is today.

## 5. How it appears (the learner's side)

**Cost in time: zero.** Notes are read in a few seconds and never counted in the day's minutes; the planner's estimates do not change.

1. **When a verse or answer is first learned (1–2 notes).** In the lesson, after the person has *seen and built* the words and before the first recall, one **Context** or **In short** note appears on the "show the passage" card as a small block under the text, with "Got it". After the lesson's final recall, one **Plain words** or **Connected verse** note on the done screen. Only notes with `first: true`, at most two per item; the best two are chosen when the content is authored, not at random.
2. **Later, alongside the steps (one at a time, rarely).** In a *review* (not a lock-in checkpoint, not a "When you lie down" recall), after the answer is revealed and graded, the feedback strip can show one more note for that item: "Something to think on". Rules:
   - at most **one note per session** and never twice in a row for the same item;
   - never before the person has answered; never after a wrong answer (they need the answer, not more words); never during lock-in checkpoints;
   - choose the item's least-shown published note; prefer a different kind from the last one;
   - a note comes back after at least 14 days;
   - turned off by a setting ("Notes in reviews").
3. **On the verse or answer page,** a "What it means" section lists every published note for it, in a fixed order (In short, Context, Plain words, Connected verse, Quote, Commentary, Story), each with its source line ("Matthew Henry, *Commentary*, on Genesis 2:16"). This is also where a person can read what they were shown in a review.
4. **Discover** can search note text later; not in the first version.
5. **Feedback.** Each note has a small "Report a problem" that sends the note id to the owner (an existing form or email), so errors are caught from the field.

## 6. Where the code goes (small)

- `src/heir/notes.ts`: types, `notesFor(itemId, track)`, `firstNotes`, `nextPeriodic(item, seen, now, last)` (pure, tested), `validateNote` (shared by tests and any future editor).
- `src/heir/test/notes.test.ts`: structural checks on every note: limits, kinds, source present, status published only if `checked`/`approved` fields are set, ids unique, references resolve, quote text found in its source file, banned patterns, at most two `first` per item.
- UI: a `NoteBlock` component (lesson card, feedback strip, item page); `item.tsx` section; `lesson.tsx` insertion points; a setting.
- Dart port by the Mac session, with the same test fixtures (`fixtures/engine/notes.json`).

## 7. Phases

| Phase | What | Output |
|---|---|---|
| **0. Decide** | The owner reads sections 3 and 10, edits the rules and the approved-source list. | Rules frozen as v1 |
| **1. Pilot content** | Write and review about 30 notes for 10 items (5 catechism answers, 5 verses, across the kinds) following the rules, with the source files in `research/sources/`. | The first real notes, and a measure of how long a note takes |
| **2. Plumbing** | `notes.ts`, validator tests, item-page "What it means" section. No lesson changes yet. | Notes visible on the item page; CI blocks bad notes |
| **3. In the lesson** | First-learn notes (1–2) and the periodic note in reviews, the seen ledger, the setting. | The learner experience |
| **4. Scale** | A course at a time, in the order people learn them (First Verses, Westminster Shorter Q1–Q38, Lord's Prayer, creeds…). | Coverage |
| **5. Port and polish** | Mac session ports; report-a-problem; maybe note-based meaning questions. | Parity in the phone app |

Phase 1 is the real test: if a careful note takes 20 minutes with a source check, 500 notes is 170 hours of reviewed work. That decides how broad to go.

## 8. Worked examples (illustrations only; they must go through review like any note)

For Westminster Shorter Catechism Q12 ("What special act of providence did God exercise toward man in the estate wherein he was created?"):

- **Context** (source: Genesis 2:16–17): "This is the first command God gave. Adam could eat from every tree in the garden except one." ✔ short, in the text, no extra claim.
- **Plain words** (anchor "covenant"; source: ours, checked against the Westminster Confession 7.1–2): "A covenant is a promise-agreement. God promised life, and set one condition." ✔ defines a word in the text.
- **Connected verse** (the catechism's own proofs, Galatians 3:12): "Paul describes this same 'do this and live' arrangement." Reference checked; verse text fetched live.
- **Rejected:** "Many scholars believe the tree was an apple tree." (not in the text, unsourced, false); "Adam probably felt tempted for days before eating." (invented); "God is love, which is why he gave this command." (could fit any verse).

## 9. Honest assessment

- **Worth it.** It is the feature that turns Katekize from a recall tool into a learning tool, and elaboration really does help retention. It also answers the confusion you hit with the Genesis verse: meaning given *deliberately and checked*, instead of a verse picked by a script.
- **The cost is editorial, not technical.** The code is small (a few days). The notes are the work, and the review is the part that cannot be skipped. A small, excellent set beats a large, uneven one.
- **The risks and how the plan answers them:** a wrong or doctrinally off note (source list, second reader, owner approval, retire-within-a-day); copyright (public-domain sources only, no stored Bible text); hallucination (AI only as an offline drafter, verbatim checks, no runtime generation); clutter (one per session, none after a wrong answer, a setting to turn off, zero minutes); children (own notes or none).
- **Recommendation:** go, in the order 0 → 1 → 2, and look at the real cost per note before committing to phases 3 and 4.

## 10. Decisions for the owner (answered: see section 11)

1. The **tradition boundary**: the Westminster Standards as the limit for any note that takes a doctrinal position? (Recommended: yes.)
2. The **approved source list** in 3.2: add or remove authors. Any living authors you have permission to quote?
3. **Who reviews.** You alone, or a named second reader (a pastor or elder) for the check step? (Recommended: a second reader for every note, you for approval.)
4. **AI as an offline drafter** under 3.5: allowed? (Recommended: yes, with the source passage supplied and the same checks.)
5. **Which kinds first.** (Recommended for the pilot: In short, Plain words, Context, Connected verse. Hold Quote, Commentary and Story until the process has proven itself, since they carry the most risk.)
6. **Children.** None at first, or write child notes from the start for a few items?
7. **Where first-learn notes appear:** as proposed in section 5, or only on the item page at first.


## 11. Decisions (owner, 2026-11-28)

1. **Tradition boundary:** yes. The Westminster Standards are the limit for any note that takes a doctrinal position.
2. **Approved sources:** a first list is drafted in Appendix A for the owner to edit. No living authors until the owner has permission.
3. **Reviewer:** the owner alone checks and approves every note. (Consequence: the owner needs a quick way to review, so Phase 2 includes a "notes to review" screen, labs only, showing each note beside its source passage with Approve / Change / Reject. No note is published without that tap.)
4. **AI drafting:** the owner asked what this means. It means that Claude (an AI) writes the first draft of a note, offline, from a source passage supplied with it, and the owner then approves, edits or rejects it; the app itself never asks an AI for anything while someone is using it. Because the owner is the only reviewer and the notes have to be written by someone, this is how the plan works unless the owner says otherwise. The safeguards stay: every draft is written from a named source passage, quotes and references are checked by tests, and nothing is shown until the owner approves it.
5. **First kinds:** In short, Plain words, Context and Connected verse. Quote, Commentary and Story wait until the process has proven itself.
6. **Children:** everyone gets the same notes. (So every note is written in words a child can follow, which also suits adults; the length limits and reading level stand. The `track` field is dropped from the data model, and section 3.6 no longer applies.)
7. **Placement:** notes may appear wherever it makes sense. The rules in section 5 still hold, as a guide for what makes sense: after the answer, not before; not after a wrong answer; not in lock-in checkpoints or the night recall; one at a time; never counted as minutes or as memory evidence. Where each kind fits best: Context and In short at first learning and on the item page; Plain words beside the phrase it explains (in the first-letters and blanks steps' feedback) and on the item page; Connected verse after a correct review and on the item page.

## Appendix A. Approved sources, first list (draft for the owner to edit)

**How a source is used.** A note may state what a source says (a summary, "Matthew Henry taught…") or, once Quote and Commentary are switched on, quote it exactly. Either way it cites the work and the place (chapter, section or the passage commented on), and we keep the text we checked against in `research/sources/` so the quote test can find it. Texts come from public-domain editions only (Christian Classics Ethereal Library, Project Gutenberg, the publisher's own PD scans). Modern translations of old works are not allowed unless the translation is itself public domain (for example, Calvin Translation Society commentaries, Beveridge's *Institutes*).

**Tier 1: the standards of the app (always allowed)**
- The Bible: referenced and fetched in the NASB through the verse service; never stored in a note.
- The Westminster Confession of Faith, Larger Catechism and Shorter Catechism (with their proof texts).
- The Apostles' Creed, Nicene Creed (as the app has them), and the Athanasian Creed.
- The Heidelberg Catechism (1563), the Belgic Confession (1561) and the Canons of Dort (1619): Reformed confessions in the public domain, used when they agree with Westminster.

**Tier 2: public-domain teachers in the Reformed tradition (allowed for Commentary and Quote once switched on)**
- **John Calvin** (1509–1564): *Institutes of the Christian Religion* (Beveridge translation) and his *Commentaries* (Calvin Translation Society).
- **Matthew Henry** (1662–1714): *Commentary on the Whole Bible*.
- **Thomas Watson** (c. 1620–1686): *A Body of Divinity*, *The Ten Commandments*, *The Lord's Prayer*.
- **Thomas Vincent** (1634–1678): *The Shorter Catechism Explained from Scripture*.
- **John Flavel** (c. 1627–1691): *The Method of Grace* and other works.
- **John Owen** (1616–1683), **Jonathan Edwards** (1703–1758): short passages only, from named works.
- **Charles Spurgeon** (1834–1892): *Treasury of David*, *Morning and Evening*, sermons.
- **J. C. Ryle** (1816–1900): *Expository Thoughts on the Gospels*.
- **Charles Hodge** (1797–1878): *Systematic Theology*, *Commentary on Romans*.
- **B. B. Warfield** (1851–1921) and **Herman Bavinck** (only where a public-domain translation exists): sparingly.

**Tier 3: our own plain words.** Our paraphrase or definition of the text itself, marked "In plain words", checked by the owner against the verse and, for a theological term, against the Westminster Standards.

**Not allowed**
- Any work still in copyright, including modern study Bibles, modern commentaries, and living authors, unless written permission is on file.
- Quote websites, devotional sites, social posts, and anything "attributed to" someone.
- Sources outside the tradition the app teaches, and teachers whose position on the point is disputed within it, unless the note states only what the text says.
- Anything the owner has not approved, including all AI drafts that have not been checked.

**Notes for the owner**
- Matthew Henry, Spurgeon and the Puritans use older English. When one of them is the source, the note summarizes in plain words and cites ("Matthew Henry, on Genesis 2:16"); it does not quote old wording until Quote notes are switched on.
- This list is an allowance, not an obligation: a note uses a source only where it truly says the thing. Cross out any author you do not want.


## 12. Connected verses are shown in two moments (owner, 2026-11-28)

Verse, reference and explanation together is too much for one in-between screen. So a Connected verse note is two small screens, a few days apart:

1. **First time it is shown: the verse alone.** The exact NASB text in quotes, fetched live, with its reference. No explanation. The person just reads it.
2. **Next time it is shown: the reference and the explanation, without the verse.** "Romans 3:24 · Paul says we are justified as a gift, by God's grace. That is the "free grace" in this answer." The person has to bring the verse to mind from its reference, and our line says why it is connected. (A small side benefit: the reference and the line work as a gentle cue for recalling the verse.)

Rules that follow:
- **The note's own line must stand alone with its reference** (it is read without the verse next to it). Every connected-verse line names the book or speaker and says the point; none says "this verse" or "it".
- The `seen` counter in the progress ledger decides which screen: `seen = 0` shows the verse, `seen ≥ 1` shows the reference and line. Both screens count as one showing for the "one note per session" and "14 days" rules, and the second screen waits at least **3 days** after the first so the verse has been in mind.
- The verse is never stored in the note (licensing); the first screen fetches it as the thinking verse does. If the fetch fails, the first screen is skipped (not counted) and tried another time.
- On the verse or answer page, a connected-verse note shows reference and explanation, and the verse opens on tap.
- Other kinds are unchanged: one short screen each.

## 13. Direct quotes only (owner, 2026-11-28; supersedes sections 3.1, 3.5, 4 (note fields), 8 and 12 where they differ)

**The rule:** the app shows no text written by us or by an AI. Everything a learner reads in a note is **exactly what someone else wrote**, with its source: (1) a direct quote from the Bible, (2) a direct quote from a named person or confession, or (3) a direct definition from a reputable source. An AI may be used to **choose** what is relevant (which verse, which quote, which definition, for which item), never to write it, summarize it, shorten it, or paraphrase it. Nothing is reworded, merged or "cleaned up". (This is the same rule the app already keeps for Scripture and the catechisms: nothing changes a word.)

**What this does to the earlier plan**
- **The three kinds of note** are now only:
  1. **Scripture:** a Bible passage connected to the item (a proof text, a nearby verse that gives the setting, a verse that says the same thing). The NASB text is fetched live and shown in quotes with its reference. Never stored.
  2. **Quote:** exact words from a named work, with author, work and place (chapter, section or the passage commented on). The quote is stored in the note and must be found word for word in the source text we hold.
  3. **Definition:** the exact entry for a word from a reputable source, with the headword and the source named.
- **Gone:** In short, Plain words and Context as we wrote them; the one-line explanation under a connected verse; Story; any "our own plain words". The 30 pilot notes written on 2026-11-28 are all of that kind, so **none of them can be used** and they are retired (they stay in the repo only as a record of the rejected approach).
- **The fixed labels** the screen adds ("Connected verse", "Definition", "From Matthew Henry") are interface text written once by us, like a button label; they are not content and say nothing about meaning.
- **Context** is still possible as a Scripture note: the verses just before or after (for example, John 3:1–2 for John 3:16), labelled "The setting", shown as a direct quote.

**Sources for definitions and quotes (public domain only, so we may store the exact words)**
- Definitions: *Easton's Bible Dictionary* (1897), *Smith's Bible Dictionary*, Noah Webster's *American Dictionary of the English Language* (1828, which also gives the sense the Reformed authors meant), and the definitions the Westminster Standards themselves give (for example Shorter Catechism Q33 defines justification).
  Modern dictionaries (Merriam-Webster, Oxford and the like) are copyrighted and are not used unless we hold written permission.
- Quotes: the Westminster Standards, the Heidelberg Catechism, and the public-domain authors in Appendix A. A quote is one or two sentences, exact, with `…` only for a cut that does not change the sense, and the owner approves each one.

**Checks (all mechanical, because nothing is written by us)**
1. A quote or definition must be found word for word in a source file stored under `research/sources/`, with the page, section or entry named. A test fails the build otherwise.
2. A Scripture reference must resolve (`toUsfm`) and the passage must be fetchable.
3. A quote must carry author, work and place; a definition must carry the headword and the work.
4. Length: a quote or definition is at most 60 words (a longer source is not cut, it is not used).
5. The owner approves each one against its source. An AI choice is a draft until then.

**Connected verses in two moments (section 12, adjusted)**
1. **First time: the verse alone** (exact NASB, with its reference).
2. **Next time: the reference alone, and tap to show the verse again**, or, where we hold one, **a direct quote from a reputable commentator about that verse** (for example Matthew Henry on that verse), with its source. There is no line written by us any more. The 3-day spacing and the other rules stay.

**What AI may and may not do (replaces section 3.5)**
- May: suggest which verse, quote or definition suits an item; find candidate passages in source texts; point out a quote that does not match its source.
- May not: write, summarize, shorten, reword or "improve" anything a learner sees; make up a quote, a definition or an attribution; fill a gap when no good source exists. If there is nothing good for an item, the item simply has no notes.

## 14. Sources fetched and the pilot, version 2 (2026-11-28)

`www.ccel.org` was allowed in the environment and these public-domain texts were downloaded in full: **Matthew Henry's Concise Commentary on the Bible** and **Easton's Bible Dictionary (1897)**, both from the Christian Classics Ethereal Library. (Note: the *Concise* commentary is the shortened edition of Henry's work as CCEL publishes it; notes cite it by that name.) Each quote or definition in the pilot was located in the downloaded text by a program (not retyped) and stored, with its whole paragraph, in `research/sources/excerpts.json` together with the source address, date and SHA-256 of the download. The 5 MB raw files are not kept in the repo; the checksum lets anyone re-download and confirm. `src/heir/test/notes.test.ts` checks every stored quote and definition word for word against its excerpt.

The pilot now has 41 draft notes for the same 10 items: 25 Bible notes (references only), 9 Matthew Henry quotes, 6 Easton definitions, and 1 Westminster Larger Catechism quote. Not found in the texts we hold: a Matthew Henry passage for Psalm 23 (the commentary's Psalm 23 section did not parse), so Psalm 23:1 has a definition but no commentary yet.

## 15. More quotes, from agents (2026-11-28)

Three agents searched the public-domain texts on CCEL for each pilot item. Every quote was copied by script and checked again by us, word for word, against the downloaded file; each is stored with its full source paragraph in `research/sources/excerpts.json`. Added 26 quotes: Watson (*A Body of Divinity*, *The Lord's Prayer*), Matthew Henry, Calvin (commentaries and *Institutes*), and Spurgeon (sermons 1850 and 1868). Dropped as weak: two Watson lines on God's existence for Q4, and two Calvin lines on the Greek of Romans 6:23.

Gaps: no Spurgeon *Treasury of David* text (the CCEL files are image-only), no Hodge or Ryle on these verses (not on CCEL in usable form), and no modern author. Modern quotes (Sproul, Keller, Packer, Begg) wait for the owner's choice: permission, a title-only pointer, or nothing.

## 16. Library pass, all items (2026-11-28)

Six agents searched the public-domain texts on CCEL for every item in the app (189 items). Every quote and definition was copied by script from a downloaded text, and each was checked again: the words occur in the source, and the source paragraph is stored in `research/sources/excerpts.json`. Quotes are 10 to 60 words. Definitions over 60 words were dropped, since longer sources are not used.

Result: **633 drafts** (555 quotes and 78 definitions) in `src/heir/content/notes/library.ts`, reviewable in `docs/memory/notes-library-review.md`. Coverage:
- 187 of 189 items have at least one quote; 2 have none (Larger Catechism 5, Nicene Creed 1).
- 39 items have fewer than three quotes, mostly the commandments and some Westminster answers where the sources (Watson's *Body of Divinity* stops at Q38 on CCEL; no Vincent, no Webster 1828 on CCEL) have little on the point.
- 73 items have a definition. The rest have no suitable entry in Easton.

Not yet done: modern quotes (waiting on the owner's choice); Scripture connected notes for every item (from each item's own proof-text list, references only); a second pass for the thin items with other sources.

## 17. Unfinished quotes fixed (2026-11-28)

A check of all library quotes found quotes that stopped mid-thought: ones ending on a question, a colon, a semicolon or a dash, or starting partway through a sentence. Each was either extended to complete sentences taken from the same source, or removed if it could not be completed within 60 words. Psalm 56:3 (Spurgeon, "Is not this a contradiction?") now ends with his answer, "Paradox it may be, but contradiction it is not!" Four quotes that could not be completed cleanly were removed: Westminster Shorter Q48, Q63, item gd-4 and Psalm 23:4. Five definitions over 60 words were removed. Library now: 539 quotes and 78 definitions.

## 18. Owner approval (2026-11-28)

The owner approved every draft note: the 617 library notes and the 43 pilot notes (status `approved`, with the owner's check and approval dated 2026-11-28). Approved is not published: the app shows only `published` notes, and no notes screen exists yet, so nothing changes for learners. Publishing is a separate step, which the owner takes per item or per collection once the notes screen is built.

## 19. Published and shown (2026-11-29)

All 660 approved notes are now `published`, and the web app shows them:
- **At the end of a lesson that teaches something new:** one or two notes about what was just learned ("Something to think on"), once per note (`firstNotes` in `notes.ts`).
- **Beside a right answer in a review or practice,** not in lock-in checkpoints or the morning and night recalls: one note per session, picked by `nextPeriodic` (not seen in the last 14 days, a Bible passage's second showing after 3 days, the least seen first, a different kind from the last one).
- **On the verse or answer page:** "Worth knowing" lists every note for it.
A Bible passage is fetched in the NASB; its first showing is the verse, later showings are the reference with a "Show verse" tap. Nothing in the notes is written by us. The seen ledger is kept on the device (`localStorage`, `katekize.notes.v1`), not synced yet; the phone app has none of this until the Mac session ports `notes.ts`, `notes-all.ts` and the content files.
