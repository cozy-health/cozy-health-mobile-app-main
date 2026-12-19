# cozy_health

A new Flutter project.

## Local Chrome preview

From `C:\projects\cozyhealth`, run:

```powershell
.\preview-mobile.ps1
```

The launcher enters this Flutter project and opens a debug preview at
`http://localhost:8080`. It finds Flutter on PATH, or uses `flutter.sdk` from
`android/local.properties`. Changes can be previewed locally without pushing to
GitHub or waiting for a CI build. Keep the terminal running; the initial compile
can take several minutes.

- Save changes and press `r` in the terminal for hot reload.
- Press `R` for a full restart, including changes to initialization code.
- Press `q` to stop the preview.

Additional Flutter arguments are forwarded, for example:

```powershell
.\preview-mobile.ps1 --dart-define=COZY_DEMO=true
```

If Chrome debugger attachment times out, stop that run and retry the launcher.
For a preview without automatic Chrome debugger attachment, run from this
project directory:

```powershell
flutter run -d web-server --web-port=8080
```

Open the printed local URL in Chrome. This fallback has limited debugging
support; use Chrome device mode for the normal hot-reload workflow. Chrome's
DevTools device toolbar can display the preview at a phone-sized viewport.

## App documentation

See the [mobile screen and popup inventory](../docs/screens.md) for the feature map, availability notes, embedded screens, dialogs, sheets, menus, native prompts, and exceptional states. The [source index](../docs/mobile-ui-source-inventory.md) links individual UI occurrences to implementation.

From the workspace root, run `node docs/tools/mobile-ui-inventory.mjs --check` to check inventory freshness. Regenerate with `node docs/tools/mobile-ui-inventory.mjs` after mobile changes, then review the feature descriptions and availability notes.

## Getting Started

This project is a starting point for a Flutter application.

A few resources to get you started if this is your first Flutter project:

- [Lab: Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Cookbook: Useful Flutter samples](https://docs.flutter.dev/cookbook)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.
