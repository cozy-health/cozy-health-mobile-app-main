# CozyHealth mobile app: full UI/UX audit

Scope: mobile app only (liquid-glass branch copy, HEAD c30e3b6). Nothing in the app code was changed.
Method: every screen class and popup listed from code (140 classes, 109 routes), then rendered at 390x844 in light and dark (133 screens, with demo data), then each problem checked in code.
Confidence: everything is **[Certain]** (seen in a render or in code) unless tagged **[Likely]** or **[Guessing]**.
Severity: **P0** safety or data. **P1** broken or misleading. **P2** inconsistent or hard to use. **P3** polish.

Test limits (do not treat as bugs):
- Rendered on a simulated phone with test data, not a real device or iOS fonts.
- Back arrows and some icons/fonts (text shown as boxes, square glyphs) are test artefacts and are not reported.
- Slow images and fade-ins show empty on the first frame; not reported.

---

## PART 1. Full inventory (every screen and popup)

Status: **Live** = reachable from the app. **Unlinked** = no in-app link found (deep link only) **[Likely]**. **Dead** = code exists, never shown.
Seen: **R** = rendered, **C** = read in code only.

### 1. Start and sign-in
| Screen | Status | Seen |
|---|---|---|
| SplashScreen | Live | R |
| OnboardingScreen (3 slides) | Live | R |
| WelcomeScreen | Live | R |
| LoginScreen | Live | R |
| CreateAccountScreen | Live | R |
| ForgotPasswordScreen | Live | R |
| PersonalizationScreen | Live | R |
| PreparingCozyScreen | Live | R |
| CongratulationsScreen | Live | R |
| RestoreScreen, RestorePurchasesScreen | Live | R |
| SignInProtectionScreen (confirm sign-in) | Live | R |
| TwoFactorAuthScreen | Live | R |
| Consent gate dialog (Accept / Read online / Close) | Live | C |
| Feature tour (coach marks) | Live | C |
| SignUpFormWidget (Lorem ipsum terms) | **Dead** | C |

### 2. Home and navigation
| Screen | Status | Seen |
|---|---|---|
| MainScreen (5 tabs, heart button, Actions button) | Live | R |
| HomeScreen | Live | R |
| QuickActionsSheet | Live | R |
| MenuSheet | Live | C |
| NotificationsScreen, NotificationDetailScreen | Live | R |
| NotificationPermissionSheet, NotificationDeniedSheet | Live | R |
| DailyAffirmationScreen | Live | R |
| WellnessScreen, WellnessSheet | Live | R / C |
| SyncQueueBadge sheet ("N pending") | Live | C |
| InsightsScreen (old, hard-coded data, in home_screen.dart) | **Dead** | C |

### 3. Mood
| Screen | Status | Seen |
|---|---|---|
| MoodFeelingScreen (5-step check-in), discard dialog | Live | R (step 1) / C |
| MoodCheckInSuccessScreen | Live | R |
| MoodSuccessScreen ("Welldone Cordelia") | **Dead** | R |
| MoodHistoryScreen, MoodDetailViewScreen | Live | R |
| MoodTrendScreen | Live | R |
| MonthlyReportScreen | Live | R |
| CopingResponseSheet | Live | C |

### 4. Journal
| Screen | Status | Seen |
|---|---|---|
| JournalScreen | Live | R |
| JournalEditorScreen | Live | R |
| JournalEntryDetailScreen | Live | C |
| JournalSearchScreen | Live | R |
| JournalVoiceRecordingScreen, VoiceRecordingScreen (sheet) | Live | R |
| GuidedPromptsScreen | Live | R |
| Journal share flow (review before sharing) | Live | C |
| Journal lock dialog (security gate) | Live | C |
| Entry menus, delete confirm, undo | Live | C |

### 5. Insights and activity
| Screen | Status | Seen |
|---|---|---|
| ActivityScreen (tab) | Live | R |
| InsightsHomeScreen | Live | R |
| TriggersAnalysisScreen | Live | R |
| StreakDetailScreen | Live | R |
| AchievementsScreen | Live | R |
| ActivityMoodScreen, SleepMoodScreen | Unlinked | R |

