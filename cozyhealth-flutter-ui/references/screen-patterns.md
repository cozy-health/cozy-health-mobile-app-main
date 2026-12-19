# Screen patterns

For each pattern, copy the structure of the named reference screen, then adapt content. Add approved reference screenshots to `references/images/` using the file names below and tick them off.

| Pattern | Reference screen in code | Built from | Image slot |
|---|---|---|---|
| Tab root (scroll, header, panels) | `home/home_screen.dart`, `activity/activity_screens.dart` | `WellnessPanel`, `WellnessAction`, bottom clearance helper | `images/tab-root.png` |
| List with filters | `community/community_hub_screen.dart` | `WellnessSegments`, `PostCard`, `EmptyState`, `ListSkeleton` | `images/list-filter.png` |
| Detail / reader | `content/article_detail_screen.dart` | Georgia body, `ReadingProgressBar`, `SaveButton` | `images/detail-reader.png` |
| Form | `auth/*` for auth, `settings/change_password_screen.dart` | `AuthScaffold` / `CustomTextField`, `AppButton` | `images/form.png` |
| Settings index | `settings/settings_screen.dart` | `WellnessAction`, `SettingsProfileCard` | `images/settings-index.png` |
| Sheet | `core/widgets/wellness_sheet.dart` | `WellnessSheet`, `WellnessSheetOption` | `images/sheet.png` |
| Insights / chart | `insights/mood_trend_screen.dart` | `ChartContainer`, `StatCard`, `InsightsStatus` | `images/insights.png` |
| Mood recording | `mood_check_in/mood_feeling_screen.dart` | `MoodRecordingTokens`, `MoodCategoryGrid` | `images/mood.png` |
| Crisis | `crisis/crisis_screens.dart` | Opaque, high contrast, minimal choices | `images/crisis.png` |
| Empty / error / loading | `core/widgets/empty_state.dart`, `friendly_error.dart`, `skeleton_loader.dart` | | `images/states.png` |

## State checklist for every screen
loading, empty, error with retry, offline, guest, large text, dark, high contrast, reduced motion, keyboard open.

## Reference image rules
- References set mood and spacing only. Never copy another app's layout or navigation.
- Prefer calm, muted, low-density references. Avoid neubrutalist, high-contrast-stark, or dense dashboard references.
- Each image gets a one-line note: what to borrow, what to ignore.
