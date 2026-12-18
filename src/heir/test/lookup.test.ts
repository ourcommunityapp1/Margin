// Looking up any passage by reference (the verse service's ?lookup=): what counts as a reference, and how it's written back.
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { LOOKUP_MAX, lookupRef } from '../usfm.ts';

test('a typed reference comes back as the Bible writes it, with its USFM', () => {
  assert.deepEqual(lookupRef('romans 8:28'), { ref: 'Romans 8:28', usfm: 'ROM.8.28' });
  assert.deepEqual(lookupRef('Romans 8:28-30'), { ref: 'Romans 8:28–30', usfm: 'ROM.8.28-30' });
  assert.deepEqual(lookupRef('1 john 4:7–8'), { ref: '1 John 4:7–8', usfm: '1JN.4.7-8' });
  assert.deepEqual(lookupRef('1john 4:7'), { ref: '1 John 4:7', usfm: '1JN.4.7' });
  assert.deepEqual(lookupRef('Psalms 23:1 - 3'), { ref: 'Psalm 23:1–3', usfm: 'PSA.23.1-3' });
  assert.deepEqual(lookupRef('song of songs 2:4'), { ref: 'Song of Solomon 2:4', usfm: 'SNG.2.4' });
});

test('not a reference: unknown books, backwards ranges, too many verses, a whole chapter', () => {
  assert.equal(lookupRef('Hezekiah 3:1'), null);
  assert.equal(lookupRef('John 3:18-16'), null);
  assert.equal(lookupRef(`John 3:1-${LOOKUP_MAX + 1}`), null);
  assert.equal(lookupRef('John 3'), null);
  assert.equal(lookupRef('shepherd'), null);
  assert.ok(lookupRef(`John 3:1-${LOOKUP_MAX}`));
});
