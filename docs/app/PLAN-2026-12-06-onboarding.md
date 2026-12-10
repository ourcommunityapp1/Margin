# Plan: onboarding with one account moment (app only)

**Status (Dec 8, 2026): steps 1 to 9 built in the app, with tests.** Differences from the plan: the finish-screen card shows on
the first *day* of learning on the phone (people who learned before this version never see it) and only once; `/ready`
disables Done until the suggested username is confirmed free; the invite screen remembers the code (`hr-pending-invite`) so it
is accepted by itself after sign-in. Not yet done by hand: the fresh-install run with a real email and code, the invite link
signed out, the App Review account, and the Mixpanel Live view check (needs a build with the token).

Decision: `docs/app/adr/0011-onboarding-one-account-moment.md`. Mockups: https://claude.ai/artifact/XozDwS7jwkYYNydmQ5X4e1
(screens 1 to 6 below match the canvas). The cloud session does step 0. The Mac session builds steps 1 to 9 in `mobile/`
and runs the checks.

## 0. Server first: DONE Dec 6 (migration `20261206030000_onboarding_last_name.sql`, website deployed, Mixpanel plan updated)

- `heir_profile_save`: a new profile (insert) needs a non-empty last name. Updates to an existing profile with no last
  name still save.
- `heir_profile_auto`: makes a profile only when both a first and a last name are known (as before Dec 5).
- New `heir_profile_needed() returns boolean`: true when signed in, the family's first adult exists, there is no profile,
  and the person is not in `heir_profile_declined`. For authenticated users only.