### 6. Crisis and safety
| Screen | Status | Seen |
|---|---|---|
| CrisisDetectionOverlayScreen | Live | R |
| CrisisFollowUpScreen | Live | R |
| CrisisResourcesHubScreen | Live | R |
| EmergencyContactScreen (next of kin) | Live | R |
| ProfessionalHelpScreen | Live | R |
| SafetyPlanScreen, SafetyPlanViewScreen, PersistedSafetyPlanViewScreen | Live | R |
| GroundingExerciseScreen | Live | R |
| BreathingExerciseScreen | Live | R |
| Call sheet (Call / Copy number), next-of-kin confirm | Live | C |
| Crisis popups at crisis_screens.dart lines 777, 1115, 1169, 2087 | Live | C |
| QuizSupportSheet | Live | R |

### 7. Community
| Screen | Status | Seen |
|---|---|---|
| CommunityHubScreen | Live | R |
| CommunitySearchScreen | Live | R |
| CreatePostScreen, VisibilitySheet | Live | R |
| PostDetailScreen, CommentsScreen | Live | R |
| ReportSheet | Live | R |
| CreateCommunityGroupScreen | Live | R |
| CommunityGuidelinesScreen | Live | R |
| UserProfileScreen (member profile) | Live | R |
| BlockedUsersScreen (+ unblock dialog) | Live | R |
| CommunityModerationScreen (appeals) | Live | R |
| TopicsScreen, FeaturedPostsScreen, FollowListScreen | Unlinked | R |
| DirectMessagesScreen, MessageRequestsScreen | Unlinked | R |
| ModerationQueueScreen | Unlinked | R |

### 8. Provider and assessments
| Screen | Status | Seen |
|---|---|---|
| ProviderHubScreen, ProviderScreen | Live | R |
| ProviderAccessLogScreen, ProviderResourcesScreen | Live | R |
| ProviderShareConfirmDialog | Live | R |
| QuizSelectionScreen, QuizDetailScreen | Live | R |
| QuizTakingScreen, QuizBackConfirmDialog, QuizRetakeConfirmDialog | Live | R |
| QuizResultScreen, QuizResultDetailScreen | Live | R |
| QuizHistoryScreen | Live | R |
| QuizInvitationScreen, QuizSharedScreen, QuizUsernameScreen | Live | R |
| ClinicalDisclaimerSheet | Live | R |

### 9. Library
| Screen | Status | Seen |
|---|---|---|
| ContentHomeScreen, ContentSearchScreen, CategoryDetailScreen | Live | R |
| ArticleDetailScreen, PublishedArticleLoader | Live | R |
| PublishedArticleBrowser (article library) | Live, hard to find | R |
| SavedArticlesScreen | Live | R |

### 10. Profile, settings, account
| Screen | Status | Seen |
|---|---|---|
| SettingsScreen | Live | R |
| ProfileViewScreen, EditProfileScreen, AvatarPickerSheet | Live | R |
| NotificationPreferencesScreen | Live | R |
| ReminderTimesScreen | Unlinked | R |
| PrivacySettingsScreen, PrivacyRequestsScreen | Live | R |
| AppearanceSettingsScreen, AccessibilitySettingsScreen | Live | R |
| LanguageSettingsScreen | Live | R |
| DigitalWellbeingScreen | Live | R |
| ChangePasswordScreen, EmailSettingsScreen | Live | R |
| ActiveSessionsScreen, ConnectedAppsScreen | Live | R |
| DataExportScreen, DataExportStatusScreen, DownloadMyDataScreen | Live, 3 identical screens | R |
| AccountDeletionScreen | Live | R |

### 11. Plans, legal, help
| Screen | Status | Seen |
|---|---|---|
| SubscriptionScreen, CancelSubscriptionScreen, StudentVerificationScreen | Live | R |
| BillingHistoryScreen | Unlinked | R |
| LegalHubScreen, TermsPoliciesScreen, AboutScreen | Live | R |
| HelpCenterScreen, HelpSupportScreen | Live (same content twice) | R |
| SupportInboxScreen, SupportConversationScreen | Live | R / C |
| FeedbackScreen, ReportProblemScreen | Live | R |
| ReferralScreen | Live | R |

