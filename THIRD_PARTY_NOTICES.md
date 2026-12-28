# Third-party components

Low End itself is released under the [MIT License](LICENSE). It is built with the open-source components below. All of them are permissive licences (MIT, BSD, Apache-2.0, zlib, public domain) that allow free use and redistribution, including in a free app on Google Play. The full text of each licence ships with the app: **Settings → About → View licences** lists every Flutter and Dart package, the two fonts and the piano and double bass recordings; the files named below hold the texts of the native parts.

Exact versions of every package are in [pubspec.lock](pubspec.lock). Keep this file in step with `pubspec.yaml` when a dependency is added or removed.

## What the app uses directly

| Component | Version | Used for | Licence |
| --- | --- | --- | --- |
| [Flutter](https://flutter.dev) (framework and engine) | 3.50.4 | The whole app | BSD-3-Clause |
| [flutter_soloud](https://pub.dev/packages/flutter_soloud) | 5.6.1 | Audio engine: metronome, drone, piano | MIT |
| [record](https://pub.dev/packages/record) (+ `record_android`) | 7.2.0 | Microphone for the tuner and the Player's recordings | BSD-3-Clause |
| [just_audio](https://pub.dev/packages/just_audio) (+ `just_audio_web`, `just_audio_platform_interface`) | 0.10.6 | The Player: plays the person's own audio files (ExoPlayer on Android, the browser's audio element on the web) | MIT |
| [audio_service](https://pub.dev/packages/audio_service) (+ `audio_session`, `rxdart`) | 0.18.19 | Playing with the screen off, media notification | MIT (`rxdart`: Apache-2.0) |
| [shared_preferences](https://pub.dev/packages/shared_preferences) | 2.5.6 | Settings kept on the phone | BSD-3-Clause |
| [material_ui](https://pub.dev/packages/material_ui) | 1.14.0 | Material widgets (buttons, menus, sheets, theme), moved out of the Flutter SDK | BSD-3-Clause |
| [intl](https://pub.dev/packages/intl) | 0.20.3 | Languages (English, Italian, Spanish, French, German, Portuguese) | BSD-3-Clause |
| [qr](https://pub.dev/packages/qr) | 4.0.1 | Draws the QR code of a song shared as a picture | BSD-3-Clause |
| [zxing2](https://pub.dev/packages/zxing2) | 0.2.4 | Reads the QR code in a picture of a song received in a chat | BSD-3-Clause; a Dart port of the Java [ZXing](https://github.com/zxing/zxing) library (Apache-2.0), credited in the app's licences page |

Keeping the screen on and opening links are done by the app's own code (`ScreenOn.kt`, `OpenLinks.kt`, and the browser's wake lock on the web), with no package.

Build and test only (not in the app): `flutter_test` and `flutter_lints` (BSD-3-Clause). The screenshot and test harnesses also use Roboto and the Material Icons font copied from the Flutter SDK into `test/fonts/` (Apache-2.0, licences beside them); they are not part of the app.

## Native code inside flutter_soloud

- **SoLoud** audio engine, by Jari Komppa: zlib/libpng licence. It bundles a few small libraries under equally liberal terms (public domain, zlib, MIT); see `src/soloud/LICENSE` in the package.
- **Signalsmith Stretch** and **Signalsmith Linear**: MIT.
- The Android build excludes the Xiph codecs (Ogg, Vorbis, Opus and FLAC) with `no_xiph_libs` in `pubspec.yaml`. The web app ships the plugin’s precompiled WebAssembly engine, which includes these codecs.

## Transitive packages

Everything else that `pubspec.lock` lists comes from the Dart and Flutter teams or from small well-known authors, under these licences:

- **BSD-3-Clause**: `args`, `async`, `charcode`, `code_assets`, `native_toolchain_c`, `objective_c`, `characters`, `collection`, `crypto`, `ffi`, `file`, `fixnum`, `glob`, `hooks`, `http`, `http_parser`, `jni` and its helpers, `js`, `logging`, `meta`, `path`, `path_provider*`, `platform`, `plugin_platform_interface`, `process`, `pub_semver`, `source_span`, `stack_trace`, `record_use`, `string_scanner`, `typed_data`, `vector_math`, `web`, `xdg_directories`, `yaml`, and the platform packages of the plugins above.
- **BSD-2-Clause**: `sqflite*` (used by the cache of `audio_service`).
- **MIT**: `audio_service_*`, `audio_session`, `flutter_cache_manager`, `synchronized`, `uuid`.
- **Apache-2.0**: `clock`, `material_color_utilities`, `rxdart`.

## Android libraries

The Android build also contains AndroidX, Kotlin (`kotlin-stdlib`, `kotlinx-coroutines`), Okio, ReLinker, JSpecify and Guava's `listenablefuture`, all under **Apache-2.0**. The Player adds **AndroidX Media3** (ExoPlayer, through `just_audio`) and with it **Guava**, both **Apache-2.0**; its text is in `assets/licenses/Apache-2.0.txt` and in the licences page of the app. ExoPlayer declares the `ACCESS_NETWORK_STATE` permission to stream; the app removes it in its manifest (`tools:node="remove"`), see [docs/offline.md](docs/offline.md).

## Sounds and images

- **Piano notes**: *Salamander Grand Piano V3* by Alexander Holm, released into the **public domain** on 4 March 2022. Details in [tool/piano_samples.md](tool/piano_samples.md).
- **Double bass notes** (the walking bass): *Meatbass* by Karoryfer Lecolds, a 1958 Otto Rubner double bass played by Drogomir Smolken, released under **CC0 1.0** (public domain dedication). Details in [tool/bass_samples.md](tool/bass_samples.md).
- **Violin A** (the tuner's tuning fork): the open A string, bowed, from the *Musical Instrument Samples* of the **University of Iowa Electronic Music Studios**, which "may be downloaded and used for any projects, without restrictions" (https://theremin.music.uiowa.edu/MIS.html). Credited in the About dialog all the same. Details in [tool/violin_samples.md](tool/violin_samples.md).
- **App icon and logo** (`design/lion-logo.jpg`, the lion on the double-bass scroll, and the icons, logo and store graphics made from it): generated with an AI image tool by the author of Low End, then cut and coloured for the app by `tool/make_icons_test.dart`. Released with the app under the MIT License.
- **Material Icons** (Flutter's built-in icon font): Apache-2.0.
- **Fonts**, both under the **SIL Open Font License 1.1**, bundled in `assets/fonts/` with their licences (`OFL-Edwin.txt`, `OFL-NotoMusic.txt`) and used unmodified: *Edwin* by MuseScore (all the text, with the ♭ and ♯ signs; regular and bold) and *Noto Music* by the Noto Project Authors (only the ♩ sign, which Edwin lacks). The earlier Barlow fonts were removed because Edwin already covers every other character the app writes.

## Checks made

On 8 November 2026 every package in `pubspec.lock` (113) was checked against the security advisories that pub.dev publishes (the GitHub Advisory Database): two packages have old advisories (`http` before 0.13.3, `shared_preferences_android` 2.3.3), and the versions in the app (1.6.0 and 2.4.28) are not affected. The external Android libraries of the release build were last checked against [OSV](https://osv.dev) on 16 October 2026 (88 libraries, none affected); the Player added AndroidX Media3 since then. On 9 November 2026 the Dart packages (111) were checked again with the same result, and the Android libraries of the 1.6.1 build (104) against OSV: only Guava 33.0.0-android, which Media3 asks for, has an advisory (GHSA-xxph-c9ww-hj94, fixed in 33.7.2). The app's Gradle file (`android/app/build.gradle.kts`) raises it to 33.7.2-android, so the releases after 1.6.1 no longer contain the affected version. On 28 December 2026, before 1.9.0, the 97 hosted packages of `pubspec.lock` were checked again on pub.dev: only the same two old advisories exist, and the versions in the app (`http` 1.7.0, `shared_preferences_android` 2.5.5) are not affected. OSV cannot be reached from the cloud sessions; GitHub's Dependabot alerts (Security tab) cover the Android libraries.
