import { timingSafeEqual } from 'node:crypto';
import { buildWinback, type WinbackRow } from '@/heir/winback';
import { adminClient } from '../../stats/store';

export const runtime = 'nodejs';
export const maxDuration = 25;

const sameSecret = (given: string, wanted: string) => {
  const a = Buffer.from(given), b = Buffer.from(wanted);
  return a.length === b.length && timingSafeEqual(a, b);
};

const mask = (email: string) => email.replace(/^(.).*(@.*)$/, '$1…$2');

// POST /api/heir/email/winback: the daily win-back job (ADR-0013). Called by the scheduled function with the server's own
// key. ?dry=1 lists who is due and what they would get, sending nothing.
// Sends only when RESEND_API_KEY and EMAIL_POSTAL_ADDRESS are set. WINBACK_MODE decides who: "internal" (the default)
// sends only to the owner's own test accounts; "live" sends to everyone due.
export async function POST(request: Request) {
  const db = adminClient();
  const key = process.env.HEIR_SUPABASE_SERVICE_KEY;
  if (!db || !key) return Response.json({ error: 'Not set up yet.' }, { status: 501 });
  const token = /^Bearer (.+)$/.exec(request.headers.get('authorization') ?? '')?.[1] ?? '';
  if (!token || !sameSecret(token, key)) return Response.json({ error: 'Not allowed.' }, { status: 401 });

  const dry = new URL(request.url).searchParams.get('dry') === '1';
  const resend = process.env.RESEND_API_KEY, postal = process.env.EMAIL_POSTAL_ADDRESS?.trim();
  const live = process.env.WINBACK_MODE === 'live';
  const from = process.env.EMAIL_FROM || 'Katekize <hello@katekize.com>';

  const { data, error } = await db.rpc('heir_winback_due');
  if (error) return Response.json({ error: 'Couldn’t list who is due.' }, { status: 500 });
  const rows = ((data ?? []) as WinbackRow[]).filter((r) => live || r.internal);
  const secret = key; // signs unsubscribe links; never leaves the server
  const opts = { secret, postal: postal || '[mailing address]' };

  if (dry || !resend || !postal) {
    return Response.json({
      sending: false, why: dry ? 'dry run' : !resend ? 'RESEND_API_KEY not set' : 'EMAIL_POSTAL_ADDRESS not set', mode: live ? 'live' : 'internal',
      due: rows.map((r) => ({ to: mask(r.email), step: r.step, days: r.lapse_days, subject: buildWinback(r, opts).subject })),
    });
  }

  let sent = 0, failed = 0;
  for (const r of rows.slice(0, 50)) {
    const mail = buildWinback(r, opts);
    const unsub = mail.text.match(/Unsubscribe: (\S+)/)?.[1] ?? '';
    // Claim the step first so a second run can't send it twice; release it if the send fails.
    const claim = await db.from('heir_email_sends').insert({ user_id: r.user_id, campaign: 'winback', step: r.step, lapse_from: r.lapse_from }).select('id').single();
    if (claim.error) { failed++; continue; }
    const res = await fetch('https://api.resend.com/emails', {
      method: 'POST',
      headers: { Authorization: `Bearer ${resend}`, 'Content-Type': 'application/json', 'Idempotency-Key': `winback-${claim.data.id}` },
      body: JSON.stringify({
        from, to: [r.email], reply_to: 'hello@katekize.com', subject: mail.subject, html: mail.html, text: mail.text,
        headers: { 'List-Unsubscribe': `<${unsub}>`, 'List-Unsubscribe-Post': 'List-Unsubscribe=One-Click' },
        tags: [{ name: 'campaign', value: 'winback' }, { name: 'step', value: String(r.step) }],
      }),
    }).catch(() => null);
    if (res?.ok) {
      const out = await res.json().catch(() => ({}));
      await db.from('heir_email_sends').update({ message_id: out.id ?? null }).eq('id', claim.data.id);
      sent++;
    } else {
      await db.from('heir_email_sends').delete().eq('id', claim.data.id);
      failed++;
    }
  }
  return Response.json({ sending: true, mode: live ? 'live' : 'internal', due: rows.length, sent, failed });
}
