import { VERSES } from '@/heir/content/verses';
import { lookupRef, tidyVerse, toUsfm, verseFromHtml } from '@/heir/usfm';
import { isRelatedPassage } from '@/heir/related';
import { ALL_NOTES } from '@/heir/notes-all';

// Passages that a published meaning note points to are served too (ADR-007).
const NOTE_REFS = new Set(ALL_NOTES.filter((n) => n.kind === 'scripture' && n.status === 'published').map((n) => n.ref));

export const runtime = 'nodejs';

// NASB 2020 on the YouVersion Platform (Bible 2692). The text is licensed: it's fetched here, on the server,
// so the app key never reaches the phone, and it isn't stored in the app.
const BIBLE = 2692;
const VERSION = 'NASB';
const DAY = 24 * 60 * 60 * 1000;
// Verses already fetched by this server instance, for a day, on top of the CDN's cache.
const memo = new Map<string, { text: string; at: number }>();

// GET /api/heir/verse?id=wsc-31: the NASB text of the verse chosen for that item. Only items with a verse are
// served, so this can't be used to fetch arbitrary passages. Answers are cached for a day.
// GET /api/heir/verse?ref=John 10:11: the NASB text of a related verse, for practicing it. Only passages that
// some item lists as related are served.
// GET /api/heir/verse?lookup=romans 8:28-30: any passage someone looked up to learn (owner, 2026-12-03): one chapter, at
// most eight verses. The answer also gives the reference as the Bible writes it and its USFM (the app's item id).
export async function GET(request: Request) {
  const params = new URL(request.url).searchParams;
  const id = params.get('id') ?? '';
  const ref = params.get('ref') ?? '';
  const lookup = params.get('lookup');
  if (lookup !== null && !lookupRef(lookup)) {
    return Response.json({ error: 'We couldn’t read that as a reference. Try one like “Romans 8:28” or “Romans 8:28-30” (up to eight verses).' }, { status: 404 });
  }
  const looked = lookup !== null ? lookupRef(lookup) : null;
  const verse = looked ? { ref: looked.ref, text: '' } : ref ? (isRelatedPassage(ref) || NOTE_REFS.has(ref) ? { ref, text: '' } : undefined) : Object.hasOwn(VERSES, id) ? VERSES[id] : undefined;
  const usfm = verse && toUsfm(verse.ref);
  if (!verse || !usfm) return Response.json({ error: 'No verse for that item.' }, { status: 404 });
  // Not cached by the shared CDN: it ignored the ?id= / ?ref= part of the address and served one verse for every id.
  // Each phone or browser keeps its own copy for an hour, and this server remembers each verse for a day (memo below).
  const cacheHeaders = { 'Cache-Control': 'private, max-age=3600' };
  const key0 = looked ? `lookup:${looked.usfm}` : ref || id;
  const extra = looked ? { usfm: looked.usfm } : {};
  const hit = memo.get(key0);
  if (hit && Date.now() - hit.at < DAY) return Response.json({ ref: verse.ref, ...extra, text: hit.text, version: VERSION }, { headers: cacheHeaders });
  const key = process.env.YOUVERSION_APP_KEY;
  if (!key) return Response.json({ error: 'Verses need the YouVersion key (YOUVERSION_APP_KEY).' }, { status: 503 });
  try {
    const r = await fetch(`https://api.youversion.com/v1/bibles/${BIBLE}/passages/${usfm}?format=html`, {
      headers: { 'X-YVP-App-Key': key }, signal: AbortSignal.timeout(6000),
    });
    if (looked && r.status === 404) return Response.json({ error: `${looked.ref} isn’t in the Bible. Check the chapter and verse.` }, { status: 404 });
    if (!r.ok) return Response.json({ error: `YouVersion answered ${r.status}.` }, { status: 502 });
    const body = (await r.json()) as { content?: string };
    const text = tidyVerse(verseFromHtml(body.content ?? '', verse.ref));
    if (!text) return Response.json(looked ? { error: `${looked.ref} isn’t in the Bible. Check the chapter and verse.` } : { error: 'The verse came back empty.' }, { status: looked ? 404 : 502 });
    memo.set(key0, { text, at: Date.now() });
    return Response.json({ ref: verse.ref, ...extra, text, version: VERSION }, { headers: cacheHeaders });
  } catch {
    return Response.json({ error: 'YouVersion could not be reached.' }, { status: 502 });
  }
}
