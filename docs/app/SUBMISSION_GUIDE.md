# App Store submission guide: every screen, every answer (iOS, 2026-12-01)

Written for the owner. It follows App Store Connect from top to bottom and gives the answer for each question. Where Apple's screens have been renamed, the question is the same. **Listing text is in `APP_STORE_LISTING.md`; this file does not repeat it.**

## 0. Stop: four things that block submission (the bundle ID was fixed by the Mac session on Dec 1)

| # | What | Who | Why it blocks |
|---|---|---|---|
| 1 | ~~Bundle ID~~ **Done:** the app is `com.katekize.app` (iOS and Android). | Mac session | |
| 2 | **No build uploaded.** Archive, upload, wait for "Processing" to finish, then test it in TestFlight on your phone (a full lesson, Say it, a reminder, an invite link, Delete my account). | You + Mac session | You can't press Submit without a build. |
| 3 | **Voice consent: built Dec 1 by the cloud session (needs `flutter analyze`, `flutter test` and a look on a phone by the Mac session).** Was: The app sends a signed-in adult's recording to ElevenLabs (a third-party AI service) with no permission screen first. Apple's rule 5.1.2(i) (added Nov 2025) says you must say so **and get explicit permission before sharing personal data with third-party AI**. Also fix the two microphone and speech wording lines in `Info.plist` ("on your phone", "Nothing is kept" are not accurate for the cloud route) and add Audio Data to `PrivacyInfo.xcprivacy`. Details in section 6. | Mac session | A likely rejection. |
| 4 | **Reviewer account does not exist.** `appreview@katekize.com` is not in Supabase. Steps are in `STORE_PACKAGE.md`. | You | Apple can't sign in, so the review stops ("Guideline 2.1"). |
| 5 | **Screenshots.** Seven frames on the 6.9" size (1320 × 2868). Captions are in the listing doc. | Mac session captures; cloud session builds frames | Required field. |

