// A passage: consecutive verses already in Katekize, memorized as one item, still learned line by line.
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { allItems, chapterRun, getItem, homeCourse, knowItems, PASSAGE_MAX, passageId, runVerseCount, verseRange } from '../content/index.ts';
import { unitsFor } from '../lesson.ts';
import { planDay, startedCourses } from '../dayplan.ts';
import { emptyProgress } from '../progress.ts';
import { parseHousehold } from '../household.ts';

test('a passage is one item made of consecutive verses, in one chapter', () => {
  const p = getItem('psg.ps23-1.3')!;
  assert.equal(p.prompt, 'Psalm 23:1–3');
  assert.equal(p.text, ['ps23-1', 'ps23-2', 'ps23-3'].map((id) => getItem(id)!.text).join(' '));
  assert.deepEqual(p.chunks.adult, ['ps23-1', 'ps23-2', 'ps23-3'].flatMap((id) => getItem(id)!.chunks.adult));
  assert.equal(passageId([getItem('ps23-1')!, getItem('ps23-2')!, getItem('ps23-3')!]), 'psg.ps23-1.3');
  assert.equal(passageId([getItem('ps23-2')!]), 'ps23-2', 'one verse is just that verse');
  assert.deepEqual(verseRange(getItem('ps23-4')!), { book: 'Psalm', chapter: 23, from: 4, to: 4 });
});

test('it is learned line by line, in parts like any long item', () => {
  const p = getItem('psg.ps23-1.3')!;
  const units = unitsFor(p, 'adult');
  assert.ok(units.length >= 2);
  assert.equal(units.reduce((n, u) => n + (u.end - u.start), 0), p.chunks.adult.length, 'every line is in a part');
  assert.ok(units.every((u) => u.key.startsWith('psg.ps23-1.3#')));
});

test('only real runs, of at most eight verses, make a passage', () => {
  assert.equal(getItem('psg.ps23-5.3'), undefined, 'Psalm 23 has no verse 7');
  assert.equal(getItem('psg.nope.2'), undefined);
  assert.equal(getItem('psg.ps23-1.1'), undefined, 'a passage has at least two items');
  assert.deepEqual(chapterRun(getItem('ps23-3')!).map((i) => i.id), ['ps23-1', 'ps23-2', 'ps23-3', 'ps23-4', 'ps23-5', 'ps23-6']);
  assert.equal(runVerseCount(chapterRun(getItem('lp-1')!)), 5);
  assert.equal(PASSAGE_MAX, 8);
});

test('a passage in the plan comes up on Today and counts among all items, without lighting a window', () => {
  const h = parseHousehold(JSON.stringify({ members: [{ id: 'm', name: 'A', track: 'adult' }], activeMemberId: 'm', plan: { course: 'first-verses', verses: ['psg.lp-1.3'] } }));
  assert.ok(allItems().some((i) => i.id === 'psg.lp-1.3'), 'reading the plan makes it known');
  knowItems(['psg.ps23-4.2']);
  assert.ok(allItems().some((i) => i.id === 'psg.ps23-4.2'));
  assert.equal(homeCourse('psg.lp-1.3')?.id, 'lords-prayer');
  const p = emptyProgress();
  const started = startedCourses(p, 'adult', 'first-verses', [], h.plan!.verses);
  assert.ok(!started.some((c) => c.id === 'lords-prayer'), 'adding a passage does not start its course');
  // With no course lesson today, the passage is the day's new lesson.
  const cards = planDay({ p, track: 'adult', started: [], focus: null, goal: 15, now: new Date('2026-12-03T15:00:00Z'), verses: h.plan!.verses });
  assert.equal(cards.find((c) => c.kind === 'lesson')?.item, 'psg.lp-1.3');
  assert.equal(cards.find((c) => c.kind === 'lesson')?.course, 'lords-prayer');
});
