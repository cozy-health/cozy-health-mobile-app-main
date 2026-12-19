# Production tab design implementation

Implemented the approved Home, previous Activity, Provider, Community and Settings direction in the Flutter application, including light and dark themes.

- The brain logo palette is the source of truth: #035FD6, #02B94B, #EEC805, #EF5B07. Older saved accent values migrate to these exact colors. Text-only accent variants meet 4.5:1 contrast on their surfaces.
- Existing routes, repositories, account controls, provider messaging, permissions, sharing and offline caches remain connected. Suggested Home actions still come from saved user preferences.
- Home includes the six full-tile mood controls, reminder without a star, actual seven-day mood history, streak, journal and assessment actions. Narrow widths and enlarged text stack secondary cards. Long first names wrap.
- Activity retains the previous design and real period statistics. Missing chart buckets remain gaps; chart language describes intensity without labeling a higher value as better.
- The shared navigation uses a separated translucent surface, consistent selected states and at least 48 px targets. Existing quick actions and crisis controls remain available.
- Provider uses a compact send icon at enlarged text sizes to keep the composer usable on narrow screens.

Review artifacts: `C:/projects/cozyhealth/output/flutter-redesign/review.html`. PNGs are actual widget-test Flutter renders with the bundled Outfit font. Preview records, provider messages and the long name are test fixtures; production data is not seeded by this change. Full-content images use a 390 x 2400 review viewport so all scrollable sections can be inspected together. Standard viewport captures are 390 x 844; narrow layout checks use 320 x 667 and 200% text.

Verification includes the full Flutter regression suite, dedicated tab layouts in both themes, existing route and empty-state tests, exact palette migration checks, and normal-text contrast checks. The original full-project analyzer baseline contains six warnings in pre-existing generated capture files under `build/`; production `lib` is checked separately.

Final verification (2026-10-19): full Flutter suite passed 828 tests with 2 existing skips; production lib plus the new layout test passed analyzer with no issues. All 20 standard/enlarged layout cases passed, as did final normal and full-content screenshot exports. Existing UI review tests passed all 86 cases after updating the renamed journal heading. `git diff --check` passed.

## Consistency correction pass

- Removed the Community illustration background into a dedicated alpha PNG, verified with decoded corner-alpha checks and visual inspection on light/dark card backgrounds.
- Home and Activity now consume the same core CozyCalendar and CozyCalendarSummary. Both show the last seven local dates and share latest-per-day mood selection, streak, recent entries, missing-day behavior and intensity totals. Activity's period filters continue to affect period statistics only. The previous Home import re-exports the shared implementation for compatibility.
- Replaced Activity's count-based calendar dots and weekday-aggregated writing dots with the shared dated strip. Writing uses actual journal dates and ignores drafts.
- Aligned primary page gutters, standard card corners and surfaces across the reviewed tabs. Removed the rectangular filter backing, used branded press feedback and readable selected text, and corrected orange support-link contrast.
- Added calendar date/streak/missing-day/boundary tests plus production Home/Activity parity and period-filter independence checks. Normal and enlarged layouts are exercised in both themes.
Final consistency verification: 834 Flutter tests passed with 2 existing skips; analyzer reported no issues for production lib and the new calendar tests. The 21-case phone review and 29 focused calendar/transparency/consolidation checks passed. Existing review artifacts were refreshed to the corrected screens.
