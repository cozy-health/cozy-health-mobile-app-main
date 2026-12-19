# Tokens (verify each value in source before use)

## Where they live
- Theme and accessors: `lib/core/theme/app_theme.dart`, `cozy_colors.dart` (`context.cozyColors`), `app_colors.dart`, `app_text_styles.dart`, `wellness_tokens.dart`
- Motion: `lib/core/utils/motion.dart` (`motionDuration`, `motionTheme`)
- Text scaling: `lib/core/theme/appearance_preferences.dart` (`AppearanceTextScaler`, clamp 0.8 to 1.5)
- Assets: `assets/svg/` with generated accessors in `lib/gen/assets.gen.dart`

## Which set to use
- Home, Activity, Provider, Community, Settings, sheets, panels: `WellnessTokens`
- Mood recording flow: `MoodRecordingTokens`
- Never mix inside one screen.

## WellnessTokens (snapshot)
page 20, gap 16, small 8, tight 4, contentGap 12, sectionSpacing 20, section 24, radius 24, tileRadius 16, touch 48, actionIcon 24, floatingSize 56, floatingGap 16, floatingInset 16, floatingClearance 152, transition 180ms.
Canvas: light `#FAF8F3`, dark `#0B0D0D`.

## MoodRecordingTokens (snapshot)
tiny 4, small 8, medium 12, large 16, page 20, section 24, touch 48, buttonHeight 52, controlRadius 14, panelRadius 16, pressScale .98, pressDuration 90ms, transitionDuration 200ms.

## CozyColors (snapshot)
crisis `#F25C05` (both modes), surfaces `#FFFFFF` light / `#171717` dark for calendar, journaling and quiz backgrounds, trigger low `#00BC4C`, med/high `#F25C05`.

## Typography (snapshot)
Outfit. displayLarge 32/700, headlineLarge 24/700, headlineMedium 20/600, headlineSmall 18/600, bodyLarge 16/400, bodyMedium 14/400, bodySmall 12, labelLarge 16/600. Button text 16/600, small button/label 14/600.

## Contrast facts (calculated)
- Main text `#373737` on white: 11.90:1
- Muted `#737373` on white: 4.74:1 (passes narrowly; do not lighten)
- Subtle `#A3A3A3` on white: 2.52:1 (fails; decorative or non-essential only)
- Dark: main 17.18:1 on `#171717`, muted 8.74:1, subtle 7.11:1

## Missing (add as tokens if needed, do not hard-code)
Shadow/elevation scale, shared radius scale, glass material values.