- New `heir_friend_invite_peek_public(p_code text) returns jsonb`: `{status, first_name, course_id}` and nothing more (status is ok, used or invalid; the app shows the course's title from content).
  Granted to anon, for the signed-out invite screen.
- Website: the profile form's last name becomes required again (`src/app/heir/ui/social.tsx`), so new web profiles don't fail.
- Mixpanel tracking plan "Katekize app v1": add `account_prompt_shown {where}` and `account_prompt_dismissed {where}`.
  `where` is one of lesson_finish, today_card, friends_tab or invite. `signin_started.from` gains the same values plus
  welcome and you.

## 1. Welcome (screen 1): `features/onboarding/welcome_screen.dart`

- Replace the small "Already set up? Sign in" text button with a second full-width outlined button, "I have an account".
  It goes to `/signin?next=/today`. Shown whenever accounts are on, whether or not something is on the phone already.
- Add a line under it: "No account needed to start."

## 2. "Keep what you learned" on the first finish screen (screen 2): `features/lesson/lesson_screen.dart` (`_Done`)

- Show the card when all of these are true: accounts on, signed out, the active member is an adult, this is the first
  lesson this phone has finished, and the store key `hr-keep-asked` is not set.
- The card holds a title, one line of text, an email field (`AutofillHints.email`), the "Email me a code" button, "Not
  now", and the 13+ and privacy line that the sign-in screen has now.
- "Email me a code" calls `authProvider.sendCode(email)`, then pushes
  `/signin?email=<email>&step=code&next=/ready`. "Not now" sets `hr-keep-asked=lesson`.
- Both buttons stay usable while the lesson's own "Done" remains; the card sits above it.
- Events: `account_prompt_shown {where: lesson_finish}`, `account_prompt_dismissed`, `signin_started {from: lesson_finish}`.

## 3. Code step (screen 3): `features/signin/signin_screen.dart`

- Accept `email` and `step=code` query parameters, so the screen opens straight on the code step with the email filled in.
- Code field: `AutofillHints.oneTimeCode`, number keyboard, and it submits by itself at 6 digits. Keep "Send a new code"
  and "Use a different email".
- After `verifyCode`, go to `next`. The router (step 5) sends anyone who needs a profile to `/ready` anyway.

## 4. "You're set" (screen 4): new `features/onboarding/ready_screen.dart`, route `/ready`

- First name: from the family's first adult member (editable). **Last name: required** ("Needed so friends find the
  right <first>.").
- Username: suggested as the first name plus the last initial, lower case, checked as typed with the existing
  `usernameProblem` and `usernameFree`. If it's taken, try adding digits, the same way the server does.
- "Let people find me" switch, on by default. Friends of friends is on, as the auto-profile does now.
- Done (disabled until the first name, last name and a free username are filled in) calls `heir_profile_save` with
  `p_age_ok: true` (the sign-in screen states 13+). Then it invalidates `myProfileProvider` and goes to `next`, or `/today`.
- A "Change any of this later in You, Your profile" line. There is no skip button, because the switch is the private
  option.
- Event: `profile_saved {created: true, discoverable}`.

## 5. Router and sync: `app.dart`, `state/sync.dart`, `state/social.dart`

- New guard: signed in, `profileNeededProvider` (calls `heir_profile_needed`, cached, refreshed on sign-in) is true, the
  child isn't active, and the path is not `/ready`, `/signin`, `/delete-account` or `/about` → redirect to
  `/ready?next=<path>`. This catches older accounts and anyone who closed the app half-way, once each.
- Remove `_makeProfile()` and the `ensureProfile()` call after sync, and the retry in `state/social.dart:25`. Profiles
  are only made on `/ready` now.
- Friends tab: always show all four tabs. Remove the `/friends` redirect to `/today` when signed out.

## 6. Today reminder (screen 5): `features/today/today_banners.dart`, `today_screen.dart`

- A `KeepCard` above the cards when accounts are on, the person is signed out, the active member is an adult, and the
  number of items learned has reached 3 (with `hr-keep-asked` not at `3`) or 10 (not at `10`).
- Title: "<n> verses live only on this phone". Button: "Save my progress" (goes to `/signin?next=/ready`). Closing it with
  the X sets `hr-keep-asked` to the threshold. There is no third showing.
- Events: `account_prompt_shown {where: today_card}`, `account_prompt_dismissed`.

## 7. Friends signed out: `features/friends/friends_screen.dart`

- Signed out: one card, "Find friends and keep your progress on every phone", with a Sign in button
  (`/signin?next=/friends`). Nothing else on the screen.
- Event: `account_prompt_shown {where: friends_tab}`.

## 8. Invite, signed out (screen 6): `features/friends/invite_screen.dart`

- The router no longer sends signed-out `/invite` to sign-in. The screen calls `heir_friend_invite_peek_public` and
  shows "<first> invited you" with the course line, then first name, last name (required), email and "Join <first>".
  "I have an account" goes to `/signin?next=/invite?code=…`.
- Join: if the phone has no member yet, add the adult member with the first name (as setup does). Then send the code and
  go to `/signin?email=…&step=code&next=/invite?code=…`. Keep the last name in memory and in the store key `hr-pending-last`.
- After sign-in: `/ready` opens with both names filled in. Done saves the profile. The invite screen then accepts
  (`acceptFriendInvite`) and goes to `/start`. The router skips the name step because a member exists, so the person lands on choosing a course.
- An invalid or used code: the current "This invite has expired" copy, then the normal Get started.
- Event: `account_prompt_shown {where: invite}`, `invite_accepted {kind: friend}`.

## 9. Profile form: `features/you/profile_screen.dart`

- Last name back to required: the label is "Last name", `_ready` needs it, and the preview line always shows first and last.
  This undoes the Dec 5 change in the form only. Old profiles without one save once a last name is added.

## Checks (Mac session)

- `flutter analyze` and `flutter test` clean. New widget tests:
  - Welcome shows both buttons.
  - The `_Done` card shows only on the first finished lesson when signed out, and hides after "Not now".
  - `/ready` Done stays disabled without a last name.
  - The router sends a signed-in person who needs a profile to `/ready` once, and never while a child is active.
  - Signed out, Friends shows the sign-in card.
- By hand on a phone, with a fresh install and a new email: Welcome → setup → lesson 1 → keep → code (autofill) →
  You're set → Today. Then:
  - Reinstall and use "I have an account": no `/ready`.
  - Open an invite link signed out.
  - Sign in with the App Review account: password sign-in still works, and its profile already exists.
- Build with `--dart-define=MIXPANEL_TOKEN=...` and confirm in Mixpanel Live view that the new events arrive with `where`.

## After release

- Watch for two weeks: the account-by-day-1 share, the first-lesson-to-save funnel, the dismissal rate per `where`, and
  day-7 return for savers vs skippers.
- Then bring the same flow to the website (`src/app/heir/`) and retire `heir_profile_auto`.
