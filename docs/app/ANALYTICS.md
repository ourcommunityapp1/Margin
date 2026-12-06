# Analytics

How Katekize measures friction, usage and real memorization. The full plan with findings and reasoning is the doc
"Katekize Product Analytics Foundation" (Dec 5, 2026). This file is the short version for whoever changes the code.

## Two places, one person

| Where | What | Who reads it |
| --- | --- | --- |
| Supabase `heir_answers`, `heir_events` | Every checked answer (with the chance of recall predicted before it) and Today's cards. Already written by both apps. | The private `analytics` schema views |
| Mixpanel project "Katekize" | Product use: opens, setup, sign-in, lessons left halfway, Today, progress moments, friends. Tracking plan "Katekize app v1" (26 events). | Mixpanel funnels and retention |

Both use the Supabase user id. Answers and Today events now carry `platform` (ios, android, web) and `app_version`.

## The analytics views (Supabase, schema `analytics`, not exposed through the API)

`first_day`, `step_friction`, `retention_weekly`, `today_funnel`, `recall_by_gap`, `recall_calibration`, `verses_kept`
(the north star), `item_difficulty`, `daily`, `never_started`. Every view has an `internal` column: filter on
`internal = false` for real users. Add test or team accounts to `analytics.internal_users`.

## Privacy rules (enforced in mobile/lib/platform/analytics.dart)

- No token, no events: builds pass `--dart-define=MIXPANEL_TOKEN=<token>` (Mixpanel, Project settings). Never commit it.
- Nothing is sent when "Share usage to improve Katekize" is off in You, or while a child is the active family member.
- Only event and property names in the plan are sent. Never names, email, usernames, typed or spoken words, search
  words or verse text. IP geolocation is off.
- Individual answers are never sent to Mixpanel; they stay in Supabase.
- Before a build with a token ships: the App Store privacy label must list Product Interaction and User ID, used for
  Analytics, linked to the user, not used for tracking. The privacy page already says so (Dec 5, 2026).

## Wired so far

`app_opened` (cold, background), `lesson_started`, `lesson_completed`, `lesson_abandoned`, `signin_started`,
`signin_completed`, `signin_failed`, `usage_sharing_changed`. The rest of the plan's events are listed in the Mac briefing
(Dec 5) with where each one goes.

## North star

**Verses kept**: verses and answers recalled right, with no hints, after 7 or more days away (`analytics.verses_kept`).
