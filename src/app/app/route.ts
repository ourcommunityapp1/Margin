import { NextResponse, type NextRequest } from 'next/server';
import { APP_STORE } from '../app-store';

// katekize.com/app: one short link to share (Instagram bio, a church bulletin, a QR code). iPhones, iPads and Macs go to
// the App Store; Android goes to the web app until the Play Store listing is live.
export function GET(req: NextRequest) {
  const ua = req.headers.get('user-agent') ?? '';
  const to = /android/i.test(ua) ? new URL('/heir', req.url) : APP_STORE;
  return NextResponse.redirect(to, 302);
}