### 12. Assistant chat (not reachable)
AssistantScreen, ChatSettingsScreen, ConversationHistoryScreen, PastConversationScreen, DeleteConversationDialog. `/assistant` redirects to Provider. **Dead.** Their UI problems are not listed because users cannot see them.

---

## PART 2. Problems and solutions, by area

### A. Crisis and safety (fix first)

**A1 [P0] No emergency or helpline number anywhere.**
Crisis hub, overlay and quiz support sheet only offer "Contact next of kin". Support Inbox says "use emergency resources", the plan promises "Emergency resources", yet none exist.
Fix: add a country-based emergency block (local emergency number and a crisis line), shown on the crisis hub, overlay, quiz support sheet and safety plan. The app already collects "Country of residence" at sign-up (`ResidenceCountryField`), so use it, with a safe fallback list for unknown country. Needs your country list.

**A2 [P0] Next of kin is the only action, and the setup form shows if none is saved.**
Fix: when no contact is saved, show the emergency numbers first and the "Add next of kin" form second. Keep "does not dispatch emergency assistance" wording.

**A3 [P0] Risk-word detector misses real cases.** `crisis_detector.dart` returns "none" when a "negative context" word is present ("studying", "researching", "used to be"), before checking the serious phrases. Curly apostrophe (’) is not normalised, so "I can’t go on" may not match. 4-hour cooldown per surface.
Fix: check the serious phrases first, never cancel them with context words. Normalise ’ to '. Shorten the cooldown, and never put a cooldown on the highest tier. Add tests for each case.

**A4 [P0] The check only runs on journal and mood check-in.** Community posts, comments and provider messages are not checked in the app.
Fix: run the same check before posting or sending, and show the support sheet (not a block) with the option to continue.

**A5 [P1] Crisis button disappears** on the Provider tab and when the keyboard is open (`main_screen.dart:98`). The orange heart has no label, and its meaning is hidden behind long-press **[Likely]**.
Fix: keep a labelled "Need help now?" entry on every screen, including with the keyboard open (place it in the top bar on Provider and compose screens).

**A6 [P1] Find Professional Help is non-functional and US-only.** The search box has no controller; "Search providers" only focuses it. Links are psychologytoday.com/us and findtreatment.gov.
Fix: make it a country-aware list of directories or hide the search until it works.

**A7 [P1] "Contact next of kin / Immediate help"** on Professional Help promises help the app cannot give.
Fix: change the subtitle to "Reach someone you trust". Same wording as the hub.

**A8 [P1] Quiz support sheet** (after worrying answers) has only "Contact next of kin" and "I'm okay right now". No numbers, no grounding, no close icon.
Fix: add emergency numbers, "Try a grounding exercise", and a close icon.

**A9 [P2] Crisis hub header** has both a back arrow and a "Close" word that looks like a title.
Fix: one control only: an X on the right.

**A10 [P2] Grounding heading** reads "things you can see" with the big 5 below, so the sentence is cut off.
Fix: heading "Name 5 things you can see". Keep the big number.

**A11 [P2] Crisis colours.** Overlay uses a yellow heart; hub uses orange; follow-up screen yellow; white text on orange is 3.33:1.
Fix: one calm style for all crisis screens (blue or soft teal heart, dark text on a lighter orange or a darker orange).

**A12 [P2] Follow-up "Continue"** is disabled white-on-light-grey in light mode (unreadable) and looks enabled in dark mode.
Fix: use the shared disabled style (see H3). Also pre-select nothing, but explain "Pick one to continue".

**A13 [P2] Safety plan** uses orange "Continue" and a checkbox list, while the rest of the app uses blue radio-style rows. "Save and finish later" is low contrast.
Fix: use the shared button and checkbox styles.

**A14 [P1] Provider chat has no "not for emergencies" or reply-time note.**
Fix: a one-line note at the top of the Provider hub and chat, with a link to the emergency block.

