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
  // Direct quotes from Matthew Henry's Concise Commentary and direct definitions from Easton's Bible Dictionary, both public domain.
  // Each is copied from the text downloaded from the Christian Classics Ethereal Library (address and checksum in research/sources/excerpts.json).
  { id: "wsc-1.qt.1", itemId: "wsc-1", kind: "quote", text: "In eating and drinking, and in all we do, we should aim at the glory of God, at pleasing and honouring him. This is the great end of all religion, and directs us where express rules are wanting.", source: { author: "Matthew Henry", work: "Matthew Henry's Concise Commentary on the Bible", place: "on 1 Corinthians 10:23–33", excerpt: "mhcc:wsc-1.qt.1" }, status: 'draft', by, version: 1 },
  { id: "wsc-4.qt.2", itemId: "wsc-4", kind: "quote", text: "As the sun is the same in nature and influences, though the earth and clouds, often coming between, make it seem to us to vary, so God is unchangeable, and our changes and shadows are not from any changes or alterations in him.", source: { author: "Matthew Henry", work: "Matthew Henry's Concise Commentary on the Bible", place: "on James 1:12–18", excerpt: "mhcc:wsc-4.qt.2" }, status: 'draft', by, version: 1 },
  { id: "wsc-12.qt.1", itemId: "wsc-12", kind: "quote", text: "There was not only liberty allowed to man, in taking the fruits of paradise, but everlasting life made sure to him upon his obedience. There was a trial appointed of his obedience.", source: { author: "Matthew Henry", work: "Matthew Henry's Concise Commentary on the Bible", place: "on Genesis 2:16, 17", excerpt: "mhcc:wsc-12.qt.1" }, status: 'draft', by, version: 1 },
  { id: "wsc-12.def.1", itemId: "wsc-12", kind: "definition", text: "This covenant is also called a covenant of nature, as made with man in his natural or unfallen state; a covenant of life, because \"life\" was the promise attached to obedience; and a legal covenant, because it demanded perfect obedience to the law.", headword: "Covenant of works", source: { author: "M. G. Easton", work: "Easton's Bible Dictionary (1897)", place: "Covenant (Covenant of works)", excerpt: "easton:wsc-12.def.1" }, status: 'draft', by, version: 1 },
  { id: "wsc-21.qt.1", itemId: "wsc-21", kind: "quote", text: "The name of Jesus is given to men of every age and nation, as that whereby alone believers are saved from the wrath to come.", source: { author: "Matthew Henry", work: "Matthew Henry's Concise Commentary on the Bible", place: "on Acts 4:5–14", excerpt: "mhcc:wsc-21.qt.1" }, status: 'draft', by, version: 1 },
  { id: "wsc-21.def.1", itemId: "wsc-21", kind: "definition", text: "one charged with the duty of restoring the rights of another and avenging his wrongs … This title is peculiarly applied to Christ. He redeems us from all evil by the payment of a ransom", headword: "Redeemer", source: { author: "M. G. Easton", work: "Easton's Bible Dictionary (1897)", place: "Redeemer", excerpt: "easton:wsc-21.def.1" }, status: 'draft', by, version: 1 },
  { id: "wsc-33.def.1", itemId: "wsc-33", kind: "definition", text: "it is the judicial act of God, by which he pardons all the sins of those who believe in Christ, and accounts, accepts, and treats them as righteous in the eye of the law, i.e., as conformed to all its demands.", headword: "Justification", source: { author: "M. G. Easton", work: "Easton's Bible Dictionary (1897)", place: "Justification", excerpt: "easton:wsc-33.def.1" }, status: 'draft', by, version: 1 },
  { id: "wsc-33.def.2", itemId: "wsc-33", kind: "definition", text: "Is used to designate any action or word or thing as reckoned to a person. … the righteousness of Christ is imputed to them that believe in him, or so attributed to them as to be considered their own", headword: "Imputation", source: { author: "M. G. Easton", work: "Easton's Bible Dictionary (1897)", place: "Imputation", excerpt: "easton:wsc-33.def.2" }, status: 'draft', by, version: 1 },
  { id: "wsc-33.qt.1", itemId: "wsc-33", kind: "quote", text: "It is free grace, mere mercy; there is nothing in us to deserve such favours. It comes freely unto us, but Christ bought it, and paid the price.", source: { author: "Matthew Henry", work: "Matthew Henry's Concise Commentary on the Bible", place: "on Romans 3:21–26", excerpt: "mhcc:wsc-33.qt.1" }, status: 'draft', by, version: 1 },
  { id: "fv-1.qt.1", itemId: "fv-1", kind: "quote", text: "The first verse of the Bible gives us a satisfying and useful account of the origin of the earth and the heavens. The faith of humble Christians understands this better than the fancy of the most learned men.", source: { author: "Matthew Henry", work: "Matthew Henry's Concise Commentary on the Bible", place: "on Genesis 1:1, 2", excerpt: "mhcc:fv-1.qt.1" }, status: 'draft', by, version: 1 },
  { id: "fv-3.qt.1", itemId: "fv-3", kind: "quote", text: "Here is God's love in giving his Son for the world. God so loved the world; so really, so richly. Behold and wonder, that the great God should love such a worthless world!", source: { author: "Matthew Henry", work: "Matthew Henry's Concise Commentary on the Bible", place: "on John 3", excerpt: "mhcc:fv-3.qt.1" }, status: 'draft', by, version: 1 },
  { id: "fv-4.qt.1", itemId: "fv-4", kind: "quote", text: "The gift of God is eternal life. And this gift is through Jesus Christ our Lord. Christ purchased it, prepared it, prepares us for it, preserves us to it; he is the All in all in our salvation.", source: { author: "Matthew Henry", work: "Matthew Henry's Concise Commentary on the Bible", place: "on Romans 6:21–23", excerpt: "mhcc:fv-4.qt.1" }, status: 'draft', by, version: 1 },
  { id: "ps23-1.def.1", itemId: "ps23-1", kind: "definition", text: "This word is used figuratively to represent the relation of rulers to their subjects and of God to his people", headword: "Shepherd", source: { author: "M. G. Easton", work: "Easton's Bible Dictionary (1897)", place: "Shepherd", excerpt: "easton:ps23-1.def.1" }, status: 'draft', by, version: 1 },
  { id: "lp-1.def.1", itemId: "lp-1", kind: "definition", text: "To render sacred, to consecrate (Ex. 28:38; 29:1). This word is from the Saxon, and properly means \"to make holy.\" The name of God is \"hallowed\", i.e., is reverenced as holy (Matt. 6:9).", headword: "Hallow", source: { author: "M. G. Easton", work: "Easton's Bible Dictionary (1897)", place: "Hallow", excerpt: "easton:lp-1.def.1" }, status: 'draft', by, version: 1 },
  { id: "lp-1.qt.1", itemId: "lp-1", kind: "quote", text: "The petitions are six; the first three relate more expressly to God and his honour, the last three to our own concerns, both temporal and spiritual.", source: { author: "Matthew Henry", work: "Matthew Henry's Concise Commentary on the Bible", place: "on Matthew 6:9–15", excerpt: "mhcc:lp-1.qt.1" }, status: 'draft', by, version: 1 },
];
