import { test } from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { PILOT_NOTES } from '../content/notes/pilot.ts';
import { LIBRARY_NOTES } from '../content/notes/library.ts';
import { isVerbatim, problems, shown, words } from '../notes.ts';
import { getItem } from '../content/index.ts';
import { passagesOf } from '../related.ts';
import { toUsfm } from '../usfm.ts';

const excerpts = JSON.parse(readFileSync(new URL('../../../research/sources/excerpts.json', import.meta.url), 'utf8')).excerpts as Record<string, { text: string }>;
const sourceText = (s: { item?: string; excerpt?: string }) => (s.item ? getItem(s.item)?.text : s.excerpt ? excerpts[s.excerpt]?.text : undefined);

test('every pilot and library note passes the mechanical checks, and ids are unique', () => {
  const ids = new Set<string>();
  for (const n of [...PILOT_NOTES, ...LIBRARY_NOTES]) {
    assert.ok(!ids.has(n.id), `${n.id} is unique`);
    ids.add(n.id);
    assert.ok(getItem(n.itemId), `${n.id}: ${n.itemId} exists`);
    assert.deepEqual(problems(n, sourceText), [], n.id);
  }
});

test('Scripture notes resolve, and connected ones are among the item’s own references', () => {
  for (const n of PILOT_NOTES.filter((x) => x.kind === 'scripture')) {
    assert.ok(passagesOf(n.ref!).every((p) => toUsfm(p)), `${n.id}: ${n.ref} resolves`);
    if (n.role === 'connected') {
      const own = getItem(n.itemId)!.connected.flatMap((c) => passagesOf(c));
      assert.ok(passagesOf(n.ref!).every((p) => own.includes(p)), `${n.id}: ${n.ref} is one of the item's references`);
    }
  }
});

test('at most two first-learning notes per item, and nothing is shown until published', () => {
  const byItem = new Map<string, number>();
  for (const n of PILOT_NOTES) if (n.first) byItem.set(n.itemId, (byItem.get(n.itemId) ?? 0) + 1);
  for (const [id, c] of byItem) assert.ok(c <= 2, `${id} has ${c}`);
  assert.equal(shown(PILOT_NOTES, 'wsc-4').length, 0);
});

test('the word-for-word check: exact passes, any change fails, a cut must be marked', () => {
  const src = 'God is a Spirit, in and of himself infinite in being, glory, blessedness, and perfection; all-sufficient, eternal.';
  assert.ok(isVerbatim('God is a Spirit, in and of himself infinite in being', src));
  assert.ok(isVerbatim('God is a Spirit … all-sufficient, eternal.', src));
  assert.ok(!isVerbatim('God is a Spirit, in and of himself infinite in his being', src));
  assert.ok(!isVerbatim('eternal … God is a Spirit', src));
  assert.ok(!isVerbatim('', src));
  assert.equal(words('a b  c'), 3);
});

test('a note with wording of our own, or a quote that does not match, is rejected', () => {
  const bad = { id: 'x', itemId: 'wsc-4', kind: 'quote' as const, text: 'God is a Spirit and never changes.', source: { author: 'Westminster Assembly', work: 'WLC', place: 'Q7', item: 'wlc-7' }, status: 'draft' as const, by: { chosenBy: 't' }, version: 1 };
  assert.ok(problems(bad, sourceText).some((p) => p.includes('word for word')));
  const scripture = { id: 'y', itemId: 'wsc-4', kind: 'scripture' as const, ref: 'James 1:17', role: 'connected' as const, text: 'our summary', source: { work: 'Bible', place: 'James 1:17' }, status: 'draft' as const, by: { chosenBy: 't' }, version: 1 };
  assert.ok(problems(scripture).some((p) => p.includes('holds no text')));
});
