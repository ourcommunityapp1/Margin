# ADR-0013: Win-back emails

Date: 2026-12-13. Status: built, waiting for the owner's settings (Resend key and a virtual-mailbox address). Website switch added Dec 15.

## Why
Of the first three people who signed up besides the owner, two stopped within two days. Nothing brought them back.

## Decision
Up to three short emails to the account's email when a household stops practicing:

| Step | When (since the household's last answer, or sign-up if none) | Subject |
|---|---|---|
| 1 | 3+ days | "{Reference} is right where you left it" (or "Your first verse is ready" if they never started) |
| 2 | 10+ days | "Two minutes with {reference}?" |
| 3 | 24+ days | "Should we stop writing?" (the last one) |

Rules (in `heir_winback_due()`):
- Only the latest due step is sent; a step is never repeated for the same lapse.
- At least 5 days between any two emails; nothing after 60 days.
- Practicing again starts a new lapse, so the series can run again.
- Never to anyone who unsubscribed, an unconfirmed email, or a deleted account.

Content: names what they were learning (a reference, or a catechism question as the catechism words it). It never quotes Bible text, since NASB is licensed for the app, not for email, and it adds no teaching of our own.

## How it runs
- `netlify/functions/heir-winback.mjs` runs daily at 16:17 UTC and calls `POST /api/heir/email/winback` with the service key.
- Sending goes through the Resend API, with `List-Unsubscribe` and one-click headers. Each step is claimed in `heir_email_sends` before sending and released if the send fails.
- `GET /api/heir/email/unsubscribe` shows a button; `POST` (or a mail app's one-click) writes `heir_email_optout`. Links are signed with an HMAC of the user id using the service key. Rotating that key breaks old links; people can still reply to stop.
- `?dry=1` lists who is due and their subjects, sending nothing.

## Owner settings (Netlify, environment variables)
- `RESEND_API_KEY`: a Resend key with sending access for katekize.com.
- `EMAIL_POSTAL_ADDRESS`: a mailing address for the footer (US law, CAN-SPAM). A PO box is fine. Nothing sends without it.
- `WINBACK_MODE`: unset means emails go only to the owner's own test accounts. Set it to `live` to send to everyone due.
- Optional `EMAIL_FROM`; the default is `Katekize <hello@katekize.com>`.

## Not yet
- **Phone app switch (Mac session):** add "Reminder emails" to You, shown only when signed in. Read it with `heir_email_reminders_get()` and set it with `heir_email_reminders_set(p_on)`, both callable by signed-in users. The website has it already (Dec 15), above "Add to Home Screen": title "Reminder emails", subtitle "Up to three short emails if you stop practicing for a while".
- Mixpanel: links carry `utm_campaign=winback&utm_content=stepN`.
