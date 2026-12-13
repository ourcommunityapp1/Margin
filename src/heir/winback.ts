// Win-back emails (ADR-0013): up to three short emails to someone who stopped practicing, at 3, 10 and 24 days.
// Plain and warm, one link, one-click unsubscribe. They name what the person was learning (a reference, or a catechism
// question as the catechism words it) and never quote Bible text (NASB is licensed for the app, not for email) or add
// teaching of our own.

import { createHmac, timingSafeEqual } from 'node:crypto';
import { getCollection, getItem, homeCourse, itemLabel } from './content';

export const SITE = 'https://katekize.com';

export interface WinbackRow {
  user_id: string;
  email: string;
  first_name: string | null;
  lapse_from: string;
  lapse_days: number;
  step: 1 | 2 | 3;
  item_id: string | null;
  member_name: string | null;
  members: number;
  practiced: boolean;
  internal: boolean;
}

export interface Email {
  subject: string;
  text: string;
  html: string;
}

// The unsubscribe link carries the account id and a signature made with a server-only secret, so nobody can unsubscribe
// someone else by guessing.
export function unsubToken(userId: string, secret: string): string {
  return createHmac('sha256', secret).update(`winback-unsub:${userId}`).digest('base64url').slice(0, 32);
}

export function unsubTokenOk(userId: string, token: string, secret: string): boolean {
  const want = Buffer.from(unsubToken(userId, secret)), got = Buffer.from(token);
  return want.length === got.length && timingSafeEqual(want, got);
}

export const unsubUrl = (userId: string, secret: string) =>
  `${SITE}/api/heir/email/unsubscribe?u=${userId}&t=${unsubToken(userId, secret)}`;

// What they were learning, as it reads in the app: "Psalm 23:1", or "Q14, “What is sin?”".
function whatLabel(itemId: string | null): { label: string; href: string } {
  const item = itemId ? getItem(itemId) : undefined;
  const course = itemId ? homeCourse(itemId) : undefined;
  const href = course ? `${SITE}/heir/courses/${course.id}` : `${SITE}/heir`;
  if (!item) return { label: 'your verses', href };
  const kind = getCollection(item.collection)?.kind;
  const label = kind === 'catechism' ? `${itemLabel(item)}, “${item.prompt}”` : itemLabel(item);
  return { label, href };
}

const esc = (s: string) => s.replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;').replace(/"/g, '&quot;');

const track = (href: string, step: number) =>
  `${href}${href.includes('?') ? '&' : '?'}utm_source=email&utm_medium=email&utm_campaign=winback&utm_content=step${step}`;

export function buildWinback(row: WinbackRow, opts: { secret: string; postal: string }): Email {
  const hi = row.first_name ? `Hi ${row.first_name},` : 'Hi,';
  const { label, href } = whatLabel(row.item_id);
  const who = row.members > 1 ? 'your family was' : 'you were';
  let subject: string, paras: string[], button: string;

  if (!row.practiced) {
    // Made an account, never finished a lesson.
    subject = 'Your first verse is ready';
    paras = [
      'You made a Katekize account but haven’t started a lesson yet.',
      'The first one takes about three minutes: a short verse, a few small steps, and it’s yours.',
    ];
    button = 'Start my first lesson';
  } else if (row.step === 1) {
    subject = `${label.split(',')[0]} is right where you left it`;
    paras = [
      `A few days ago ${who} learning ${label}.`,
      'Your progress is saved. A couple of minutes today will pick it back up.',
    ];
    button = 'Pick up where I left off';
  } else if (row.step === 2) {
    subject = `Two minutes with ${label.split(',')[0]}?`;
    paras = [
      `It’s been about ${row.lapse_days >= 14 ? 'two weeks' : 'a week and a half'} since ${row.members > 1 ? 'your family' : 'you'} last practiced ${label}.`,
      'Relearning is faster than learning the first time, so most of it will come back quickly. One short review is enough to start.',
    ];
    button = 'Do one short review';
  } else {
    subject = 'Should we stop writing?';
    paras = [
      'We don’t want to fill your inbox, so this is the last reminder we’ll send.',
      `Everything ${row.members > 1 ? 'your family has' : 'you’ve'} learned is still saved, ${label} included. Whenever you’d like to come back, it will be there.`,
      'Either way, thank you for trying Katekize.',
    ];
    button = 'Open Katekize';
  }

  const link = track(row.practiced ? href : `${SITE}/heir`, row.step);
  const unsub = unsubUrl(row.user_id, opts.secret);
  const why = 'You’re getting this because you have a Katekize account and haven’t practiced in a while.';

  const text = [hi, '', ...paras.flatMap((p) => [p, '']), `${button}: ${link}`, '', '— Katekize', '', '--', why,
    `Unsubscribe: ${unsub}`, opts.postal].join('\n');

  const html = `<!doctype html><html><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>${esc(subject)}</title></head>
<body style="margin:0;padding:0;background:#f6f3ee;">
<table role="presentation" width="100%" cellpadding="0" cellspacing="0" style="background:#f6f3ee;"><tr><td align="center" style="padding:24px 16px;">
<table role="presentation" width="100%" cellpadding="0" cellspacing="0" style="max-width:480px;background:#ffffff;border-radius:12px;">
<tr><td style="padding:28px 28px 8px;font-family:Georgia,'Times New Roman',serif;font-size:17px;line-height:1.55;color:#2b2622;">
<p style="margin:0 0 16px;">${esc(hi)}</p>
${paras.map((p) => `<p style="margin:0 0 16px;">${esc(p)}</p>`).join('\n')}
<p style="margin:24px 0 8px;"><a href="${esc(link)}" style="display:inline-block;background:#2f5d50;color:#ffffff;text-decoration:none;padding:12px 20px;border-radius:8px;font-family:-apple-system,Segoe UI,Roboto,sans-serif;font-size:16px;">${esc(button)}</a></p>
<p style="margin:24px 0 0;">— Katekize</p>
</td></tr>
<tr><td style="padding:20px 28px 24px;font-family:-apple-system,Segoe UI,Roboto,sans-serif;font-size:12px;line-height:1.5;color:#7a716a;">
${esc(why)} <a href="${esc(unsub)}" style="color:#7a716a;">Unsubscribe</a>.<br>${esc(opts.postal)}
</td></tr></table></td></tr></table></body></html>`;

  return { subject, text, html };
}
