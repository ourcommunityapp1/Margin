# App Review reply, Guideline 2.1 Information Needed (2026-12-04)

Paste the block below into App Store Connect → the app → App Review Information → **Notes** (under 4,000 characters),
attach the screen recording, check the Sign-In Information, and resubmit.

```
1. SCREEN RECORDING
Attached: recorded on an iPhone running the latest iOS. It starts at launch and shows sign-up, a lesson, Learn, Progress, Community (report and block), sign-out, sign-in and account deletion.

2. PURPOSE AND AUDIENCE
Katekize helps Christian families and individuals memorize Scripture, catechism questions (the Westminster Shorter Catechism) and the historic creeds, and keep them for good. Most people who memorize a verse lose it within weeks. Katekize plans a short lesson each day and reviews what is about to fade (spaced repetition), so what is learned stays. One account can hold a family: parents and children each have their own progress, and children get shorter wording. Audience: adults, families and churches; children use it inside a parent's account. It is free, with no ads and no purchases.

3. HOW TO USE IT
Sign in: tap "Already set up? Sign in", type appreview@katekize.com, and a Password field appears. Use the password in Sign-In Information. (Everyone else signs in with a one-time code sent by email, so no password exists for them.) The demo account already has a course started.
Main features:
- Today: tap the first card to do today's lesson (about 5 minutes). Each step asks you to tap, type or say the words.
- Learn: courses and single verses. Tap the search field and type a verse reference such as "Romans 8:28" to look up any verse, then Add to plan or Learn it.
- Progress: a stained-glass window lights up as you learn.
- Community: friends, profiles and a shared board. On any person's page, Report and Block are at the bottom.
- You > Reminders: daily reminder notifications.
- You > Delete my account: type DELETE to delete the account and all its data immediately.
Speaking an answer uses the microphone only while its button is held.

4. EXTERNAL SERVICES
- Supabase: sign-in (email one-time code) and the account database.
- YouVersion Platform API: the text of the NASB Bible, fetched through our server (katekize.com, hosted on Netlify) and a Supabase function, so the API key never ships in the app.
- ElevenLabs: speech-to-text for spoken answers (signed-in adults, after they agree on screen). Audio is not stored. Children and signed-out use stay on Apple's on-device speech recognition.
- Apple local notifications for reminders.
No payments, no advertising, no analytics or tracking SDKs, no AI chat.

5. REGIONS
The app works the same in every region. All content is in English.

6. THIRD-PARTY MATERIAL
Scripture is the NASB 2020, used under The Lockman Foundation's Free Distribution Permission Agreement (Fast-Track Bible License), which permits use in a free mobile app with no ads through the YouVersion Platform. Every verse carries the "NASB 2020" notice linking to lockman.org, and About has the full copyright notice. The catechism, creeds and the quoted authors (Matthew Henry, Calvin, Spurgeon, Watson, Easton's Bible Dictionary) are public domain. Window photographs are from Wikimedia Commons under their stated licences, credited in About. We can send a copy of the Lockman agreement on request.

Contact: hello@katekize.com
```

## Screen recording (you, on your iPhone, about 3 minutes)

Settings → Control Center → add **Screen Recording**. Delete Katekize first so it starts fresh, install build 5 from TestFlight, then
record (swipe down, tap the record button, wait for the 3-second countdown):

1. Tap the Katekize icon (the recording must start with the launch).
2. **Sign up:** go through the welcome screens, choose a course, enter a test email you can read, type the emailed code, add your name.
3. **A lesson:** on Today tap the first card and do a few steps (tap, type, one spoken answer if you can).
4. **Learn:** scroll the shelves; search "Romans 8:28", tap Look it up, then Add to plan.
5. **Progress:** show the window.
6. **Community:** make a profile, open another person's page, show the **Report** and **Block** buttons at the bottom and tap one (you can back out
   without sending).
7. **You → Reminders**, briefly.
8. **Sign out**, then **sign in** again with the emailed code.
9. **You → Delete my account**, type DELETE, confirm, and show the app back at the start.

Stop recording, then in App Store Connect attach the video in App Review Information (there is an attachment area under Notes), or
upload it somewhere private and paste the link at the top of the Notes.

## Before resubmitting

- Sign-In Information: user name `appreview@katekize.com` and its password (from your password manager). The account exists and is
  confirmed (checked 2026-12-04). Tick "Sign-in required".
- Screenshots must show the app in use (Today, a lesson step, Progress), not the welcome screen.
- Check that the build attached to the submission is the newest (build 5).
