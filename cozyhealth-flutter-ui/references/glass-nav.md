# Liquid glass tab bar

Status: recommended defaults below are NOT yet approved. Confirm with the owner before building decisions marked (confirm).

## Current structure (verify in source)
- `lib/features/home/presentation/screens/main_screen.dart`: tabs Home, Activity, Provider, Community, Settings in an `IndexedStack`; visited tabs stay mounted; only the selected tab has `TickerMode` enabled. `CustomBottomNavigationBar` sits in `Scaffold.bottomNavigationBar`. No `extendBody`.
- Bottom-right column with Crisis and Actions floats above the bar. It is hidden on Provider and whenever the keyboard inset is nonzero. Actions opens a sheet; long-press opens crisis contact.
- `providerTourKey` attaches to nav index 2 for `FeatureTour`.
- Bar: `lib/core/widgets/bottom_navigation_bar.dart`. Label size 11 scaled by text scale; measurement logic and horizontal-scroll overflow exist. Selection haptic and `motionDuration` are wired.
- Must keep: class name and constructor (`currentIndex`, `onTap`, `providerTourKey`, `showProvider`), `AppPressable` semantics, `AppHaptics.selection()`, reduced motion.

## Bottom clearance today (must unify)
- Home, Activity, Community: `wellnessFloatingClearance(context)`
- Settings: `AppScaffoldPadding.tabScrollBottom` = fixed 24
- Provider: 0 or a small gap, plus an inline composer (`provider_hub_screen.dart` near line 989)
None measure the bar. Replace with one helper that returns bar height plus margins, used by every tab root. The Provider composer must sit above the bar; when the keyboard opens, hide the bar.

## Recommended defaults
1. Material: `BackdropFilter` blur with tint, specular rim, soft shadow (Option A). Pure Flutter, one blur per surface. (confirm)
2. Platforms: both, with opaque fallback. (confirm)
3. Keep Actions in its current position. Do not move it into a new round button.
4. Skip drag-to-scrub and shrink-on-scroll. Keep the sliding lens pill only.
5. New `GlassTokens` class following the `WellnessTokens` pattern: blur sigma, tint alpha per mode (0.7 or higher for text safety), rim alpha, shadow, bar height, margins, lens size, spring duration.
6. Crisis and Actions stay opaque.

## Fallback to opaque bar when
high contrast, reduce transparency (if added), text scale beyond what labels fit, or performance mode. Opaque fill uses existing `navBarLight` / `navBarDark` with a visible border.

## Packages
`liquid_glass_renderer` 1.0 prerelease needs Flutter 3.47+ (project is 3.47.8) and Flutter GPU, which is in preview and not enabled anywhere in this project. Do not adopt without owner approval and device profiling. Check the current package docs first.

## Tests (AGENTS.md)
Update nav fixtures and finders only for this approved change. Cover: tab switching, haptics, tour key target, large text fallback, high contrast fallback, reduced motion, Provider composer with keyboard, last list item reachable above the bar on every tab.
