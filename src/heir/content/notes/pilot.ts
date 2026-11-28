// Pilot notes, version 2 (ADR-007 section 13: direct quotes only). Every note is a draft until the owner approves it; none is shown to learners.
// Chosen by Claude from each item's own proof texts and from the Westminster Standards held in this app. No wording here is ours: a Scripture
// note is a reference (the NASB comes from the verse service), and a quote is copied from the source item and checked against it by a test.

import type { Note } from '../../notes.ts';

const by = { chosenBy: 'Claude, 2026-11-28' };
const scr = (id: string, itemId: string, ref: string, role: 'connected' | 'setting', first = false): Note =>
  ({ id, itemId, kind: 'scripture', ref, role, source: { work: 'Bible (NASB 2020)', place: ref }, ...(first ? { first: true } : {}), status: 'draft', by, version: 1 });

export const PILOT_NOTES: Note[] = [
  scr('wsc-1.scr.1', 'wsc-1', '1 Corinthians 10:31', 'connected', true),
  scr('wsc-1.scr.2', 'wsc-1', 'Psalm 73:25–28', 'connected'),
  scr('wsc-1.scr.3', 'wsc-1', 'Romans 11:36', 'connected'),
  scr('wsc-4.scr.1', 'wsc-4', 'James 1:17', 'connected', true),
  scr('wsc-4.scr.2', 'wsc-4', 'Psalm 90:2', 'connected'),
  scr('wsc-4.scr.3', 'wsc-4', 'Exodus 3:14', 'connected'),
  scr('wsc-12.scr.1', 'wsc-12', 'Genesis 2:16–17', 'connected', true),
  scr('wsc-12.scr.2', 'wsc-12', 'James 2:10', 'connected'),
  scr('wsc-21.scr.1', 'wsc-21', 'Acts 4:12', 'connected', true),
  scr('wsc-21.scr.2', 'wsc-21', '1 Timothy 2:5–6', 'connected'),
  scr('wsc-21.scr.3', 'wsc-21', 'John 1:14', 'connected'),
  scr('wsc-33.scr.1', 'wsc-33', 'Romans 3:24', 'connected', true),
  scr('wsc-33.scr.2', 'wsc-33', 'Romans 4:6–8', 'connected'),
  scr('wsc-33.scr.3', 'wsc-33', 'Philippians 3:9', 'connected'),
  scr('fv-1.scr.1', 'fv-1', 'Psalm 33:6', 'connected', true),
  scr('fv-1.scr.2', 'fv-1', 'Hebrews 11:3', 'connected'),
  scr('fv-3.scr.1', 'fv-3', 'John 3:1–2', 'setting', true),
  scr('fv-3.scr.2', 'fv-3', 'Romans 5:8', 'connected'),
  scr('fv-3.scr.3', 'fv-3', '1 John 4:9', 'connected'),
  scr('fv-4.scr.1', 'fv-4', 'Romans 3:23', 'connected', true),
  scr('fv-4.scr.2', 'fv-4', 'Ephesians 2:8', 'connected'),
  scr('ps23-1.scr.1', 'ps23-1', '1 Samuel 16:11', 'setting', true),
  scr('ps23-1.scr.2', 'ps23-1', 'John 10:11', 'connected'),
  scr('ps23-1.scr.3', 'ps23-1', 'Psalm 34:10', 'connected'),
  scr('lp-1.scr.1', 'lp-1', 'Matthew 6:5–8', 'setting', true),
  scr('lp-1.scr.2', 'lp-1', 'Romans 8:15', 'connected'),
  scr('lp-1.scr.3', 'lp-1', 'Isaiah 63:16', 'connected'),
  // A direct quote from the Westminster Larger Catechism (held in this app, so a test checks it word for word).
  { id: 'wsc-4.qt.1', itemId: 'wsc-4', kind: 'quote', text: 'God is a Spirit, in and of himself infinite in being, glory, blessedness, and perfection; all-sufficient, eternal, unchangeable, incomprehensible, everywhere present, almighty, knowing all things, most wise, most holy, most just, most merciful and gracious, long-suffering, and abundant in goodness and truth.', source: { author: 'Westminster Assembly', work: 'Westminster Larger Catechism', place: 'Q7', item: 'wlc-7' }, status: 'draft', by, version: 1 },
];
