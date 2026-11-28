// Meaning notes (ADR-007): very short, checked pieces of meaning attached to one verse or answer. A note's words are ours and
// its references are Scripture addresses; no Bible text is stored here. Only a `published` note is ever shown to a learner.

export type NoteKind = 'short' | 'plain' | 'context' | 'verse' | 'quote' | 'commentary' | 'story';
export type NoteStatus = 'draft' | 'checked' | 'approved' | 'published' | 'retired';

export interface Note {
  /** Stable, never reused: 'wsc-12.ctx.1'. */
  id: string;
  itemId: string;
  kind: NoteKind;
  text: string;
  /** The words in the item's text this explains (plain words). */
  anchor?: string;
  /** A Scripture reference (kind 'verse', and 'context' when it names a passage). */
  ref?: string;
  source: { type: 'text' | 'reference' | 'work' | 'ours'; cite: string; file?: string };
  /** Eligible to be shown when the item is first learned (at most two per item). */
  first?: boolean;
  status: NoteStatus;
  by: { drafted: string; checkedOn?: string; approvedOn?: string };
  version: number;
}

/** Longest a note of each kind may be, in words. */
export const LIMITS: Record<NoteKind, number> = { short: 35, plain: 30, context: 35, verse: 25, quote: 40, commentary: 45, story: 60 };

/** Kinds switched on so far (ADR-007 section 11). The others wait until the process has proven itself. */
export const KINDS_ON: NoteKind[] = ['short', 'plain', 'context', 'verse'];

const BANNED = /\b(studies show|scholars|many believe|experts|most important|probably|perhaps|some say)\b/i;

export const words = (s: string) => s.trim().split(/\s+/).filter(Boolean).length;

/** Everything that can be checked about a note without a person: an empty list means it passes. */
export function problems(n: Note): string[] {
  const out: string[] = [];
  if (!KINDS_ON.includes(n.kind)) out.push(`kind ${n.kind} is not switched on`);
  if (!n.text.trim()) out.push('no text');
  if (words(n.text) > LIMITS[n.kind]) out.push(`${words(n.text)} words, limit ${LIMITS[n.kind]}`);
  if (BANNED.test(n.text)) out.push('uses a hedge or an unsourced appeal');
  if (/[?]/.test(n.text)) out.push('contains a question');
  if (/\byou (should|must|ought)\b/i.test(n.text)) out.push('contains a command');
  if (!n.source?.cite) out.push('no source');
  if (n.kind === 'plain' && !n.anchor) out.push('plain words need an anchor');
  if (n.kind === 'verse' && !n.ref) out.push('a connected verse needs a reference');
  if ((n.status === 'approved' || n.status === 'published') && !n.by.approvedOn) out.push('approved without a date');
  if (n.status === 'published' && !n.by.checkedOn) out.push('published without a check');
  return out;
}

/** The notes a learner may see: published, switched-on kinds only. */
export const shown = (all: Note[], itemId: string): Note[] => all.filter((n) => n.itemId === itemId && n.status === 'published' && KINDS_ON.includes(n.kind));
