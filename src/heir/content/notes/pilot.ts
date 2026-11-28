// Pilot notes (ADR-007 phase 1): 30 drafts for 10 items. Every one is a draft until the owner approves it; none is shown to learners.
// Written by Claude, offline, from the item's own text and its proof texts, for the owner to approve, change or reject.

import type { Note } from '../../notes.ts';

const d = (id: string, itemId: string, kind: Note['kind'], text: string, source: Note['source'], extra: Partial<Note> = {}): Note =>
  ({ id, itemId, kind, text, source, status: 'draft', by: { drafted: 'Claude, 2026-11-28' }, version: 1, ...extra });

export const PILOT_NOTES: Note[] = [
  // Westminster Shorter Catechism Q1
  d('wsc-1.short.1', 'wsc-1', 'short', 'You were made to honor God with your whole life, and to find your greatest joy in him. The two go together.', { type: 'ours', cite: 'WSC Q1' }, { first: true }),
  d('wsc-1.plain.1', 'wsc-1', 'plain', 'To glorify God is to show how great and good he is, by what we say, love, and do.', { type: 'ours', cite: 'WSC Q1; 1 Corinthians 10:31' }, { anchor: 'glorify God', first: true }),
  d('wsc-1.verse.1', 'wsc-1', 'verse', 'The writer finds God himself to be his greatest treasure. That is the “enjoy him” part.', { type: 'reference', cite: 'Psalm 73:25–28' }, { ref: 'Psalm 73:25–28' }),

  // Q4
  d('wsc-4.short.1', 'wsc-4', 'short', 'God is not a body but a living, personal Being. He has no limits, no beginning or end, and he never changes. All that he is, is perfect.', { type: 'ours', cite: 'WSC Q4; John 4:24' }, { first: true }),
  d('wsc-4.plain.1', 'wsc-4', 'plain', 'Infinite means without limits. Eternal means without beginning or end. Unchangeable means he never becomes better or worse than he is.', { type: 'ours', cite: 'WSC Q4; Psalm 90:2; James 1:17' }, { anchor: 'infinite, eternal, and unchangeable', first: true }),
  d('wsc-4.verse.1', 'wsc-4', 'verse', 'James says there is no change or shifting in the Father. That is the “unchangeable” part.', { type: 'reference', cite: 'James 1:17' }, { ref: 'James 1:17' }),

  // Q12
  d('wsc-12.ctx.1', 'wsc-12', 'context', 'This is the first command God gave. Adam could eat from every tree in the garden except one.', { type: 'text', cite: 'Genesis 2:16–17' }, { ref: 'Genesis 2:16–17', first: true }),
  d('wsc-12.plain.1', 'wsc-12', 'plain', 'A covenant is a promise God binds himself to, with its terms. Here the promise was life, on the condition of perfect obedience.', { type: 'ours', cite: 'WSC Q12; Westminster Confession 7.1–2' }, { anchor: 'covenant of life', first: true }),
  d('wsc-12.verse.1', 'wsc-12', 'verse', 'James shows how strict perfect obedience is: whoever fails at one point is guilty of the whole law.', { type: 'reference', cite: 'James 2:10' }, { ref: 'James 2:10' }),

  // Q21
  d('wsc-21.short.1', 'wsc-21', 'short', 'Only Jesus can save God’s people. He is the eternal Son of God who became a man, and he is fully God and fully man, one person, forever.', { type: 'ours', cite: 'WSC Q21' }, { first: true }),
  d('wsc-21.plain.1', 'wsc-21', 'plain', 'A redeemer buys someone back and sets them free. Jesus pays the price to free his people from sin.', { type: 'ours', cite: 'WSC Q21; 1 Timothy 2:5–6' }, { anchor: 'Redeemer', first: true }),
  d('wsc-21.verse.1', 'wsc-21', 'verse', 'Peter says there is salvation in no one else. That is the “only” in “only Redeemer.”', { type: 'reference', cite: 'Acts 4:12' }, { ref: 'Acts 4:12' }),

  // Q33
  d('wsc-33.short.1', 'wsc-33', 'short', 'God forgives every sin and counts you righteous. It is a free gift, not earned. Christ’s righteousness is given to you, and you receive it by trusting him.', { type: 'ours', cite: 'WSC Q33' }, { first: true }),
  d('wsc-33.plain.1', 'wsc-33', 'plain', '“Imputed” means counted to your account. Christ’s righteousness is counted as yours, as if you had lived his life.', { type: 'ours', cite: 'WSC Q33; 2 Corinthians 5:21; Romans 4:6–8' }, { anchor: 'imputed', first: true }),
  d('wsc-33.verse.1', 'wsc-33', 'verse', 'Paul says we are justified as a gift, by God’s grace. That is the “free grace” in this answer.', { type: 'reference', cite: 'Romans 3:24' }, { ref: 'Romans 3:24' }),

  // Genesis 1:1
  d('fv-1.ctx.1', 'fv-1', 'context', 'This is the very first sentence of the Bible. Everything else in Scripture begins here.', { type: 'text', cite: 'Genesis 1:1' }, { ref: 'Genesis 1:1', first: true }),
  d('fv-1.short.1', 'fv-1', 'short', 'Before anything else existed, God was there. He made all that exists, from the sky above to the earth below.', { type: 'ours', cite: 'Genesis 1:1' }, { first: true }),
  d('fv-1.verse.1', 'fv-1', 'verse', 'Hebrews says the universe was made by God’s word, and we take this in by faith.', { type: 'reference', cite: 'Hebrews 11:3' }, { ref: 'Hebrews 11:3' }),

  // John 3:16
  d('fv-3.ctx.1', 'fv-3', 'context', 'Jesus said this to Nicodemus, a religious leader who came to him at night, to explain why God sent him.', { type: 'text', cite: 'John 3:1–2, 16' }, { ref: 'John 3:1–16', first: true }),
  d('fv-3.plain.1', 'fv-3', 'plain', '“Perish” means to be lost and ruined for good. It is the opposite of eternal life.', { type: 'ours', cite: 'John 3:16' }, { anchor: 'perish', first: true }),
  d('fv-3.verse.1', 'fv-3', 'verse', 'Romans shows how God loved the world: Christ died for us while we were still sinners.', { type: 'reference', cite: 'Romans 5:8' }, { ref: 'Romans 5:8' }),

  // Romans 6:23
  d('fv-4.short.1', 'fv-4', 'short', 'Sin earns death, like wages for work. But eternal life cannot be earned. God gives it freely through Jesus.', { type: 'ours', cite: 'Romans 6:23' }, { first: true }),
  d('fv-4.plain.1', 'fv-4', 'plain', 'Wages are what you have earned. Sin earns death. A gift is the opposite: you do not earn it.', { type: 'ours', cite: 'Romans 6:23' }, { anchor: 'wages', first: true }),
  d('fv-4.verse.1', 'fv-4', 'verse', 'This is why everyone needs the gift: all have sinned and fall short of God’s glory.', { type: 'reference', cite: 'Romans 3:23' }, { ref: 'Romans 3:23' }),

  // Psalm 23:1
  d('ps23-1.ctx.1', 'ps23-1', 'context', 'David wrote this psalm. He had been a shepherd himself, so he knew what a shepherd does for his sheep.', { type: 'text', cite: 'Psalm 23 (title); 1 Samuel 16:11; 17:34–35' }, { ref: 'Psalm 23:1', first: true }),
  d('ps23-1.short.1', 'ps23-1', 'short', 'The LORD cares for me the way a shepherd cares for his sheep, so I will not lack what I truly need.', { type: 'ours', cite: 'Psalm 23:1' }, { first: true }),
  d('ps23-1.verse.1', 'ps23-1', 'verse', 'Jesus calls himself the good shepherd, who gives his life for the sheep.', { type: 'reference', cite: 'John 10:11' }, { ref: 'John 10:11' }),

  // Matthew 6:9
  d('lp-1.ctx.1', 'lp-1', 'context', 'Jesus gave this prayer in the Sermon on the Mount, when he taught his disciples how to pray.', { type: 'text', cite: 'Matthew 6:5–9' }, { ref: 'Matthew 6:5–9', first: true }),
  d('lp-1.plain.1', 'lp-1', 'plain', '“Hallowed” means treated as holy. We ask that God’s name be honored as holy.', { type: 'ours', cite: 'Matthew 6:9' }, { anchor: 'Hallowed', first: true }),
  d('lp-1.verse.1', 'lp-1', 'verse', 'We can call God “Father” because he has adopted us as his children, Paul says.', { type: 'reference', cite: 'Romans 8:15' }, { ref: 'Romans 8:15' }),
];