### B. Account, privacy and data

**B1 [P0] Delete Account does nothing.** `account_deletion_screen.dart` shows "Account deleted." with no server call. Help Center points here. A real path exists in Privacy requests.
Fix: make this screen create the deletion request (reuse the Privacy requests call), ask for password, show "Request received, we will confirm by email, you will be signed out when done". Until then hide the red row.

**B2 [P1] Delete My Account button** is bright white in dark mode and looks enabled before typing DELETE. Title is orange but the helper button "Export My Data" is blue and bigger than the delete button, so the main visual action is not the one the user needs.
Fix: red outlined delete button, disabled style until DELETE typed; keep Export as secondary.

**B3 [P1] Three identical export screens** (DataExport, DataExportStatus, DownloadMyData): "Export your saved data / Create and share JSON".
Fix: one screen with states: ready, creating, done. Add a note that the file is unencrypted and goes to the share sheet the user chooses.

**B4 [P2] Change Password** has no show/hide toggle (sign-up has one) and shows "Weak" under an empty field.
Fix: add the same eye toggle, show strength only after typing, add "forgot your current password?" link.

**B5 [P2] Privacy screen:** "Privacy requests" is a tiny grey caption with an icon above "Provider access" and does not look tappable. Marketing toggle is faded as if disabled.
Fix: make it a normal row ("Privacy requests: export, correct, delete") at the top with a chevron. Use normal colour for the marketing switch.

**B6 [P2] Privacy requests** page shows an error box ("Could not load...") above the form, so the form looks unusable; "Submit privacy request" and "Previous/Next page" look the same when disabled.
Fix: inline error with Retry, form stays usable, standard disabled style.

**B7 [P2] Edit Profile** has "Save" at the top and "Save Changes" at the bottom. Email field says "Contact support to change" with no link.
Fix: keep one Save (bottom, sticky). Make "Contact support" tappable. Warn on leaving with unsaved changes.

**B8 [P2] Names clash:** Settings row "Active Sessions" opens "Your devices"; "Email" opens "Email verification"; "Sign-in protection" opens a near-empty page ("Request unavailable / Retry loading / Back to settings").
Fix: match row and page titles. Show a plain explanation when unavailable.

**B9 [P3] Avatar picker** says "24 Open Peeps avatars" (internal source note).
Fix: "Choose an avatar". Credit the artist on About.

### C. Home and navigation

**C1 [P1] Floating buttons cover content.** The orange heart and blue "Actions" pill float on top of Home cards, and over the bottom row of every tab.
Fix: remove the Actions pill (the same four actions are on Home and tabs) or move it into the app bar; reserve bottom padding so content never sits under buttons.

**C2 [P2] Tab choice.** Tabs are Home, Activity, Provider, Community, Settings. Journal, the core feature, is not a tab, while Settings is.
Fix: Home, Journal, Insights, Community, Profile; move Provider into Profile or Home. Needs your decision (product).

**C3 [P2] Mood grid order** is angry, sad, good, upset, spectacular, happy: no good-to-bad order.
Fix: order by feeling (e.g. spectacular, happy, good / upset, sad, angry) or use two clear rows.

**C4 [P2] Home is long** (mood grid, reminder, rhythm, reset, "A little more you-time", footer).
Fix: first screen = greeting with name, check-in card, one suggestion. Move the rest below the fold or to Insights.

**C5 [P3] "Welcome" header** shows no name. Fix: "Good evening, Name".

**C6 [P3] Tiny meta labels** on cards ("General encouragement", "A REMINDER FOR TODAY") add noise. Fix: remove the small labels.

**C7 [P2] Affirmation fallback** "You're doing great. Small steps count." shows to everyone including someone who just logged a very low mood **[Likely]**.
Fix: choose the message from the last mood (neutral wording after low moods).

**C8 [P2] Feature tour** and permission sheets appear on first launch back to back **[Guessing]**. Fix: space them out; ask for notifications after the first check-in.

### D. Mood check-in, history, trends

