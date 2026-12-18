# ADR-0011: Onboarding with one account moment

- **Status:** Accepted (Dec 6, 2026). App first; the website follows later.
- **Mockups:** "Katekize Onboarding" canvas, https://claude.ai/artifact/XozDwS7jwkYYNydmQ5X4e1
- **Build plan:** `docs/app/PLAN-2026-12-06-onboarding.md`

## Context

Today a new person sets up (name, course, minutes) and uses the app with no account. Nothing asks them to save. The
only way to an account is a "Sign in" row in You. When they sign in, a profile is made silently with a username they
never chose (`heir_profile_auto`). Friends is hidden until they sign in. Older accounts with no profile then meet a
separate "Make my profile" screen that asks for their name again.

So getting fully set up takes three trips, and most people make only the first. All three real users so far stopped
within their first days. Jessica waited 9 days between joining and her first lesson. The owner's own view is that the
flow feels random.

## Decision

1. **Try first, no wall.** Welcome, then setup, then the first lesson, all with no account. Welcome gets a real
   "I have an account" button in place of the small "Already set up? Sign in" link.
2. **Ask once, at the high point.** The finish screen of a person's first completed lesson carries a "Keep what you
   learned" card with an email field and "Email me a code". "Not now" is always there.
3. **Email code only** (as now). The code screen fills in from Mail on iPhone and signs in by itself at six digits.
   Password sign-in stays for the App Review account only (ADR-0010).
4. **The profile is finished in the same sitting.** Straight after the code comes "You're set". The first name comes
   from setup and the **last name is required**. A username is suggested (first name plus last initial, as the server
   already does). "Let people find me" is on by default. Done saves the profile. No more silent profiles, and no
   second "Make my profile" trip.
5. **Anyone signed in without a profile goes to "You're set" once.** This covers older accounts, people who closed the
   app mid-way and people who signed in from You. The exceptions are someone who deleted their profile on purpose
   (`heir_profile_declined`) and a child as the active member.
6. **Skipping is respected.** After "Not now", one dismissible card on Today after the 3rd verse learned, and once
   more after the 10th. The Friends tab is always shown; signed out, it shows a sign-in card instead of
   disappearing.
7. **Invites put the account first.** A friend's invite link, opened signed out, shows "Sarah invited you" with first
   name, last name and email. Then come the code, the profile (made from those names), friends with Sarah, and course
   setup with the name step skipped.

## Last name

Required when a profile is created, in the app's forms and by the server (`heir_profile_save` on insert). This undoes
the Dec 5 "last name optional" change for new profiles, because search needs it ("the right Jessica"). Profiles that
already have no last name keep working. The Your profile form asks for one the next time they save it. A household
member's name stays the first name only; the last name lives on the profile.

## Consequences

- One server change ships before the app build: last name required on new profiles, `heir_profile_auto` makes a
  profile only when there is a last name, a check for whether someone needs a profile, and an invite peek for people
  signed out (first name only). The website's profile form must require last name in the same change, or new web
  profiles would fail.
- The app stops calling `heir_profile_auto` after sync. The website keeps calling it until it gets this flow.
- Privacy: the signed-out invite peek shows only the inviter's first name and course to someone holding the code. No
  last name, username or picture.
- Measured in Mixpanel: the share of new people with an account by the end of day 1, the funnel
  `lesson_completed` (first) to `signin_started` (from = lesson_finish) to `signin_completed`, and day-7 return for
  savers vs skippers.

## Alternatives considered

- **Account first, before setup:** the simplest data model, but it asks for an email before people know what the app
  is, which costs installs. Kept only for invites, where the friend is the reason to come.
- **Ask during setup (after choosing a course):** earlier, but before any win, so it feels like a gate.
- **Keep silent auto-profiles:** no extra screen, but people don't know they're searchable or what their username is.
  It also can't collect a last name.
