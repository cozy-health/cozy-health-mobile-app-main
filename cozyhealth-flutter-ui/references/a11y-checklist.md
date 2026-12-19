# Pre-merge accessibility checklist

- [ ] No `Color(0x...)`, `Colors.*`, numeric `fontSize`, or literal paddings/radii outside token files
- [ ] Reused canonical widgets; no new button/card/field/sheet variants
- [ ] Tap targets >= 48x48 (use `AppPressable` or 48 minimum height)
- [ ] Text contrast >= 4.5:1, large text and UI boundaries >= 3:1, in light, dark and high contrast
- [ ] Subtle text token not used for meaningful text on light backgrounds (2.52:1)
- [ ] Text scale 1.5x and device-large settings: no clipping, no lost labels, content scrolls
- [ ] Every gesture has a visible button alternative
- [ ] Icon-only controls have semantic labels; selected/checked/expanded exposed
- [ ] Reduced motion: durations via `motionDuration`; no essential info conveyed only by motion
- [ ] Charts have `accessibleLabel` and table data
- [ ] Loading, empty, error, offline states present with calm copy
- [ ] Crisis path unaffected, opaque, reachable, not paywalled
- [ ] No streak/celebration pressure introduced
- [ ] Bottom content clears the tab bar; last item reachable; keyboard-open case checked
- [ ] Focused tests added or updated per AGENTS.md; analyzer clean
