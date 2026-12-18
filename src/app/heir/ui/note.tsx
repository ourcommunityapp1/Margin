'use client';

// A meaning note (ADR-007): exactly what someone else wrote, with its source. A Bible passage is fetched in the NASB, never stored.
// The labels here ("Connected verse", "Definition") are interface text; the words under them are the source's.

import { useEffect, useState } from 'react';
import type { Ledger, Note } from '@/heir/notes';

const KEY = 'katekize.notes.v1';

export function readLedger(): Ledger {
  try { const v = JSON.parse(localStorage.getItem(KEY) ?? '{}'); return v && typeof v === 'object' ? v : {}; } catch { return {}; }
}

/** Remember that these notes were shown (on this device). */
export function markSeen(ids: string[]) {
  try {
    const l = readLedger(); const now = Date.now();
    for (const id of ids) l[id] = { n: (l[id]?.n ?? 0) + 1, last: now };
    localStorage.setItem(KEY, JSON.stringify(l));
  } catch { /* private mode: notes simply come back sooner */ }
}

function Verse({ note, open }: { note: Note; open: boolean }) {
  const [text, setText] = useState<string | null>(null);
  const [shownNow, setShownNow] = useState(open);
  const [failed, setFailed] = useState(false);
  useEffect(() => {
    if (!shownNow || text || !note.ref) return;
    let live = true;
    fetch(`/api/heir/verse?ref=${encodeURIComponent(note.ref)}`)
      .then((r) => (r.ok ? r.json() : null))
      .then((v: { text?: string; version?: string } | null) => { if (!live) return; if (v?.text) setText(`${v.text}`); else setFailed(true); })
      .catch(() => live && setFailed(true));
    return () => { live = false; };
  }, [shownNow, text, note.ref]);
  return (
    <>
      <span className="hr-note-label">{note.role === 'setting' ? 'The setting' : 'Connected verse'} · {note.ref}</span>
      {shownNow ? (
        text ? <blockquote className="serif hr-note-text">“{text}”</blockquote>
          : <span className="hr-note-src">{failed ? 'The verse could not be loaded just now.' : 'Loading…'}</span>
      ) : (
        <button type="button" className="hr-note-show" onClick={() => setShownNow(true)}>Show verse</button>
      )}
      {text && <span className="hr-note-src">{note.ref} (NASB)</span>}
    </>
  );
}

/** One note. `verse`: show a Bible passage's words now (its first showing), or just its reference with a tap to show. */
export function NoteCard({ note, verse = false }: { note: Note; verse?: boolean }) {
  return (
    <figure className="hr-note" data-kind={note.kind}>
      {note.kind === 'scripture' ? <Verse note={note} open={verse} /> : (
        <>
          <span className="hr-note-label">{note.kind === 'definition' ? `Definition · ${note.headword}` : 'Worth reading'}</span>
          <blockquote className="serif hr-note-text">“{note.text}”</blockquote>
          <figcaption className="hr-note-src">{note.source.author ? `${note.source.author}, ` : ''}{note.source.work}, {note.source.place}</figcaption>
        </>
      )}
    </figure>
  );
}
