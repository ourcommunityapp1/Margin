import { test } from 'node:test';
import assert from 'node:assert/strict';
import { PILOT_NOTES } from '../content/notes/pilot.ts';
import { problems, shown, LIMITS } from '../notes.ts';
import { getItem } from '../content/index.ts';
import { passagesOf } from '../related.ts';
import { toUsfm } from '../usfm.ts';

test('every pilot note passes the mechanical checks, and ids are unique', () => {
  const ids = new Set<string>();
  for (const n of PILOT_NOTES) {
    assert.ok(!ids.has(n.id), `${n.id} is unique`);
    ids.add(n.id);
    assert.ok(getItem(n.itemId), `${n.id}: ${n.itemId} exists`);
    assert.deepEqual(problems(n), [], n.id);
  }
});

test('connected verses resolve, and are among the item’s own references or proof texts', () => {
  for (const n of PILOT_NOTES.filter((x) => x.kind === 'verse')) {
    assert.ok(passagesOf(n.ref!).every((p) => toUsfm(p)), `${n.id}: ${n.ref} resolves`);
    const item = getItem(n.itemId)!;
    const own = item.connected.flatMap((c) => passagesOf(c));
    assert.ok(passagesOf(n.ref!).every((p) => own.includes(p)), `${n.id}: ${n.ref} is one of ${item.connected.join('; ')}`);
  }
});

test('at most two notes per item are for the first learning, a plain note’s anchor is in the item, and nothing is shown until published', () => {
  const byItem = new Map<string, number>();
  for (const n of PILOT_NOTES) {
    if (n.first) byItem.set(n.itemId, (byItem.get(n.itemId) ?? 0) + 1);
    if (n.kind === 'plain') {
      const item = getItem(n.itemId)!;
      assert.ok(item.text.toLowerCase().includes(n.anchor!.toLowerCase()), `${n.id}: "${n.anchor}" is in the text`);
    }
  }
  for (const [id, c] of byItem) assert.ok(c <= 2, `${id} has ${c} first-learning notes`);
  assert.equal(shown(PILOT_NOTES, 'wsc-1').length, 0);
  assert.ok(LIMITS.short > 0);
});