Also confirm before you press Submit (not blockers in Apple's form, but they bite later):
- `hello@katekize.com` really receives mail. It is on the support page and in the review notes.
- https://katekize.com/.well-known/apple-app-site-association shows JSON containing `DC2FVWP6BW.com.katekize.app` (I can't reach katekize.com from here, so check it in a browser). It needs `APPLE_TEAM_ID=DC2FVWP6BW` in Netlify and a redeploy.
- Email Lockman once (see section 8).

## 1. Business → Agreements, Tax, and Banking
- **Free Apps agreement:** must show **Active**. It is accepted when you enroll. If it says "New terms available", accept them (the Account Holder must do it).
- **Paid Apps agreement, tax forms, bank account:** **not needed** for a free app with no in-app purchases. Skip them. (You would need them only if you ever add a price or subscription. The Lockman agreement forbids charging while NASB is shown.)

## 2. App Information (left sidebar → General → App Information)
| Field | Answer |
|---|---|
| Name | `Katekize: Memorize Scripture` (30 max, this is 28). If taken, `Katekize: Bible Memory`. |
| Subtitle | `Verses, Catechism & Creeds` |
| Bundle ID | `com.katekize.app` |
| SKU | `katekize-ios` (private, never shown) |
| Primary category | **Reference** |
| Secondary category | **Education** |
| Content Rights | **Yes**, the app contains third-party content, and **Yes**, you have the rights. See "Content rights" below. |
| Age Rating | See section 4. |
| License Agreement | Leave the standard Apple EULA. |

**Content rights (what to have ready if Apple asks):**
- Scripture: NASB 2020, shown by permission of The Lockman Foundation (Free Distribution Permission Agreement, Fast-Track Bible License v1). Free, no ads, one verse at a time, attribution on screen and in About.
- Catechisms and creeds (Westminster Shorter and Larger, Apostles', Nicene): public domain.
- Meaning notes: only verbatim quotes and definitions from public-domain works (Matthew Henry, Thomas Watson, John Calvin, C. H. Spurgeon, Easton's Bible Dictionary, the Westminster Standards), each with its source. Nothing is written by us or by AI.
- Stained-glass photographs: credited with their licences on the About page.

## 3. Pricing and Availability
- **Price:** Free (USD 0).
- **Availability:** all countries and regions is fine. Katekize collects no payments.
- **Pre-order:** no.
- **EU Digital Services Act "trader" status.** Apple asks, for the EU, whether you are a trader. A trader must publish a name, address, phone and email on the EU listing.
  - **Non-trader** fits if you offer the app in a personal, non-business capacity (free ministry app, no income, not part of your job).
  - **Trader** if the app is part of any business or profession.
  - This is your legal call. Without an answer the app is **not shown in the EU**. If you pick trader, the address and phone are shown publicly, so use a PO box or business address if you have one.

## 4. Age rating questionnaire
Answer honestly. These are the truthful answers for Katekize:

| Question | Answer |
|---|---|
| Parental controls / age-assurance features | No |
| Unrestricted web access | No (the app opens only katekize.com links) |
| **User-generated content** | **Yes** (a name, username and city shown to other signed-in people; friends; a community board) |
| Messaging and chat | No (friend requests only, no free-text chat). Say Yes if the community board ever allows free text. |
| Advertising | No |
| Violence (cartoon, realistic, graphic) | None |
| Sexual content, nudity | None |
| Profanity or crude humour | None |
| Horror or fear themes | None |
| Mature or suggestive themes | None (Scripture and catechism text includes sin, death and judgment, but not as depicted content) |
| Alcohol, tobacco, drugs | None |
| Gambling, simulated gambling, contests | None |
| Medical or health information | None |
| Religious content | Yes is fine; Apple doesn't penalise it |

Expect the result to land around **12+ or 13+** because of user-generated content. Accept whatever Apple calculates and don't change answers to get a lower number. It is **not** in the Kids Category (children appear only inside their own family and are never searchable). Signing in confirms the person is 13 or older.

## 5. App Privacy (App Store Connect → App Privacy)
- **Privacy Policy URL:** `https://katekize.com/privacy`
- **User Privacy Choices URL:** leave empty (optional).
- **Do you or your third-party partners collect data from this app?** **Yes.**
- **Do you use data for tracking?** **No.** No ads, no data broker, no linking with other companies' data.

Data types to tick (each one: **linked to the user's identity**, **not used for tracking**):

| Category → type | Purposes | Why |
|---|---|---|
| Contact Info → **Email Address** | App Functionality | Sign-in code |
| Contact Info → **Name** | App Functionality | Profile and family members' names |
| Identifiers → **User ID** | App Functionality | The account |
| User Content → **Other User Content** | App Functionality | Answers to lessons, the family's names, the profile's city and state (typed by the person; not device location, so **do not** tick Location) |
| User Content → **Audio Data** | App Functionality | The spoken answer (see decision below) |
| Usage Data → **Product Interaction** | App Functionality, **Analytics** | Which cards were shown, opened and finished; used to schedule reviews and improve the prediction of what people remember |

Everything else (location, contacts, photos, health, financial, browsing history, search history, purchases, diagnostics, advertising data): **not collected.** No crash reporter or analytics SDK is in the app.

**Decision for Audio Data (my recommendation: declare it).**
Apple counts data as "collected" when it leaves the device and is kept longer than needed to answer the request. The recording goes through katekize.com to ElevenLabs, is turned into text and is not kept by Katekize. I could not confirm ElevenLabs' retention terms, so declaring it is the safe answer: **Collected, not linked to identity** (the server does not store it with the account), **not used for tracking**, purpose App Functionality. Over-declaring is never penalised; under-declaring is. If you check ElevenLabs' terms and they keep nothing, you may remove it.

The in-app answers must match `ios/Runner/PrivacyInfo.xcprivacy` (the Mac session adds Audio Data and Analytics to it) and the privacy page, which already lists ElevenLabs, Supabase, Netlify and Resend.

## 6. Voice and third-party AI (Apple 5.1.2(i)): what the app must do
Today the app records, then shows "checking" and sends it. Apple wants the person to **agree first**. The Mac session should add, for signed-in adults only (children and signed-out use stay on the phone's own recognizer):
1. The first time the mic is tapped in a cloud-voice session, a one-time sheet:
   > **Check your answer with ElevenLabs?** To check what you say, Katekize sends your recording to ElevenLabs, a speech-to-text service. It is turned into words and is not kept by Katekize. Or use your phone's own speech recognition, which stays on the phone.
   > Buttons: **Allow** · **Use phone only**. A link to the privacy page.
2. Remember the choice (device) and show it in You → Reminders or Privacy as a switch, "Check spoken answers with ElevenLabs".
3. If not allowed, use the phone's recognizer (already built as the fallback).
4. `Info.plist` strings, replace with:
   - `NSMicrophoneUsageDescription`: "Katekize listens while you say a verse or answer from memory, so it can check what you said."
   - `NSSpeechRecognitionUsageDescription`: "Katekize can use your phone's speech recognition to turn what you say into words so it can check it against the verse or answer."
5. Add to `PrivacyInfo.xcprivacy` the Audio Data type (`NSPrivacyCollectedDataTypeAudioData`, not linked, no tracking, App Functionality) and Analytics on Product Interaction.
6. The privacy page already says it; add one sentence: "You are asked before your first recording is sent."

## 7. The version page (1.0 Prepare for Submission)
| Field | Answer |
|---|---|
| Screenshots | iPhone 6.9" only (iPad is off in the project). Seven frames, captions in the listing doc. |
| Promotional text, Description, Keywords | From `APP_STORE_LISTING.md` |
| Support URL | `https://katekize.com/support` |
| Marketing URL | `https://katekize.com` |
| Version | `1.0` |
| Copyright | `2026 Landon Whitlock` (no © symbol; or your company name) |
| What's New | "Welcome to Katekize. Memorize verses, catechism answers and creeds a few minutes a day." |
| Build | Choose the processed build (after the bundle-ID change, section 0) |
| **App Review Information** | Sign-in required ✓. User name `appreview@katekize.com`. Password: the one you set in Supabase. Contact: your first and last name, **phone number**, and email. Notes: the text in `STORE_PACKAGE.md` ("Review notes"). No attachment. |
| **Version Release** | **Manually release this version**, so you can check katekize.com is ready the moment Apple approves. (Automatic is fine too.) |
| Phased release | Not offered on a first version. |
| Game Center, In-App Purchases, Subscriptions | None. Leave empty. |
| Routing App Coverage File | Leave empty (driving-directions apps only). |
| App Clip, Messages extension, Apple Watch | None. |

## 8. Questions on the Submit screen (after "Add for Review")
- **Export compliance:** the build already says `ITSAppUsesNonExemptEncryption = false`, so Apple does not ask. If it does: "Yes, the app uses encryption, but only HTTPS/standard, so it is exempt" (no documentation needed).
- **Content Rights Information:** answered in section 2.
- **Advertising Identifier (IDFA):** **No.** No ads, no attribution.
- **Sign in with Apple:** **not required.** It is only required when the app offers another company's login (Google, Facebook). Katekize signs in with an emailed code.
- **Account deletion (5.1.1(v)):** built (You → Delete my account). Tell the reviewer where it is (it is in the notes).
- **User-generated content (1.2):** report and block are built; reports are read within 24 hours (in the notes).
- **Accessibility Nutrition Labels:** optional for now. Skip for 1.0; fill in later once you have checked VoiceOver, Dynamic Type and contrast on a phone.
- **Notifications:** local reminders only; there is no push capability, so do not tick Push Notifications anywhere.

## 9. Outside Apple's form
- **Lockman:** email them once: Katekize and katekize.com show the NASB 2020; ask them to note the URLs. Put the **end of February** report (copies distributed in the calendar year) in your calendar. Stay free and ad-free while NASB is shown.
- **YouVersion:** the Lockman agreement says the text must be reached through the YouVersion Platform. Katekize's server calls their API and the phone gets the verse from katekize.com, as the website already does. Ask YouVersion to confirm that route is allowed for an app. Apple will not check this; it protects the licence.
- **Keep the site working while in review:** katekize.com, `/privacy`, `/support`, the verse route and the delete route must stay up. Do not redeploy risky changes during review.
- **If Apple rejects it,** the message names the guideline. Send it to the cloud session; most fixes are a note or a sentence. Reply in Resolution Center rather than resubmitting right away.

## 10. Order of work (short version)
1. Mac session: voice consent, `PrivacyInfo.xcprivacy` and `Info.plist` strings (section 6); then `flutter build ipa`. (Bundle ID, Today, Learn, Learn-it and notes are already done.)
2. You: create the reviewer account in Supabase; check the association file URL and the hello@ mailbox; decide the EU trader answer.
3. You: upload the build (Xcode → Organizer → Distribute), wait for processing, test in TestFlight.
4. Mac session captures screenshots; cloud session builds the frames; you upload them.
5. You: fill the screens above; Add for Review; Submit. Review usually takes 1 to 2 days.
