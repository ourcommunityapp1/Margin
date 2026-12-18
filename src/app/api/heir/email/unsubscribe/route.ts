import { unsubTokenOk } from '@/heir/winback';
import { adminClient } from '../../stats/store';

export const runtime = 'nodejs';

const page = (title: string, body: string, status = 200) =>
  new Response(`<!doctype html><html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><meta name="robots" content="noindex"><title>${title} · Katekize</title>
<style>body{margin:0;background:#f6f3ee;color:#2b2622;font:17px/1.55 Georgia,serif}main{max-width:440px;margin:12vh auto;padding:0 16px}button{font:16px -apple-system,Segoe UI,Roboto,sans-serif;background:#2f5d50;color:#fff;border:0;border-radius:8px;padding:12px 20px;min-height:44px;cursor:pointer}a{color:#2f5d50}</style></head>
<body><main><h1 style="font-size:24px">${title}</h1>${body}</main></body></html>`, { status, headers: { 'Content-Type': 'text/html; charset=utf-8', 'Cache-Control': 'no-store' } });

function check(url: URL): string | null {
  const u = url.searchParams.get('u') ?? '', t = url.searchParams.get('t') ?? '';
  const key = process.env.HEIR_SUPABASE_SERVICE_KEY;
  if (!key || !/^[0-9a-f-]{36}$/.test(u) || !t || !unsubTokenOk(u, t, key)) return null;
  return u;
}

// GET shows a button (so a mail scanner opening the link doesn't unsubscribe anyone); POST unsubscribes. Mail apps'
// one-click unsubscribe (RFC 8058) POSTs to the same address.
export async function GET(request: Request) {
  const url = new URL(request.url);
  if (!check(url)) return page('That link doesn’t work', '<p>It may have been cut off. Reply to any Katekize email and we’ll stop them for you.</p>', 400);
  return page('Stop reminder emails?', `<p>You won’t get any more emails about practicing. Sign-in codes still come when you ask for one.</p>
<form method="post" action="${url.pathname}${url.search}"><button type="submit">Unsubscribe</button></form>`);
}

export async function POST(request: Request) {
  const url = new URL(request.url);
  const user = check(url);
  if (!user) return page('That link doesn’t work', '<p>Reply to any Katekize email and we’ll stop them for you.</p>', 400);
  const db = adminClient();
  if (!db) return page('Something went wrong', '<p>Please try again in a minute.</p>', 500);
  const { error } = await db.from('heir_email_optout').upsert({ user_id: user, via: 'link' }, { onConflict: 'user_id', ignoreDuplicates: true });
  if (error) return page('Something went wrong', '<p>Please try again in a minute.</p>', 500);
  return page('You’re unsubscribed', '<p>No more reminder emails. Your account and progress are untouched.</p><p><a href="https://katekize.com/heir">Open Katekize</a></p>');
}
