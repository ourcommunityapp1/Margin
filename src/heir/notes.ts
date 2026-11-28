// Meaning notes (ADR-007, section 13): the app shows no text written by us or by an AI. A note is one of three things, each
// exactly as someone else wrote it: a Bible passage (shown from the NASB, fetched live, never stored), a direct quote from a named
// work, or a direct definition from a named reputable source. An AI may choose which; it never writes, shortens or rewords.
// Only a `published` note is ever shown to a learner.

export type NoteKind = 'scripture' | 'quote' | 'definition';
export type NoteStatus = 'draft' | 'checked' | 'approved' | 'published' | 'retired';

export interface Note {
  /** Stable, never reused: 'wsc-12.scr.1'. */
  id: string;
  itemId: string;
  kind: NoteKind;
  /** scripture: the passage ("Romans 3:24"). The words come from the verse service, not from here. */
  ref?: string;
  /** scripture: why it is shown. "connected" is a proof text or a verse that says the same; "setting" is the verses around the item's own. */
  role?: 'connected' | 'setting';
  /** quote and definition: the exact words of the source, nothing added or cut (a cut is marked with an ellipsis). */
  text?: string;
  /** definition: the word defined, as the source prints it. */
  headword?: string;
  /** Where it comes from. `item` names an item in this app that holds the exact words (the Westminster Standards, for example); `excerpt` names the stored passage in research/sources/excerpts.json (with the source's address and checksum). */
  source: { author?: string; work: string; place: string; item?: string; excerpt?: string };
  /** Eligible to be shown when the item is first learned (at most two per item). */
  first?: boolean;
  status: NoteStatus;
  by: { chosenBy: string; checkedOn?: string; approvedOn?: string };
  version: number;
}

/** The longest a quote or definition may be, in words. A longer source is not cut, it is not used. */
export const MAX_WORDS = 60;

export const words = (s: string) => s.trim().split(/\s+/).filter(Boolean).length;
const flat = (s: string) => s.replace(/[“”]/g, '"').replace(/[‘’]/g, "'").replace(/\s+/g, ' ').trim().toLowerCase();

/** Whether `quote` is in `source` word for word. An ellipsis (… or ...) stands for a cut; each piece on either side must be there, in order. */
export function isVerbatim(quote: string, source: string): boolean {
  const pieces = quote.split(/…|\.\.\./).map(flat).filter(Boolean);
  const src = flat(source);
  let at = 0;
  for (const p of pieces) {
    const i = src.indexOf(p, at);
    if (i < 0) return false;
    at = i + p.length;
  }
  return pieces.length > 0;
}

/** Everything that can be checked about a note without a person. `sourceText` finds the exact words of a note's source (an in-app item, or a stored excerpt). */
export function problems(n: Note, sourceText: (source: Note['source']) => string | undefined = () => undefined): string[] {
  const out: string[] = [];
  if (!n.source?.work || !n.source?.place) out.push('the source needs a work and a place in it');
  if (n.kind === 'scripture') {
    if (!n.ref) out.push('a Scripture note needs a reference');
    if (n.text) out.push('a Scripture note holds no text: the words come from the verse service');
    if (!n.role) out.push('a Scripture note needs a role');
  } else {
    if (!n.text?.trim()) out.push('no text');
    else if (words(n.text) > MAX_WORDS) out.push(`${words(n.text)} words, limit ${MAX_WORDS}`);
    if (!n.source.author) out.push('a quote or definition needs its author');
    if (n.kind === 'definition' && !n.headword) out.push('a definition needs its headword');
    if (!n.source.item && !n.source.excerpt) out.push('no stored source text to check against');
    const exact = sourceText(n.source);
    if ((n.source.item || n.source.excerpt) && exact === undefined) out.push('its stored source text was not found');
    else if (exact !== undefined && n.text && !isVerbatim(n.text, exact)) out.push('not found word for word in its source');
  }
  if ((n.status === 'approved' || n.status === 'published') && !n.by.approvedOn) out.push('approved without a date');
  if (n.status === 'published' && !n.by.checkedOn) out.push('published without a check');
  return out;
}

/** The notes a learner may see: published only. */
export const shown = (all: Note[], itemId: string): Note[] => all.filter((n) => n.itemId === itemId && n.status === 'published');
