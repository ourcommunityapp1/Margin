// Runs once a day: sends the win-back emails that are due (ADR-0013). Sends nothing until the owner sets RESEND_API_KEY
// and EMAIL_POSTAL_ADDRESS, and only to the owner's test accounts until WINBACK_MODE is "live".
export default async function handler() {
  const base = process.env.URL, key = process.env.HEIR_SUPABASE_SERVICE_KEY;
  if (!base || !key) return new Response('not set up', { status: 200 });
  const res = await fetch(`${base}/api/heir/email/winback`, { method: 'POST', headers: { Authorization: `Bearer ${key}` } });
  return new Response(await res.text(), { status: res.ok ? 200 : 500 });
}

// 16:17 UTC: about 10am Central, 11am Eastern.
export const config = { schedule: '17 16 * * *' };
