# Canonical widgets per job (verify constructors in source)

Shared: `lib/core/widgets/`. Counts are distinct files using each at audit time.

| Job | Use | Notes |
|---|---|---|
| Press wrapper | `AppPressable` (35) | 48x48 minimum, semantics, haptic option |
| Primary/secondary action | `WellnessAction` (44) in wellness surfaces; `AppButton` (22) in older/general screens; `AuthPrimaryButton` inside auth flows | Do not add a new button class |
| Surface/card | `WellnessPanel` (24) | `tinted` option; avoid `HomeDesignCard`/`WarmPanel` in new code |
| Segmented control | `WellnessSegments` | |
| Bottom sheet | `WellnessSheet` (23) + `WellnessSheetOption` (12), `showWellnessSheet` | Destructive: `WellnessDestructiveAction`, `confirmWellnessAction` |
| Dialog | `showWellnessDialog` | |
| Text input | Auth flows: `AuthTextField`. Elsewhere: `CustomTextField`. | Do not add a third field style |
| Chips | `Chip` (shared, `chip.dart`), `IconChip` | Beware name clash with Material `Chip` |
| Loading | `ScreenSkeleton` (23), `ListSkeleton`, `SkeletonLoader` | Never a bare spinner for full screens |
| Empty | `EmptyState` (13) | `EmptyIllustration`, `IllustratedCard` exist but are unused |
| Error | `FriendlyError` (retry, failure count) | Calm, non-blaming copy |
| Offline | `OfflineStatusBanner`, `NetworkObserver` | |
| Feedback toast | `AppSnackbar` (48 files) | |
| Progress | `ProgressTrack` | pass `semanticLabel` |
| Avatar | `ProfileAvatar` | |
| Sensitive content | `SecurityBlur` | Use on screens showing private records |
| Scroll body | `AppScrollBody` | |
| Charts | `ChartContainer` with `accessibleLabel` + table rows | Required for any new chart |
| Mood art | `MoodArtwork`, `MoodCategoryGrid` | |
| Haptics | `AppHaptics.selection/light/medium` | |
| Bottom nav | `CustomBottomNavigationBar` | Keep class name and constructor API |

Feature-local sets (use inside their feature only): auth (`AuthScaffold`, `AuthTextField`, `InlineMessage`), assistant chat (`ChatInputBar`, `MessageBubble`), community (`PostCard`, `CommentCard`, `UserRow`), content (`ArticleCard*`, `CategoryCard`), insights (`InsightCard`, `StatCard`, `InsightsStatus`), settings (`StorePlanPanel`, `StreakProgressPanel`).
