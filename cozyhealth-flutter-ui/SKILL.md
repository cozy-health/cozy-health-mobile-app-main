---
name: cozyhealth-flutter-ui
description: Build, restyle or review Flutter UI for the CozyHealth mobile app (cozy-health-mobile-app-main-main). Use whenever creating or changing any screen, widget, theme, bottom navigation bar, glass or blur surface, empty/error/loading state, form, sheet or layout in this app, or when the user mentions UI, design, polish, spacing, colors, nav bar, liquid glass or accessibility for CozyHealth, even without the word "design". Enforces reuse of the existing token system and shared widgets, mental-health-appropriate design, and accessibility rules.
---

# CozyHealth Flutter UI

CozyHealth is a mental health app. People open it while stressed, tired or anxious. Every UI choice must pass one test: does it lower the cost of using the app when the user can least afford it?

The app already has a token system, shared widgets and accessibility plumbing. Your job is to reuse them, not to add a parallel system. Most "UI problems" here are drift from existing pieces, not missing pieces.

> This skill is based on an audit of `develop` at `f698a864f5f2` (Flutter 3.47.8). Token values and widget lists can go stale. Before using any value from the references, re-read the source file named next to it.

## Workflow

1. Identify the feature area and which token set it uses (see `references/tokens.md`). Do not mix token sets inside one screen.
2. Read the token files and the shared widgets you intend to use. Never trust remembered values.
3. Find the closest existing screen from the same feature and match its structure (`references/screen-patterns.md`).
4. Build using shared widgets and tokens only (`references/components.md`).
5. Handle all states: loading, empty, error, offline, large text, dark mode, high contrast, reduced motion.
6. Run the checklist in `references/a11y-checklist.md`.
7. Follow the repo's test policy (below). Update fixtures only for approved UI changes.
8. Report what you reused, what you could not reuse and why, and any debt you noticed but did not touch.

## Hard rules

**Tokens and styling**
- Colors come from `context.cozyColors` or the theme. No `Color(0x...)`, no `Colors.*` in screens or widgets. Token definition files are the only exception.
- Text styles come from the theme text styles or `AppTextStyles`. No numeric `fontSize` in screens. Font is Outfit; Georgia only on long-reading surfaces (journal, articles, post detail).
- Spacing, radii, touch sizes and durations come from the feature's token class. If a needed value does not exist, add it to the token class instead of writing a literal.
- No shared shadow scale exists. Do not invent ad-hoc shadows per screen. Add a token first if one is needed.

**Widgets**
- Reuse before building. Do not create a new button, card, field, sheet, chip, skeleton, empty state or error state. Use the canonical widget in `references/components.md`.
- All tappable custom surfaces use `AppPressable` (semantics, 48x48 minimum, haptics).
- Haptics go through `AppHaptics`. Feedback messages go through `AppSnackbar`. Sheets and dialogs go through the Wellness sheet helpers.
- Motion durations go through `motionDuration` so reduced motion returns zero.

**Layout**
- Support text scale up to the app clamp (0.8 to 1.5 multiplier) without clipping or truncating meaning. Scroll instead of shrinking.
- Tab roots reserve bottom space through one shared helper, never a literal number (see `references/glass-nav.md`).
- No hard-coded bottom padding that assumes a bar height.

**Accessibility (non-negotiable)**
- Tap targets at least 48x48. Contrast at least 4.5:1 for text, 3:1 for large text and UI boundaries.
- `#A3A3A3` on white is 2.52:1. Never use the subtle text token for meaningful text on light backgrounds.
- Every gesture has a visible button alternative. Every icon-only control has a semantic label. Selected, checked and expanded states are exposed.
- Respect high-contrast, bold-text and reduce-motion settings already wired at the root.

**Mental-health design rules**
- Quiet, muted, predictable. No bright alerts, sudden animations, or novelty navigation.
- No punitive mechanics. Streaks must be forgiving (a missed day never reads as failure). No celebration screens that cannot be skipped.
- The crisis path stays opaque, high-contrast, always reachable, and never behind a paywall or an upgrade prompt.
- Do not move existing core actions (Crisis, Actions, tabs) without explicit approval. Predictable placement is a feature.
- Copy is plain, calm and non-judgmental. English strings are inline in this app today.

**Glass and blur**
- Glass is allowed only on the main tab bar (and its adjacent round button if approved). Never on crisis surfaces, forms, or text-heavy content.
- One `BackdropFilter` per surface. Never nest blurs.
- Must fall back to the opaque bar on high contrast, reduce transparency, very large text, or when label widths cannot fit.
- Details and decisions: `references/glass-nav.md`.

## Known debt (do not copy, do not refactor unless asked)

- Parallel families: `AppButton` / `AuthPrimaryButton` / assistant `PrimaryButton` + `SecondaryButton`; `WellnessPanel` / `HomeDesignCard` / assistant `WarmPanel`; `CustomTextField` / `AuthTextField`. New code uses the canonical widget for its area and does not add a fourth variant.
- Hot spots for literals: `crisis_screens.dart`, `journal_screen.dart`, `chat_shared_widgets.dart`, `create_post_screen.dart`, `appearance_settings_screen.dart`. Touch them only for the task at hand.
- Two token classes with overlapping values (`MoodRecordingTokens`, `WellnessTokens`). Stay inside the one your feature already uses.
- Placeholders: Phone settings and Connected Apps screens announce unavailable functionality.

## Repo policy (from AGENTS.md, summarized)

- Reproduce the issue, then run focused tests for changed behavior plus direct dependencies. Broaden to the full suite for shared state, dependency changes or uncertain coverage, and say why.
- Keep meaningful coverage for gestures/navigation, themes, large text, responsive layouts and accessibility. Never skip, weaken or delete tests to pass.
- Match the Flutter version and build defines in `.github/workflows` (Flutter 3.47.8). Local widget tests do not prove APK/IPA builds.
- Never call a pending, failed or unrun build complete.

## References

- `references/tokens.md` — color, spacing, type, motion tokens and where they live.
- `references/components.md` — canonical widget per job.
- `references/screen-patterns.md` — screen recipes plus slots for reference images.
- `references/glass-nav.md` — liquid glass tab bar plan, constraints and decisions.
- `references/a11y-checklist.md` — pre-merge checklist with numbers.
- `references/images/` — approved reference screenshots (add yours here).