**D1 [P1] Scale changes.** Check-in and history use 0-10 ("8/10"), Activity shows "3.3 / 5" (the code halves the number), Insights shows "6.1 Avg mood", Monthly report "5.4 avg intensity" with no unit.
Fix: one scale everywhere (0-10, or convert at save). Label the unit on every chart and card.

**D2 [P1] "Avg mood" is really intensity.** Very angry at 9 counts as "high mood".
Fix: store and chart "how good/bad" (valence) separately from "how strong" (intensity). Until then call it "Average intensity".

**D3 [P2] Five steps to log a mood.**
Fix: step 1 feeling, step 2 (optional) details. Allow saving after step 1.

**D4 [P2] Success screen** buttons "Back to Home / Log another / See past entries" are three different styles; "Entry saved" has a tiny tick.
Fix: one primary, one text link. Show the streak change if relevant.

**D5 [P2] History rows** mix "Today, 6:30 PM" and "12/15/2026, 6:30 PM"; mood icon missing on half the rows in the render (images still loading) **[Likely]**.
Fix: relative dates (Today, Yesterday, Mon 14 Dec) and a consistent icon placeholder.

**D6 [P2] Monthly report** shows "5.4 avg intensity", "3.9 avg sleep (1-5)", "14-day longest streak" as unstyled lines; "Top triggers" is plain text.
Fix: stat tiles; link triggers to the Triggers screen.

**D7 [P3] "Share monthly summary / Copy monthly summary"** have no privacy note.
Fix: add "This leaves the app. Share only with people you trust."

### E. Journal

**E1 [P2] Empty white bar above "Your Journal"** (filter icon only) and a different heading style from other tabs.
Fix: put the title and search/filter icons in one app bar.

**E2 [P2] Entry cards** truncate with "…" and the ⋯ menu is tiny; no mood chip or tags visible.
Fix: show date, mood dot and tags; larger menu target (48 px).

**E3 [P2] Editor.** "Done" at the top-right does not say whether it saves. "No draft yet" and "0 words" are faint. "Add tag" is a small outlined button.
Fix: autosave indicator ("Saved"), "Done" becomes "Save". Show word count only when typing.

**E4 [P2] Voice sheet** asks "Use your microphone?" as a blue card (not a button), "Continue" is a small centred pill, "5 minute limit" is faint grey.
Fix: one large "Allow microphone and start" button; show the limit near the timer in normal text colour.

