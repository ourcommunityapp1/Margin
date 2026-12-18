import type { Metadata } from 'next';
import Link from 'next/link';
import { Crumbs, JsonLd, SITE, SiteFooter, SiteHeader, breadcrumbLd } from '../shell';

const TITLE = 'Katekize Support: Help, Questions and Contact';
const DESCRIPTION = 'Get help with Katekize: signing in, your family and plan, reminders, deleting your account, and how to reach us.';
export const metadata: Metadata = {
  title: { absolute: TITLE }, description: DESCRIPTION, alternates: { canonical: `${SITE}/support` },
  openGraph: { type: 'website', url: `${SITE}/support`, siteName: 'Katekize', title: TITLE, description: DESCRIPTION },
};

export default function Support() {
  const trail = [{ name: 'Katekize', href: '/' }, { name: 'Support', href: '/support' }];
  return (
    <>
      <JsonLd data={breadcrumbLd(trail)} />
      <div className="kz-wrap">
        <SiteHeader />
        <main className="kz-page">
          <Crumbs trail={trail} />
          <h1>Support</h1>
          <p className="kz-answer">Write to <a href="mailto:hello@katekize.com">hello@katekize.com</a> with a question, a problem or an idea. A person reads every message and replies within two business days.</p>

          <section aria-labelledby="faq-h">
            <h2 id="faq-h">Common questions</h2>
            <ul className="kz-list">
              <li><b>I did not get my sign-in code.</b> Check your spam folder, then ask for a new code. Use the same email address each time.</li>
              <li><b>How do I add a child or my spouse?</b> Open You, then Family. Children stay inside your family and are never searchable. A spouse links with an invite.</li>
              <li><b>How do I change what I am learning or my daily time?</b> Open Learn to add or remove a verse or course, and Today to change your daily goal.</li>
              <li><b>Reminders.</b> They are optional and are kept on your phone. Turn them on or off in You, and in your phone’s Settings under Notifications.</li>
              <li><b>Delete my account.</b> Open You, then Delete my account, and type DELETE. Everything is removed for good. You can also email us from your sign-in address.</li>
            </ul>
          </section>

          <section aria-labelledby="more-h">
            <h2 id="more-h">More</h2>
            <p><Link href="/privacy">Privacy</Link> · <Link href="/about">About Katekize</Link></p>
          </section>
        </main>
        <SiteFooter />
      </div>
    </>
  );
}
