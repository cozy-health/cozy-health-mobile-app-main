# Liquid Glass navigation

Source baseline: release-readiness checkout, commit `f736b60a3be2caa27764322c1ed67002f3eb3dbd`. The new branch stages changes for review and remains unmerged.

## Current structure

- `lib/features/home/presentation/screens/main_screen.dart:53–112` probes native support through `CustomBottomNavigationBar.nativeTabDevice()`. `ios/Runner/AppDelegate.swift:14–34` reports phone or pad on iOS 26 and later. Native tabs require a supported device, no rail, no high contrast, and scaled 12-point text at or below 17. Eligible iPad layouts at least 760 logical pixels wide place native tabs at the top.
- `lib/core/widgets/bottom_navigation_bar.dart:94–116,385–435` dispatches to `_NativeTabBar` or draws Flutter navigation. The native widget embeds a `UiKitView` backed by the Swift `CozyNativeTabs` platform view, which uses `UITabBar` and `UIVisualEffectView` with `UIGlassEffect(.regular)`. Reduce Transparency switches the material to a system background. Android and iOS fallback use the Flutter bar or the Flutter rail, depending on layout. See `ios/Runner/AppDelegate.swift:198–289`.
- `MainScreen` enables `Scaffold.extendBody` only when `floatingBottomTabs = nativeTabs && !topTabs`. The same condition sets `WellnessFloatingNavigation`. The keyboard inset hides the body shortcuts and docked Actions. The shell still assigns its bottom navigation widget while the keyboard is open. See `main_screen.dart:74–112,131–155,335–338`.
- On iPhone Home with the native bottom dock, `CozyGlassShortcut` renders Actions and the next-of-kin control via a platform view backed by `UIButton.Configuration.glass()`. At widths of at least 370 logical pixels, Actions is beside the native dock. Below that width it is in the floating shortcut column. Other layouts use the corresponding opaque body, dock, or rail controls. The Home glass next-of-kin button opens the contact route directly and offers Quick calm as its secondary action. See `main_screen.dart:75–109,188–249,354–362`, `lib/core/widgets/cozy_glass_shortcut.dart:53–67`, and `ios/Runner/AppDelegate.swift:89–119`.
- The Flutter Provider button carries `providerTourKey` on its `AppPressable`. The native path places a noninteractive Flutter target over the Provider segment. Both selection paths use `MainScreen._selectTab` and its selection haptic. The tour also uses the current shortcut keys. See `bottom_navigation_bar.dart:250–261,409–425`, `main_screen.dart:345–362`, and `lib/features/home/presentation/widgets/feature_tour.dart:39–46,117–142`.

### Current bottom clearance

| Tab | Native bottom dock | Flutter bottom bar |
| --- | --- | --- |
| Home, Activity, Community | Disable the inner bottom SafeArea and use `wellnessFloatingClearance(context)`. The helper adds inherited bottom MediaQuery padding to the shortcut allowance. | Keep the inner bottom SafeArea and use the same helper. The non-extended outer Scaffold reserves bar height. |
| Settings | Keeps its bottom SafeArea and adds 24 logical pixels to its scroll padding via `AppScaffoldPadding.tabScrollBottom`. | Same screen padding and SafeArea. The outer Scaffold reserves bar height. |
| Provider | Keeps its bottom SafeArea. The Messages composer follows the expanded conversation in the detail column, inside that SafeArea. | Same column and SafeArea. The outer Scaffold reserves bar height. |

The top native bar and rail do not extend the body under bottom navigation. Source: `lib/core/widgets/wellness_panel.dart:40–63`, `lib/core/widgets/app_scaffold_padding.dart:3–7`, `lib/features/home/presentation/screens/home_screen.dart:240–241,298–303`, `lib/features/activity/presentation/screens/activity_screens.dart:61–86`, `lib/features/community/presentation/screens/community_hub_screen.dart:77–86`, `lib/features/settings/presentation/screens/settings_screen.dart:31–38`, and `lib/features/settings/presentation/screens/provider_hub_screen.dart:426–519,983–1010`.

## Flutter bottom navigation on this branch

- Preserve native iOS tabs. Apply the glass treatment only to the Flutter bottom-bar path on Android and eligible fallback layouts. Use one `BackdropFilter` per surface and no package. Keep the existing opaque Flutter bar for high contrast, very large text, or labels that do not fit.
- The shared body-extension decision includes the Flutter glass bar. The Scaffold measures the capsule, margins, and stable bottom safe area together. The shell hides the glass bar while the bottom keyboard inset is nonzero and keeps its layout slot, so Scaffold reserves the greater of the bar height and the keyboard inset.
- The fit check reserves 2 logical pixels per label edge, independently of the selection lens. With the Outfit fixture at default scale and zero horizontal safe insets, the five tabs fit from approximately 342.85 logical pixels. At 360, 1.3× text uses the opaque bar.
- The Flutter path retains its opaque Crisis and Actions controls and positions them above the bar. The native shortcut path retains its existing material and placement. The Flutter capsule uses one sliding lens, with tab activation and the Provider tour target on `AppPressable`.
- The Flutter fallback defaults to glass on iOS and opaque on Android. `--dart-define=FLUTTER_GLASS_NAV=true` opts in on Android, and `--dart-define=FLUTTER_GLASS_NAV=false` forces opaque on both. Change `_androidDefault` in `lib/core/theme/glass_tokens.dart` to enable Android by default after device acceptance. The native bar has its own Reduce Transparency handling; the Flutter fallback uses high contrast, text scaling and measured label fit.
- Follow the focused test policy in `AGENTS.md`. The pinned CI Flutter version is 3.47.8. Cover tab switching, the tour key, opaque fallbacks, reduced motion, the Provider composer with the keyboard, and the last item on each tab.
