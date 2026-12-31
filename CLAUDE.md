# Low End (Flutter, Android + web app)

A free metronome, piano harmony ("Armonia", `harmony` in the code), tuner and track player for musicians. No backend, no network, no tracking. How it is built: `docs/architecture.md`. What it must do: `docs/specs/requisiti.md` (Italian; it wins over any summary, this file included). Actions for assistants: `docs/llm.md`.

## Commands

```
flutter pub get
flutter gen-l10n          # after editing lib/l10n/*.arb (generated Dart files are committed)
dart format lib test      # always before committing
flutter analyze
flutter test              # or one file: flutter test test/app_actions_test.dart
flutter test test/app_actions_test.dart --update-goldens   # regenerates docs/llm-actions.json
flutter build web --wasm --release --no-web-resources-cdn   # the web app for iPhone (docs/web.md)
xvfb-run -a node --test test_web/iphone_test.mjs test_web/iphone_files_test.mjs test_web/iphone_trouble_test.mjs   # web app in WebKit with the iPhone's rules (setup in docs/web.md)
cd android && ./gradlew :app:testDebugUnitTest   # Kotlin tests (Robolectric), after one flutter build apk
```

## Structure

- `lib/app/` shell, settings, theme, guide; `lib/features/{metronome,tuner,harmony,songs,player}/` controllers + screens; `lib/audio/` sound and microphone behind interfaces with silent/fake twins for tests; `lib/actions/app_actions.dart` the action layer; `lib/l10n/` texts; `android/app/src/main/kotlin/` the native side (MethodChannels).
- State is plain `ChangeNotifier` controllers passed by `AudioScope`; no state-management package.

## Product rules (keep them true)

- Four sections (metronome, Harmony, tuner, Player); tabs only navigate. Each section starts/stops its own sound from the centre of its dial. No balance setting.
- Entering the tuner stops nothing; touching the tuner dial (or `tuner_start`) pauses the metronome and Harmony, with no notice (the touch is the reason). A sound started while the tuner listens plays and pauses the tuner.
- The Player plays alone: starting it pauses the metronome and Harmony, with no notice; starting either of them pauses the Player; touching the tuner dial pauses it too.
- Harmony started while the click plays enters on the metronome's bar line with a countdown (and vice versa).
- Notices sit at the top of the screen (`NoticeHost.of(context).show`, lib/app/notice.dart), never a bottom `SnackBar`: the controls are at the bottom. Pause notices ("Resume") only when the reason is not the player's own gesture: a call or the browser cutting the sound. Not for the tuner, the Player or headphones pulled out: they would cover the controls.
- "Lock gestures" only disables swiping between sections.
- Always dark. Colours only from the theme (`lib/app/theme.dart`, palette in `brand.dart`), font sizes only from `lib/app/style.dart` (`docs/style.md`); prefer Material 3 defaults to custom values.
- The web app (`web/`, docs/web.md) is the same code: anything Android-only (MethodChannel, `dart:io`, `Isolate.run`) needs a web path too; check it with the web build.

## Conventions

- What to work on, in what order, and what was decided against: `docs/roadmap.md`. A PR that closes or changes an item updates it; PRs follow `.github/pull_request_template.md`. `AGENTS.md` points other assistants here.
- Anything the player can do must also be an action in `lib/actions/app_actions.dart`; if you change an action or its description, regenerate `docs/llm-actions.json` and update `docs/llm.md`.
- Every user-visible text goes in all six `.arb` files (en reference, it, es, fr, de, pt Brazilian); never hard-code strings.
- Add new screens to `test/accessibility_test.dart`. Tests use the silent/fake outputs, no phone needed.
- A change you can see or hear is tried on a phone by the owner before it merges; tests, docs and cleanups need only green CI.
- Code, comments and commit messages in English; `docs/roadmap.md` and `docs/specs/` in Italian. The owner, Luigi, writes in Italian: answer him in Italian.
- Releases: `docs/play-release.md`. Never commit the upload key or `android/key.properties`.
- Work in the worktree/branch you were given; do not stash or reset.

## Known traps

- `lib/l10n/app_localizations*.dart` are generated: change the `.arb` and run `flutter gen-l10n`, never edit them by hand.
- Widgets come from `package:material_ui` (not `flutter/material.dart`); tests find tooltips with `find.tooltip` (test/material_ui_finders.dart), because `find.byTooltip` only knows the old Material Tooltip.
- The workflows pin Flutter 3.50.4 (`flutter-version` in .github/workflows) and build with JDK 21; the PC must match both.
- Kotlin stays on 2.4.x (`android/settings.gradle.kts`): 2.5.0 breaks the CodeQL workflow. CodeQL's GitHub "Default setup" must stay off (it clashes with `codeql.yml`).

## On Luigi's Windows PC

- The working clone is `C:\Users\ribal\Projects\LowEnd`; the copies under OneDrive are obsolete. The upload key lives outside the repository (see `android/key.properties`): never move or delete it.
- Files are CRLF there (`core.autocrlf=true`): edit tools that match multi-line text may fail.
- Flutter is in `C:\src\flutter\bin`. Python is not installed: write scripts in Dart (`tool/`) or shell.
