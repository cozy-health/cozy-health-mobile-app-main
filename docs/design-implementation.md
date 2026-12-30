# CozyHealth design implementation audit

## Phase 3 · first open, accounts, legal review and tour

**[Certain]** Stopped before Phase 4. Branch `fix/ui-ux-full-redesign` remains at `1f88fac1235bb122142e08160421d52bb8175dd4` with unstaged local work. Kept authentication, validation rules, API calls, emergency routing, the breathing “Worse” response and both proposed paywalls unchanged. No real account creation or email delivery.

**[Certain]** The [Android gallery](../build/design-check/phase3-revised/index.html) pairs 102 real app captures with 59 design boards in [96 comparisons](../build/design-check/phase3-revised/pairs/). I inspected the captures in both themes and recorded the differences below. This evidence is local and ignored. The phone was Android 15 at 390 × 844 logical pixels. The five tour steps also ran at 360 × 640 and 430 × 932. The first spotlight on the shortest phone shows the top of the two-column check-in so both card actions remain visible. The tour keeps the Phase 2 floating tab bar, crisis heart and icon-only Actions. Android insets, system bars, typography, wrapping, focus state and animation timing account for small visual differences. The board rows remain marked differs.

**[Certain]** The visual pass changed Android launch artwork and its dark disc, onboarding and welcome artwork sizing, form spacing and feedback, code fields, password indicators, reminder and success art, preference checks, legal navigation and tour layout. Onboarding tracks page drag and skips animated page changes under Reduce Motion. These screens use the app’s Outfit theme. The keyboard captures show the editable fields and scrolled actions for account creation, login, email code and reset. Long forms require scrolling. The remaining screens have no editable fields.

**[Certain]** A temporary local entry point launched the real app and supplied sample data and local responses for protected, error and recovery states. The preferences example selects Stress and School. The Home tour uses a guest who skipped preferences. A temporary reminder start flag was removed before the regular build. Some cold emulator launches showed the saved-information recovery screen. I used a fresh sample session on the dedicated emulator, restored its prior synthetic files, installed the regular development build and shut the emulator down. No changes to startup guards. Live authentication, delivery, notification permission, consent submission and billing were not exercised.

**[Certain]** [Regular development Android debug build](../build/design-check/rregular.log) passed. [119 focused Flutter tests](../build/design-check/rsingle.log) passed before the last visual adjustments. [Final analysis](../build/design-check/ranalyze.log) reported no issues and [all 74 affected tests](../build/design-check/rfinaltests.log) passed on rerun. Tests used `INTERNAL_TEST_BUILD=true`. No iOS build, profile frame measurement, iPad simulator, physical iPhone, iPad or Android phone acceptance. The full size matrix was not run on each screen.

**[Certain]** Graphify reported 566 files and fingerprint `f698a864f5f2` fresh before and after this pass. Its configured mobile index covers the sibling checkout. A graph refresh for this worktree remains unavailable. I checked the actual sources, routes, form controls, legal flow and tour targets directly. Under the app-only edit rule this audit is the handoff. Await owner direction.

## Phase 2 · five tabs and revised notices

**[Certain]** Local, uncommitted work on fix/ui-ux-full-redesign, starting from clean 6556097ae8b59335814694cc325902ea64483aa5. The Phase 1 notes below describe the previous baseline. The emergency number, post-breathing Worse response and both proposed paywalls retain existing behavior. No API, authentication, persistence, release or configuration changes. Stop here pending owner go for Phase 3.

### Latest Phase 2 pass · floating controls and Outfit

**[Certain]** [Latest Home and Journal comparisons](../build/design-check/phase2/controls-font/index.html) supersede the earlier gallery for these two tabs. The Android 15 emulator ran the real development app as Guest with sample data. The earlier gallery remains a record of the other tabs before the latest shell change.

**[Certain]** The 48 logical pixel heart and the icon-only Actions button float over the scrollable content. Scrolling down hides Actions until scrolling up, without moving the heart. The tab lists reserve space at the end for both controls. A link or text can pass underneath either control mid-scroll, as requested. The inline Journal Edit button leaves room on the right. No crisis route or phone number changed.

**[Certain]** Journal preview, detail, editor and hint text now use the app’s Outfit theme. The list had created a new default text style without its font family. The editor requested the literal family name instead of using the loaded theme style. A source search also found a literal Outfit request on the mood success screen and an explicit iOS system font on subscriptions. These are outside this two-fix pass. No runtime font claim is made for those two screens.

**[Certain]** [31 focused widget tests](../build/design-check/jtabs.log) passed, including rendered font families, gesture direction, fixed heart position and tab geometry. The additional [caller checks](../build/design-check/jfocus.log) passed 53 cases and found three Home assertions that still looked for Actions immediately after scrolling down. The [corrected Home suite](../build/design-check/jhome.log) passed all five cases after checking disappearance and return. [Flutter analysis](../build/design-check/janalyze.log) and the [regular debug build](../build/design-check/jregular.log) passed. I inspected the 22 Android screenshots in the four new comparisons, restored the regular development APK, and closed the emulator. No physical-device or iOS run.

### Earlier Phase 2 review

**[Certain]** [Android comparisons](../build/design-check/phase2/index.html) pair the supplied light and dark boards with real app routes on an Android 15 API 35 Pixel 6 emulator at 390 × 844. The gallery and PNGs are local ignored build output. Guest with COZY_DEMO provided moods, posts and journals. The screenshot build used temporary in-memory Provider messages and three sample Activity articles. The live article request did not populate during the initial capture. No provider was contacted. The Saved example follows an edit to a sample journal entry. All 14 comparisons were opened and visually checked, including the scroll and dismissal frames. The regular development APK was reinstalled and the emulator shut down.

### Phase 2 correction review

**[Certain]** The latest notice direction takes precedence over PopToasts. The shared overlay sits 12 logical pixels below the safe top, has no X, expires after three seconds and accepts a vertical swipe. Saved uses a green tick. The pending-sync variant keeps the amber tick and distinct wording. Errors, warnings and informational notices keep their respective icons and actions. The clipboard, sharing failure and account deletion notices now use this same overlay.

**[Certain]** In the earlier build, the two shortcuts occupied their own row outside the scrolling viewport. The bar reserves both hit targets while Actions collapses to its icon on scroll. The chat hides the entire bar. The rhythm card shows the latest daily category, using Good artwork for the old calm, okay and neutral labels, and Upset for anxious. Original mood labels remain available to screen readers. No records were changed.

**[Certain]** [Flutter analysis](../build/design-check/endanalyze.log) passed. The [focused tests](../build/design-check/endfocus.log) passed 99 checks and the [layout tests](../build/design-check/endtabs.log) passed 32. The initial broader run found three obsolete X-button lookups, corrected to exercise Cancel. The [Home rerun](../build/design-check/rerunhome.log) passed. The five tabs were mounted at 360 × 640, 390 × 844, 430 × 932, 768 × 1024 and 1024 × 768 in both themes at 100% and 200% text. Tests simulated these dimensions. The [regular Android debug build](../build/design-check/regular-final.log) and Flutter tests used INTERNAL_TEST_BUILD=true. The final Home accent adjustment passed [Dart analysis](../build/design-check/last-home-analysis.log) and [49 focused tests](../build/design-check/last-home-tests.log). These runs overlap, so their counts should not be added.

### Visible differences from the boards

**[Certain]** The following notes cover light and dark. The gallery links full-page boards to individual Android viewports and scroll positions. This is a visual review at 390 × 844. It does not establish pixel equality or cover every data state.

- **Shared shell.** Android status and gesture insets reduce the space visible at once. The earlier gallery showed the controls side by side. The new Home and Journal comparisons show the superseding stacked, icon-only design. Bottom bar shadow, border, icons and spacing differ. The rounded selection follows SetHome1. The active notification bell is blue with a dot. Main titles follow the 26 px semibold specification, but small labels and buttons have different tracking and padding. The mockups show simpler bell outlines on most tabs. Android text rendering, card outlines and corner radii vary from the HTML.
- **Home.** The guest icon, Guest name and account footer replace the named profile. Mood tiles have more visible outlines. The affirmation and breathing copy wraps and spaces differently. The dates, order of mood faces and capsule colours reflect the demo week. The flame glyph and today border differ slightly. The breathing link uses lighter ink in dark mode. The journal and well-being cards use the matching art but retain action labels instead of chevrons, with taller cards and different line wraps.
- **Activity.** The captured date range, average and chart points use sample history. The chart has different guide lines, tick labels and legend spacing. The dark chart uses darker blue strokes and hollow markers. The average and comparison text are smaller or lighter. View data remains available and adds height. The Journal illustration fills more of its tile. Causes use title case. Recommendations have repeated fallback artwork, different separators and a left-aligned view-all action with a leading arrow instead of the centred trailing arrow.
- **Provider.** The written brief removes the mockup tabs inside chat. Back and send remain available. The overflow icon lacks the circular outline. The name, initials, message avatars, bubble widths and timestamps differ in size or weight. The warning has the same text and line count with different shield, help arrow, tint and horizontal padding. The dark Help link and shield use a deeper blue. The initials background is also darker and the outgoing bubble uses stronger blue. The composer is narrower, with different attachment and microphone surrounds and a muted hint.
- **Community.** The search and composer icons, padding, tab and topic widths differ. The topic strip scrolls. Sample times omit “ago”. Anonymous uses a person icon. The other avatars, topic pills, overflow dots, reaction controls and post line breaks differ. The sample feed continues past the six board posts. A sliver of the Sleep chip is visible at the right edge on the phone. The privacy footer includes extra reporting guidance below the captured frames.
- **Journal.** The new-entry control, plus sign, filter row and spacing differ. An additional filter icon is available. Dates use the sample week. The top-right menu has a larger visible glyph and touch area. Card borders, line wrapping and bottom whitespace differ.
- **Quick actions.** Contact next of kin is the extra fifth action. This increases sheet height. The drag handle, scrim, padding and blue Cancel label differ.
- **Saved.** One notice appears during the journal save, over the editor or detail view depending on transition timing. The board presents several examples together on an otherwise empty background. Light shows the editor and dark shows the detail view. The top position is intentional. The label appears lighter and smaller than the board example and the Android surface has a shadow and border.

**[Certain]** Graphify mobile status before and after edits reported FRESH for 566 files at f698a864f5f2 in the configured sibling checkout. Its MainScreen result was cross-checked against the actual shell and tab sources. The launcher cannot refresh this separate worktree. Direct inspection, diff and focused tests cover this dirty tree pending a scoped refresh. This handoff stays inside the authorized app checkout.

**[Certain]** Acceptance is open for live data, complete state coverage, physical iPhone and Android keyboard, gestures and haptics, iPad rotation, and profile frame timing. The rows below retain differs for the remaining visual or verification gaps.

## Phase 1 · shared UI only

**[Certain]** Local edits on fix/ui-ux-full-redesign from c980ce2e4eee9e59dda9ebacfa9cc887a993abea. No commit, push, configuration, backend, authentication or plan change. The next phase requires owner go. Earlier findings below are dated baseline observations. No complete screen is marked done.

| Shared part | Source | Phase 1 evidence and limits |
|---|---|---|
| Canvas, header and type | [Theme](../lib/core/theme/app_theme.dart), [tokens](../lib/core/theme/wellness_tokens.dart), [colors](../lib/core/theme/app_colors.dart) | Standard light/dark backgrounds #F9F8F3 and #0C0E0E, 26 px AppBar title. Custom headers need screen-specific review. |
| Touch and buttons | [Pressable](../lib/core/widgets/app_pressable.dart), [button](../lib/core/widgets/app_button.dart), [action](../lib/core/widgets/wellness_panel.dart) | 0.97 scale over 100 ms, Android ink, 60 px standard primary minimum and 18 px corners. Compact and secondary controls retain their own sizes. |
| Tab roots | [Shell](../lib/features/home/presentation/screens/main_screen.dart), [bar](../lib/core/widgets/bottom_navigation_bar.dart) | Board SVGs, 64 px selection, one rounded highlight, 220 ms. The shell uses the floating path at all widths. The legacy standalone variants remain for their existing callers and tests. |
| Active chat | [Provider](../lib/features/settings/presentation/screens/provider_hub_screen.dart) | Connected thread signals the shell to hide tabs. Back goes to the previous tab. Offline fixture verifies the callback. |
| Sheets and confirmations | [Wellness sheet](../lib/core/widgets/wellness_sheet.dart) | 28 px sheet corners, 20 px heading, native route animation and reduced-motion fallback. Keep the tested close control. |
| Haptics and motion | [Haptics](../lib/core/utils/haptics.dart), [notice](../lib/core/widgets/app_snackbar.dart), [arrival](../lib/core/widgets/motion_widgets.dart) | Light tab feedback, saved notice success and destructive confirmation warning. Indexed arrivals stagger the first six. Individual screen adoption belongs to later phases. |

**[Certain]** Flutter analysis passed. The final focused run passed 128 tests. The expanded shared file also passed Dart analysis. Flutter tests and Android debug builds used COZY_ENVIRONMENT=development and INTERNAL_TEST_BUILD=true. [Shared tests](../test/core/widgets/shared_design_test.dart) exercise both themes, 360×640, 390×844, 430×932, 768×1024 and 1024×768, normal and 200% text, keyboard insets, motion and iOS sheet behavior. [Provider tests](../test/features/settings/provider_hub_test.dart) exercise the chat callback. Widget dimensions are simulated.

**[Certain]** Graphify mobile status returned FRESH for 566 files at f698a864f5f2, the configured sibling checkout. AppRouter, CustomBottomNavigationBar and WellnessSheet queries are background evidence only. The launcher has no target for this dirty worktree. Direct Dart source, diff and tests supplied the verification. Refresh remains pending for a launcher targeting this worktree. The app-only instruction keeps this handoff here.

### Android evidence and remaining checks

**[Certain]** Android 15, API 35, x86_64 Pixel 6 emulator, 390 × 844 logical pixels. The [side-by-side gallery](../build/design-check/phase1/index.html) contains 22 comparisons and links to original screenshots. The [overview](../build/design-check/phase1/overview.png) and individual comparisons live in ignored build output. The normal app reached Intro 1 in both themes. All other screenshots use the same production widgets in an isolated preview APK with sample data, a local Outfit test font and an offline provider fixture. The preview was removed and the development app reinstalled. No live account, provider or payment was used.

| Comparison | Light | Dark | Evidence |
|---|---|---|---|
| App launch | [Light](../build/design-check/phase1/pair-lightIntro1app.png) | [Dark](../build/design-check/phase1/pair-darkIntro1app.png) | App entry point. Intro case and vertical placement belong to Phase 3. |
| Tabs | [Light](../build/design-check/phase1/pair-lightSetHome1tabs.png) | [Dark](../build/design-check/phase1/pair-darkSetHome1tabs.png) | Five selections. After inspection the unselected slots share available width equally wherever labels fit. |
| Header | [Light](../build/design-check/phase1/pair-lightInHistoryHome.png) | [Dark](../build/design-check/phase1/pair-darkInHistoryHome.png) | AppBar title and back control. The gallery uses different trailing controls. |
| Primary button | [Light](../build/design-check/phase1/pair-lightOnLoginHome.png) | [Dark](../build/design-check/phase1/pair-darkOnLoginHome.png) | Compare Log in only. |
| Shared action | [Light](../build/design-check/phase1/pair-lightMoodStep5Home.png) | [Dark](../build/design-check/phase1/pair-darkMoodStep5Home.png) | Compare Save entry only. |
| Sheet | [Light](../build/design-check/phase1/pair-lightPopActionssheet.png) | [Dark](../build/design-check/phase1/pair-darkPopActionssheet.png) | Row padding reduced after comparison. The close icon remains because the existing compact sheet test explicitly disallows Cancel. |
| Confirmation | [Light](../build/design-check/phase1/pair-lightJrDeletedialog.png) | [Dark](../build/design-check/phase1/pair-darkJrDeletedialog.png) | Confirmation limited to 310 px after comparison. |
| Save | [Light](../build/design-check/phase1/pair-lightPopToastssaved.png) | [Dark](../build/design-check/phase1/pair-darkPopToastssaved.png) | Existing inverse notice remains different from the board. Notice styling belongs to Phase 7. |
| Press | [Light](../build/design-check/phase1/pair-lightMotionMorepressed.png) | [Dark](../build/design-check/phase1/pair-darkMotionMorepressed.png) | Held Android press. PROMPT.md specifies 0.97, taking precedence over the motion board note. |
| Arrival | [Light](../build/design-check/phase1/pair-lightMotionMorearrival.png) | [Dark](../build/design-check/phase1/pair-darkMotionMorearrival.png) | Preview slowed for a still. No profile frame-time claim. |
| Chat | [Light](../build/design-check/phase1/pair-lightPvOfflinechat.png) | [Dark](../build/design-check/phase1/pair-darkPvOfflinechat.png) | Standalone offline provider preview. The new back control is present. Full signed-in shell navigation remains unverified. |

**[Certain]** No physical Android phone, iPhone or iPad, iOS native build, iOS gesture acceptance, tactile feedback check, or profile-mode frame trace. Check actual provider entry and return with a linked account, phone keyboard, iPad portrait and landscape, real safe areas and platform back gestures. No Phase 2 work started.

## Phase 0 baseline

Design 1798453631-e774 · fix/ui-ux-full-redesign · c980ce2e4eee9e59dda9ebacfa9cc887a993abea

**[Certain] No screen has passed visual acceptance.** Chrome opened all 511 local HTML boards with external requests blocked. This review compares browser text, exported markup and Flutter source. The four PNGs under build/design-check are **mockup references only**. No app screenshots, emulator run, native build, physical-device run or profile trace. Remote fonts and unexported blob artwork limit visual comparison.

- **[Certain]** 289 light entries, 214 dark entries, seven tablet boards and one flow diagram. The board filename is the lookup key under C:/projects/cozyhealth/docs/design-handoff/boards/. Composite rows point to an entry file. Their individual screens are indexed under the phone flows.
- **[Likely]** File links identify the closest owner or caller. **differs** flags a source discrepancy, a shared component mismatch or an unresolved comparison. It does not prove a visible defect. **missing** identifies a missing branch within an otherwise implemented flow. **done** requires the complete runtime evidence in PROMPT.md.
- **[Certain]** Literal comparisons normalize whitespace, apostrophes and case across lib. Text assembled from multiple spans, translations, dates, account data and fixtures can differ. Treat those findings as checks, never instructions to hardcode sample content. A missing theme hex may be produced by blending.
- **[Certain]** NewHome, DkNewHome and TabletAll1–6 take precedence. Use SetHome1 and DkSetHome1 for selection. The historical Now boards are comparison material.

## Held behavior

**[Certain]** Owner held emergency number 112 and behavior outside Nigeria, Worse after breathing, the no-plan check-in save offer and the no-plan journal entry offer. Preserve existing behavior. No auth, API, storage, subscription or configuration edits.

## Shared findings before Phase 1

- **[Certain]** [Main shell](../lib/features/home/presentation/screens/main_screen.dart) selects a rail or top tabs in some layouts. Provider is a shell child. Verify chat suppression separately. [Tab bar](../lib/core/widgets/bottom_navigation_bar.dart) uses 200 ms versus 220 ms easeOutCubic. Target one moving highlight around the filled icon and label.
- **[Certain]** [Press tokens](../lib/core/theme/cozy_colors.dart) use .98 and 90 ms. [AppPressable](../lib/core/widgets/app_pressable.dart) consumes shared tokens. Target .97 and 100 ms with reduced motion respected. [Wellness tokens](../lib/core/theme/wellness_tokens.dart) specify 20 px page padding and a 48 px touch target. The normal light canvas differs by one red channel step from NewHome.
- **[Certain]** [Router](../lib/core/routing/app_router.dart) was checked against Graphify mobile status FRESH, 566 files, f698a864f5f2. Graphify returned only the AppRouter definition. Routes and nested UI were checked from the requested worktree. No indexed edits.
- **[Certain]** flutter analyze --no-pub passed. flutter test --no-pub --dart-define=COZY_ENVIRONMENT=development --dart-define=INTERNAL_TEST_BUILD=true test/core/theme test/features/onboarding/onboarding_flow_test.dart passed 61 tests. Flutter listed only Windows, Chrome and Edge.
- **[Certain]** Acceptance remains open for every row. Capture light and dark Flutter states at 360×640, 390×844, 430×932 and iPad in both orientations, including 200% text, keyboard, safe areas, loading, empty, error and success. Check iPhone swipe-back and sheets, iPad rotation, Android predictive back and edge-to-edge, native prompts, haptics, reduced motion and profile frame timing. Preserve existing widget and golden coverage.

## Phase 0 handoff

**[Certain]** Started with a clean worktree. The audit is the only tracked-scope addition. No commit, push or production action. Stop for owner go before Phase 1. First targets are theme tokens, shared widgets, tabs, headers, buttons, sheets and motion helpers. The workspace handoff outside this checkout was left unchanged under the app-only instruction.


## Light phone

### 1. First open: splash → intro → welcome

