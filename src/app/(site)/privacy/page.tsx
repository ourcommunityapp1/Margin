import type { Metadata } from 'next';
import Link from 'next/link';
import { Crumbs, JsonLd, SITE, SiteFooter, SiteHeader, breadcrumbLd } from '../shell';

const TITLE = 'Privacy: What Katekize Keeps and Who Can See It';
const DESCRIPTION = 'What Katekize stores about you, what friends and other people can see, how to delete your profile, and which services run the app.';
const UPDATED = 'December 5, 2026';
export const metadata: Metadata = {
  title: { absolute: TITLE }, description: DESCRIPTION, alternates: { canonical: `${SITE}/privacy` },
  openGraph: { type: 'website', url: `${SITE}/privacy`, siteName: 'Katekize', title: TITLE, description: DESCRIPTION },
};

export default function Privacy() {
  const trail = [{ name: 'Katekize', href: '/' }, { name: 'Privacy', href: '/privacy' }];
  return (
    <>
      <JsonLd data={breadcrumbLd(trail)} />
      <div className="kz-wrap">
        <SiteHeader />
        <main className="kz-page">
          <Crumbs trail={trail} />
          <h1>Privacy</h1>
          <p className="kz-muted">Updated {UPDATED}</p>
          <p className="kz-answer">Katekize keeps what it needs to teach you and to let friends see how you’re doing. It does not sell your information or show ads. Children in a family are never shown to anyone outside it.</p>

          <section aria-labelledby="keep-h">
            <h2 id="keep-h">What Katekize stores</h2>
            <ul className="kz-list">
              <li><b>Your sign-in.</b> Your email address, used to send you a sign-in code. If you stop practicing for a while, we may also send up to three short reminders, then stop. Each has a one-click unsubscribe.</li>
              <li><b>Your family and progress.</b> The names you give people in your family, what each has learned, their answers and schedule, days kept and stones. This is private to your account. A linked account (a spouse) can see it, view only.</li>
              <li><b>Your profile.</b> Your first name, your last name if you give one, a username, optionally a city and state, and your friends. A new account gets a profile made for it from the first adult’s name, with “Let people find me” on. You can change both or delete the profile at any time.</li>
              <li><b>How you practice.</b> For each answer: which question and part, what kind of step it was, whether you were right, how many words were missed and where in the text (their positions, never what you typed), any hints, how long it took, and the chance of recall the app predicted before it. Also which of Today’s cards were shown, opened and finished, and for how long. It is used to schedule your reviews and to improve how well the app predicts what you remember. When that improvement is worked out across everyone, it uses the answers without names, and never shows anyone’s answers to anyone else.</li>
              <li><b>How you use the app.</b> In the phone app: when it is opened, which screens and lessons you start, finish or leave, setup and sign-in steps, and the app’s version. It is tied to your account’s random ID, never your name, email, answers or anything you type or say, and nothing is recorded while a child in your family is using it. It is used only to find what is confusing and make the app better. Turn it off in You with “Share usage to improve Katekize”.</li>
              <li><b>The numbers friends see.</b> Words in memory, streak, stone counts and course progress, worked out from your lessons.</li>
            </ul>
          </section>

          <section aria-labelledby="see-h">
            <h2 id="see-h">Who can see what</h2>
            <ul className="kz-list">
              <li><b>Anyone signed in, if you let people find you:</b> your first name and last initial (or first name alone), username, city and state, and how many friends you have.</li>
              <li><b>Your friends:</b> your full name, and your streak, words in memory, stones, courses and friends.</li>
              <li><b>Nobody but you:</b> your answers, your mistakes, your family members and your email address.</li>
              <li><b>Children:</b> a profile is for an adult. Children in your family are never searchable and never shown to anyone outside it.</li>
            </ul>
            <p>You can turn off “Let people find me” at any time, remove a friend, or block someone. Blocking hides you from each other everywhere. You must be 13 or older to have an account; signing in confirms it.</p>
          </section>

          <section aria-labelledby="del-h">
            <h2 id="del-h">Deleting your profile</h2>
            <p>In the app, open You, then Your profile, then Delete my profile. That removes your profile, your friends’ numbers, your friendships and requests, and the blocks you made. Your lessons and progress stay with your account and are not touched.</p>
            <p>To delete everything, open You, then Delete my account, and type DELETE. That permanently deletes your sign-in, your family and all their progress and answers, your profile, friendships, requests and blocks, and links to any linked accounts. It cannot be undone. You can also email <a href="mailto:hello@katekize.com">hello@katekize.com</a> from your sign-in address and we will delete it for you.</p>
            <p>Removing a person from your family keeps their progress for 30 days so you can bring them back, then deletes it.</p>
          </section>

          <section aria-labelledby="who-h">
            <h2 id="who-h">Services that run Katekize</h2>
            <p>Katekize stores its data with Supabase, is hosted on Netlify, sends sign-in codes and reminder emails through Resend, turns spoken answers into words with ElevenLabs, and uses Mixpanel to understand how the app is used (without your location). These services handle your data only to run Katekize for you.</p>
          </section>

          <section aria-labelledby="mic-h">
            <h2 id="mic-h">Saying an answer aloud</h2>
            <p>When you tap the microphone to say an answer from memory, the app records only until you tap again. The first time you do this while signed in, you are asked whether to check your answers with ElevenLabs. If you allow it, the recording is sent through Katekize to ElevenLabs, which turns it into words so your answer can be checked; then the recording is deleted from your phone, and Katekize does not keep it. If you choose not to, or change it later in You, your phone’s own speech recognition is used. Children in your family, and anyone not signed in, use the phone’s own speech recognition instead, so their voices stay on the phone. You can always choose “Can’t speak now, type it”.</p>
          </section>

          <section aria-labelledby="ask-h">
            <h2 id="ask-h">Questions and requests</h2>
            <p>Write to <a href="mailto:hello@katekize.com">hello@katekize.com</a> with a question, to report a problem, or to ask for your information to be corrected or removed.</p>
          </section>

          <section aria-labelledby="chg-h">
            <h2 id="chg-h">Changes</h2>
            <p>If this changes in a way that matters, the date at the top changes and the app tells people who use it. Back to <Link href="/about">About Katekize</Link>.</p>
          </section>
        </main>
        <SiteFooter />
      </div>
    </>
  );
}
