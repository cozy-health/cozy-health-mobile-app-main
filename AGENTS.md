# AGENTS.md: Flutter Project Rules

## Flutter and Dart Command Execution

In this Windows setup, `flutter` and `dart` commands MUST be run
outside the sandbox.

**Reason:**
- The current Flutter SDK lives outside the workspace under `C:\Users\pc\flutter`
- Flutter startup needs access to SDK Git metadata and writes to the SDK cache
- Sandboxed runs hang or fail because that location is not accessible inside the sandbox

**Policy:**
- Do NOT tell the user to run routine `flutter` or `dart` commands manually
- Request approval to run them outside the sandbox, then execute directly
- Use a persistent prefix approval for `flutter` and `dart`
- If permission is not granted, trigger an approval request instead of stopping at instructions only
- Use the installed SDK explicitly when needed:
  `C:\Users\pc\flutter\bin\flutter.bat` and
  `C:\Users\pc\flutter\bin\dart.bat`.

## CI acceptance for every change

- Owner policy updated 29 November 2026 supersedes the older unconditional full-suite rule. Reproduce defects and run focused tests for changed behavior plus direct dependencies. Broaden to a full suite for dependency changes, shared authentication/account/financial state, test/build infrastructure, broad impact or uncertain coverage; explain why. Use the existing analyzer flags and INTERNAL_TEST_BUILD=true. CI's conservative selector falls back to full coverage when it cannot prove a narrow scope. Do not repeat passed unchanged suites. Native/configuration/signature checks remain separate and required where affected.
- Preserve meaningful coverage for gestures/navigation, stored data, themes,
  large text, responsive layouts and accessibility. Update fixtures/finders
  when approved UI changes, and fix real behavior when broken. Do not skip or
  remove failures, weaken assertions, suppress diagnostics or disable checks.
- Match the Flutter version and build defines in `.github/workflows`. Verify
  affected native builds. iOS requires hosted macOS CI when working on Windows;
  local widget-test success alone does not prove APK/IPA builds succeed.
- After an authorized develop push, verify the remote SHA and required test
  outcomes. Native Android/iOS builds may continue after the reply under the
  owner's 2 November 2026 workspace policy. Report their last known state and
  run links; check once when next needed rather than repeatedly polling.
  Report any discovered failure with evidence and a repair plan; never call a
  pending, failed or unrun build complete. Documentation-only policy edits use
  the workspace's lightweight validation rather than application CI.
- Run Flutter/Dart commands outside the sandbox as required above. Record the
  final commit, commands, results and remaining limitations in the handoff.