| Screen and board | App file | Status | Difference or evidence gap |
|---|---|---|---|
| Motion plan: checks and confirmations (light) · `MotionChecks.dc.html` | [motion_widgets.dart](../lib/core/widgets/motion_widgets.dart) | differs | Phase 1 sets shared press to 0.97 for 100 ms. Success playback and reduced motion need runtime review. |
| 0. Phone launch screens: iPhone and Android · `LaunchIos.dc.html` | [iOS](../ios/Runner/Base.lproj/LaunchScreen.storyboard) / [Android](../android/app/src/main/res/drawable/launch_background.xml) | differs | [Android comparison](../build/design-check/phase3-revised/index.html#Launch). The Android system supplies its own bars and launch timing. Only the Android half of this board was run. |
| 1. Splash · `OnSplash.dc.html` | [startup_icon.dart](../lib/core/widgets/startup_icon.dart) | differs | [Android comparison](../build/design-check/phase3-revised/index.html#OnSplash). Android safe areas and the timing of the animated dots differ. The light capture includes the Flutter debug ribbon. |
| 2. Intro 1 · `Intro1.dc.html` | [onboarding_screen.dart](../lib/features/onboarding/presentation/screens/onboarding_screen.dart) | differs | [Android comparison](../build/design-check/phase3-revised/index.html#Intro1). The illustration and title share a responsive slot. The portrait proportions, marker position and safe-area padding shift slightly. |
| 3. Intro 2 · `Intro2.dc.html` | [onboarding_screen.dart](../lib/features/onboarding/presentation/screens/onboarding_screen.dart) | differs | [Android comparison](../build/design-check/phase3-revised/index.html#Intro2). Artwork and copy match. The gap above the marker and the body line breaks depend on the font and viewport. |
| 4. Intro 3 · `Intro3.dc.html` | [onboarding_screen.dart](../lib/features/onboarding/presentation/screens/onboarding_screen.dart) | differs | [Android comparison](../build/design-check/phase3-revised/index.html#Intro3). The illustration, marker and privacy copy use the shared slide layout. The bottom action sits above the Android gesture area. |
| 5. Welcome · `OnWelcome.dc.html` | [welcome_screen.dart](../lib/features/auth/presentation/screens/welcome_screen.dart) | differs | [Android comparison](../build/design-check/phase3-revised/index.html#OnWelcome). The illustration fills the available space above the actions. Android insets shorten the gap above the art. Separate legal tap targets may wrap at narrow widths. |

### 2. New account → preferences → ready → reminder → plan → Home

| Screen and board | App file | Status | Difference or evidence gap |
|---|---|---|---|
| 1. Create account · `OnCreate.dc.html` | [create_account_screen.dart](../lib/features/auth/presentation/screens/create_account_screen.dart) | differs | [Android comparison](../build/design-check/phase3-revised/index.html#OnCreate). The form scrolls on an 844px screen. The 1180px reference fits more of it. Rule and consent text wrap differently. Google only on this Android build. |
| 2. Preferences · `OnPersonal.dc.html` | [personalization_screen.dart](../lib/features/personalization/presentation/screens/personalization_screen.dart) | differs | [Android comparison](../build/design-check/phase3-revised/index.html#OnPersonal). With Stress and School selected, the app uses Skip without saving. The board says Skip preferences. Android insets affect the progress bar and bottom actions. |
| 3. Account ready · `OnReady.dc.html` | [congratulations_screen.dart](../lib/features/auth/presentation/screens/congratulations_screen.dart) | differs | [Android comparison](../build/design-check/phase3-revised/index.html#OnReady). Board check illustration with the existing single-play entrance. Capture timing, vertical center and heading weight differ slightly. |
| 4. Daily reminder · `OnRemind.dc.html` | [reminder_step.dart](../lib/features/personalization/presentation/widgets/reminder_step.dart) | differs | [Android comparison](../build/design-check/phase3-revised/index.html#OnRemind). Uses the board’s sunrise, sun and moon artwork with the app’s interactive selection states. Android safe areas change the top and bottom margins. |
| 5. Choose a plan · `OnPlans.dc.html` | [plan_chooser.dart](../lib/features/settings/presentation/widgets/plan_chooser.dart) | differs | Source includes “Choose your plan”. No exact Dart literal for “{{ Premium }}”. Check composed or data-driven text. |
| 6. If they skip: no plan · `PayStart.dc.html` | [plan_chooser.dart](../lib/features/settings/presentation/widgets/plan_chooser.dart) | differs | The shared chooser exists. The skip-plan headline “Keep your check-ins and journal going” is absent from Dart literals. |
| Password rules: part met, all met · `CreateRules.dc.html` | [create_account_screen.dart](../lib/features/auth/presentation/screens/create_account_screen.dart) | differs | [Android comparison](../build/design-check/phase3-revised/index.html#CreateRules). The local sample uses a different name, address and password length. The board shows two long forms side by side. The app captures have separate viewports. |
| Motion plan: the rest of the app (light) · `MotionMore.dc.html` | [motion_widgets.dart](../lib/core/widgets/motion_widgets.dart) | differs | Phase 1 sets 220 ms tab selection and an 8 px arrival with 40 ms steps for up to six items. Profile timing remains open. |

### 3. Log in

| Screen and board | App file | Status | Difference or evidence gap |
|---|---|---|---|
| 1. Log in · `OnLogin.dc.html` | [login_screen.dart](../lib/features/auth/presentation/screens/login_screen.dart) | differs | [Android comparison](../build/design-check/phase3-revised/index.html#OnLogin). Google is the available third-party action in this build. The Apple row is absent. No biometric enrollment. Field offsets reflect Android insets. |
| 2. If asked: email code · `OnCode.dc.html` | [signin_protection_screen.dart](../lib/features/auth/presentation/screens/signin_protection_screen.dart) | differs | [Android comparison](../build/design-check/phase3-revised/index.html#OnCode). Queued sample challenge. The countdown is live. Expiry and delivery wrap on separate lines. Focus appears after tapping the code field. |

### 4. Forgot password

| Screen and board | App file | Status | Difference or evidence gap |
|---|---|---|---|
| 1. Email · `OnReset1.dc.html` | [forgot_password_screen.dart](../lib/features/auth/presentation/screens/forgot_password_screen.dart) | differs | [Android comparison](../build/design-check/phase3-revised/index.html#OnReset1). The descriptor and footer have different line spacing. Android touch targets add space around the login link. |
| 2. Code · `OnReset2.dc.html` | [forgot_password_screen.dart](../lib/features/auth/presentation/screens/forgot_password_screen.dart) | differs | [Android comparison](../build/design-check/phase3-revised/index.html#OnReset2). Three sample digits. The fourth cell shows the accent when focused. The keyboard-dismissed capture has no cursor. |
| 3. New password · `OnReset3.dc.html` | [forgot_password_screen.dart](../lib/features/auth/presentation/screens/forgot_password_screen.dart) | differs | [Android comparison](../build/design-check/phase3-revised/index.html#OnReset3). Disabled fill and helper spacing differ. The eye control is a Material icon. The last controls can scroll into view above the keyboard. |
| 4. Done, back to log in · `OnResetDone.dc.html` | [forgot_password_screen.dart](../lib/features/auth/presentation/screens/forgot_password_screen.dart) | differs | [Android comparison](../build/design-check/phase3-revised/index.html#OnResetDone). The board check artwork plays once. Caption wrapping and bottom button clearance differ. |

### 5. Sign-in and sign-up errors

| Screen and board | App file | Status | Difference or evidence gap |
|---|---|---|---|
| Wrong password · `LoginErr.dc.html` | [login_screen.dart](../lib/features/auth/presentation/screens/login_screen.dart) | differs | [Android comparison](../build/design-check/phase3-revised/index.html#LoginErr). Synthetic credentials. The existing wrong-password feedback appears below the field. The Android build lacks the Apple row. |
| Too many attempts · `LoginWait.dc.html` | [login_screen.dart](../lib/features/auth/presentation/screens/login_screen.dart) | differs | [Android comparison](../build/design-check/phase3-revised/index.html#LoginWait). The rate-limit response uses a tinted panel. Android has Google only, with different safe-area and row spacing. |
| No connection · `LoginNet.dc.html` | [login_screen.dart](../lib/features/auth/presentation/screens/login_screen.dart) | differs | [Android comparison](../build/design-check/phase3-revised/index.html#LoginNet). The existing error mapping says Couldn’t log in. Try again. The reference says Couldn’t connect. Try again. The tinted panel is shared with rate limiting. |
| Create account errors · `CreateErr.dc.html` | [create_account_screen.dart](../lib/features/auth/presentation/screens/create_account_screen.dart) | differs | [Android comparison](../build/design-check/phase3-revised/index.html#CreateErr). Synthetic duplicate email feedback. Submission requires matching passwords and consent, so the simultaneous board errors cannot occur through this form. |
| Reset code error · `ResetErr.dc.html` | [forgot_password_screen.dart](../lib/features/auth/presentation/screens/forgot_password_screen.dart) | differs | [Android comparison](../build/design-check/phase3-revised/index.html#ResetErr). Incomplete sample code. The error appears below the neutral boxes. Focus and the cursor depend on whether the keyboard is open. |

### 6. Home and the main tabs

| Screen and board | App file | Status | Difference or evidence gap |
|---|---|---|---|
| 1. Home · `NewHome.dc.html` | [home_screen.dart](../lib/features/home/presentation/screens/home_screen.dart) | differs | [Android comparison](../build/design-check/phase2/controls-font/pair-NewHome.png) · Guest greeting, six mood tiles, affirmation, breathing, rhythm and stacked feature cards. The guest account action follows the dashboard. The latest daily mood appears inside a coloured capsule. Mood log opens history. The lower cards still have explicit action labels. |
| 2. Activity · `NewActivity.dc.html` | [activity_screens.dart](../lib/features/activity/presentation/screens/activity_screens.dart) | differs | [Android comparison](../build/design-check/phase2/pair-NewActivity.png) · Revised dates, chart summary, journal artwork, causes and three recommended article rows. The accessible View data control adds height. Sample articles replace the unavailable live feed for capture. |
| 3. Provider · `NewProvider.dc.html` | [provider_hub_screen.dart](../lib/features/settings/presentation/screens/provider_hub_screen.dart) | differs | [Android comparison](../build/design-check/phase2/pair-NewProvider.png) · Sample thread with initials, timestamps, safety guidance and composer. The brief hides tabs inside chat. Back and send remain available. |
| 4. Community · `NewCommunity.dc.html` | [community_hub_screen.dart](../lib/features/community/presentation/screens/community_hub_screen.dart) | differs | [Android comparison](../build/design-check/phase2/pair-NewCommunity.png) · Search, Posts and Groups, composer, topic chips and sample posts. The latest shell allows the list to scroll behind the shortcuts. Post avatars and timestamps differ from the board. |
| 5. Journal · `NewJournal.dc.html` | [journal_screen.dart](../lib/features/journal/presentation/screens/journal_screen.dart) | differs | [Android comparison](../build/design-check/phase2/controls-font/pair-NewJournal.png) · Entry types, top-right menus, dated previews, bottom clearance and staggered arrival. The extra filter control remains available. |
| 6. Settings (gear on Home) · `Settings.dc.html` | [settings_screen.dart](../lib/features/settings/presentation/screens/settings_screen.dart) | differs | Source includes “Settings”. Phase 1 sets the standard canvas to board cream #F9F8F3. Local surface overrides remain to check. |
| Tab bar: each tab selected · `SetHome1.dc.html` | [bottom_navigation_bar.dart](../lib/core/widgets/bottom_navigation_bar.dart) | differs | Phase 1 uses one floating 220 ms easeOutCubic selection with filled board icons. Large text scrolls horizontally. Native iPad acceptance remains open. |

### 7. First-time tour on Home

| Screen and board | App file | Status | Difference or evidence gap |
|---|---|---|---|
| Tour 1 · `Tour1.dc.html` | [feature_tour.dart](../lib/features/home/presentation/widgets/feature_tour.dart) | differs | [Android comparison](../build/design-check/phase3-revised/index.html#Tour1). The pointer tracks the live check-in. Guest details, safe areas and floating controls differ. Small Home has a two-column mood grid, so the first spotlight shows the top of the panel. |
| Tour 2 · `Tour2.dc.html` | [feature_tour.dart](../lib/features/home/presentation/widgets/feature_tour.dart) | differs | [Android comparison](../build/design-check/phase3-revised/index.html#Tour2). The pointer sits directly above Journal. The card is nearer the tab than the board’s centered card. Guest Home and the current floating tab bar remain visible. |
| Tour 3 (if a provider tab exists) · `Tour3.dc.html` | [feature_tour.dart](../lib/features/home/presentation/widgets/feature_tour.dart) | differs | [Android comparison](../build/design-check/phase3-revised/index.html#Tour3). The pointer aligns with the Provider tab. Copy wrapping, vertical placement and the guest Home background differ. |
| Tour 4 · `Tour4.dc.html` | [feature_tour.dart](../lib/features/home/presentation/widgets/feature_tour.dart) | differs | [Android comparison](../build/design-check/phase3-revised/index.html#Tour4). A circular spotlight tracks the 48dp crisis heart. The retained icon-only Actions and live tab bar differ from the older Home background. |
| Tour 5 · `Tour5.dc.html` | [feature_tour.dart](../lib/features/home/presentation/widgets/feature_tour.dart) | differs | [Android comparison](../build/design-check/phase3-revised/index.html#Tour5). The final step is centered without a pointer. Android text metrics, guest Home and the floating controls differ. |

### 8. Home → mood check-in → saved

| Screen and board | App file | Status | Difference or evidence gap |
|---|---|---|---|
| 1. Feeling · `MoodStep1.dc.html` | [mood_feeling_screen.dart](../lib/features/mood_check_in/presentation/screens/mood_feeling_screen.dart) | differs | Source includes “How are you feeling?”. No exact Dart literal for “Selected: Resentful”. Check composed or data-driven text. |
| 2. Strength · `MoodStep2.dc.html` | [mood_feeling_screen.dart](../lib/features/mood_check_in/presentation/screens/mood_feeling_screen.dart) | differs | Source includes “How strong is this feeling?”. Phase 1 sets the standard canvas to board cream #F9F8F3. Local surface overrides remain to check. |
| 3. Causes · `MoodStep3.dc.html` | [mood_feeling_screen.dart](../lib/features/mood_check_in/presentation/screens/mood_feeling_screen.dart) | differs | Source includes “What made you feel this way?”. Phase 1 sets the standard canvas to board cream #F9F8F3. Local surface overrides remain to check. |
| 4. Coping · `MoodStep4.dc.html` | [mood_feeling_screen.dart](../lib/features/mood_check_in/presentation/screens/mood_feeling_screen.dart) | differs | Board “Optional. Choose any that apply.” versus nearby source wording “Optional · Choose any that apply.”. Verify the active branch. |
| 5. Review · `MoodStep5.dc.html` | [mood_feeling_screen.dart](../lib/features/mood_check_in/presentation/screens/mood_feeling_screen.dart) | differs | Source includes “Review your check-in”. Phase 1 sets the standard canvas to board cream #F9F8F3. Local surface overrides remain to check. |
| 6. Saved · and, with no plan · `DoneCheckin.dc.html` | [mood_feeling_screen.dart](../lib/features/mood_check_in/presentation/screens/mood_feeling_screen.dart) | missing | Entry saved exists. The paired Save your check-in offer and answer retention promise have no dedicated pitch. Owner decision required. |

### 9. Activity → history and insights

| Screen and board | App file | Status | Difference or evidence gap |
|---|---|---|---|
| 1. Without a plan: paywall · `PayInsights.dc.html` | [feature_paywall.dart](../lib/features/settings/presentation/widgets/feature_paywall.dart) | differs | Source includes “Insights”. No exact Dart literal for “{{ Premium }}”. Check composed or data-driven text. |
| 2. Mood history · `InHistory.dc.html` | [mood_feeling_screen.dart](../lib/features/mood_check_in/presentation/screens/mood_feeling_screen.dart) | differs | Source includes “Mood history”. Phase 1 sets the standard canvas to board cream #F9F8F3. Local surface overrides remain to check. |
| 3. One day · `InDay.dc.html` | [mood_feeling_screen.dart](../lib/features/mood_check_in/presentation/screens/mood_feeling_screen.dart) | differs | Source includes “Triggers”. No exact Dart literal for “Finished the report and took a walk after.”. Check composed or data-driven text. |
| 4. Insights: mood · `InMood.dc.html` | [mood_trend_screen.dart](../lib/features/insights/presentation/screens/mood_trend_screen.dart) | differs | Source includes “Insights”. No exact Dart literal for “Most logged mood: Good”. Check composed or data-driven text. |
| 5. Insights: triggers · `InTriggers.dc.html` | [triggers_analysis_screen.dart](../lib/features/insights/presentation/screens/triggers_analysis_screen.dart) | differs | Source includes “Insights”. No exact Dart literal for “What's been affecting your mood?”. Check composed or data-driven text. |
| 6. Insights: sleep · `InSleep.dc.html` | [sleep_mood_screen.dart](../lib/features/insights/presentation/screens/sleep_mood_screen.dart) | differs | Source includes “Insights”. No exact Dart literal for “— Mood”. Check composed or data-driven text. |
| 7. Insights: activity · `InActivity.dc.html` | [activity_mood_screen.dart](../lib/features/insights/presentation/screens/activity_mood_screen.dart) | differs | Source includes “Insights”. No exact Dart literal for “— Mood”. Check composed or data-driven text. |
| 8. Monthly report · `InMonth.dc.html` | [monthly_report_screen.dart](../lib/features/insights/presentation/screens/monthly_report_screen.dart) | differs | Source includes “Monthly report”. No exact Dart literal for “Poor Sleep, Work Stress, Exam Stress”. Check composed or data-driven text. |

### 10. Journal → write → saved

| Screen and board | App file | Status | Difference or evidence gap |
|---|---|---|---|
| 1. New entry · `JrPick.dc.html` | [journal_screen.dart](../lib/features/journal/presentation/screens/journal_screen.dart) | differs | Source includes “Your journal”. Phase 1 sets the standard canvas to board cream #F9F8F3. Local surface overrides remain to check. |
| 2. If there is a draft · `JrDraft.dc.html` | [journal_screen.dart](../lib/features/journal/presentation/screens/journal_screen.dart) | differs | Source includes “Your journal”. No exact Dart literal for “Finished the report and took a walk after. I felt lighter by the evening.”. Check composed or data-driven text. |
| 3. Writing · `JrWrite.dc.html` | [journal_screen.dart](../lib/features/journal/presentation/screens/journal_screen.dart) | differs | Source includes “Your journal”. No exact Dart literal for “Finished the report and took a walk after. I felt lighter by the evening.”. Check composed or data-driven text. |
| 4. Prompts · `JrPrompts.dc.html` | [journal_screen.dart](../lib/features/journal/presentation/screens/journal_screen.dart) | differs | Source includes “Need inspiration?”. Phase 1 sets the standard canvas to board cream #F9F8F3. Local surface overrides remain to check. |
| 5. Saved · and new entry with no plan · `DoneJournal.dc.html` | [journal_saved_screen.dart](../lib/features/journal/presentation/screens/journal_saved_screen.dart) | missing | Journal saved exists. The paired Write in your journal offer has no dedicated pitch. Owner decision required. |

### 11. Journal → voice entry

| Screen and board | App file | Status | Difference or evidence gap |
|---|---|---|---|
| 1. Without a plan: paywall · `PayVoice.dc.html` | [feature_paywall.dart](../lib/features/settings/presentation/widgets/feature_paywall.dart) | differs | Source includes “Record with your voice”. No exact Dart literal for “Finished the report and took a walk after. I felt lighter by the evening.”. Check composed or data-driven text. |
| 2. Start · `JrVoiceStart.dc.html` | [voice_recorder_popup.dart](../lib/core/audio/voice_recorder_popup.dart) | differs | Source includes “Your journal”. No exact Dart literal for “Finished the report and took a walk after. I felt lighter by the evening.”. Check composed or data-driven text. |
| 3. Recording · `JrVoiceRec.dc.html` | [voice_recorder_popup.dart](../lib/core/audio/voice_recorder_popup.dart) | differs | Source includes “Your journal”. No exact Dart literal for “Finished the report and took a walk after. I felt lighter by the evening.”. Check composed or data-driven text. |
| 4. Listen back · `JrVoiceReview.dc.html` | [voice_recorder_popup.dart](../lib/core/audio/voice_recorder_popup.dart) | differs | Source includes “Your journal”. No exact Dart literal for “Finished the report and took a walk after. I felt lighter by the evening.”. Check composed or data-driven text. |

### 12. Journal → find, read, share or delete

| Screen and board | App file | Status | Difference or evidence gap |
|---|---|---|---|
| 1. Search · `JrSearch.dc.html` | [journal_screen.dart](../lib/features/journal/presentation/screens/journal_screen.dart) | differs | Source includes “Search journal...”. Phase 1 sets the standard canvas to board cream #F9F8F3. Local surface overrides remain to check. |
| 2. Filter · `JrFilter.dc.html` | [journal_screen.dart](../lib/features/journal/presentation/screens/journal_screen.dart) | differs | Source includes “Search journal...”. No exact Dart literal for “#work”. Check composed or data-driven text. |
| 3. One entry · `JrEntry.dc.html` | [journal_screen.dart](../lib/features/journal/presentation/screens/journal_screen.dart) | differs | No exact Dart literal for “A lighter evening”. Check composed or data-driven text. |
| 4. Entry actions · `JrActions.dc.html` | [journal_screen.dart](../lib/features/journal/presentation/screens/journal_screen.dart) | differs | Source includes “Entry actions”. No exact Dart literal for “A lighter evening”. Check composed or data-driven text. |
| 5. Share without a plan · `PayShare.dc.html` | [feature_paywall.dart](../lib/features/settings/presentation/widgets/feature_paywall.dart) | differs | Source includes “Share with your provider”. No exact Dart literal for “A lighter evening”. Check composed or data-driven text. |
| 6. Delete · `JrDelete.dc.html` | [journal_screen.dart](../lib/features/journal/presentation/screens/journal_screen.dart) | differs | Source includes “Delete this entry?”. No exact Dart literal for “A lighter evening”. Check composed or data-driven text. |

### 13. Provider: invite → code → connected

| Screen and board | App file | Status | Difference or evidence gap |
|---|---|---|---|
| 1. Without a plan: paywall · `PayProvider.dc.html` | [feature_paywall.dart](../lib/features/settings/presentation/widgets/feature_paywall.dart) | differs | Source includes “Talk to your provider in Cozy”. No exact Dart literal for “{{ Premium }}”. Check composed or data-driven text. |
| 2. Invite · `PvInvite.dc.html` | [provider_screen.dart](../lib/features/settings/presentation/screens/provider_screen.dart) | differs | Source includes “Connect a provider”. Phase 1 sets the standard canvas to board cream #F9F8F3. Local surface overrides remain to check. |
| 3. Waiting: your code · `PvWaiting.dc.html` | [provider_screen.dart](../lib/features/settings/presentation/screens/provider_screen.dart) | differs | Source includes “Your provider”. No exact Dart literal for “They enter this code in their dashboard to connect.”. Check composed or data-driven text. |
| 4. If something is wrong · `PvMore.dc.html` | [provider_screen.dart](../lib/features/settings/presentation/screens/provider_screen.dart) | differs | Source includes “Your provider”. No exact Dart literal for “They enter this code in their dashboard to connect.”. Check composed or data-driven text. |
| 5. Older requests: enter code · `PvCode.dc.html` | [provider_screen.dart](../lib/features/settings/presentation/screens/provider_screen.dart) | differs | Board “Enter your code” versus nearby source wording “Enter code”. Verify the active branch. |
| 6. Connected: choose sharing · `PvConnected.dc.html` | [provider_screen.dart](../lib/features/settings/presentation/screens/provider_screen.dart) | differs | Source includes “Connected”. No exact Dart literal for “Choose what they can see. Everything starts off.”. Check composed or data-driven text. |

### 14. Provider: talk and share

| Screen and board | App file | Status | Difference or evidence gap |
|---|---|---|---|
| 1. No messages yet · `PvChatNone.dc.html` | [provider_hub_screen.dart](../lib/features/settings/presentation/screens/provider_hub_screen.dart) | differs | Keep the empty conversation guidance and hide navigation around the composer. Phase 1 checks the active thread and keyboard. |
| 2. Messages · `PvChat.dc.html` | [provider_hub_screen.dart](../lib/features/settings/presentation/screens/provider_hub_screen.dart) | differs | Phase 1 hides navigation in active chat. Verify departing and returning with a real linked provider. |
| The "…" menu · `PvMenu.dc.html` | [provider_hub_screen.dart](../lib/features/settings/presentation/screens/provider_hub_screen.dart) | differs | Source includes “Write a message…”. No exact Dart literal for “Hello. How has your week been?”. Check composed or data-driven text. |
| 3. Choose a record · `PvShareType.dc.html` | [provider_hub_screen.dart](../lib/features/settings/presentation/screens/provider_hub_screen.dart) | differs | Source includes “Write a message…”. No exact Dart literal for “Hello. How has your week been?”. Check composed or data-driven text. |
| Share a record: not allowed yet · `PvShareTypeOff.dc.html` | [provider_hub_screen.dart](../lib/features/settings/presentation/screens/provider_hub_screen.dart) | differs | Board “Turn on sharing in Provider settings.” versus nearby source wording “Turn on sharing in Connection settings.”. Verify the active branch. |
| If offline · `PvOffline.dc.html` | [provider_hub_screen.dart](../lib/features/settings/presentation/screens/provider_hub_screen.dart) | differs | Source includes “Try again”. No exact Dart literal for “You are offline. You can read saved messages.”. Check composed or data-driven text. |
| Provider profile: shared and resources · `PvProfile.dc.html` | [provider_hub_screen.dart](../lib/features/settings/presentation/screens/provider_hub_screen.dart) | differs | Source includes “Your provider”. No exact Dart literal for “A calmer bedtime”. Check composed or data-driven text. |
| Provider profile: nothing yet · `PvProfileNone.dc.html` | [provider_hub_screen.dart](../lib/features/settings/presentation/screens/provider_hub_screen.dart) | differs | Source includes “Your provider”. No exact Dart literal for “Nothing shared yet”. Check composed or data-driven text. |
| Open something you shared · `PvSharedItem.dc.html` | [provider_hub_screen.dart](../lib/features/settings/presentation/screens/provider_hub_screen.dart) | differs | Source includes “Mood check-in”. No exact Dart literal for “Sleep, Work”. Check composed or data-driven text. |
| Open a resource · `PvResource.dc.html` | [provider_resources_screen.dart](../lib/features/settings/presentation/screens/provider_resources_screen.dart) | differs | Source includes “Provider guidance”. No exact Dart literal for “A calmer bedtime”. Check composed or data-driven text. |
| Resource completed · `PvResourceDone.dc.html` | [provider_resources_screen.dart](../lib/features/settings/presentation/screens/provider_resources_screen.dart) | differs | Source includes “Completed”. No exact Dart literal for “Breathing basics”. Check composed or data-driven text. |
| If more than one provider · `PvChoose.dc.html` | [provider_hub_screen.dart](../lib/features/settings/presentation/screens/provider_hub_screen.dart) | differs | Source includes “Write a message…”. No exact Dart literal for “Hello. How has your week been?”. Check composed or data-driven text. |
| 3a. Choose a check-in · `PvPickMood.dc.html` | [provider_record_picker.dart](../lib/features/settings/presentation/widgets/provider_record_picker.dart) | differs | Source includes “You see it before it is sent.”. No exact Dart literal for “Hello. How has your week been?”. Check composed or data-driven text. |
| 4. Preview, then send · `PvPreview.dc.html` | [provider_hub_screen.dart](../lib/features/settings/presentation/screens/provider_hub_screen.dart) | differs | Source includes “Record preview”. No exact Dart literal for “Deadlines were stacking up.”. Check composed or data-driven text. |
| After sending: record in the chat · `PvChatShared.dc.html` | [provider_hub_screen.dart](../lib/features/settings/presentation/screens/provider_hub_screen.dart) | differs | Shared check-in is inside chat. Phase 1 hides navigation for the connected thread. |
| 3b. Choose a journal entry (opens the Journal share flow) · `PvPickJournal.dc.html` | [provider_journal_picker.dart](../lib/features/settings/presentation/widgets/provider_journal_picker.dart) | differs | Source includes “Choose a journal entry”. No exact Dart literal for “Hello. How has your week been?”. Check composed or data-driven text. |
| Then: Review before sharing (row 16), then the chat · `PvChatJournal.dc.html` | [provider_hub_screen.dart](../lib/features/settings/presentation/screens/provider_hub_screen.dart) | differs | Journal record is inside chat. Phase 1 hides navigation for the connected thread. |
| 3c. Choose an assessment result · `PvPickQuiz.dc.html` | [provider_record_picker.dart](../lib/features/settings/presentation/widgets/provider_record_picker.dart) | differs | Source includes “You see it before it is sent.”. No exact Dart literal for “Hello. How has your week been?”. Check composed or data-driven text. |
| Assessment result preview · `PvPreviewQuiz.dc.html` | [provider_hub_screen.dart](../lib/features/settings/presentation/screens/provider_hub_screen.dart) | differs | Source includes “Record preview”. No exact Dart literal for “What it means: Mild anxiety”. Check composed or data-driven text. |

### 15. Provider: your control

| Screen and board | App file | Status | Difference or evidence gap |
|---|---|---|---|
| 1. Settings and sharing · `PvSettings.dc.html` | [provider_screen.dart](../lib/features/settings/presentation/screens/provider_screen.dart) | differs | Source includes “Connection settings”. No exact Dart literal for “Whole entries you choose to share”. Check composed or data-driven text. |
| 2. Access log · `PvLog.dc.html` | [provider_access_log_screen.dart](../lib/features/settings/presentation/screens/provider_access_log_screen.dart) | differs | Source includes “Provider access log”. No exact Dart literal for “Viewed a mood check-in”. Check composed or data-driven text. |
| 3. Log empty · `PvLogNone.dc.html` | [provider_access_log_screen.dart](../lib/features/settings/presentation/screens/provider_access_log_screen.dart) | differs | Source includes “Provider access log”. Phase 1 sets the standard canvas to board cream #F9F8F3. Local surface overrides remain to check. |
| 4. Revoke access · `PvRevoke.dc.html` | [provider_screen.dart](../lib/features/settings/presentation/screens/provider_screen.dart) | differs | Source includes “Connection settings”. No exact Dart literal for “Whole entries you choose to share”. Check composed or data-driven text. |

### 16. Journal sharing, search and provider pop-ups

| Screen and board | App file | Status | Difference or evidence gap |
|---|---|---|---|
| Search: recent and popular · `JrSearchStart.dc.html` | [journal_screen.dart](../lib/features/journal/presentation/screens/journal_screen.dart) | differs | Source includes “Search journal...”. Phase 1 sets the standard canvas to board cream #F9F8F3. Local surface overrides remain to check. |
| Review before sharing · `JrShareReview.dc.html` | [journal_share_flow.dart](../lib/features/journal/presentation/widgets/journal_share_flow.dart) | differs | Source includes “Review before sharing”. No exact Dart literal for “A lighter evening”. Check composed or data-driven text. |
| Entry shared · `JrShareDone.dc.html` | [journal_share_flow.dart](../lib/features/journal/presentation/widgets/journal_share_flow.dart) | differs | Source includes “Journal sharing”. Phase 1 sets the standard canvas to board cream #F9F8F3. Local surface overrides remain to check. |
| Stop sharing a copy · `JrStopShare.dc.html` | [journal_share_flow.dart](../lib/features/journal/presentation/widgets/journal_share_flow.dart) | differs | Source includes “Stop sharing”. No exact Dart literal for “Good to hear. Keep noting what helps.”. Check composed or data-driven text. |
| Correct provider email · `PvFixEmail.dc.html` | [provider_screen.dart](../lib/features/settings/presentation/screens/provider_screen.dart) | differs | Source includes “Correct provider email”. Phase 1 sets the standard canvas to board cream #F9F8F3. Local surface overrides remain to check. |

### 17. Assessment: choose → answer → result

| Screen and board | App file | Status | Difference or evidence gap |
|---|---|---|---|
| 1. Without a plan: paywall · `PayQuiz.dc.html` | [feature_paywall.dart](../lib/features/settings/presentation/widgets/feature_paywall.dart) | differs | Source includes “Assessments”. No exact Dart literal for “{{ Premium }}”. Check composed or data-driven text. |
| 2. Assessments · `QzList.dc.html` | [quiz_selection_screen.dart](../lib/features/quiz/presentation/screen/quiz_selection_screen.dart) | differs | Source includes “Assessments”. Phase 1 sets the standard canvas to board cream #F9F8F3. Local surface overrides remain to check. |
| 3. About one · `QzAbout.dc.html` | [quiz_detail_screen.dart](../lib/features/quiz/presentation/screen/quiz_detail_screen.dart) | differs | Source includes “This is not a diagnosis. Talk to a professional for clinical evaluation.”. Phase 1 sets the standard canvas to board cream #F9F8F3. Local surface overrides remain to check. |
| 4. Before we start · `QzBefore.dc.html` | [clinical_disclaimer_sheet.dart](../lib/features/quiz/presentation/widgets/clinical_disclaimer_sheet.dart) | differs | Source includes “Before we start”. Phase 1 sets the standard canvas to board cream #F9F8F3. Local surface overrides remain to check. |
| 5. Question · `QzQuestion.dc.html` | [quiz_taking_screen.dart](../lib/features/quiz/presentation/screen/quiz_taking_screen.dart) | differs | Source includes “Continue”. Phase 1 sets the standard canvas to board cream #F9F8F3. Local surface overrides remain to check. |
| 6. If they leave early · `PopLeave.dc.html` | [quiz_back_confirm_dialog.dart](../lib/features/quiz/presentation/widgets/quiz_back_confirm_dialog.dart) | differs | Source includes “Continue”. No exact Dart literal for “Your answers so far will be lost.”. Check composed or data-driven text. |
| 7. If an answer is worrying · `QzSupport.dc.html` | [quiz_support_sheet.dart](../lib/features/quiz/presentation/widgets/quiz_support_sheet.dart) | differs | Source includes “Support is here for you”. Phase 1 sets the standard canvas to board cream #F9F8F3. Local surface overrides remain to check. |
| 8. Result · `DoneAssessment.dc.html` | [quiz_result_screen.dart](../lib/features/quiz/presentation/screen/quiz_result_screen.dart) | differs | Source includes “Results”. No exact Dart literal for “Some signs of anxiety. A short break or a talk with someone you trust may help.”. Check composed or data-driven text. |

### 18. Result → share, retake, history

| Screen and board | App file | Status | Difference or evidence gap |
|---|---|---|---|
| 1. Confirm sharing · `PopShare.dc.html` | [provider_share_confirm_dialog.dart](../lib/features/quiz/presentation/widgets/provider_share_confirm_dialog.dart) | differs | Source includes “Results”. No exact Dart literal for “Some signs of anxiety. A short break or a talk with someone you trust may help.”. Check composed or data-driven text. |
| 2. Retake · `PopRetake.dc.html` | [quiz_retake_confirm_dialog.dart](../lib/features/quiz/presentation/widgets/quiz_retake_confirm_dialog.dart) | differs | Source includes “Retake assessment?”. Phase 1 sets the standard canvas to board cream #F9F8F3. Local surface overrides remain to check. |
| 3. History · `QzHistory.dc.html` | [quiz_history_screen.dart](../lib/features/quiz/presentation/screen/quiz_history_screen.dart) | differs | Source includes “Assessment history”. Phase 1 sets the standard canvas to board cream #F9F8F3. Local surface overrides remain to check. |
| 4. No history yet · `QzHistoryEmpty.dc.html` | [quiz_history_screen.dart](../lib/features/quiz/presentation/screen/quiz_history_screen.dart) | differs | Source includes “Assessment history”. Phase 1 sets the standard canvas to board cream #F9F8F3. Local surface overrides remain to check. |
| 5. Shared with me · `QzShared.dc.html` | [quiz_shared_screen.dart](../lib/features/quiz/presentation/screen/quiz_shared_screen.dart) | differs | Source includes “Shared with me”. Phase 1 sets the standard canvas to board cream #F9F8F3. Local surface overrides remain to check. |
| 6. Nothing shared yet · `QzSharedEmpty.dc.html` | [quiz_shared_screen.dart](../lib/features/quiz/presentation/screen/quiz_shared_screen.dart) | differs | Board “Set your username” versus nearby source wording “Your username”. Verify the active branch. |
| 7. Your username · `QzName.dc.html` | [quiz_shared_screen.dart](../lib/features/quiz/presentation/screen/quiz_shared_screen.dart) | differs | Source includes “Your username”. Phase 1 sets the standard canvas to board cream #F9F8F3. Local surface overrides remain to check. |

### 19. Challenge: join → daily → trophy

| Screen and board | App file | Status | Difference or evidence gap |
|---|---|---|---|
| 1. Without a plan: paywall · `PayChallenges.dc.html` | [feature_paywall.dart](../lib/features/settings/presentation/widgets/feature_paywall.dart) | differs | Source includes “Challenges”. No exact Dart literal for “{{ Premium }}”. Check composed or data-driven text. |
| 2. Challenges · `ChList.dc.html` | [wellness_screen.dart](../lib/features/wellness/presentation/wellness_screen.dart) | differs | Source includes “Cozy Challenges”. No exact Dart literal for “A mindful week”. Check composed or data-driven text. |
| 3. If there are none · `ChEmpty.dc.html` | [wellness_screen.dart](../lib/features/wellness/presentation/wellness_screen.dart) | differs | Source includes “Cozy Challenges”. Phase 1 sets the standard canvas to board cream #F9F8F3. Local surface overrides remain to check. |
| 4. Day by day · `ChOne.dc.html` | [wellness_screen.dart](../lib/features/wellness/presentation/wellness_screen.dart) | differs | No exact Dart literal for “A mindful week”. Check composed or data-driven text. |
| 5. Congratulations · `DoneChallenge.dc.html` | [wellness_screen.dart](../lib/features/wellness/presentation/wellness_screen.dart) | differs | Source includes “Congratulations!”. No exact Dart literal for “A mindful week”. Check composed or data-driven text. |
| 6. Your trophies · `ChTrophies.dc.html` | [achievements_screen.dart](../lib/features/settings/presentation/screens/achievements_screen.dart) | differs | App uses “Small steps, recognised” where the board uses “Small steps, recognized”. |

### 20. Community tab → read

| Screen and board | App file | Status | Difference or evidence gap |
|---|---|---|---|
| 1. Search · `CmSearch.dc.html` | [community_search_screen.dart](../lib/features/community/presentation/screens/community_search_screen.dart) | differs | Source includes “Search community”. Phase 1 sets the standard canvas to board cream #F9F8F3. Local surface overrides remain to check. |
| 2. Nothing found · `CmSearchNone.dc.html` | [community_search_screen.dart](../lib/features/community/presentation/screens/community_search_screen.dart) | differs | Source includes “Search community”. No exact Dart literal for “gardening”. Check composed or data-driven text. |
| 3. Groups · `CmGroups.dc.html` | [community_hub_screen.dart](../lib/features/community/presentation/screens/community_hub_screen.dart) | differs | Source includes “Posts”. No exact Dart literal for “Better sleep”. Check composed or data-driven text. |
| 4. A post · `CmPost.dc.html` | [post_detail_screen.dart](../lib/features/community/presentation/screens/post_detail_screen.dart) | differs | Source includes “Comments”. Phase 1 sets the standard canvas to board cream #F9F8F3. Local surface overrides remain to check. |
| 5. No comments yet · `CmPostNew.dc.html` | [post_detail_screen.dart](../lib/features/community/presentation/screens/post_detail_screen.dart) | differs | Source includes “jordan”. Phase 1 sets the standard canvas to board cream #F9F8F3. Local surface overrides remain to check. |
| 6. A member · `CmProfile.dc.html` | [user_profile.dart](../lib/core/models/user_profile.dart) | differs | “Member” appears in [consent_gate.dart](../lib/core/widgets/consent_gate.dart) outside this file. Phase 1 sets the standard canvas to board cream #F9F8F3. Local surface overrides remain to check. |

### 21. Community → post

| Screen and board | App file | Status | Difference or evidence gap |
|---|---|---|---|
| 1. Without a plan: paywall · `PayPost.dc.html` | [feature_paywall.dart](../lib/features/settings/presentation/widgets/feature_paywall.dart) | differs | Source includes “Posts”. No exact Dart literal for “{{ Premium }}”. Check composed or data-driven text. |
| 2. First time: guidelines · `CmRules.dc.html` | [community_guidelines_screen.dart](../lib/features/community/presentation/screens/community_guidelines_screen.dart) | differs | Source includes “Be kind.”. Phase 1 sets the standard canvas to board cream #F9F8F3. Local surface overrides remain to check. |
| 3. Write · `CmWrite.dc.html` | [create_post_screen.dart](../lib/features/community/presentation/screens/create_post_screen.dart) | differs | Board “Posting with your name ▾” versus nearby source wording “Posting with your name”. Verify the active branch. |
| 4. With or without name · `CmWho.dc.html` | [visibility_sheet.dart](../lib/features/community/presentation/widgets/visibility_sheet.dart) | differs | Source includes “Who is posting?”. No exact Dart literal for “Posting with your name ▾”. Check composed or data-driven text. |
| 5. Posted · `CmPosted.dc.html` | [post_result_screen.dart](../lib/features/community/presentation/screens/post_result_screen.dart) | differs | Source includes “Your post was published”. Phase 1 sets the standard canvas to board cream #F9F8F3. Local surface overrides remain to check. |
| 6. With a photo: review · `CmReview.dc.html` | [post_result_screen.dart](../lib/features/community/presentation/screens/post_result_screen.dart) | differs | Source includes “Saved for review”. Phase 1 sets the standard canvas to board cream #F9F8F3. Local surface overrides remain to check. |

### 22. Community → report, block, appeal

| Screen and board | App file | Status | Difference or evidence gap |
|---|---|---|---|
| 1. Post options · `CmOptions.dc.html` | [post_detail_screen.dart](../lib/features/community/presentation/screens/post_detail_screen.dart) | differs | Source includes “Comments”. No exact Dart literal for “Sent privately to moderators.”. Check composed or data-driven text. |
| 2. Report · `CmReport.dc.html` | [report_sheet.dart](../lib/features/community/presentation/widgets/report_sheet.dart) | differs | Source includes “Report post”. Phase 1 sets the standard canvas to board cream #F9F8F3. Local surface overrides remain to check. |
| 3. Report received · `CmReported.dc.html` | [report_sheet.dart](../lib/features/community/presentation/widgets/report_sheet.dart) | differs | Source includes “Report received”. Phase 1 sets the standard canvas to board cream #F9F8F3. Local surface overrides remain to check. |
| 4. Block · `CmBlock.dc.html` | [user_profile.dart](../lib/core/models/user_profile.dart) | differs | “Member” appears in [consent_gate.dart](../lib/core/widgets/consent_gate.dart) outside this file. Phase 1 sets the standard canvas to board cream #F9F8F3. Local surface overrides remain to check. |
| 5. Decisions · `CmDecisions.dc.html` | [community_moderation_screen.dart](../lib/features/community/presentation/screens/community_moderation_screen.dart) | differs | Source includes “Moderation decisions”. No exact Dart literal for “Reason: Spam or scam”. Check composed or data-driven text. |
| 6. Appeal · `CmAppeal.dc.html` | [community_moderation_screen.dart](../lib/features/community/presentation/screens/community_moderation_screen.dart) | differs | Source includes “Appeal”. Phase 1 sets the standard canvas to board cream #F9F8F3. Local surface overrides remain to check. |
| 7. No decisions · `CmDecisionsNone.dc.html` | [community_moderation_screen.dart](../lib/features/community/presentation/screens/community_moderation_screen.dart) | differs | Source includes “Moderation decisions”. Phase 1 sets the standard canvas to board cream #F9F8F3. Local surface overrides remain to check. |
| Comment options · `CmCommentOptions.dc.html` | [comments_screen.dart](../lib/features/community/presentation/screens/comments_screen.dart) | differs | Source includes “Comments”. No exact Dart literal for “This comment”. Check composed or data-driven text. |
| Your own post and comment: delete · `CmOwnRow.dc.html` | [post_detail_screen.dart](../lib/features/community/presentation/screens/post_detail_screen.dart) | differs | Source includes “Comments”. No exact Dart literal for “Delete post”. Check composed or data-driven text. |

### 23. Help button → crisis help

| Screen and board | App file | Status | Difference or evidence gap |
|---|---|---|---|
| 1. Help home · `CrHub.dc.html` | [crisis_screens.dart](../lib/features/crisis/presentation/screens/crisis_screens.dart) | differs | Emergency number 112 and non-Nigeria handling remain undecided. Preserve existing behavior pending direction. |
| 2. Support pop-up · `CrSupport.dc.html` | [crisis_screens.dart](../lib/features/crisis/presentation/screens/crisis_screens.dart) | differs | Source includes “Today”. Phase 1 sets the standard canvas to board cream #F9F8F3. Local surface overrides remain to check. |
| 3. Next of kin · `CrContact.dc.html` | [crisis_screens.dart](../lib/features/crisis/presentation/screens/crisis_screens.dart) | differs | Board specifies emergency services (112). Confirm the number and country rules before changing any contact action. |
| 4. Professional help · `CrPro.dc.html` | [crisis_screens.dart](../lib/features/crisis/presentation/screens/crisis_screens.dart) | differs | Source includes “Professional support”. Phase 1 sets the standard canvas to board cream #F9F8F3. Local surface overrides remain to check. |
| 5. Follow-up · `CrFollow.dc.html` | [crisis_screens.dart](../lib/features/crisis/presentation/screens/crisis_screens.dart) | differs | Source includes “Just checking in”. Phase 1 sets the standard canvas to board cream #F9F8F3. Local surface overrides remain to check. |
| Add next of kin · `OnKin.dc.html` | [next_of_kin_panel.dart](../lib/features/crisis/presentation/widgets/next_of_kin_panel.dart) | differs | Source includes “Next of kin”. No exact Dart literal for “For example, sister”. Check composed or data-driven text. |

### 24. Help → safety plan

| Screen and board | App file | Status | Difference or evidence gap |
|---|---|---|---|
| 1. No plan yet · `CrPlanEmpty.dc.html` | [crisis_screens.dart](../lib/features/crisis/presentation/screens/crisis_screens.dart) | differs | Source includes “Safety plan”. Phase 1 sets the standard canvas to board cream #F9F8F3. Local surface overrides remain to check. |
| 2. Step 1 · `CrPlan1.dc.html` | [crisis_screens.dart](../lib/features/crisis/presentation/screens/crisis_screens.dart) | differs | Source includes “These are your early warning signs. Knowing them helps you prepare.”. No exact Dart literal for “What tells you a hard moment is coming?”. Check composed or data-driven text. |
| 3. Step 2 · `CrPlan2.dc.html` | [crisis_screens.dart](../lib/features/crisis/presentation/screens/crisis_screens.dart) | differs | Source includes “Choose things that have helped before, even a little.”. No exact Dart literal for “What helps you feel a little steadier?”. Check composed or data-driven text. |
| 4. Step 3 · `CrPlan3.dc.html` | [crisis_screens.dart](../lib/features/crisis/presentation/screens/crisis_screens.dart) | differs | Source includes “Small distractions can give your mind room to breathe.”. No exact Dart literal for “What can take your mind off things?”. Check composed or data-driven text. |
| 5. Step 4 · `CrPlan4.dc.html` | [crisis_screens.dart](../lib/features/crisis/presentation/screens/crisis_screens.dart) | differs | Source includes “These are people who care about you.”. No exact Dart literal for “Who can you reach out to?”. Check composed or data-driven text. |
| 6. Step 5 · `CrPlan5.dc.html` | [crisis_screens.dart](../lib/features/crisis/presentation/screens/crisis_screens.dart) | differs | Source includes “Add professional support if you have it. This step is optional.”. No exact Dart literal for “Who supports your care?”. Check composed or data-driven text. |
| 7. Step 6 · `CrPlan6.dc.html` | [crisis_screens.dart](../lib/features/crisis/presentation/screens/crisis_screens.dart) | differs | Source includes “Choose ways to reduce risk around you.”. No exact Dart literal for “How can your space feel safer?”. Check composed or data-driven text. |
| 8. Saved · `DoneSafety.dc.html` | [crisis_screens.dart](../lib/features/crisis/presentation/screens/crisis_screens.dart) | differs | Source includes “You can view it anytime from the home screen or settings.”. No exact Dart literal for “Your safety plan is ready”. Check composed or data-driven text. |
| 9. My plan · `CrPlanView.dc.html` | [crisis_screens.dart](../lib/features/crisis/presentation/screens/crisis_screens.dart) | differs | Source includes “My safety plan”. No exact Dart literal for “Last updated today”. Check composed or data-driven text. |

### 25. Help → grounding or breathing

| Screen and board | App file | Status | Difference or evidence gap |
|---|---|---|---|
| 1. Grounding 1 · `CrGround1.dc.html` | [crisis_screens.dart](../lib/features/crisis/presentation/screens/crisis_screens.dart) | differs | Source includes “Look around you. Name them slowly. There is no rush.”. Phase 1 sets the standard canvas to board cream #F9F8F3. Local surface overrides remain to check. |
| 2. Grounding 2 · `CrGround2.dc.html` | [crisis_screens.dart](../lib/features/crisis/presentation/screens/crisis_screens.dart) | differs | Source includes “Notice textures near you. Keep breathing.”. Phase 1 sets the standard canvas to board cream #F9F8F3. Local surface overrides remain to check. |
| 3. Grounding 3 · `CrGround3.dc.html` | [crisis_screens.dart](../lib/features/crisis/presentation/screens/crisis_screens.dart) | differs | Source includes “Listen gently. Let sounds come to you.”. Phase 1 sets the standard canvas to board cream #F9F8F3. Local surface overrides remain to check. |
| 4. Grounding 4 · `CrGround4.dc.html` | [crisis_screens.dart](../lib/features/crisis/presentation/screens/crisis_screens.dart) | differs | Source includes “Notice any scent, even a small one.”. Phase 1 sets the standard canvas to board cream #F9F8F3. Local surface overrides remain to check. |
| 5. Grounding 5 · `CrGround5.dc.html` | [crisis_screens.dart](../lib/features/crisis/presentation/screens/crisis_screens.dart) | differs | Source includes “Notice one taste or the feeling in your mouth.”. Phase 1 sets the standard canvas to board cream #F9F8F3. Local surface overrides remain to check. |
| 6. Grounding done · `DoneGrounding.dc.html` | [crisis_screens.dart](../lib/features/crisis/presentation/screens/crisis_screens.dart) | differs | Source includes “You did it”. No exact Dart literal for “Add a trusted contact”. Check composed or data-driven text. |
| 7. Breathing · `CrBreathe.dc.html` | [crisis_screens.dart](../lib/features/crisis/presentation/screens/crisis_screens.dart) | differs | Source includes “Breathe”. Phase 1 sets the standard canvas to board cream #F9F8F3. Local surface overrides remain to check. |
| 8. Breathing done · `DoneBreathing.dc.html` | [crisis_screens.dart](../lib/features/crisis/presentation/screens/crisis_screens.dart) | missing | Better, Same and Restart exist. Worse and its help branch are missing. Owner decision required. |

### 26. Reminders and pop-ups, anywhere

| Screen and board | App file | Status | Difference or evidence gap |
|---|---|---|---|
| 1. Reminders · `PopRemind.dc.html` | [notification_permission_sheet.dart](../lib/features/notifications/presentation/widgets/notification_permission_sheet.dart) | differs | Source includes “Actions”. Phase 1 sets the standard canvas to board cream #F9F8F3. Local surface overrides remain to check. |
| 2. Phone notifications · `PopPhone.dc.html` | [push_notification_service.dart](../lib/core/services/push_notification_service.dart) | differs | Source includes “Cozy Health”. No exact Dart literal for “Check in with how you are feeling today.”. Check composed or data-driven text. |
| 3. Actions · `PopActions.dc.html` | [quick_actions_sheet.dart](../lib/features/home/presentation/widgets/quick_actions_sheet.dart) | differs | [Android comparison](../build/design-check/phase2/pair-PopActions.png) · Cancel ends the sheet and dismisses it without selection. No close X. Contact next of kin is an additional row. |
| 4. Short messages · `PopToasts.dc.html` | [app_snackbar.dart](../lib/core/widgets/app_snackbar.dart) | differs | [Android comparison](../build/design-check/phase2/pair-PopToasts.png) · Saved sits just below the status bar with a green tick and no X. The latest direction overrides the board. Notices allow a vertical swipe and expire after three seconds. |

### 27. Pop-ups, messages and small states

| Screen and board | App file | Status | Difference or evidence gap |
|---|---|---|---|
| Optional update · `SoftUpdate.dc.html` | [app_availability_gate.dart](../lib/core/widgets/app_availability_gate.dart) | differs | Source includes “New version available.”. No exact Dart literal for “A lighter evening”. Check composed or data-driven text. |
| Discard recording · `VoiceDiscard.dc.html` | [voice_recorder_popup.dart](../lib/core/audio/voice_recorder_popup.dart) | differs | Source includes “Your journal”. No exact Dart literal for “Finished the report and took a walk after. I felt lighter by the evening.”. Check composed or data-driven text. |
| Remove next of kin · `KinRemove.dc.html` | [next_of_kin_panel.dart](../lib/features/crisis/presentation/widgets/next_of_kin_panel.dart) | differs | Source includes “Next of kin”. Phase 1 sets the standard canvas to board cream #F9F8F3. Local surface overrides remain to check. |
| Replace next of kin · `KinReplace.dc.html` | [next_of_kin_panel.dart](../lib/features/crisis/presentation/widgets/next_of_kin_panel.dart) | differs | Source includes “Next of kin”. Phase 1 sets the standard canvas to board cream #F9F8F3. Local surface overrides remain to check. |
| Guest: save a contact · `KinGuest.dc.html` | [next_of_kin_panel.dart](../lib/features/crisis/presentation/widgets/next_of_kin_panel.dart) | differs | Source includes “Next of kin”. Phase 1 sets the standard canvas to board cream #F9F8F3. Local surface overrides remain to check. |
| Account changed · `AcctChanged.dc.html` | [security_blur.dart](../lib/core/widgets/security_blur.dart) | differs | Source includes “Account changed”. Phase 1 sets the standard canvas to board cream #F9F8F3. Local surface overrides remain to check. |
| Notification gone · `NotifGone.dc.html` | [notification_detail_screen.dart](../lib/features/notifications/presentation/screens/notification_detail_screen.dart) | differs | Source includes “Notification”. Phase 1 sets the standard canvas to board cream #F9F8F3. Local surface overrides remain to check. |
| Assessments error · `QzErr.dc.html` | [quiz_selection_screen.dart](../lib/features/quiz/presentation/screen/quiz_selection_screen.dart) | differs | Source includes “Assessments”. Phase 1 sets the standard canvas to board cream #F9F8F3. Local surface overrides remain to check. |
| No assessments · `QzNone.dc.html` | [quiz_selection_screen.dart](../lib/features/quiz/presentation/screen/quiz_selection_screen.dart) | differs | Source includes “Assessments”. Phase 1 sets the standard canvas to board cream #F9F8F3. Local surface overrides remain to check. |
| Insights error · `LoadErrInsights.dc.html` | [insights_feed.dart](../lib/features/insights/presentation/widgets/insights_feed.dart) | differs | Source includes “Insights”. No exact Dart literal for “Mood this week”. Check composed or data-driven text. |
| Community error · `LoadErrComm.dc.html` | [community_hub_screen.dart](../lib/features/community/presentation/screens/community_hub_screen.dart) | differs | Source includes “Please check your connection and retry.”. No exact Dart literal for “Latest posts”. Check composed or data-driven text. |

### 28. Notifications

| Screen and board | App file | Status | Difference or evidence gap |
|---|---|---|---|
| Inbox · `NtInbox.dc.html` | [notifications_screen.dart](../lib/features/notifications/presentation/screens/notifications_screen.dart) | differs | Source includes “Notifications”. No exact Dart literal for “Check in with how you are feeling today.”. Check composed or data-driven text. |
| One notification · `NtDetail.dc.html` | [notification_detail_screen.dart](../lib/features/notifications/presentation/screens/notification_detail_screen.dart) | differs | Source includes “Notification”. No exact Dart literal for “A result was shared with you”. Check composed or data-driven text. |
| Empty inbox · `NtEmpty.dc.html` | [notifications_screen.dart](../lib/features/notifications/presentation/screens/notifications_screen.dart) | differs | Board “No new notifications for now. Check back later.” versus nearby source wording “No new notifications for now. Check back later”. Verify the active branch. |
| Turned off · `NtDenied.dc.html` | [notification_denied_sheet.dart](../lib/features/notifications/presentation/widgets/notification_denied_sheet.dart) | differs | Source includes “Notifications”. No exact Dart literal for “Check in with how you are feeling today.”. Check composed or data-driven text. |
| Other phone alerts · `NtPhone.dc.html` | [push_notification_service.dart](../lib/core/services/push_notification_service.dart) | differs | Source includes “Cozy Health”. No exact Dart literal for “Someone liked your post.”. Check composed or data-driven text. |

### 29. Plans → manage, restore, student

| Screen and board | App file | Status | Difference or evidence gap |
|---|---|---|---|
| Your plan · `PlSub.dc.html` | [subscription_screen.dart](../lib/features/settings/presentation/screens/subscription_screen.dart) | differs | Source includes “Your plan”. Phase 1 sets the standard canvas to board cream #F9F8F3. Local surface overrides remain to check. |
| Cancel · `PlCancel.dc.html` | [cancel_subscription_screen.dart](../lib/features/settings/presentation/screens/cancel_subscription_screen.dart) | differs | Source includes “Cancel subscription”. Phase 1 sets the standard canvas to board cream #F9F8F3. Local surface overrides remain to check. |
| Restore purchases · `PlRestore.dc.html` | [restore_purchases_screen.dart](../lib/features/settings/presentation/screens/restore_purchases_screen.dart) | differs | Source includes “Restore purchases”. Phase 1 sets the standard canvas to board cream #F9F8F3. Local surface overrides remain to check. |
| Student check · `PlStudent.dc.html` | [student_verification_screen.dart](../lib/features/settings/presentation/screens/student_verification_screen.dart) | differs | Source includes “Student verification”. Phase 1 sets the standard canvas to board cream #F9F8F3. Local surface overrides remain to check. |
| School email code · `PlStudentCode.dc.html` | [student_verification_screen.dart](../lib/features/settings/presentation/screens/student_verification_screen.dart) | differs | Source includes “Student verification”. Phase 1 sets the standard canvas to board cream #F9F8F3. Local surface overrides remain to check. |
| Verified · `PlStudentOk.dc.html` | [student_verification_screen.dart](../lib/features/settings/presentation/screens/student_verification_screen.dart) | differs | Source includes “Student verification”. No exact Dart literal for “Same features as Premium”. Check composed or data-driven text. |

### 30. Settings → notifications and privacy

| Screen and board | App file | Status | Difference or evidence gap |
|---|---|---|---|
| 1. Notifications · `StNotif.dc.html` | [notification_preferences_screen.dart](../lib/features/settings/presentation/screens/notification_preferences_screen.dart) | differs | Source includes “Notifications”. Phase 1 sets the standard canvas to board cream #F9F8F3. Local surface overrides remain to check. |
| 2. Set a reminder · `StReminder.dc.html` | [notification_preferences_screen.dart](../lib/features/settings/presentation/screens/notification_preferences_screen.dart) | differs | Source includes “Notifications”. No exact Dart literal for “Mood check-in reminder”. Check composed or data-driven text. |
| 3. If phone alerts are off · `StNotifOff.dc.html` | [notification_preferences_screen.dart](../lib/features/settings/presentation/screens/notification_preferences_screen.dart) | differs | Source includes “Notifications”. No exact Dart literal for “Your inbox still works. Turn alerts on in phone settings if you want them.”. Check composed or data-driven text. |
| 4. Privacy · `StPrivacy.dc.html` | [privacy_settings_screen.dart](../lib/features/settings/presentation/screens/privacy_settings_screen.dart) | differs | Source includes “Privacy”. Phase 1 sets the standard canvas to board cream #F9F8F3. Local surface overrides remain to check. |
| 5. Blocked users · `StBlocked.dc.html` | [blocked_users_screen.dart](../lib/features/settings/presentation/screens/blocked_users_screen.dart) | differs | Source includes “Blocked users”. Phase 1 sets the standard canvas to board cream #F9F8F3. Local surface overrides remain to check. |
| 6. No one blocked · `StBlockedNone.dc.html` | [blocked_users_screen.dart](../lib/features/settings/presentation/screens/blocked_users_screen.dart) | differs | Source includes “Blocked users”. Phase 1 sets the standard canvas to board cream #F9F8F3. Local surface overrides remain to check. |

### 31. Settings → look and accessibility

| Screen and board | App file | Status | Difference or evidence gap |
|---|---|---|---|
| Settings · `SetHome2.dc.html` | [settings_screen.dart](../lib/features/settings/presentation/screens/settings_screen.dart) | differs | Source includes “Settings”. Phase 1 sets the standard canvas to board cream #F9F8F3. Local surface overrides remain to check. |
| 1. Appearance · `StAppearance.dc.html` | [appearance_settings_screen.dart](../lib/features/settings/presentation/screens/appearance_settings_screen.dart) | differs | Source includes “Appearance”. No exact Dart literal for “Same as phone”. Check composed or data-driven text. |
| 2. Accessibility · `StAccess.dc.html` | [accessibility_settings_screen.dart](../lib/features/settings/presentation/screens/accessibility_settings_screen.dart) | differs | Source includes “Accessibility”. Phase 1 sets the standard canvas to board cream #F9F8F3. Local surface overrides remain to check. |

### 32. Settings → account

| Screen and board | App file | Status | Difference or evidence gap |
|---|---|---|---|
| Settings · `SetHome3.dc.html` | [settings_screen.dart](../lib/features/settings/presentation/screens/settings_screen.dart) | differs | Source includes “Settings”. Phase 1 sets the standard canvas to board cream #F9F8F3. Local surface overrides remain to check. |
| 1. Profile · `StProfile.dc.html` | [profile_view_screen.dart](../lib/features/settings/presentation/screens/profile_view_screen.dart) | differs | Source includes “Your profile”. No exact Dart literal for “Breathing breaks”. Check composed or data-driven text. |
| 2. Edit profile · `StEdit.dc.html` | [edit_profile_screen.dart](../lib/features/settings/presentation/screens/edit_profile_screen.dart) | differs | Source includes “Edit profile”. No exact Dart literal for “A few words about you”. Check composed or data-driven text. |
| 3. Password · `StPassword.dc.html` | [change_password_screen.dart](../lib/features/settings/presentation/screens/change_password_screen.dart) | differs | Source includes “Change password”. No exact Dart literal for “••••••••”. Check composed or data-driven text. |
| 4. Email · `StEmail.dc.html` | [email_settings_screen.dart](../lib/features/settings/presentation/screens/email_settings_screen.dart) | differs | Source includes “Email”. Phase 1 sets the standard canvas to board cream #F9F8F3. Local surface overrides remain to check. |
| 5. Sign-in protection · `StProtect.dc.html` | [signin_protection_screen.dart](../lib/features/auth/presentation/screens/signin_protection_screen.dart) | differs | The sign-in protection view handles setup and verification. Compare the numbered explanation with the saved and unavailable states. |
| 6. Devices · `StDevices.dc.html` | [active_sessions_screen.dart](../lib/features/settings/presentation/screens/active_sessions_screen.dart) | differs | Source includes “Your devices”. No exact Dart literal for “Signed in today · You are here”. Check composed or data-driven text. |
| 7. Log out everywhere · `StLogoutAll.dc.html` | [active_sessions_screen.dart](../lib/features/settings/presentation/screens/active_sessions_screen.dart) | differs | Source includes “Your devices”. No exact Dart literal for “Signed in today · You are here”. Check composed or data-driven text. |
| 8. Log out · `StLogout.dc.html` | [settings_screen.dart](../lib/features/settings/presentation/screens/settings_screen.dart) | differs | Source includes “Settings”. No exact Dart literal for “You can sign back in at any time.”. Check composed or data-driven text. |

### 33. Settings → your data

| Screen and board | App file | Status | Difference or evidence gap |
|---|---|---|---|
| Settings · `SetHome4.dc.html` | [settings_screen.dart](../lib/features/settings/presentation/screens/settings_screen.dart) | differs | Source includes “Settings”. Phase 1 sets the standard canvas to board cream #F9F8F3. Local surface overrides remain to check. |
| 1. Export · `StData.dc.html` | [data_export_screen.dart](../lib/features/settings/presentation/screens/data_export_screen.dart) | differs | Source includes “Your data”. Phase 1 sets the standard canvas to board cream #F9F8F3. Local surface overrides remain to check. |
| 2. Ask for account data · `StRequest.dc.html` | [customer_operations_screens.dart](../lib/features/settings/presentation/screens/customer_operations_screens.dart) | differs | Source includes “Privacy request”. No exact Dart literal for “••••••••”. Check composed or data-driven text. |
| 3. Request status · `StRequests.dc.html` | [customer_operations_screens.dart](../lib/features/settings/presentation/screens/customer_operations_screens.dart) | differs | Source includes “Your requests”. Phase 1 sets the standard canvas to board cream #F9F8F3. Local surface overrides remain to check. |
| 4. Delete account · `StDelete.dc.html` | [account_deletion_screen.dart](../lib/features/settings/presentation/screens/account_deletion_screen.dart) | differs | Source includes “Delete account”. No exact Dart literal for “A store subscription keeps running until you cancel it in your store account.”. Check composed or data-driven text. |

### 34. Settings → help, about and legal

| Screen and board | App file | Status | Difference or evidence gap |
|---|---|---|---|
| Settings · `SetHome5.dc.html` | [settings_screen.dart](../lib/features/settings/presentation/screens/settings_screen.dart) | differs | Source includes “Settings”. Phase 1 sets the standard canvas to board cream #F9F8F3. Local surface overrides remain to check. |
| 1. Help · `StHelp.dc.html` | [help_center_screen.dart](../lib/features/settings/presentation/screens/help_center_screen.dart) | differs | Board “Mood and journal” versus nearby source wording “Mood & Journal”. Verify the active branch. |
| 2. Contact us · `StContact.dc.html` | [report_problem_screen.dart](../lib/features/settings/presentation/screens/report_problem_screen.dart) | differs | Source includes “Contact us”. Phase 1 sets the standard canvas to board cream #F9F8F3. Local surface overrides remain to check. |
| 3. Conversations · `StSupport.dc.html` | [customer_operations_screens.dart](../lib/features/settings/presentation/screens/customer_operations_screens.dart) | differs | Source includes “Support conversations”. No exact Dart literal for “Reminder did not arrive”. Check composed or data-driven text. |
| 4. Invite a friend · `StInvite.dc.html` | [referral_screen.dart](../lib/features/settings/presentation/screens/referral_screen.dart) | differs | Source includes “Invite a friend”. Phase 1 sets the standard canvas to board cream #F9F8F3. Local surface overrides remain to check. |
| 5. About · `StAbout.dc.html` | [about_screen.dart](../lib/features/settings/presentation/screens/about_screen.dart) | differs | Source includes “About”. No exact Dart literal for “How we're different”. Check composed or data-driven text. |
| 6. Legal · `StLegal.dc.html` | [legal_hub_screen.dart](../lib/features/settings/presentation/screens/legal_hub_screen.dart) | differs | Source includes “Legal”. No exact Dart literal for “Terms of Use”. Check composed or data-driven text. |

### 35. Terms and Privacy documents

| Screen and board | App file | Status | Difference or evidence gap |
|---|---|---|---|
| Privacy Policy document · `LgDoc.dc.html` | [terms_policies_screen.dart](../lib/features/settings/presentation/screens/terms_policies_screen.dart) | differs | [Android comparison](../build/design-check/phase3-revised/index.html#LgDoc). The actual Privacy Policy and Terms retain the bundled dates, versions, headings and full text. The online action stays visible on roomy screens. The terms body uses the same reference layout. |
| Documents could not be loaded · `LgDocErr.dc.html` | [terms_policies_screen.dart](../lib/features/settings/presentation/screens/terms_policies_screen.dart) | differs | [Android comparison](../build/design-check/phase3-revised/index.html#LgDocErr). Sample document failure. Circular art and vertical spacing differ. The back control preserves its Android touch area. |

### 36. Screens that can block the app

| Screen and board | App file | Status | Difference or evidence gap |
|---|---|---|---|
| App lock · `GtLock.dc.html` | [security_gate.dart](../lib/core/security_gate.dart) | differs | Source includes “Confirm your identity”. Phase 1 sets the standard canvas to board cream #F9F8F3. Local surface overrides remain to check. |
| Journal PIN · `GtPin.dc.html` | [security_gate.dart](../lib/core/security_gate.dart) | differs | The PIN dialog lives in the security gate. Check its locked journal backdrop and keyboard clearance. |
| Updated terms · `GtTerms.dc.html` | [consent_gate.dart](../lib/core/widgets/consent_gate.dart) | differs | [Android comparison](../build/design-check/phase3-revised/index.html#GtTerms). Sample health-data review. The live flow presents one required document at a time with inline text. Accept remains disabled until explicit consent. The board presents two document links. |
| Update needed · `GtUpdate.dc.html` | [app_availability_gate.dart](../lib/core/widgets/app_availability_gate.dart) | differs | Source includes “Please update to continue”. Phase 1 sets the standard canvas to board cream #F9F8F3. Local surface overrides remain to check. |
| Maintenance · `GtMaint.dc.html` | [app_availability_gate.dart](../lib/core/widgets/app_availability_gate.dart) | differs | Source includes “Back in a moment”. Phase 1 sets the standard canvas to board cream #F9F8F3. Local surface overrides remain to check. |

### 37. Restore, streak, offline and photo

| Screen and board | App file | Status | Difference or evidence gap |
|---|---|---|---|
| Restoring data · `XtRestore.dc.html` | [restore_screen.dart](../lib/features/auth/presentation/screens/restore_screen.dart) | differs | Source includes “Welcome back”. No exact Dart literal for “Saved articles and settings are next”. Check composed or data-driven text. |
| Restore incomplete · `XtRestoreFail.dc.html` | [restore_screen.dart](../lib/features/auth/presentation/screens/restore_screen.dart) | differs | Source includes “Some items did not restore”. No exact Dart literal for “Try the rest again”. Check composed or data-driven text. |
| Streak · `XtStreak.dc.html` | [streak_progress_panel.dart](../lib/features/settings/presentation/widgets/streak_progress_panel.dart) | differs | “Your streak” appears in [home_screen.dart](../lib/features/home/presentation/screens/home_screen.dart) outside this file. Phase 1 sets the standard canvas to board cream #F9F8F3. Local surface overrides remain to check. |
| Waiting to sync · `XtSync.dc.html` | [sync_queue_badge.dart](../lib/core/widgets/sync_queue_badge.dart) | differs | Source includes “Today”. Phase 1 sets the standard canvas to board cream #F9F8F3. Local surface overrides remain to check. |
| Offline · `XtOffline.dc.html` | [offline_status_banner.dart](../lib/core/widgets/offline_status_banner.dart) | differs | Source includes “You are offline”. No exact Dart literal for “A lighter evening”. Check composed or data-driven text. |
| Profile photo · `XtAvatar.dc.html` | [avatar_picker_sheet.dart](../lib/features/settings/presentation/widgets/avatar_picker_sheet.dart) | differs | Source includes “Your profile”. No exact Dart literal for “Breathing breaks”. Check composed or data-driven text. |

### 38. Phone permissions

| Screen and board | App file | Status | Difference or evidence gap |
|---|---|---|---|
| Microphone: phone prompt · `PmMicSys.dc.html` | [voice_recorder_popup.dart](../lib/core/audio/voice_recorder_popup.dart) | differs | Source includes “Your journal”. No exact Dart literal for “Finished the report and took a walk after. I felt lighter by the evening.”. Check composed or data-driven text. |
| Microphone is off · `PmMicOff.dc.html` | [voice_recorder_popup.dart](../lib/core/audio/voice_recorder_popup.dart) | differs | Source includes “Voice journal”. No exact Dart literal for “Turn it on in your phone settings to record a voice entry. You can still write.”. Check composed or data-driven text. |
| Camera: phone prompt · `PmCamSys.dc.html` | [avatar_picker_sheet.dart](../lib/features/settings/presentation/widgets/avatar_picker_sheet.dart) | differs | Source includes “Your profile”. No exact Dart literal for “Breathing breaks”. Check composed or data-driven text. |

### 39. Android system prompts

| Screen and board | App file | Status | Difference or evidence gap |
|---|---|---|---|
| Android: microphone · `AnMicSys.dc.html` | [voice_recorder_popup.dart](../lib/core/audio/voice_recorder_popup.dart) | differs | No exact Dart literal for “Allow Cozy Health to record audio?”. Check composed or data-driven text. |
| Android: notifications · `AnNotifSys.dc.html` | [notification_permission_sheet.dart](../lib/features/notifications/presentation/widgets/notification_permission_sheet.dart) | differs | No exact Dart literal for “Allow Cozy Health to send you notifications?”. Check composed or data-driven text. |

### 40. Errors, session, device warning, affirmation

| Screen and board | App file | Status | Difference or evidence gap |
|---|---|---|---|
| Could not load · `ErLoad.dc.html` | [friendly_error.dart](../lib/core/widgets/friendly_error.dart) | differs | Source includes “We couldn’t load your data”. Phase 1 sets the standard canvas to board cream #F9F8F3. Local surface overrides remain to check. |
| Session expired · `ErSession.dc.html` | [session_expired_sheet.dart](../lib/core/widgets/session_expired_sheet.dart) | differs | Source includes “Session expired”. Phase 1 sets the standard canvas to board cream #F9F8F3. Local surface overrides remain to check. |
| Device warning · `ErDevice.dc.html` | [device_integrity_notice.dart](../lib/core/widgets/device_integrity_notice.dart) | differs | Source includes “Dismiss”. No exact Dart literal for “A lighter evening”. Check composed or data-driven text. |
| Your affirmation · `DaAffirm.dc.html` | [affirmation_panel.dart](../lib/core/widgets/affirmation_panel.dart) | differs | Board “A small way to practice” versus nearby source wording “A small way to practise”. Verify the active branch. |
| Activity: could not load · `ErActivity.dc.html` | [activity_screens.dart](../lib/features/activity/presentation/screens/activity_screens.dart) | differs | Source includes “Your activity”. No exact Dart literal for “━ This week   ┄ Last week”. Check composed or data-driven text. |

### 41. Loading states

| Screen and board | App file | Status | Difference or evidence gap |
|---|---|---|---|
| Home · `LdHome.dc.html` | [home_screen.dart](../lib/features/home/presentation/screens/home_screen.dart) | differs | Phase 1 sets the standard canvas to board cream #F9F8F3. Local surface overrides remain to check. |
| List · `LdList.dc.html` | [skeleton_loader.dart](../lib/core/widgets/skeleton_loader.dart) | differs | Phase 1 sets the standard canvas to board cream #F9F8F3. Local surface overrides remain to check. |
| Page · `LdScreen.dc.html` | [skeleton_loader.dart](../lib/core/widgets/skeleton_loader.dart) | differs | “Plans” appears in [crisis_screens.dart](../lib/features/crisis/presentation/screens/crisis_screens.dart) outside this file. Phase 1 sets the standard canvas to board cream #F9F8F3. Local surface overrides remain to check. |
| Button saving · `LdButton.dc.html` | [app_button.dart](../lib/core/widgets/app_button.dart) | differs | No exact Dart literal for “A lighter evening”. Check composed or data-driven text. |
| Pull to refresh · `LdRefresh.dc.html` | [skeleton_loader.dart](../lib/core/widgets/skeleton_loader.dart) | differs | “Share at your own pace.” appears in [community_hub_screen.dart](../lib/features/community/presentation/screens/community_hub_screen.dart) outside this file. Phase 1 sets the standard canvas to board cream #F9F8F3. Local surface overrides remain to check. |
| Syncing · `LdSync.dc.html` | [sync_queue_badge.dart](../lib/core/widgets/sync_queue_badge.dart) | differs | Source includes “Saved on this phone”. No exact Dart literal for “A lighter evening”. Check composed or data-driven text. |

### 42. App icon set

| Screen and board | App file | Status | Difference or evidence gap |
|---|---|---|---|
| iPhone and iPad · `IcIos.dc.html` | [iOS](../ios/Runner/Assets.xcassets/AppIcon.appiconset/) / [Android](../android/app/src/main/res/) | differs | OS artwork reference. Compare installed icon mask, contrast and variants on device. Startup artwork alone cannot establish parity. |
| iPhone dark and tinted · `IcIosMode.dc.html` | [iOS](../ios/Runner/Assets.xcassets/AppIcon.appiconset/) / [Android](../android/app/src/main/res/) | differs | OS artwork reference. Compare installed icon mask, contrast and variants on device. Startup artwork alone cannot establish parity. |
| Android · `IcAndroid.dc.html` | [iOS](../ios/Runner/Assets.xcassets/AppIcon.appiconset/) / [Android](../android/app/src/main/res/) | differs | OS artwork reference. Compare installed icon mask, contrast and variants on device. Startup artwork alone cannot establish parity. |
| Android notification · `IcNotify.dc.html` | [iOS](../ios/Runner/Assets.xcassets/AppIcon.appiconset/) / [Android](../android/app/src/main/res/) | differs | OS artwork reference. Compare installed icon mask, contrast and variants on device. Startup artwork alone cannot establish parity. |

### 43. Store screenshots (iPhone 6.9-inch, 1290 x 2796)

| Screen and board | App file | Status | Difference or evidence gap |
|---|---|---|---|
| Intro · `Shot1.dc.html` | [onboarding_screen.dart](../lib/features/onboarding/presentation/screens/onboarding_screen.dart) | differs | 430×932 promotional composition. Compare its framing separately from the underlying responsive route. |
| Check-in (Home) · `Shot2.dc.html` | [home_screen.dart](../lib/features/home/presentation/screens/home_screen.dart) | differs | 430×932 promotional composition. Compare its framing separately from the underlying responsive route. |
| Activity · `Shot3.dc.html` | [activity_screens.dart](../lib/features/activity/presentation/screens/activity_screens.dart) | differs | 430×932 promotional composition. Compare its framing separately from the underlying responsive route. |
| Breathing · `Shot4.dc.html` | [crisis_screens.dart](../lib/features/crisis/presentation/screens/crisis_screens.dart) | differs | 430×932 promotional composition. Compare its framing separately from the underlying responsive route. |
| Community · `Shot5.dc.html` | [community_hub_screen.dart](../lib/features/community/presentation/screens/community_hub_screen.dart) | differs | 430×932 promotional composition. Compare its framing separately from the underlying responsive route. |
| Journal · `Shot6.dc.html` | [journal_screen.dart](../lib/features/journal/presentation/screens/journal_screen.dart) | differs | 430×932 promotional composition. Compare its framing separately from the underlying responsive route. |
| Provider · `Shot7.dc.html` | [provider_hub_screen.dart](../lib/features/settings/presentation/screens/provider_hub_screen.dart) | differs | 430×932 promotional composition. Compare its framing separately from the underlying responsive route. |

### 44. Payments, sharing and other pop-ups

| Screen and board | App file | Status | Difference or evidence gap |
|---|---|---|---|
| 1. Payment not completed · `PayFailed.dc.html` | [purchase_problem.dart](../lib/features/settings/presentation/widgets/purchase_problem.dart) | differs | Board “Purchase canceled or unsuccessful. No paid access was granted.” versus nearby source wording “Purchase cancelled or unsuccessful. No paid access was granted.”. Verify the active branch. |
| 2. Payment did not start · `PayNoStart.dc.html` | [purchase_problem.dart](../lib/features/settings/presentation/widgets/purchase_problem.dart) | differs | Source includes “Subscription”. Phase 1 sets the standard canvas to board cream #F9F8F3. Local surface overrides remain to check. |
| 3. Restore failed · `RestoreFailed.dc.html` | [restore_purchases_screen.dart](../lib/features/settings/presentation/screens/restore_purchases_screen.dart) | differs | Source includes “Restore purchases”. Phase 1 sets the standard canvas to board cream #F9F8F3. Local surface overrides remain to check. |
| 4. Plan could not load · `PlanLoadErr.dc.html` | [subscription_screen.dart](../lib/features/settings/presentation/screens/subscription_screen.dart) | differs | Source includes “Your plan”. Phase 1 sets the standard canvas to board cream #F9F8F3. Local surface overrides remain to check. |
| 5. Subscription could not load · `SubLoadErr.dc.html` | [subscription_screen.dart](../lib/features/settings/presentation/screens/subscription_screen.dart) | differs | Source includes “Check your connection and try again.”. Phase 1 sets the standard canvas to board cream #F9F8F3. Local surface overrides remain to check. |
| 6. Delete result? · `ResultDelete.dc.html` | [quiz_share_actions.dart](../lib/features/quiz/presentation/widgets/quiz_share_actions.dart) | differs | Source includes “Share with provider”. No exact Dart literal for “Some signs of anxiety. A short break or a talk with someone you trust may help.”. Check composed or data-driven text. |
| 7. Manage sharing · `ResultSharing.dc.html` | [quiz_share_actions.dart](../lib/features/quiz/presentation/widgets/quiz_share_actions.dart) | differs | Source includes “Share with provider”. No exact Dart literal for “Some signs of anxiety. A short break or a talk with someone you trust may help.”. Check composed or data-driven text. |
| 8. Continue your safety plan? · `PlanContinue.dc.html` | [crisis_screens.dart](../lib/features/crisis/presentation/screens/crisis_screens.dart) | differs | Source includes “Safety plan”. Phase 1 sets the standard canvas to board cream #F9F8F3. Local surface overrides remain to check. |
| 9. Start over? · `PlanStartOver.dc.html` | [crisis_screens.dart](../lib/features/crisis/presentation/screens/crisis_screens.dart) | differs | Source includes “Safety plan”. Phase 1 sets the standard canvas to board cream #F9F8F3. Local surface overrides remain to check. |
| 10. Unblock? · `UnblockAsk.dc.html` | [blocked_users_screen.dart](../lib/features/settings/presentation/screens/blocked_users_screen.dart) | differs | Source includes “Blocked users”. No exact Dart literal for “Unblock Sam?”. Check composed or data-driven text. |
| 11. Entry not deleted · `EntryDeleteErr.dc.html` | [journal_screen.dart](../lib/features/journal/presentation/screens/journal_screen.dart) | differs | Source includes “Unable to delete entry. Try again.”. No exact Dart literal for “A slow morning”. Check composed or data-driven text. |

### 45. Empty screens

| Screen and board | App file | Status | Difference or evidence gap |
|---|---|---|---|
| Empty screens (8 in a row) · `EmptyStates.dc.html` | [empty_state.dart](../lib/core/widgets/empty_state.dart) | differs | The composite spans multiple features. EmptyState provides a shared fallback. Check illustration and recovery action in each caller. |

### 46. Failure messages (exact app wording)

| Screen and board | App file | Status | Difference or evidence gap |
|---|---|---|---|
| Failure messages · `Messages.dc.html` | [friendly_error.dart](../lib/core/widgets/friendly_error.dart) | differs | Compare each failure against its originating feature as well as FriendlyError. Dynamic server messages cannot be verified from literals. |

### Before: the app today (real screenshots, for comparison)

| Screen and board | App file | Status | Difference or evidence gap |
|---|---|---|---|
| Today: Home · `NowHome.dc.html` | [home_screen.dart](../lib/features/home/presentation/screens/home_screen.dart) | differs | Raster reference. Historical comparison only. Use the proposed main tab boards for implementation. |
| Today: Activity · `NowActivity.dc.html` | [activity_screens.dart](../lib/features/activity/presentation/screens/activity_screens.dart) | differs | Unexported /_blob/ art. Historical comparison only. Use the proposed main tab boards for implementation. |
| Today: Provider · `NowProvider.dc.html` | [provider_hub_screen.dart](../lib/features/settings/presentation/screens/provider_hub_screen.dart) | differs | Unexported /_blob/ art. Historical comparison only. Use the proposed main tab boards for implementation. |
| Today: Community · `NowCommunity.dc.html` | [community_hub_screen.dart](../lib/features/community/presentation/screens/community_hub_screen.dart) | differs | Unexported /_blob/ art. Historical comparison only. Use the proposed main tab boards for implementation. |
| Today: Journal · `NowJournal.dc.html` | [journal_screen.dart](../lib/features/journal/presentation/screens/journal_screen.dart) | differs | Unexported /_blob/ art. Historical comparison only. Use the proposed main tab boards for implementation. |
| Today: the five steps (real screenshots) · `MoodNow.dc.html` | [mood_feeling_screen.dart](../lib/features/mood_check_in/presentation/screens/mood_feeling_screen.dart) | differs | Unexported /_blob/ art. Historical comparison only. Use the proposed flow boards for implementation. |
| Today: saved check-in and result (real screenshots) · `DoneNow.dc.html` | [mood_feeling_screen.dart](../lib/features/mood_check_in/presentation/screens/mood_feeling_screen.dart) | differs | Unexported /_blob/ art. Historical comparison only. Use the proposed flow boards for implementation. |
| Today: Settings · `SettingsNow.dc.html` | [settings_screen.dart](../lib/features/settings/presentation/screens/settings_screen.dart) | differs | Unexported /_blob/ art. Historical comparison only. Use the proposed flow boards for implementation. |
| Today: crisis screens · `CrisisNow.dc.html` | [crisis_screens.dart](../lib/features/crisis/presentation/screens/crisis_screens.dart) | differs | Unexported /_blob/ art. Historical comparison only. Use the proposed flow boards for implementation. |
| Today: activity and insights · `InsightsNow.dc.html` | [insights_home_screen.dart](../lib/features/insights/presentation/screens/insights_home_screen.dart) | differs | Unexported /_blob/ art. Historical comparison only. Use the proposed flow boards for implementation. |
| Today: journal screens · `JournalNow.dc.html` | [journal_screen.dart](../lib/features/journal/presentation/screens/journal_screen.dart) | differs | Unexported /_blob/ art. Historical comparison only. Use the proposed flow boards for implementation. |
| Today: assessments and challenges · `AssessNow.dc.html` | [quiz_selection_screen.dart](../lib/features/quiz/presentation/screen/quiz_selection_screen.dart) | differs | Unexported /_blob/ art. Historical comparison only. Use the proposed flow boards for implementation. |
| Today: splash to Home (real screenshots) · `OnNow.dc.html` | [onboarding_screen.dart](../lib/features/onboarding/presentation/screens/onboarding_screen.dart) | differs | Unexported /_blob/ art. Historical comparison only. Use the proposed flow boards for implementation. |
| Today: the same pop-ups (real screenshots) · `PopNow.dc.html` | [cozy_dialog.dart](../lib/core/widgets/cozy_dialog.dart) | differs | Unexported /_blob/ art. Historical comparison only. Use the proposed flow boards for implementation. |

## Dark phone

### 1. First open: splash → intro → welcome

| Screen and board | App file | Status | Difference or evidence gap |
|---|---|---|---|
| Motion plan: checks and confirmations (dark) · `DkMotionChecks.dc.html` | [motion_widgets.dart](../lib/core/widgets/motion_widgets.dart) | differs | Phase 1 sets shared press to 0.97 for 100 ms. Success playback and reduced motion need runtime review. |
| 0. Phone launch screen: iPhone · `DkLaunchIos.dc.html` | [iOS](../ios/Runner/Base.lproj/LaunchScreen.storyboard) / [Android](../android/app/src/main/res/drawable/launch_background.xml) | differs | Native launch artwork must be checked before Flutter draws StartupCover. Browser text cannot verify system rendering. |
| 0. Phone launch screen: Android · `DkLaunchAndroid.dc.html` | [iOS](../ios/Runner/Base.lproj/LaunchScreen.storyboard) / [Android](../android/app/src/main/res/drawable/launch_background.xml) | differs | [Android comparison](../build/design-check/phase3-revised/index.html#DkLaunch). The dark launch resource uses the board’s dark disc and the app’s four-colour mark. Android adds system bars. |
| 1. Splash · `DkOnSplash.dc.html` | [startup_icon.dart](../lib/core/widgets/startup_icon.dart) | differs | [Android comparison](../build/design-check/phase3-revised/index.html#DkOnSplash). Android safe areas and the timing of the animated dots differ. The light capture includes the Flutter debug ribbon. |
| 2. Intro 1 · `DkIntro1.dc.html` | [onboarding_screen.dart](../lib/features/onboarding/presentation/screens/onboarding_screen.dart) | differs | [Android comparison](../build/design-check/phase3-revised/index.html#DkIntro1). The illustration and title share a responsive slot. The portrait proportions, marker position and safe-area padding shift slightly. |
| 3. Intro 2 · `DkIntro2.dc.html` | [onboarding_screen.dart](../lib/features/onboarding/presentation/screens/onboarding_screen.dart) | differs | [Android comparison](../build/design-check/phase3-revised/index.html#DkIntro2). Artwork and copy match. The gap above the marker and the body line breaks depend on the font and viewport. |
| 4. Intro 3 · `DkIntro3.dc.html` | [onboarding_screen.dart](../lib/features/onboarding/presentation/screens/onboarding_screen.dart) | differs | [Android comparison](../build/design-check/phase3-revised/index.html#DkIntro3). The illustration, marker and privacy copy use the shared slide layout. The bottom action sits above the Android gesture area. |
| 5. Welcome · `DkOnWelcome.dc.html` | [welcome_screen.dart](../lib/features/auth/presentation/screens/welcome_screen.dart) | differs | [Android comparison](../build/design-check/phase3-revised/index.html#DkOnWelcome). The illustration fills the available space above the actions. Android insets shorten the gap above the art. Separate legal tap targets may wrap at narrow widths. |

### 2. New account → preferences → ready → reminder → plan → Home

| Screen and board | App file | Status | Difference or evidence gap |
|---|---|---|---|
| 1. Create account · `DkOnCreate.dc.html` | [create_account_screen.dart](../lib/features/auth/presentation/screens/create_account_screen.dart) | differs | [Android comparison](../build/design-check/phase3-revised/index.html#DkOnCreate). The form scrolls on an 844px screen. The 1180px reference fits more of it. Rule and consent text wrap differently. Google only on this Android build. |
| 2. Preferences · `DkOnPersonal.dc.html` | [personalization_screen.dart](../lib/features/personalization/presentation/screens/personalization_screen.dart) | differs | [Android comparison](../build/design-check/phase3-revised/index.html#DkOnPersonal). With Stress and School selected, the app uses Skip without saving. The board says Skip preferences. Android insets affect the progress bar and bottom actions. |
| 3. Account ready · `DkOnReady.dc.html` | [congratulations_screen.dart](../lib/features/auth/presentation/screens/congratulations_screen.dart) | differs | [Android comparison](../build/design-check/phase3-revised/index.html#DkOnReady). Board check illustration with the existing single-play entrance. Capture timing, vertical center and heading weight differ slightly. |
| 4. Daily reminder · `DkOnRemind.dc.html` | [reminder_step.dart](../lib/features/personalization/presentation/widgets/reminder_step.dart) | differs | [Android comparison](../build/design-check/phase3-revised/index.html#DkOnRemind). Uses the board’s sunrise, sun and moon artwork with the app’s interactive selection states. Android safe areas change the top and bottom margins. |
| 5. Choose a plan · `DkOnPlans.dc.html` | [plan_chooser.dart](../lib/features/settings/presentation/widgets/plan_chooser.dart) | differs | Source includes “Choose your plan”. No exact Dart literal for “{{ Premium }}”. Check composed or data-driven text. |
| 6. If they skip: no plan · `DkPayStart.dc.html` | [plan_chooser.dart](../lib/features/settings/presentation/widgets/plan_chooser.dart) | differs | The shared chooser exists. The skip-plan headline “Keep your check-ins and journal going” is absent from Dart literals. |
| Password rules: part met, all met · `DkCreateRules.dc.html` | [create_account_screen.dart](../lib/features/auth/presentation/screens/create_account_screen.dart) | differs | [Android comparison](../build/design-check/phase3-revised/index.html#DkCreateRules). The local sample uses a different name, address and password length. The board shows two long forms side by side. The app captures have separate viewports. |
| Motion plan: the rest of the app (dark) · `DkMotionMore.dc.html` | [motion_widgets.dart](../lib/core/widgets/motion_widgets.dart) | differs | Phase 1 sets 220 ms tab selection and an 8 px arrival with 40 ms steps for up to six items. Profile timing remains open. |

### 3. Log in

| Screen and board | App file | Status | Difference or evidence gap |
|---|---|---|---|
| 1. Log in · `DkOnLogin.dc.html` | [login_screen.dart](../lib/features/auth/presentation/screens/login_screen.dart) | differs | [Android comparison](../build/design-check/phase3-revised/index.html#DkOnLogin). Google is the available third-party action in this build. The Apple row is absent. No biometric enrollment. Field offsets reflect Android insets. |
| 2. If asked: email code · `DkOnCode.dc.html` | [signin_protection_screen.dart](../lib/features/auth/presentation/screens/signin_protection_screen.dart) | differs | [Android comparison](../build/design-check/phase3-revised/index.html#DkOnCode). Queued sample challenge. The countdown is live. Expiry and delivery wrap on separate lines. Focus appears after tapping the code field. |

### 4. Forgot password

| Screen and board | App file | Status | Difference or evidence gap |
|---|---|---|---|
| 1. Email · `DkOnReset1.dc.html` | [forgot_password_screen.dart](../lib/features/auth/presentation/screens/forgot_password_screen.dart) | differs | [Android comparison](../build/design-check/phase3-revised/index.html#DkOnReset1). The descriptor and footer have different line spacing. Android touch targets add space around the login link. |
| 2. Code · `DkOnReset2.dc.html` | [forgot_password_screen.dart](../lib/features/auth/presentation/screens/forgot_password_screen.dart) | differs | [Android comparison](../build/design-check/phase3-revised/index.html#DkOnReset2). Three sample digits. The fourth cell shows the accent when focused. The keyboard-dismissed capture has no cursor. |
| 3. New password · `DkOnReset3.dc.html` | [forgot_password_screen.dart](../lib/features/auth/presentation/screens/forgot_password_screen.dart) | differs | [Android comparison](../build/design-check/phase3-revised/index.html#DkOnReset3). Disabled fill and helper spacing differ. The eye control is a Material icon. The last controls can scroll into view above the keyboard. |
| 4. Done, back to log in · `DkOnResetDone.dc.html` | [forgot_password_screen.dart](../lib/features/auth/presentation/screens/forgot_password_screen.dart) | differs | [Android comparison](../build/design-check/phase3-revised/index.html#DkOnResetDone). The board check artwork plays once. Caption wrapping and bottom button clearance differ. |

### 5. Sign-in and sign-up errors

| Screen and board | App file | Status | Difference or evidence gap |
|---|---|---|---|
| Wrong password · `DkLoginErr.dc.html` | [login_screen.dart](../lib/features/auth/presentation/screens/login_screen.dart) | differs | [Android comparison](../build/design-check/phase3-revised/index.html#DkLoginErr). Synthetic credentials. The existing wrong-password feedback appears below the field. The Android build lacks the Apple row. |
| Too many attempts · `DkLoginWait.dc.html` | [login_screen.dart](../lib/features/auth/presentation/screens/login_screen.dart) | differs | [Android comparison](../build/design-check/phase3-revised/index.html#DkLoginWait). The rate-limit response uses a tinted panel. Android has Google only, with different safe-area and row spacing. |
| No connection · `DkLoginNet.dc.html` | [login_screen.dart](../lib/features/auth/presentation/screens/login_screen.dart) | differs | [Android comparison](../build/design-check/phase3-revised/index.html#DkLoginNet). The existing error mapping says Couldn’t log in. Try again. The reference says Couldn’t connect. Try again. The tinted panel is shared with rate limiting. |
| Create account errors · `DkCreateErr.dc.html` | [create_account_screen.dart](../lib/features/auth/presentation/screens/create_account_screen.dart) | differs | [Android comparison](../build/design-check/phase3-revised/index.html#DkCreateErr). Synthetic duplicate email feedback. Submission requires matching passwords and consent, so the simultaneous board errors cannot occur through this form. |
| Reset code error · `DkResetErr.dc.html` | [forgot_password_screen.dart](../lib/features/auth/presentation/screens/forgot_password_screen.dart) | differs | [Android comparison](../build/design-check/phase3-revised/index.html#DkResetErr). Incomplete sample code. The error appears below the neutral boxes. Focus and the cursor depend on whether the keyboard is open. |

### 6. Home and the main tabs

| Screen and board | App file | Status | Difference or evidence gap |
|---|---|---|---|
| 1. Home · `DkNewHome.dc.html` | [home_screen.dart](../lib/features/home/presentation/screens/home_screen.dart) | differs | [Android comparison](../build/design-check/phase2/controls-font/pair-DkNewHome.png) · Guest greeting, six mood tiles, affirmation, breathing, rhythm and stacked feature cards. The guest account action follows the dashboard. The latest daily mood appears inside a coloured capsule. Mood log opens history. The lower cards still have explicit action labels. |
| 2. Activity · `DkNewActivity.dc.html` | [activity_screens.dart](../lib/features/activity/presentation/screens/activity_screens.dart) | differs | [Android comparison](../build/design-check/phase2/pair-DkNewActivity.png) · Revised dates, chart summary, journal artwork, causes and three recommended article rows. The accessible View data control adds height. Sample articles replace the unavailable live feed for capture. |
| 3. Provider · `DkNewProvider.dc.html` | [provider_hub_screen.dart](../lib/features/settings/presentation/screens/provider_hub_screen.dart) | differs | [Android comparison](../build/design-check/phase2/pair-DkNewProvider.png) · Sample thread with initials, timestamps, safety guidance and composer. The brief hides tabs inside chat. Back and send remain available. |
| 4. Community · `DkNewCommunity.dc.html` | [community_hub_screen.dart](../lib/features/community/presentation/screens/community_hub_screen.dart) | differs | [Android comparison](../build/design-check/phase2/pair-DkNewCommunity.png) · Search, Posts and Groups, composer, topic chips and sample posts. The latest shell allows the list to scroll behind the shortcuts. Post avatars and timestamps differ from the board. |
| 5. Journal · `DkNewJournal.dc.html` | [journal_screen.dart](../lib/features/journal/presentation/screens/journal_screen.dart) | differs | [Android comparison](../build/design-check/phase2/controls-font/pair-DkNewJournal.png) · Entry types, top-right menus, dated previews, bottom clearance and staggered arrival. The extra filter control remains available. |
| 6. Settings (gear on Home) · `DkSettings.dc.html` | [settings_screen.dart](../lib/features/settings/presentation/screens/settings_screen.dart) | differs | Source includes “Settings”. Board #6FA8FF has no literal in core theme. Verify local fills and compositing. |
| Tab bar: each tab selected · `DkSetHome1.dc.html` | [bottom_navigation_bar.dart](../lib/core/widgets/bottom_navigation_bar.dart) | differs | Phase 1 uses one floating 220 ms easeOutCubic selection with filled board icons. Large text scrolls horizontally. Native iPad acceptance remains open. |

### 7. First-time tour on Home

| Screen and board | App file | Status | Difference or evidence gap |
|---|---|---|---|
| Tour 1 · `DkTour1.dc.html` | [feature_tour.dart](../lib/features/home/presentation/widgets/feature_tour.dart) | differs | [Android comparison](../build/design-check/phase3-revised/index.html#DkTour1). The pointer tracks the live check-in. Guest details, safe areas and floating controls differ. Small Home has a two-column mood grid, so the first spotlight shows the top of the panel. |
| Tour 2 · `DkTour2.dc.html` | [feature_tour.dart](../lib/features/home/presentation/widgets/feature_tour.dart) | differs | [Android comparison](../build/design-check/phase3-revised/index.html#DkTour2). The pointer sits directly above Journal. The card is nearer the tab than the board’s centered card. Guest Home and the current floating tab bar remain visible. |
| Tour 3 (if a provider tab exists) · `DkTour3.dc.html` | [feature_tour.dart](../lib/features/home/presentation/widgets/feature_tour.dart) | differs | [Android comparison](../build/design-check/phase3-revised/index.html#DkTour3). The pointer aligns with the Provider tab. Copy wrapping, vertical placement and the guest Home background differ. |
| Tour 4 · `DkTour4.dc.html` | [feature_tour.dart](../lib/features/home/presentation/widgets/feature_tour.dart) | differs | [Android comparison](../build/design-check/phase3-revised/index.html#DkTour4). A circular spotlight tracks the 48dp crisis heart. The retained icon-only Actions and live tab bar differ from the older Home background. |
| Tour 5 · `DkTour5.dc.html` | [feature_tour.dart](../lib/features/home/presentation/widgets/feature_tour.dart) | differs | [Android comparison](../build/design-check/phase3-revised/index.html#DkTour5). The final step is centered without a pointer. Android text metrics, guest Home and the floating controls differ. |

### 8. Home → mood check-in → saved

| Screen and board | App file | Status | Difference or evidence gap |
|---|---|---|---|
| 1. Feeling · `DkMoodStep1.dc.html` | [mood_feeling_screen.dart](../lib/features/mood_check_in/presentation/screens/mood_feeling_screen.dart) | differs | Source includes “How are you feeling?”. No exact Dart literal for “Selected: Resentful”. Check composed or data-driven text. |
| 2. Strength · `DkMoodStep2.dc.html` | [mood_feeling_screen.dart](../lib/features/mood_check_in/presentation/screens/mood_feeling_screen.dart) | differs | Source includes “How strong is this feeling?”. Board #6FA8FF has no literal in core theme. Verify local fills and compositing. |
| 3. Causes · `DkMoodStep3.dc.html` | [mood_feeling_screen.dart](../lib/features/mood_check_in/presentation/screens/mood_feeling_screen.dart) | differs | Source includes “What made you feel this way?”. Board #6FA8FF has no literal in core theme. Verify local fills and compositing. |
| 4. Coping · `DkMoodStep4.dc.html` | [mood_feeling_screen.dart](../lib/features/mood_check_in/presentation/screens/mood_feeling_screen.dart) | differs | Board “Optional. Choose any that apply.” versus nearby source wording “Optional · Choose any that apply.”. Verify the active branch. |
| 5. Review · `DkMoodStep5.dc.html` | [mood_feeling_screen.dart](../lib/features/mood_check_in/presentation/screens/mood_feeling_screen.dart) | differs | Source includes “Review your check-in”. Board #6FA8FF has no literal in core theme. Verify local fills and compositing. |
| 6. Saved · and, with no plan · `DkDoneCheckin.dc.html` | [mood_feeling_screen.dart](../lib/features/mood_check_in/presentation/screens/mood_feeling_screen.dart) | missing | Entry saved exists. The paired Save your check-in offer and answer retention promise have no dedicated pitch. Owner decision required. |

### 9. Activity → history and insights

| Screen and board | App file | Status | Difference or evidence gap |
|---|---|---|---|
| 1. Without a plan: paywall · `DkPayInsights.dc.html` | [feature_paywall.dart](../lib/features/settings/presentation/widgets/feature_paywall.dart) | differs | Source includes “Insights”. No exact Dart literal for “{{ Premium }}”. Check composed or data-driven text. |
| 2. Mood history · `DkInHistory.dc.html` | [mood_feeling_screen.dart](../lib/features/mood_check_in/presentation/screens/mood_feeling_screen.dart) | differs | Source includes “Mood history”. Board #6FA8FF has no literal in core theme. Verify local fills and compositing. |
| 3. One day · `DkInDay.dc.html` | [mood_feeling_screen.dart](../lib/features/mood_check_in/presentation/screens/mood_feeling_screen.dart) | differs | Source includes “Triggers”. No exact Dart literal for “Finished the report and took a walk after.”. Check composed or data-driven text. |
| 4. Insights: mood · `DkInMood.dc.html` | [mood_trend_screen.dart](../lib/features/insights/presentation/screens/mood_trend_screen.dart) | differs | Source includes “Insights”. No exact Dart literal for “Most logged mood: Good”. Check composed or data-driven text. |
| 5. Insights: triggers · `DkInTriggers.dc.html` | [triggers_analysis_screen.dart](../lib/features/insights/presentation/screens/triggers_analysis_screen.dart) | differs | Source includes “Insights”. No exact Dart literal for “What's been affecting your mood?”. Check composed or data-driven text. |
| 6. Insights: sleep · `DkInSleep.dc.html` | [sleep_mood_screen.dart](../lib/features/insights/presentation/screens/sleep_mood_screen.dart) | differs | Source includes “Insights”. No exact Dart literal for “— Mood”. Check composed or data-driven text. |
| 7. Insights: activity · `DkInActivity.dc.html` | [activity_mood_screen.dart](../lib/features/insights/presentation/screens/activity_mood_screen.dart) | differs | Source includes “Insights”. No exact Dart literal for “— Mood”. Check composed or data-driven text. |
| 8. Monthly report · `DkInMonth.dc.html` | [monthly_report_screen.dart](../lib/features/insights/presentation/screens/monthly_report_screen.dart) | differs | Source includes “Monthly report”. No exact Dart literal for “Poor Sleep, Work Stress, Exam Stress”. Check composed or data-driven text. |

### 10. Journal → write → saved

| Screen and board | App file | Status | Difference or evidence gap |
|---|---|---|---|
| 1. New entry · `DkJrPick.dc.html` | [journal_screen.dart](../lib/features/journal/presentation/screens/journal_screen.dart) | differs | Source includes “Your journal”. Board #6FA8FF has no literal in core theme. Verify local fills and compositing. |
| 2. If there is a draft · `DkJrDraft.dc.html` | [journal_screen.dart](../lib/features/journal/presentation/screens/journal_screen.dart) | differs | Source includes “Your journal”. No exact Dart literal for “Finished the report and took a walk after. I felt lighter by the evening.”. Check composed or data-driven text. |
| 3. Writing · `DkJrWrite.dc.html` | [journal_screen.dart](../lib/features/journal/presentation/screens/journal_screen.dart) | differs | Source includes “Your journal”. No exact Dart literal for “Finished the report and took a walk after. I felt lighter by the evening.”. Check composed or data-driven text. |
| 4. Prompts · `DkJrPrompts.dc.html` | [journal_screen.dart](../lib/features/journal/presentation/screens/journal_screen.dart) | differs | Source includes “Need inspiration?”. Board #6FA8FF has no literal in core theme. Verify local fills and compositing. |
| 5. Saved · and new entry with no plan · `DkDoneJournal.dc.html` | [journal_saved_screen.dart](../lib/features/journal/presentation/screens/journal_saved_screen.dart) | missing | Journal saved exists. The paired Write in your journal offer has no dedicated pitch. Owner decision required. |

### 11. Journal → voice entry

| Screen and board | App file | Status | Difference or evidence gap |
|---|---|---|---|
| 1. Without a plan: paywall · `DkPayVoice.dc.html` | [feature_paywall.dart](../lib/features/settings/presentation/widgets/feature_paywall.dart) | differs | Source includes “Record with your voice”. No exact Dart literal for “Finished the report and took a walk after. I felt lighter by the evening.”. Check composed or data-driven text. |
| 2. Start · `DkJrVoiceStart.dc.html` | [voice_recorder_popup.dart](../lib/core/audio/voice_recorder_popup.dart) | differs | Source includes “Your journal”. No exact Dart literal for “Finished the report and took a walk after. I felt lighter by the evening.”. Check composed or data-driven text. |
| 3. Recording · `DkJrVoiceRec.dc.html` | [voice_recorder_popup.dart](../lib/core/audio/voice_recorder_popup.dart) | differs | Source includes “Your journal”. No exact Dart literal for “Finished the report and took a walk after. I felt lighter by the evening.”. Check composed or data-driven text. |
| 4. Listen back · `DkJrVoiceReview.dc.html` | [voice_recorder_popup.dart](../lib/core/audio/voice_recorder_popup.dart) | differs | Source includes “Your journal”. No exact Dart literal for “Finished the report and took a walk after. I felt lighter by the evening.”. Check composed or data-driven text. |

### 12. Journal → find, read, share or delete

| Screen and board | App file | Status | Difference or evidence gap |
|---|---|---|---|
| 1. Search · `DkJrSearch.dc.html` | [journal_screen.dart](../lib/features/journal/presentation/screens/journal_screen.dart) | differs | Source includes “Search journal...”. Board #6FA8FF has no literal in core theme. Verify local fills and compositing. |
| 2. Filter · `DkJrFilter.dc.html` | [journal_screen.dart](../lib/features/journal/presentation/screens/journal_screen.dart) | differs | Source includes “Search journal...”. No exact Dart literal for “#work”. Check composed or data-driven text. |
| 3. One entry · `DkJrEntry.dc.html` | [journal_screen.dart](../lib/features/journal/presentation/screens/journal_screen.dart) | differs | No exact Dart literal for “A lighter evening”. Check composed or data-driven text. |
| 4. Entry actions · `DkJrActions.dc.html` | [journal_screen.dart](../lib/features/journal/presentation/screens/journal_screen.dart) | differs | Source includes “Entry actions”. No exact Dart literal for “A lighter evening”. Check composed or data-driven text. |
| 5. Share without a plan · `DkPayShare.dc.html` | [feature_paywall.dart](../lib/features/settings/presentation/widgets/feature_paywall.dart) | differs | Source includes “Share with your provider”. No exact Dart literal for “A lighter evening”. Check composed or data-driven text. |
| 6. Delete · `DkJrDelete.dc.html` | [journal_screen.dart](../lib/features/journal/presentation/screens/journal_screen.dart) | differs | Source includes “Delete this entry?”. No exact Dart literal for “A lighter evening”. Check composed or data-driven text. |

### 13. Provider: invite → code → connected

| Screen and board | App file | Status | Difference or evidence gap |
|---|---|---|---|
| 1. Without a plan: paywall · `DkPayProvider.dc.html` | [feature_paywall.dart](../lib/features/settings/presentation/widgets/feature_paywall.dart) | differs | Source includes “Talk to your provider in Cozy”. No exact Dart literal for “{{ Premium }}”. Check composed or data-driven text. |
| 2. Invite · `DkPvInvite.dc.html` | [provider_screen.dart](../lib/features/settings/presentation/screens/provider_screen.dart) | differs | Source includes “Connect a provider”. Board #6FA8FF has no literal in core theme. Verify local fills and compositing. |
| 3. Waiting: your code · `DkPvWaiting.dc.html` | [provider_screen.dart](../lib/features/settings/presentation/screens/provider_screen.dart) | differs | Source includes “Your provider”. No exact Dart literal for “They enter this code in their dashboard to connect.”. Check composed or data-driven text. |
| 4. If something is wrong · `DkPvMore.dc.html` | [provider_screen.dart](../lib/features/settings/presentation/screens/provider_screen.dart) | differs | Source includes “Your provider”. No exact Dart literal for “They enter this code in their dashboard to connect.”. Check composed or data-driven text. |
| 5. Older requests: enter code · `DkPvCode.dc.html` | [provider_screen.dart](../lib/features/settings/presentation/screens/provider_screen.dart) | differs | Board “Enter your code” versus nearby source wording “Enter code”. Verify the active branch. |
| 6. Connected: choose sharing · `DkPvConnected.dc.html` | [provider_screen.dart](../lib/features/settings/presentation/screens/provider_screen.dart) | differs | Source includes “Connected”. No exact Dart literal for “Choose what they can see. Everything starts off.”. Check composed or data-driven text. |

### 14. Provider: talk and share

| Screen and board | App file | Status | Difference or evidence gap |
|---|---|---|---|
| 1. No messages yet · `DkPvChatNone.dc.html` | [provider_hub_screen.dart](../lib/features/settings/presentation/screens/provider_hub_screen.dart) | differs | Keep the empty conversation guidance and hide navigation around the composer. Phase 1 checks the active thread and keyboard. |
| 2. Messages · `DkPvChat.dc.html` | [provider_hub_screen.dart](../lib/features/settings/presentation/screens/provider_hub_screen.dart) | differs | Phase 1 hides navigation in active chat. Verify departing and returning with a real linked provider. |
| The "…" menu · `DkPvMenu.dc.html` | [provider_hub_screen.dart](../lib/features/settings/presentation/screens/provider_hub_screen.dart) | differs | Source includes “Write a message…”. No exact Dart literal for “Hello. How has your week been?”. Check composed or data-driven text. |
| 3. Choose a record · `DkPvShareType.dc.html` | [provider_hub_screen.dart](../lib/features/settings/presentation/screens/provider_hub_screen.dart) | differs | Source includes “Write a message…”. No exact Dart literal for “Hello. How has your week been?”. Check composed or data-driven text. |
| Share a record: not allowed yet · `DkPvShareTypeOff.dc.html` | [provider_hub_screen.dart](../lib/features/settings/presentation/screens/provider_hub_screen.dart) | differs | Board “Turn on sharing in Provider settings.” versus nearby source wording “Turn on sharing in Connection settings.”. Verify the active branch. |
| If offline · `DkPvOffline.dc.html` | [provider_hub_screen.dart](../lib/features/settings/presentation/screens/provider_hub_screen.dart) | differs | Source includes “Try again”. No exact Dart literal for “You are offline. You can read saved messages.”. Check composed or data-driven text. |
| Provider profile: shared and resources · `DkPvProfile.dc.html` | [provider_hub_screen.dart](../lib/features/settings/presentation/screens/provider_hub_screen.dart) | differs | Source includes “Your provider”. No exact Dart literal for “A calmer bedtime”. Check composed or data-driven text. |
| Provider profile: nothing yet · `DkPvProfileNone.dc.html` | [provider_hub_screen.dart](../lib/features/settings/presentation/screens/provider_hub_screen.dart) | differs | Source includes “Your provider”. No exact Dart literal for “Nothing shared yet”. Check composed or data-driven text. |
| Open something you shared · `DkPvSharedItem.dc.html` | [provider_hub_screen.dart](../lib/features/settings/presentation/screens/provider_hub_screen.dart) | differs | Source includes “Mood check-in”. No exact Dart literal for “Sleep, Work”. Check composed or data-driven text. |
| Open a resource · `DkPvResource.dc.html` | [provider_resources_screen.dart](../lib/features/settings/presentation/screens/provider_resources_screen.dart) | differs | Source includes “Provider guidance”. No exact Dart literal for “A calmer bedtime”. Check composed or data-driven text. |
| Resource completed · `DkPvResourceDone.dc.html` | [provider_resources_screen.dart](../lib/features/settings/presentation/screens/provider_resources_screen.dart) | differs | Source includes “Completed”. No exact Dart literal for “Breathing basics”. Check composed or data-driven text. |
| If more than one provider · `DkPvChoose.dc.html` | [provider_hub_screen.dart](../lib/features/settings/presentation/screens/provider_hub_screen.dart) | differs | Source includes “Write a message…”. No exact Dart literal for “Hello. How has your week been?”. Check composed or data-driven text. |
| 3a. Choose a check-in · `DkPvPickMood.dc.html` | [provider_record_picker.dart](../lib/features/settings/presentation/widgets/provider_record_picker.dart) | differs | Source includes “You see it before it is sent.”. No exact Dart literal for “Hello. How has your week been?”. Check composed or data-driven text. |
| 4. Preview, then send · `DkPvPreview.dc.html` | [provider_hub_screen.dart](../lib/features/settings/presentation/screens/provider_hub_screen.dart) | differs | Source includes “Record preview”. No exact Dart literal for “Deadlines were stacking up.”. Check composed or data-driven text. |
| After sending: record in the chat · `DkPvChatShared.dc.html` | [provider_hub_screen.dart](../lib/features/settings/presentation/screens/provider_hub_screen.dart) | differs | Shared check-in is inside chat. Phase 1 hides navigation for the connected thread. |
| 3b. Choose a journal entry (opens the Journal share flow) · `DkPvPickJournal.dc.html` | [provider_journal_picker.dart](../lib/features/settings/presentation/widgets/provider_journal_picker.dart) | differs | Source includes “Choose a journal entry”. No exact Dart literal for “Hello. How has your week been?”. Check composed or data-driven text. |
| Then: Review before sharing (row 16), then the chat · `DkPvChatJournal.dc.html` | [provider_hub_screen.dart](../lib/features/settings/presentation/screens/provider_hub_screen.dart) | differs | Journal record is inside chat. Phase 1 hides navigation for the connected thread. |
| 3c. Choose an assessment result · `DkPvPickQuiz.dc.html` | [provider_record_picker.dart](../lib/features/settings/presentation/widgets/provider_record_picker.dart) | differs | Source includes “You see it before it is sent.”. No exact Dart literal for “Hello. How has your week been?”. Check composed or data-driven text. |
| Assessment result preview · `DkPvPreviewQuiz.dc.html` | [provider_hub_screen.dart](../lib/features/settings/presentation/screens/provider_hub_screen.dart) | differs | Source includes “Record preview”. No exact Dart literal for “What it means: Mild anxiety”. Check composed or data-driven text. |

### 15. Provider: your control

| Screen and board | App file | Status | Difference or evidence gap |
|---|---|---|---|
| 1. Settings and sharing · `DkPvSettings.dc.html` | [provider_screen.dart](../lib/features/settings/presentation/screens/provider_screen.dart) | differs | Source includes “Connection settings”. No exact Dart literal for “Whole entries you choose to share”. Check composed or data-driven text. |
| 2. Access log · `DkPvLog.dc.html` | [provider_access_log_screen.dart](../lib/features/settings/presentation/screens/provider_access_log_screen.dart) | differs | Source includes “Provider access log”. No exact Dart literal for “Viewed a mood check-in”. Check composed or data-driven text. |
| 3. Log empty · `DkPvLogNone.dc.html` | [provider_access_log_screen.dart](../lib/features/settings/presentation/screens/provider_access_log_screen.dart) | differs | Source includes “Provider access log”. Board #6FA8FF has no literal in core theme. Verify local fills and compositing. |
| 4. Revoke access · `DkPvRevoke.dc.html` | [provider_screen.dart](../lib/features/settings/presentation/screens/provider_screen.dart) | differs | Source includes “Connection settings”. No exact Dart literal for “Whole entries you choose to share”. Check composed or data-driven text. |

### 16. Journal sharing, search and provider pop-ups

| Screen and board | App file | Status | Difference or evidence gap |
|---|---|---|---|
| Search: recent and popular · `DkJrSearchStart.dc.html` | [journal_screen.dart](../lib/features/journal/presentation/screens/journal_screen.dart) | differs | Source includes “Search journal...”. Board #6FA8FF has no literal in core theme. Verify local fills and compositing. |
| Review before sharing · `DkJrShareReview.dc.html` | [journal_share_flow.dart](../lib/features/journal/presentation/widgets/journal_share_flow.dart) | differs | Source includes “Review before sharing”. No exact Dart literal for “A lighter evening”. Check composed or data-driven text. |
| Entry shared · `DkJrShareDone.dc.html` | [journal_share_flow.dart](../lib/features/journal/presentation/widgets/journal_share_flow.dart) | differs | Source includes “Journal sharing”. Board #6FA8FF has no literal in core theme. Verify local fills and compositing. |
| Stop sharing a copy · `DkJrStopShare.dc.html` | [journal_share_flow.dart](../lib/features/journal/presentation/widgets/journal_share_flow.dart) | differs | Source includes “Stop sharing”. No exact Dart literal for “Good to hear. Keep noting what helps.”. Check composed or data-driven text. |
| Correct provider email · `DkPvFixEmail.dc.html` | [provider_screen.dart](../lib/features/settings/presentation/screens/provider_screen.dart) | differs | Source includes “Correct provider email”. Board #6FA8FF has no literal in core theme. Verify local fills and compositing. |

### 17. Assessment: choose → answer → result

| Screen and board | App file | Status | Difference or evidence gap |
|---|---|---|---|
| 1. Without a plan: paywall · `DkPayQuiz.dc.html` | [feature_paywall.dart](../lib/features/settings/presentation/widgets/feature_paywall.dart) | differs | Source includes “Assessments”. No exact Dart literal for “{{ Premium }}”. Check composed or data-driven text. |
| 2. Assessments · `DkQzList.dc.html` | [quiz_selection_screen.dart](../lib/features/quiz/presentation/screen/quiz_selection_screen.dart) | differs | Source includes “Assessments”. Board #6FA8FF has no literal in core theme. Verify local fills and compositing. |
| 3. About one · `DkQzAbout.dc.html` | [quiz_detail_screen.dart](../lib/features/quiz/presentation/screen/quiz_detail_screen.dart) | differs | Source includes “This is not a diagnosis. Talk to a professional for clinical evaluation.”. Board #6FA8FF has no literal in core theme. Verify local fills and compositing. |
| 4. Before we start · `DkQzBefore.dc.html` | [clinical_disclaimer_sheet.dart](../lib/features/quiz/presentation/widgets/clinical_disclaimer_sheet.dart) | differs | Source includes “Before we start”. Board #6FA8FF has no literal in core theme. Verify local fills and compositing. |
| 5. Question · `DkQzQuestion.dc.html` | [quiz_taking_screen.dart](../lib/features/quiz/presentation/screen/quiz_taking_screen.dart) | differs | Source includes “Continue”. Board #6FA8FF has no literal in core theme. Verify local fills and compositing. |
| 6. If they leave early · `DkPopLeave.dc.html` | [quiz_back_confirm_dialog.dart](../lib/features/quiz/presentation/widgets/quiz_back_confirm_dialog.dart) | differs | Source includes “Continue”. No exact Dart literal for “Your answers so far will be lost.”. Check composed or data-driven text. |
| 7. If an answer is worrying · `DkQzSupport.dc.html` | [quiz_support_sheet.dart](../lib/features/quiz/presentation/widgets/quiz_support_sheet.dart) | differs | Source includes “Support is here for you”. Board #6FA8FF has no literal in core theme. Verify local fills and compositing. |
| 8. Result · `DkDoneAssessment.dc.html` | [quiz_result_screen.dart](../lib/features/quiz/presentation/screen/quiz_result_screen.dart) | differs | Source includes “Results”. No exact Dart literal for “Some signs of anxiety. A short break or a talk with someone you trust may help.”. Check composed or data-driven text. |

### 18. Result → share, retake, history

| Screen and board | App file | Status | Difference or evidence gap |
|---|---|---|---|
| 1. Confirm sharing · `DkPopShare.dc.html` | [provider_share_confirm_dialog.dart](../lib/features/quiz/presentation/widgets/provider_share_confirm_dialog.dart) | differs | Source includes “Results”. No exact Dart literal for “Some signs of anxiety. A short break or a talk with someone you trust may help.”. Check composed or data-driven text. |
| 2. Retake · `DkPopRetake.dc.html` | [quiz_retake_confirm_dialog.dart](../lib/features/quiz/presentation/widgets/quiz_retake_confirm_dialog.dart) | differs | Source includes “Retake assessment?”. Board #6FA8FF has no literal in core theme. Verify local fills and compositing. |
| 3. History · `DkQzHistory.dc.html` | [quiz_history_screen.dart](../lib/features/quiz/presentation/screen/quiz_history_screen.dart) | differs | Source includes “Assessment history”. Board #6FA8FF has no literal in core theme. Verify local fills and compositing. |
| 4. No history yet · `DkQzHistoryEmpty.dc.html` | [quiz_history_screen.dart](../lib/features/quiz/presentation/screen/quiz_history_screen.dart) | differs | Source includes “Assessment history”. Board #6FA8FF has no literal in core theme. Verify local fills and compositing. |
| 5. Shared with me · `DkQzShared.dc.html` | [quiz_shared_screen.dart](../lib/features/quiz/presentation/screen/quiz_shared_screen.dart) | differs | Source includes “Shared with me”. Board #6FA8FF has no literal in core theme. Verify local fills and compositing. |
| 6. Nothing shared yet · `DkQzSharedEmpty.dc.html` | [quiz_shared_screen.dart](../lib/features/quiz/presentation/screen/quiz_shared_screen.dart) | differs | Board “Set your username” versus nearby source wording “Your username”. Verify the active branch. |
| 7. Your username · `DkQzName.dc.html` | [quiz_shared_screen.dart](../lib/features/quiz/presentation/screen/quiz_shared_screen.dart) | differs | Source includes “Your username”. Board #6FA8FF has no literal in core theme. Verify local fills and compositing. |

### 19. Challenge: join → daily → trophy

| Screen and board | App file | Status | Difference or evidence gap |
|---|---|---|---|
| 1. Without a plan: paywall · `DkPayChallenges.dc.html` | [feature_paywall.dart](../lib/features/settings/presentation/widgets/feature_paywall.dart) | differs | Source includes “Challenges”. No exact Dart literal for “{{ Premium }}”. Check composed or data-driven text. |
| 2. Challenges · `DkChList.dc.html` | [wellness_screen.dart](../lib/features/wellness/presentation/wellness_screen.dart) | differs | Source includes “Cozy Challenges”. No exact Dart literal for “A mindful week”. Check composed or data-driven text. |
| 3. If there are none · `DkChEmpty.dc.html` | [wellness_screen.dart](../lib/features/wellness/presentation/wellness_screen.dart) | differs | Source includes “Cozy Challenges”. Board #6FA8FF has no literal in core theme. Verify local fills and compositing. |
| 4. Day by day · `DkChOne.dc.html` | [wellness_screen.dart](../lib/features/wellness/presentation/wellness_screen.dart) | differs | No exact Dart literal for “A mindful week”. Check composed or data-driven text. |
| 5. Congratulations · `DkDoneChallenge.dc.html` | [wellness_screen.dart](../lib/features/wellness/presentation/wellness_screen.dart) | differs | Source includes “Congratulations!”. No exact Dart literal for “A mindful week”. Check composed or data-driven text. |
| 6. Your trophies · `DkChTrophies.dc.html` | [achievements_screen.dart](../lib/features/settings/presentation/screens/achievements_screen.dart) | differs | App uses “Small steps, recognised” where the board uses “Small steps, recognized”. |

### 20. Community tab → read

| Screen and board | App file | Status | Difference or evidence gap |
|---|---|---|---|
| 1. Search · `DkCmSearch.dc.html` | [community_search_screen.dart](../lib/features/community/presentation/screens/community_search_screen.dart) | differs | Source includes “Search community”. Board #6FA8FF has no literal in core theme. Verify local fills and compositing. |
| 2. Nothing found · `DkCmSearchNone.dc.html` | [community_search_screen.dart](../lib/features/community/presentation/screens/community_search_screen.dart) | differs | Source includes “Search community”. No exact Dart literal for “gardening”. Check composed or data-driven text. |
| 3. Groups · `DkCmGroups.dc.html` | [community_hub_screen.dart](../lib/features/community/presentation/screens/community_hub_screen.dart) | differs | Source includes “Posts”. No exact Dart literal for “Better sleep”. Check composed or data-driven text. |
| 4. A post · `DkCmPost.dc.html` | [post_detail_screen.dart](../lib/features/community/presentation/screens/post_detail_screen.dart) | differs | Source includes “Comments”. Board #6FA8FF has no literal in core theme. Verify local fills and compositing. |
| 5. No comments yet · `DkCmPostNew.dc.html` | [post_detail_screen.dart](../lib/features/community/presentation/screens/post_detail_screen.dart) | differs | Source includes “jordan”. Board #6FA8FF has no literal in core theme. Verify local fills and compositing. |
| 6. A member · `DkCmProfile.dc.html` | [user_profile.dart](../lib/core/models/user_profile.dart) | differs | “Member” appears in [consent_gate.dart](../lib/core/widgets/consent_gate.dart) outside this file. Board #6FA8FF has no literal in core theme. Verify local fills and compositing. |

### 21. Community → post

| Screen and board | App file | Status | Difference or evidence gap |
|---|---|---|---|
| 1. Without a plan: paywall · `DkPayPost.dc.html` | [feature_paywall.dart](../lib/features/settings/presentation/widgets/feature_paywall.dart) | differs | Source includes “Posts”. No exact Dart literal for “{{ Premium }}”. Check composed or data-driven text. |
| 2. First time: guidelines · `DkCmRules.dc.html` | [community_guidelines_screen.dart](../lib/features/community/presentation/screens/community_guidelines_screen.dart) | differs | Source includes “Be kind.”. Board #6FA8FF has no literal in core theme. Verify local fills and compositing. |
| 3. Write · `DkCmWrite.dc.html` | [create_post_screen.dart](../lib/features/community/presentation/screens/create_post_screen.dart) | differs | Board “Posting with your name ▾” versus nearby source wording “Posting with your name”. Verify the active branch. |
| 4. With or without name · `DkCmWho.dc.html` | [visibility_sheet.dart](../lib/features/community/presentation/widgets/visibility_sheet.dart) | differs | Source includes “Who is posting?”. No exact Dart literal for “Posting with your name ▾”. Check composed or data-driven text. |
| 5. Posted · `DkCmPosted.dc.html` | [post_result_screen.dart](../lib/features/community/presentation/screens/post_result_screen.dart) | differs | Source includes “Your post was published”. Board #6FA8FF has no literal in core theme. Verify local fills and compositing. |
| 6. With a photo: review · `DkCmReview.dc.html` | [post_result_screen.dart](../lib/features/community/presentation/screens/post_result_screen.dart) | differs | Source includes “Saved for review”. Board #6FA8FF has no literal in core theme. Verify local fills and compositing. |

### 22. Community → report, block, appeal

| Screen and board | App file | Status | Difference or evidence gap |
|---|---|---|---|
| 1. Post options · `DkCmOptions.dc.html` | [post_detail_screen.dart](../lib/features/community/presentation/screens/post_detail_screen.dart) | differs | Source includes “Comments”. No exact Dart literal for “Sent privately to moderators.”. Check composed or data-driven text. |
| 2. Report · `DkCmReport.dc.html` | [report_sheet.dart](../lib/features/community/presentation/widgets/report_sheet.dart) | differs | Source includes “Report post”. Board #6FA8FF has no literal in core theme. Verify local fills and compositing. |
| 3. Report received · `DkCmReported.dc.html` | [report_sheet.dart](../lib/features/community/presentation/widgets/report_sheet.dart) | differs | Source includes “Report received”. Board #6FA8FF has no literal in core theme. Verify local fills and compositing. |
| 4. Block · `DkCmBlock.dc.html` | [user_profile.dart](../lib/core/models/user_profile.dart) | differs | “Member” appears in [consent_gate.dart](../lib/core/widgets/consent_gate.dart) outside this file. Board #6FA8FF has no literal in core theme. Verify local fills and compositing. |
| 5. Decisions · `DkCmDecisions.dc.html` | [community_moderation_screen.dart](../lib/features/community/presentation/screens/community_moderation_screen.dart) | differs | Source includes “Moderation decisions”. No exact Dart literal for “Reason: Spam or scam”. Check composed or data-driven text. |
| 6. Appeal · `DkCmAppeal.dc.html` | [community_moderation_screen.dart](../lib/features/community/presentation/screens/community_moderation_screen.dart) | differs | Source includes “Appeal”. Board #6FA8FF has no literal in core theme. Verify local fills and compositing. |
| 7. No decisions · `DkCmDecisionsNone.dc.html` | [community_moderation_screen.dart](../lib/features/community/presentation/screens/community_moderation_screen.dart) | differs | Source includes “Moderation decisions”. Board #6FA8FF has no literal in core theme. Verify local fills and compositing. |
| Comment options · `DkCmCommentOptions.dc.html` | [comments_screen.dart](../lib/features/community/presentation/screens/comments_screen.dart) | differs | Source includes “Comments”. No exact Dart literal for “This comment”. Check composed or data-driven text. |
| Dark: your post and comment · `DkRowOwn.dc.html` | [post_detail_screen.dart](../lib/features/community/presentation/screens/post_detail_screen.dart) | differs | Own post and comment actions share this board. Compare edit and deletion dialogs against post_detail_screen.dart and comments_screen.dart. |

### 23. Help button → crisis help

| Screen and board | App file | Status | Difference or evidence gap |
|---|---|---|---|
| 1. Help home · `DkCrHub.dc.html` | [crisis_screens.dart](../lib/features/crisis/presentation/screens/crisis_screens.dart) | differs | Emergency number 112 and non-Nigeria handling remain undecided. Preserve existing behavior pending direction. |
| 2. Support pop-up · `DkCrSupport.dc.html` | [crisis_screens.dart](../lib/features/crisis/presentation/screens/crisis_screens.dart) | differs | Source includes “Today”. Board #6FA8FF has no literal in core theme. Verify local fills and compositing. |
| 3. Next of kin · `DkCrContact.dc.html` | [crisis_screens.dart](../lib/features/crisis/presentation/screens/crisis_screens.dart) | differs | Board specifies emergency services (112). Confirm the number and country rules before changing any contact action. |
| 4. Professional help · `DkCrPro.dc.html` | [crisis_screens.dart](../lib/features/crisis/presentation/screens/crisis_screens.dart) | differs | Source includes “Professional support”. Board #6FA8FF has no literal in core theme. Verify local fills and compositing. |
| 5. Follow-up · `DkCrFollow.dc.html` | [crisis_screens.dart](../lib/features/crisis/presentation/screens/crisis_screens.dart) | differs | Source includes “Just checking in”. Board #6FA8FF has no literal in core theme. Verify local fills and compositing. |
| Add next of kin · `DkOnKin.dc.html` | [next_of_kin_panel.dart](../lib/features/crisis/presentation/widgets/next_of_kin_panel.dart) | differs | Source includes “Next of kin”. No exact Dart literal for “For example, sister”. Check composed or data-driven text. |

### 24. Help → safety plan

| Screen and board | App file | Status | Difference or evidence gap |
|---|---|---|---|
| 1. No plan yet · `DkCrPlanEmpty.dc.html` | [crisis_screens.dart](../lib/features/crisis/presentation/screens/crisis_screens.dart) | differs | Source includes “Safety plan”. Board #6FA8FF has no literal in core theme. Verify local fills and compositing. |
| 2. Step 1 · `DkCrPlan1.dc.html` | [crisis_screens.dart](../lib/features/crisis/presentation/screens/crisis_screens.dart) | differs | Source includes “These are your early warning signs. Knowing them helps you prepare.”. No exact Dart literal for “What tells you a hard moment is coming?”. Check composed or data-driven text. |
| 3. Step 2 · `DkCrPlan2.dc.html` | [crisis_screens.dart](../lib/features/crisis/presentation/screens/crisis_screens.dart) | differs | Source includes “Choose things that have helped before, even a little.”. No exact Dart literal for “What helps you feel a little steadier?”. Check composed or data-driven text. |
| 4. Step 3 · `DkCrPlan3.dc.html` | [crisis_screens.dart](../lib/features/crisis/presentation/screens/crisis_screens.dart) | differs | Source includes “Small distractions can give your mind room to breathe.”. No exact Dart literal for “What can take your mind off things?”. Check composed or data-driven text. |
| 5. Step 4 · `DkCrPlan4.dc.html` | [crisis_screens.dart](../lib/features/crisis/presentation/screens/crisis_screens.dart) | differs | Source includes “These are people who care about you.”. No exact Dart literal for “Who can you reach out to?”. Check composed or data-driven text. |
| 6. Step 5 · `DkCrPlan5.dc.html` | [crisis_screens.dart](../lib/features/crisis/presentation/screens/crisis_screens.dart) | differs | Source includes “Add professional support if you have it. This step is optional.”. No exact Dart literal for “Who supports your care?”. Check composed or data-driven text. |
| 7. Step 6 · `DkCrPlan6.dc.html` | [crisis_screens.dart](../lib/features/crisis/presentation/screens/crisis_screens.dart) | differs | Source includes “Choose ways to reduce risk around you.”. No exact Dart literal for “How can your space feel safer?”. Check composed or data-driven text. |
| 8. Saved · `DkDoneSafety.dc.html` | [crisis_screens.dart](../lib/features/crisis/presentation/screens/crisis_screens.dart) | differs | Source includes “You can view it anytime from the home screen or settings.”. No exact Dart literal for “Your safety plan is ready”. Check composed or data-driven text. |
| 9. My plan · `DkCrPlanView.dc.html` | [crisis_screens.dart](../lib/features/crisis/presentation/screens/crisis_screens.dart) | differs | Source includes “My safety plan”. No exact Dart literal for “Last updated today”. Check composed or data-driven text. |

### 25. Help → grounding or breathing

| Screen and board | App file | Status | Difference or evidence gap |
|---|---|---|---|
| 1. Grounding 1 · `DkCrGround1.dc.html` | [crisis_screens.dart](../lib/features/crisis/presentation/screens/crisis_screens.dart) | differs | Source includes “Look around you. Name them slowly. There is no rush.”. Board #6FA8FF has no literal in core theme. Verify local fills and compositing. |
| 2. Grounding 2 · `DkCrGround2.dc.html` | [crisis_screens.dart](../lib/features/crisis/presentation/screens/crisis_screens.dart) | differs | Source includes “Notice textures near you. Keep breathing.”. Board #6FA8FF has no literal in core theme. Verify local fills and compositing. |
| 3. Grounding 3 · `DkCrGround3.dc.html` | [crisis_screens.dart](../lib/features/crisis/presentation/screens/crisis_screens.dart) | differs | Source includes “Listen gently. Let sounds come to you.”. Board #6FA8FF has no literal in core theme. Verify local fills and compositing. |
| 4. Grounding 4 · `DkCrGround4.dc.html` | [crisis_screens.dart](../lib/features/crisis/presentation/screens/crisis_screens.dart) | differs | Source includes “Notice any scent, even a small one.”. Board #6FA8FF has no literal in core theme. Verify local fills and compositing. |
| 5. Grounding 5 · `DkCrGround5.dc.html` | [crisis_screens.dart](../lib/features/crisis/presentation/screens/crisis_screens.dart) | differs | Source includes “Notice one taste or the feeling in your mouth.”. Board #6FA8FF has no literal in core theme. Verify local fills and compositing. |
| 6. Grounding done · `DkDoneGrounding.dc.html` | [crisis_screens.dart](../lib/features/crisis/presentation/screens/crisis_screens.dart) | differs | Source includes “You did it”. No exact Dart literal for “Add a trusted contact”. Check composed or data-driven text. |
| 7. Breathing · `DkCrBreathe.dc.html` | [crisis_screens.dart](../lib/features/crisis/presentation/screens/crisis_screens.dart) | differs | Source includes “Breathe”. Board #6FA8FF has no literal in core theme. Verify local fills and compositing. |
| 8. Breathing done · `DkDoneBreathing.dc.html` | [crisis_screens.dart](../lib/features/crisis/presentation/screens/crisis_screens.dart) | missing | Better, Same and Restart exist. Worse and its help branch are missing. Owner decision required. |

### 26. Reminders and pop-ups, anywhere

| Screen and board | App file | Status | Difference or evidence gap |
|---|---|---|---|
| 1. Reminders · `DkPopRemind.dc.html` | [notification_permission_sheet.dart](../lib/features/notifications/presentation/widgets/notification_permission_sheet.dart) | differs | Source includes “Actions”. Board #6FA8FF has no literal in core theme. Verify local fills and compositing. |
| 2. Phone notifications · `DkPopPhone.dc.html` | [push_notification_service.dart](../lib/core/services/push_notification_service.dart) | differs | Source includes “Cozy Health”. No exact Dart literal for “Check in with how you are feeling today.”. Check composed or data-driven text. |
| 3. Actions · `DkPopActions.dc.html` | [quick_actions_sheet.dart](../lib/features/home/presentation/widgets/quick_actions_sheet.dart) | differs | [Android comparison](../build/design-check/phase2/pair-DkPopActions.png) · Cancel ends the sheet and dismisses it without selection. No close X. Contact next of kin is an additional row. |
| 4. Short messages · `DkPopToasts.dc.html` | [app_snackbar.dart](../lib/core/widgets/app_snackbar.dart) | differs | [Android comparison](../build/design-check/phase2/pair-DkPopToasts.png) · Saved sits just below the status bar with a green tick and no X. The latest direction overrides the board. Notices allow a vertical swipe and expire after three seconds. |

### 27. Pop-ups, messages and small states

| Screen and board | App file | Status | Difference or evidence gap |
|---|---|---|---|
| Optional update · `DkSoftUpdate.dc.html` | [app_availability_gate.dart](../lib/core/widgets/app_availability_gate.dart) | differs | Source includes “New version available.”. No exact Dart literal for “A lighter evening”. Check composed or data-driven text. |
| Discard recording · `DkVoiceDiscard.dc.html` | [voice_recorder_popup.dart](../lib/core/audio/voice_recorder_popup.dart) | differs | Source includes “Your journal”. No exact Dart literal for “Finished the report and took a walk after. I felt lighter by the evening.”. Check composed or data-driven text. |
| Remove next of kin · `DkKinRemove.dc.html` | [next_of_kin_panel.dart](../lib/features/crisis/presentation/widgets/next_of_kin_panel.dart) | differs | Source includes “Next of kin”. Board #6FA8FF has no literal in core theme. Verify local fills and compositing. |
| Replace next of kin · `DkKinReplace.dc.html` | [next_of_kin_panel.dart](../lib/features/crisis/presentation/widgets/next_of_kin_panel.dart) | differs | Source includes “Next of kin”. Board #6FA8FF has no literal in core theme. Verify local fills and compositing. |
| Guest: save a contact · `DkKinGuest.dc.html` | [next_of_kin_panel.dart](../lib/features/crisis/presentation/widgets/next_of_kin_panel.dart) | differs | Source includes “Next of kin”. Board #6FA8FF has no literal in core theme. Verify local fills and compositing. |
| Account changed · `DkAcctChanged.dc.html` | [security_blur.dart](../lib/core/widgets/security_blur.dart) | differs | Source includes “Account changed”. Board #6FA8FF has no literal in core theme. Verify local fills and compositing. |
| Notification gone · `DkNotifGone.dc.html` | [notification_detail_screen.dart](../lib/features/notifications/presentation/screens/notification_detail_screen.dart) | differs | Source includes “Notification”. Board #6FA8FF has no literal in core theme. Verify local fills and compositing. |
| Assessments error · `DkQzErr.dc.html` | [quiz_selection_screen.dart](../lib/features/quiz/presentation/screen/quiz_selection_screen.dart) | differs | Source includes “Assessments”. Board #6FA8FF has no literal in core theme. Verify local fills and compositing. |
| No assessments · `DkQzNone.dc.html` | [quiz_selection_screen.dart](../lib/features/quiz/presentation/screen/quiz_selection_screen.dart) | differs | Source includes “Assessments”. Board #6FA8FF has no literal in core theme. Verify local fills and compositing. |
| Insights error · `DkLoadErrInsights.dc.html` | [insights_feed.dart](../lib/features/insights/presentation/widgets/insights_feed.dart) | differs | Source includes “Insights”. No exact Dart literal for “Mood this week”. Check composed or data-driven text. |
| Community error · `DkLoadErrComm.dc.html` | [community_hub_screen.dart](../lib/features/community/presentation/screens/community_hub_screen.dart) | differs | Source includes “Please check your connection and retry.”. No exact Dart literal for “Latest posts”. Check composed or data-driven text. |

### 28. Notifications

| Screen and board | App file | Status | Difference or evidence gap |
|---|---|---|---|
| Inbox · `DkNtInbox.dc.html` | [notifications_screen.dart](../lib/features/notifications/presentation/screens/notifications_screen.dart) | differs | Source includes “Notifications”. No exact Dart literal for “Check in with how you are feeling today.”. Check composed or data-driven text. |
| One notification · `DkNtDetail.dc.html` | [notification_detail_screen.dart](../lib/features/notifications/presentation/screens/notification_detail_screen.dart) | differs | Source includes “Notification”. No exact Dart literal for “A result was shared with you”. Check composed or data-driven text. |
| Empty inbox · `DkNtEmpty.dc.html` | [notifications_screen.dart](../lib/features/notifications/presentation/screens/notifications_screen.dart) | differs | Board “No new notifications for now. Check back later.” versus nearby source wording “No new notifications for now. Check back later”. Verify the active branch. |
| Turned off · `DkNtDenied.dc.html` | [notification_denied_sheet.dart](../lib/features/notifications/presentation/widgets/notification_denied_sheet.dart) | differs | Source includes “Notifications”. No exact Dart literal for “Check in with how you are feeling today.”. Check composed or data-driven text. |
| Other phone alerts · `DkNtPhone.dc.html` | [push_notification_service.dart](../lib/core/services/push_notification_service.dart) | differs | Source includes “Cozy Health”. No exact Dart literal for “Someone liked your post.”. Check composed or data-driven text. |

### 29. Plans → manage, restore, student

| Screen and board | App file | Status | Difference or evidence gap |
|---|---|---|---|
| Your plan · `DkPlSub.dc.html` | [subscription_screen.dart](../lib/features/settings/presentation/screens/subscription_screen.dart) | differs | Source includes “Your plan”. Board #6FA8FF has no literal in core theme. Verify local fills and compositing. |
| Cancel · `DkPlCancel.dc.html` | [cancel_subscription_screen.dart](../lib/features/settings/presentation/screens/cancel_subscription_screen.dart) | differs | Source includes “Cancel subscription”. Board #6FA8FF has no literal in core theme. Verify local fills and compositing. |
| Restore purchases · `DkPlRestore.dc.html` | [restore_purchases_screen.dart](../lib/features/settings/presentation/screens/restore_purchases_screen.dart) | differs | Source includes “Restore purchases”. Board #6FA8FF has no literal in core theme. Verify local fills and compositing. |
| Student check · `DkPlStudent.dc.html` | [student_verification_screen.dart](../lib/features/settings/presentation/screens/student_verification_screen.dart) | differs | Source includes “Student verification”. Board #6FA8FF has no literal in core theme. Verify local fills and compositing. |
| School email code · `DkPlStudentCode.dc.html` | [student_verification_screen.dart](../lib/features/settings/presentation/screens/student_verification_screen.dart) | differs | Source includes “Student verification”. Board #6FA8FF has no literal in core theme. Verify local fills and compositing. |
| Verified · `DkPlStudentOk.dc.html` | [student_verification_screen.dart](../lib/features/settings/presentation/screens/student_verification_screen.dart) | differs | Source includes “Student verification”. No exact Dart literal for “Same features as Premium”. Check composed or data-driven text. |

### 30. Settings → notifications and privacy

| Screen and board | App file | Status | Difference or evidence gap |
|---|---|---|---|
| 1. Notifications · `DkStNotif.dc.html` | [notification_preferences_screen.dart](../lib/features/settings/presentation/screens/notification_preferences_screen.dart) | differs | Source includes “Notifications”. Board #6FA8FF has no literal in core theme. Verify local fills and compositing. |
| 2. Set a reminder · `DkStReminder.dc.html` | [notification_preferences_screen.dart](../lib/features/settings/presentation/screens/notification_preferences_screen.dart) | differs | Source includes “Notifications”. No exact Dart literal for “Mood check-in reminder”. Check composed or data-driven text. |
| 3. If phone alerts are off · `DkStNotifOff.dc.html` | [notification_preferences_screen.dart](../lib/features/settings/presentation/screens/notification_preferences_screen.dart) | differs | Source includes “Notifications”. No exact Dart literal for “Your inbox still works. Turn alerts on in phone settings if you want them.”. Check composed or data-driven text. |
| 4. Privacy · `DkStPrivacy.dc.html` | [privacy_settings_screen.dart](../lib/features/settings/presentation/screens/privacy_settings_screen.dart) | differs | Source includes “Privacy”. Board #6FA8FF has no literal in core theme. Verify local fills and compositing. |
| 5. Blocked users · `DkStBlocked.dc.html` | [blocked_users_screen.dart](../lib/features/settings/presentation/screens/blocked_users_screen.dart) | differs | Source includes “Blocked users”. Board #6FA8FF has no literal in core theme. Verify local fills and compositing. |
| 6. No one blocked · `DkStBlockedNone.dc.html` | [blocked_users_screen.dart](../lib/features/settings/presentation/screens/blocked_users_screen.dart) | differs | Source includes “Blocked users”. Board #6FA8FF has no literal in core theme. Verify local fills and compositing. |

### 31. Settings → look and accessibility

| Screen and board | App file | Status | Difference or evidence gap |
|---|---|---|---|
| Dark: section 31 · `DkRow31.dc.html` | [appearance_settings_screen.dart](../lib/features/settings/presentation/screens/appearance_settings_screen.dart) | differs | Composite. Compare with light section 31. Selected tabs must use SetHome1. |

### 32. Settings → account

| Screen and board | App file | Status | Difference or evidence gap |
|---|---|---|---|
| Dark: section 32 · `DkRow32.dc.html` | [profile_view_screen.dart](../lib/features/settings/presentation/screens/profile_view_screen.dart) | differs | Composite. Compare with light section 32. Selected tabs must use SetHome1. |

### 33. Settings → your data

| Screen and board | App file | Status | Difference or evidence gap |
|---|---|---|---|
| Dark: section 33 · `DkRow33.dc.html` | [data_export_screen.dart](../lib/features/settings/presentation/screens/data_export_screen.dart) | differs | Composite. Compare with light section 33. Selected tabs must use SetHome1. |

### 34. Settings → help, about and legal

| Screen and board | App file | Status | Difference or evidence gap |
|---|---|---|---|
| Dark: section 34 · `DkRow34.dc.html` | [help_center_screen.dart](../lib/features/settings/presentation/screens/help_center_screen.dart) | differs | Composite. Compare with light section 34. Selected tabs must use SetHome1. |

### 35. Terms and Privacy documents

| Screen and board | App file | Status | Difference or evidence gap |
|---|---|---|---|
| Dark: section 35 · `DkRow35.dc.html` | [terms_policies_screen.dart](../lib/features/settings/presentation/screens/terms_policies_screen.dart) | differs | [Android comparison](../build/design-check/phase3-revised/index.html#DkLgDoc). Dark composite. Bundled Privacy and Terms use the same real document layout. Different text, dates and footers. Also see the Terms load failure. |

### 36. Screens that can block the app

| Screen and board | App file | Status | Difference or evidence gap |
|---|---|---|---|
| Dark: section 36 · `DkRow36.dc.html` | [security_gate.dart](../lib/core/security_gate.dart) | differs | [Android comparison](../build/design-check/phase3-revised/index.html#DkGtTerms). Dark composite. Only the terms gate is in scope. A single inline consent document and disabled Accept preserve current rules. |

### 37. Restore, streak, offline and photo

| Screen and board | App file | Status | Difference or evidence gap |
|---|---|---|---|
| Dark: section 37 · `DkRow37.dc.html` | [restore_screen.dart](../lib/features/auth/presentation/screens/restore_screen.dart) | differs | Composite. Compare with light section 37. Check independent overlays and dark surfaces in the corresponding light rows. |

### 38. Phone permissions

| Screen and board | App file | Status | Difference or evidence gap |
|---|---|---|---|
| Dark: section 38 · `DkRow38.dc.html` | [voice_recording_screen.dart](../lib/features/journal/presentation/screens/voice_recording_screen.dart) | differs | Composite. Compare with light section 38. Check independent overlays and dark surfaces in the corresponding light rows. |

### 39. Android system prompts

| Screen and board | App file | Status | Difference or evidence gap |
|---|---|---|---|
| Dark: section 39 · `DkRow39.dc.html` | [notification_permission_sheet.dart](../lib/features/notifications/presentation/widgets/notification_permission_sheet.dart) | differs | Composite. Compare with light section 39. Check independent overlays and dark surfaces in the corresponding light rows. |

### 40. Errors, session, device warning, affirmation

| Screen and board | App file | Status | Difference or evidence gap |
|---|---|---|---|
| Dark: section 40 · `DkRow40.dc.html` | [session_expired_sheet.dart](../lib/core/widgets/session_expired_sheet.dart) | differs | Composite. Compare with light section 40. Check independent overlays and dark surfaces in the corresponding light rows. |
| Activity: could not load · `DkErActivity.dc.html` | [activity_screens.dart](../lib/features/activity/presentation/screens/activity_screens.dart) | differs | Source includes “Your activity”. No exact Dart literal for “━ This week   ┄ Last week”. Check composed or data-driven text. |

### 41. Loading states

| Screen and board | App file | Status | Difference or evidence gap |
|---|---|---|---|
| Dark: section 41 · `DkRow41.dc.html` | [skeleton_loader.dart](../lib/core/widgets/skeleton_loader.dart) | differs | Composite. Compare with light section 41. Check independent overlays and dark surfaces in the corresponding light rows. |

### 44. Payments, sharing and other pop-ups

| Screen and board | App file | Status | Difference or evidence gap |
|---|---|---|---|
| Dark: section 44 · `DkRow44.dc.html` | [purchase_problem.dart](../lib/features/settings/presentation/widgets/purchase_problem.dart) | differs | Composite. Compare with light section 44. Check independent overlays and dark surfaces in the corresponding light rows. |

### 45. Empty screens

| Screen and board | App file | Status | Difference or evidence gap |
|---|---|---|---|
| Dark: empty screens · `DkRowEmpty.dc.html` | [empty_state.dart](../lib/core/widgets/empty_state.dart) | differs | Composite. Compare with light section 45. Check independent overlays and dark surfaces in the corresponding light rows. |

### 46. Failure messages (exact app wording)

| Screen and board | App file | Status | Difference or evidence gap |
|---|---|---|---|
| Failure messages · `DkMessages.dc.html` | [friendly_error.dart](../lib/core/widgets/friendly_error.dart) | differs | Compare each failure against its originating feature as well as FriendlyError. Dynamic server messages cannot be verified from literals. |

## Tablet

### Tablet and iPad: every screen, light on the left, dark on the right

| Screen and board | App file | Status | Difference or evidence gap |
|---|---|---|---|
| Tablet onboarding (press Play) · `TabletOnboarding.dc.html` | [onboarding_screen.dart](../lib/features/onboarding/presentation/screens/onboarding_screen.dart) | differs | PageView exists. Check sideways composition and continuous dot progress during partial swipes. |
| Tablet 1: 1. Splash to 6. Insights: sleep (light left, dark right) · `TabletAll1.dc.html` | [main_screen.dart](../lib/features/home/presentation/screens/main_screen.dart) | differs | Phase 1 removes rail and top tabs from the main shell. Real iPad verification remains open. Check both orientations. |
| Tablet 2: 7. Insights: activity to 1. Settings and sharing (light left, dark right) · `TabletAll2.dc.html` | [main_screen.dart](../lib/features/home/presentation/screens/main_screen.dart) | differs | Phase 1 removes rail and top tabs from the main shell. Real iPad verification remains open. Check both orientations. |
| Tablet 3: 2. Access log to 3. Report received (light left, dark right) · `TabletAll3.dc.html` | [main_screen.dart](../lib/features/home/presentation/screens/main_screen.dart) | differs | Phase 1 removes rail and top tabs from the main shell. Real iPad verification remains open. Check both orientations. |
| Tablet 4: 4. Block to Inbox (light left, dark right) · `TabletAll4.dc.html` | [main_screen.dart](../lib/features/home/presentation/screens/main_screen.dart) | differs | Phase 1 removes rail and top tabs from the main shell. Real iPad verification remains open. Check both orientations. |
| Tablet 5: One notification to App lock (light left, dark right) · `TabletAll5.dc.html` | [main_screen.dart](../lib/features/home/presentation/screens/main_screen.dart) | differs | Phase 1 removes rail and top tabs from the main shell. Real iPad verification remains open. Check both orientations. |
| Tablet 6: Journal PIN to 11. Entry not deleted (light left, dark right) · `TabletAll6.dc.html` | [main_screen.dart](../lib/features/home/presentation/screens/main_screen.dart) | differs | Phase 1 removes rail and top tabs from the main shell. Real iPad verification remains open. Check both orientations. |

## Flow

### Main

| Screen and board | App file | Status | Difference or evidence gap |
|---|---|---|---|
| App flow chart: every flow · `AppFlow.dc.html` | [app_router.dart](../lib/core/routing/app_router.dart) | differs | The diagram groups states as destinations. The router redirects assistant to Provider and uses JournalScreen for both journal routes. Check in-page transitions separately. |

## Phase 4 (2026-12-30)
Checked with `test/previews/phase4.dart`. Remaining: Insights first screen differs from InMood; voice, share and delete screens not compared; journal keeps its extra filter button, prompt categories and Edit action.