**E5 [P2] Search** screen has two text styles for chips (#tags bold, searches plain) and no results state seen **[Guessing]**.
Fix: one chip style, add "No results" with a suggestion.

**E6 [P3] Guided prompts** use blue "Use →" links of different sizes; "Write your own prompt" looks disabled.
Fix: whole card tappable, one style.

### F. Insights and activity

**F1 [P2] Charts** use dashed grey for "previous period", thin lines, tiny axis text (10-11 px).
Fix: min 12 px labels, darker previous-period line, direct value labels on last point. Keep "Read as table".

**F2 [P2] Two insight designs.** `InsightsHomeScreen` (live) vs old `InsightsScreen` (dead, made-up numbers). "Most logged mood: good" is lowercase.
Fix: delete the old one, capitalise labels.

**F3 [P2] Activity screen is very long** (average, chart, rhythm, journal streak, causes).
Fix: collapse into three sections with "See all".

**F4 [P3] Streak language.** "14 day streak" with a flame can cause guilt. The app already says breaks never remove milestones, which is good.
Fix: keep that note visible on Streak detail and Achievements, not only inside a card.

**F5 [P2] Sleep & Mood** (unlinked): x-axis labels collapse into "345".
Fix: show real dates, or link the screen and fix the axis.

**F6 [P2] Streak detail** error text "We could not check your streak..." is fine but "Try again" is a grey icon button.
Fix: standard blue text button.

### G. Community

**G1 [P2] Hub:** topic names look like links, "Read post" duplicates the card tap, filter chips are cut off on the right, bell icon is green while other icons are blue.
Fix: topic as a plain tag, remove "Read post", add a fade at the chip row edge, one icon colour.

**G2 [P1] Comment box avatar always shows "S"** (hard-coded in `post_detail_screen.dart:437`).
Fix: use the user's initial or avatar.

**G3 [P2] Post detail** shows "No comments yet" and also "View all comments".
Fix: hide the link when there are zero comments. Comments page repeats "Comments (0)" under the title "Comments": remove one.

**G4 [P2] Create post:** character count shows twice ("0/500" under the box and "0 / 500" at the bottom). Guidelines box is yellow text on pale yellow, about 1.6:1 (unreadable). "Add image" has no size or privacy note.
Fix: one counter; dark text with a yellow icon/border; short note about faces and personal data in images.

**G5 [P2] Visibility sheet** shows "Followers only: Demo visibility only." in the real list **[Likely]** (demo flag).
Fix: hide unsupported options; keep the moderators-can-identify note (good).

**G6 [P2] Report sheet:** "Submit report" is grey and looks like plain text; "Cancel" is the same weight.
Fix: filled button when a reason is selected; explain what happens next ("Moderators review it. You will not see the result").

**G7 [P2] Create group:** no privacy (public/private), rules or moderation notice.
Fix: add a privacy choice and a link to the guidelines.

**G8 [P3] Guidelines screen** repeats the title in the bar and as a big heading, and the typo "sell, promote, recruit, or recruit for anything" is in the rules.
Fix: remove the duplicated word; one heading.

**G9 [P2] Unlinked screens** (Topics, Featured posts, Follow list, Messages, Message requests) are not reachable.
Fix: either link them (Topics and Featured from Hub) or remove them. Messages should stay off until safety rules exist.

**G10 [P2] Moderation queue** (unlinked) tells patients "The patient app does not provide a moderation queue".
Fix: delete it. **Community moderation** (appeals) shows "Loading moderation status…" with no spinner: add one.

**G11 [P1] Community posts and comments are not risk-checked** (see A4).

### H. App-wide design system

**H1 [P2] Three page backgrounds.** White (crisis, auth, grounding), cream (most), pale blue `#F2F5FB` (About, Legal, Subscription, Billing, Feedback, Report, Export, Privacy, Student, Support, Terms; from `settings_reference_scaffold.dart`).
Fix: one canvas colour for all screens; cards are white on it.

**H2 [P2] Header styles.** 67 screens use the plain AppBar, 11 use the reference scaffold, others use custom headers (centred, left, right-aligned "History", "Insights", "Your streak").
Fix: one `CozyAppBar` (back arrow left, title centred or left everywhere, one action area right).

**H3 [P1] Buttons.** Primary blue, orange (crisis, grounding, dialogs), outlined, text. Disabled buttons are light grey on grey in light mode (unreadable) and white in dark mode (look enabled).
Fix: one `AppButton` with primary, secondary, destructive (red), text; one disabled style with 3:1 contrast and a helper line saying why.

**H4 [P1] Contrast fails** (calculated):
- Blue text on black: 3.67:1; on dark cards 3.13:1 (needs 4.5:1).
- White on orange `#F25C05`: 3.33:1.
- Grey `#737373` on cream: 4.46:1.
- Light grey `#A3A3A3` on white: 2.52:1 (timestamps, "Made with care", hints).
- Yellow `#F2CB05` text on white: 1.58:1.
- Green `#00BC4C` on cream: 2.38:1 (the accent text).
Fix: raise link blue in dark to about `#5B9BFF`; darken orange to about `#D44A00` for white text; use `#595959` for secondary text on light; never use yellow or green for text.

**H5 [P2] Error and empty states** use at least five styles: red-orange text top-left, grey centre text, boxed card, cloud icon, plain "Request unavailable". Many are top-anchored with a huge empty screen below (Connected apps, Blocked users, Access log, Provider resources).
Fix: one `StateMessage` (icon, one-line reason, retry button, centred), friendly wording, no "Request unavailable".

**H6 [P2] Four date formats:** 12/16/2026, 12-10, Dec 16, 10 Dec–16 Dec 2026. Fix: one formatter that follows the phone's locale.

**H7 [P2] Disabled and "unavailable" features shown as live:** Language (English only), Connected Apps, Rate Cozy Health, Digital Wellbeing, Haptic Feedback.
Fix: hide until they work (see I1-I4).

**H8 [P3] Tap targets under 44 px:** ⋯ menus, small underlined links ("Forgot password?", "Create an account", "Log In"), tiny text buttons in cards.
Fix: 48 px minimum touch area.

**H9 [P2] Accent colour** applies to the theme but 12 places hardcode the default blue, so changing accent gives a half-changed app **[Likely]**.
Fix: replace `AppColors.primary` with the theme primary. Keep the existing automatic text colour logic.

**H10 [P3] Text sizes** of 10-12 px are common (captions, chart axes, labels).
Fix: minimum 12 px for body-level information; test at 130% and 200% text size.

### I. Settings and plans

**I1 [P1] Haptic Feedback switch does nothing.** The value is saved but `AppHaptics` never reads it. Fix: check the setting before each haptic, or remove the switch.

**I2 [P1] Digital Wellbeing** saves "limits" and "usage summary" with no effect (the screen itself says "not active"). Fix: hide it until it works.

**I3 [P2] Dead rows:** Language (one choice), Connected Apps (says not available), Rate Cozy Health ("not available"). Fix: remove.

**I4 [P2] Wrong destinations:** "Subscription" opens the cancel screen; "Cozy Packages" opens plans with purchasing off; "Cozy Challenges" sits under Subscription.
Fix: one "Plan" row; move Challenges to Home/Achievements.

**I5 [P2] Settings is long** (about 20 rows plus Safety, Account, Data) with Delete Account in orange at the bottom.
Fix: group into Profile, Reminders, Privacy and data, Safety, Help, About; keep "Next of kin" first.

**I6 [P2] Subscription screen:** Premium details are shown, Standard/Student rows use square icons and are collapsed, prices were not visible in the render (store unavailable), the notice "Store purchases are currently unavailable" sits inside the Premium card. The Student plan is "for students in Nigeria" with no other country shown.
Fix: show prices first, one plan per card, put the unavailable notice at the top; decide how Student appears outside Nigeria.

**I7 [P2] Cancel Subscription** screen says "Manage renewal and cancellation in the store" then shows "Could not load your subscription". Fix: always show the two store steps for iOS/Android even if the call fails.

**I8 [P2] Reminder times** (unlinked) wraps the days: "S" goes to a second line. Fix: 7 equal chips in one row, and link it from Notifications.

**I9 [P3] Accessibility screen:** the text-size slider has only "A" and "A". Fix: show the current size as a percent and live preview.

**I10 [P3] Appearance:** Theme list uses a tick only for the selected row, accent names are not visible. Fix: show names under swatches, add a "Reset" option.

**I11 [P2] Feedback / Report a problem:** both say "Screenshot attachments are not available yet" and the Submit button is greyed from the start. Fix: remove the sentence, enable Submit when text exists, and say how long a reply takes.

**I12 [P2] Help Center and Help & Support** are the same content twice, with a "Help center" sub-heading under "Help & Support". Questions are long and the FAQ about deleting an account points to the non-working screen. Fix: one screen, short questions, fix the delete link (B1).

**I13 [P3] Student verification:** "Team@cozyhealth.org" is not tappable. Fix: make it a mail link.

### J. Assessments and provider

**J1 [P1] Quiz results** show "3 / Minimal" without the scale range or meaning, then up to 8 stacked actions (Share with friend, Invite with link, Share with provider, Link a provider, Export PDF, Manage sharing, Delete result, Done, Retake), several disabled.
Fix: result card with score, range ("0-27"), plain meaning, "What this means / what next". One primary "Done"; the rest under a "Share and manage" menu.

**J2 [P1] Jargon:** "Legacy result · not verified", "Connect to validate and share this result", "waiting for server validation".
Fix: plain wording ("Saved on this phone only", "Link a provider to share").

**J3 [P2] Quiz history** shows only the type and a bare number "3". Fix: date, name, score, severity word.

**J4 [P2] Quiz selection** has two unlabelled icons in the top bar. Fix: add labels or a menu.

**J5 [P2] Provider screen** shows the full invite form even when loading failed, with copy "Something needs another look. Request unavailable." Fix: show the error and retry only, then the form.

**J6 [P2] Provider sharing toggles** are off by default (good). Fix: also show what each toggle shares in one line, and a "Revoke all" button.

**J7 [P3] Leave-assessment and retake dialogs** use orange "Leave" and a sheet, inconsistent. Fix: use the destructive button style and one dialog pattern.

### K. Library

**K1 [P2] Content home:** every card says "FEATURED", uses the same illustration, and titles are cut ("...Depr…").
Fix: only feature 1-2 items, different images or none, allow two-line titles.

**K2 [P2] Article library** (`PublishedArticleBrowser`) has no link from Home or the tabs; only Profile → Saved articles.
Fix: add "Library" to Home and a search entry point. Show the real error cause ("Could not load published articles. Please retry.") with a normal Retry button.

**K3 [P3] Article detail** has share and bookmark icons without labels. Fix: add tooltips and semantics labels.

### L. Welcome, sign-in and sign-up

**L1 [P2] Welcome:** illustration box starts as an empty peach block until the image loads **[Likely]**. Fix: precache the image or use a built-in illustration.
**L2 [P2] Login:** "Stay logged in" is ticked by default (`_stayLoggedIn = true`) on a mental-health app that may be used on a shared phone. Fix: default to off, or ask after login.
**L3 [P2] Login and sign-up:** Apple and Google buttons are small round icons with no text. Fix: full-width "Continue with Apple / Google".
**L4 [P2] Sign-up:** "Create Account" stays grey until everything is valid with no hint of what is missing. Terms and Privacy links sit on a separate line from the checkbox. Two checkboxes close together (required terms, optional analytics).
Fix: show field hints, validate on tap, inline links in the sentence, a visual gap between required and optional.
**L5 [P3] Onboarding "Next"** is an outlined button; primary actions elsewhere are filled. Fix: filled.
**L6 [P3] Personalization chips** are pale with grey text (low contrast) and the Skip link is tiny. Fix: stronger selected state, 48 px Skip.

### M. Dead code to delete
AssistantScreen and 4 chat screens/dialog, old `InsightsScreen`, `MoodSuccessScreen` ("Welldone Cordelia", hard-coded name), `SignUpFormWidget` (Lorem ipsum terms), ModerationQueueScreen. These can leak wrong text if ever wired in. Delete them, or move them out of `lib`.

---

## PART 3. Proposed fix plan

| Batch | What | Items |
|---|---|---|
| 1 | Safety and data | A3, A4, A5, B1, B2 |
| 2 | Emergency numbers and crisis screens | A1, A2, A6-A14 (needs country list) |
| 3 | Design system: one canvas, one app bar, one button, one state message, contrast, date format | H1-H6, H8-H10 |
| 4 | Wrong numbers and dead controls | D1, D2, I1-I4, G2, G3, G4 |
| 5 | Screen polish | C, E, F, G, J, K, L |
| 6 | Delete dead code, link or remove unlinked screens | M, G9, G10, F5, I8 |

Each batch: focused Flutter tests with `INTERNAL_TEST_BUILD=true`, `flutter analyze`, then update `docs/HANDOFF.md`. You commit.

## PART 4. Not checked

- A real device, iOS fonts, landscape, 200% text size, VoiceOver/TalkBack, keyboard-open layouts.
- Popups not seen visually: app-lock dialog, date and time pickers, sync queue sheet, journal share flow, journal menus and delete confirm, feature tour, check-in steps 2-5, journal entry detail, support conversation.
- The provider/admin dashboard (you removed it from scope).
- Real data states: long names, many entries, errors from the live server.

## Questions for you
1. Which countries are your users in (for emergency numbers)? Sign-up already stores country, and the Student plan mentions Nigeria.
2. Tabs: should Journal replace Settings as a tab (C2)?
3. Should I hide the unfinished features (Digital Wellbeing, haptics, language, connected apps, rate app) or finish them?
