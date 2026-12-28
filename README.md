# Low End

Low End is a free, open-source practice app for musicians, built around **Harmony**: a real grand piano that plays chords and progressions in any key for you to play over, from pop and blues to jazz standards with a walking double bass, always in time with its **metronome**. A chromatic **tuner** and a **Player** for your own tracks (slow a passage down, loop it, record yourself over it) complete it. It is one light Android app, also usable on iPhone as a [web app](docs/web.md). It was made by an amateur double bass player with the friends from the orchestra in mind, and it is useful to everyone who plays: scales, improvisation, your part of a song, or ear training, with a band that never gets tired. It is built with [Flutter](https://flutter.dev), works fully offline and is available in English, Italian, Spanish, French, German and Portuguese.

Get it on [Google Play](https://play.google.com/store/apps/details?id=com.luigir86.low_end) for Android, or open the [web app](https://luigir86.github.io/low-end/) on iPhone and iPad.

<p>
  <img src="store/graphics/phone/en-US/1_harmony.png" alt="Harmony playing a progression" width="19%">
  <img src="store/graphics/phone/en-US/2_progressions.png" alt="The progressions menu" width="19%">
  <img src="store/graphics/phone/en-US/3_metronome.png" alt="Metronome" width="19%">
  <img src="store/graphics/phone/en-US/4_tuner.png" alt="Tuner" width="19%">
  <img src="store/graphics/phone/en-US/5_player.png" alt="The Player looping a passage at 80%" width="19%">
</p>

## What it does

The four tabs are **Metronome**, **Harmony**, **Player** and **Tuner**, and the app opens on the section it was left on (Harmony the first time, on a progression ready to play: I–vi–IV–V in A, the chords of Stand by Me). The tabs only take you to a section, and so does swiping left and right (in landscape, up and down). Each section starts and stops its own sound from the middle of its dial.

### Harmony

- Twelve note keys round a dial (by fifths or in semitones, as you choose in the settings): touch one to play it on a real piano, in time with the metronome, and touch it again, or the middle of the dial, to stop. A second card peeking out of the circle under C♯ and F♯ trades places with the front one to write them D♭ or G♭ (holding the note works too). In a progression the seven notes of the key are lit and the tonic has a small bronze dot. The circle carries only note names; in Chord mode the middle writes each note of the chord over its interval (1 3 5 ♭7).
- A **Chord** of nine kinds (major, minor, dominant 7, 7♭9, maj7, m7, half-diminished m7♭5, diminished, sus4), or the note alone (the first entry of the same menu), or a **Progression** of one chord per bar (two in some bars of Rhythm changes and the jazz blues), each four, eight or twelve bars long as musical phrases are, in the key of the note touched. The menu lists them from the easiest, in three sections: pop and rock (I–vi–IV–V, the "giro di Do", I–V–vi–IV, Pachelbel’s Canon, Mixolydian I–♭VII–IV–I, the Andalusian cadence and the circle of fifths in minor), blues (twelve-bar, minor and the jazz blues of a jam session) and jazz (ii–V–I major and minor, the I held for two bars, the I–VI–ii–V turnaround, Rhythm changes, and the eight-bar circle of fifths), in sevenths for the blues, jazz and the minor circle. Each is named with a well-known song (Stand by Me, With or Without You, Canon in D, Sweet Child O' Mine, Hit the Road Jack, Fly Me to the Moon, Sweet Home Chicago, Mr. P.C., Straight, No Chaser, Tune Up, Blue Bossa, I Got Rhythm, Autumn Leaves). The example songs, a button beside the progression menu, set key, progression, tempo and piano style in one tap; the jazz standards play on the walking bass, and I Got Rhythm on Rhythm changes in 4/4, two chords a bar. While a progression sounds, the root of the chord playing is ivory and its other notes a darker ivory, and a new chord fades in softly.
- The middle of the dial reads like a lead sheet: the chord written once, large, in lead-sheet signs (D−7, G7, CΔ7, Dø) with its notes under it; in a progression, the name of the progression and its key. Under the dial, a row of chords shows the progression four bars at a time, each chord with its Roman numeral, the bar playing in ivory; arrows show the other lines of a long progression, and tapping a bar chooses where the progression starts (while it plays, it goes there on the next bar line); that bar always has an ivory outline, and only the middle of the dial starts and stops it; in the last bar of a line, "then B♭7" names the chord the next line starts with. A new style chosen while a progression plays carries on from the next bar, where the progression has got to. While Harmony is stopped, the key a touch on the middle would start (the tonic in a progression) has an ivory outline.
- Held for the bar, struck on every beat, arpeggiated, or as a walking bass (a jazz line on a plucked double bass, one note a beat, with the piano comping lightly above); the style button beside the tempo shows a picture of each (a chord written as in a score, footprints for the walking bass) and also offers a held tone instead of the piano. The tempo sits beside the mode, so it can be changed without leaving Harmony. The root is always in octave 3 (A3 = 220 Hz, C3 131 Hz), so the dial shows its name alone, without an octave number; it is low enough to sit with a bass, high enough for any instrument and for the phone's own speaker; the rest of the chord sits close together above it, as a pianist's hand plays it. While Harmony sounds, the root is ivory, the other notes of the chord a darker ivory, and the notes not heard fade on the dial.
- **Your own songs**: write a song of 4, 8 or 12 bars, from scratch or from an example, with one or two chords a bar, its key, time signature, tempo and style, and hear every change as you make it. Share it as a QR code, or as a message with a link: it opens in Low End, or plays in the browser, with no file, no account and no server.
- If the metronome is already playing, the harmony comes in on the metronome's next bar line, with a countdown in the middle of the dial; the same goes for the metronome when the harmony is already playing.

### Metronome

- Tempo from 30 to 250 BPM (up to 400 in 7/8, where it counts eighths): drag the scale under the circle (left faster, right slower; a throw runs on), touch − or + to move by one or hold them to run, or tap TAP. The tempo has its Italian name under it (Andante, Allegro…).
- Time signatures 1/1 (one click a bar), 2/4, 3/4, 4/4, 5/4, 6/8, 7/8, 9/8 and 12/8, with the beats grouped the way you count them.
- A ring that lights up beat by beat, the beats filling the whole ring and staying still (the downbeat in ivory, the others in a darker ivory) and a short, dry woodblock-like click (higher on the downbeat). The second row under the dial has two fields: the time signature, and a menu of what fills each beat (quarter notes, eighths, triplets, sixteenths, and swung eighths and sixteenths, played long-short as MuseScore plays "Swing"). The time signature list also has a click on 2 and 4 only. The audio engine loops a whole bar, so the time stays steady.
- Tempo, time signature, subdivision and the click on 2 and 4 are kept for the next launch.

### Tuner

- Chromatic, with a round strobe and the note in the middle: play any note and it shows up, no string to choose first. The strobe turns the way the note is off, faster the further it is, so even 2 cents show; when the note is in tune two still sage rails light up round it.
- Under the strobe, a cents scale drawn like the metronome's tempo scale shows how far off the note is: the scale stays still, numbered at 0, ±25 and ±50, and a mark moves along it. In tune is sage green, close straw yellow, far off brick red, and the middle of the dial always says flat or sharp with arrows too (one arrow when close, two when far off), so colour is never the only cue.
- Finds the note with the YIN algorithm ([`lib/audio/pitch_detector.dart`](lib/audio/pitch_detector.dart)), from 28 to 2800 Hz (700 Hz with the bass chosen): from the lowest strings to the top of the violin and the flute. For B♭, E♭ and F instruments it can name the written note.
- The instrument menu switches from Chromatic to the strings of guitar, violin, viola, cello, ukulele or bass, with the string number shown.
- Reference A under the dial: − and + move by one hertz or run while held (by fives after about a second); touch the number to type it or pick 415, 432, 440 or 442 Hz.
- The tuning fork in the same row, between the A and +, sounds the reference A, held, to tune by ear: a real violin's open A string, as the first violin gives it to the orchestra; touch it again to stop. While it sounds the microphone is off, and the metronome, the harmony and the Player pause.
- It listens only while it is on screen (and you can pause it from the middle of the dial). Coming to the tuner stops nothing: if the metronome or the harmony is playing, the tuner waits, and touching its dial pauses them (touch their dial again to bring them back), so the microphone hears only your instrument.

### Player

- Plays a track of your own (MP3, M4A, WAV, FLAC; Ogg and Opus on Android) chosen with the phone's file chooser, with no permission asked. The ring is the clock of the whole track, with its waveform; touch it to move.
- Speed from 50 to 125% without changing the pitch, from a short list (50, 60, 70, 75, 80, 85, 90, 95, 100, 110, 125%): 95% is there for the last run-throughs before full speed.
- Loop a passage with two taps (**Mark start**, **Mark end**) while it plays; drag its two lines on the waveform strip to refine it. The loop button says each step and is a switch: ivory only while the passage repeats.
- **REC** records you from the microphone over the click if you like; Stop takes its place, and the X in the track field asks *Delete the recording?* before throwing the take away. Save and Share appear beside REC after Stop. The take opens in the Player to listen back, and can be saved or shared. The track you were studying comes back when the take is deleted.
- Track, speed and passage are kept for the next launch.

### Settings

The gear in the top corner opens the settings: language (English, Italian, Spanish, French, German, Portuguese, or the phone's), keep the screen on (on by default), note names (Do Re Mi, written Dó Ré Mi in Portuguese, C D E or the German C D E … H with H for B natural and B for B♭, or follow the language), reference A (every hertz from 415 to 445), the harmony circle (fifths or semitones), octave numbers (scientific, A4 = 440 Hz, or Italian, La3 = 440 Hz), lock the gestures (turns off only the swipes between sections), how close a note must be to count as in tune (±2, ±5 or ±10 cents) and the transposing instrument of the chromatic tuner. They are kept on the phone. The first launch asks what you would like to do and opens that section; the gesture guide is there and in the settings. On Android, a long press on the icon offers shortcuts to the tuner, the metronome and Harmony. In the web app, **Install the app** (top left in the browser, and in the settings) adds it to the home screen. At the bottom, **About** holds the gesture guide and the version, licence, source code and licences of every component; the **Low End** section has **Rate** (Android: Low End's page on Google Play) and **Share** (one message with the Google Play link for Android and the web app link for iPhone and iPad); the thanks to the Power Flower Orchestra close the page. The app is always dark; there is no theme to choose.

With the screen off or the app in the background the metronome and the harmony keep playing, with a notification that says what is sounding.

## Free, light and accessible

- **Open source** under the [MIT License](LICENSE). Contributions are welcome: see [CONTRIBUTING.md](CONTRIBUTING.md). The components it uses and their licences are in [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md).
- **Private**: no account, no internet, no ads, no tracking; the microphone is used only while the tuner is on screen or while you record in the Player, and recordings stay on the phone unless you save or share them. See [PRIVACY.md](PRIVACY.md).
- **Light**: a handful of packages ([flutter_soloud](https://pub.dev/packages/flutter_soloud) for sound, [record](https://pub.dev/packages/record) for the microphone, [audio_service](https://pub.dev/packages/audio_service) for playing with the screen off, [just_audio](https://pub.dev/packages/just_audio) for your own tracks in the Player, [qr](https://pub.dev/packages/qr) and [zxing2](https://pub.dev/packages/zxing2) for the QR code of a song, plus `audio_session`, `shared_preferences`, `intl`, `clock` and `material_ui`, Flutter's Material widgets as a package), and the audio codecs the app doesn't need are left out of the Android build.
- **LLM first**: everything on screen is also an action an assistant can call, with a JSON answer, through `lowend://action/...` links. See [docs/llm.md](docs/llm.md).
- **Fast to open**: nothing heavy runs at launch. The audio engine starts only the first time a sound plays and the microphone only after the first frame is drawn (`test/startup_test.dart` checks this), and an ebony launch screen with the ivory lion dissolves into the app in 180 ms, without a minimum wait or blocked input (immediate with reduced motion). Android, web and store icons share the same mark; see [brand and startup](docs/icona-avvio.md).
- **Accessible**: built to follow WCAG 2.1 level AA ([ACCESSIBILITY.md](ACCESSIBILITY.md)). Every control has a screen-reader label, the tuner announces the note and whether it is flat, sharp or in tune, colours keep a 3:1 contrast or better and are never the only cue, text can be enlarged, and the strobe stops turning and shows a still marker when the phone asks for fewer animations. `test/accessibility_test.dart` checks this automatically.

## Thanks

To the **Power Flower Orchestra of Fossano**, who inspired this app and put it to the test.

## Ideas for later

Nothing here is promised.

- Metronome: more time signatures, a tempo trainer.
- Harmony: more progressions and chords.
- More languages (Japanese).

## Project structure

```
lib/
  main.dart                 entry point
  actions/                  actions for assistants and automation (docs/llm.md)
  app/                      app setup, navigation, settings, theme, about and guide
  features/
    harmony/                Harmony: chords, progressions, dial
    songs/                  the songs, examples and your own: the list, the page to write one, the QR code and link to share it
    metronome/              metronome screen and logic
    tuner/                  tuner screen and logic
    player/                 the Player: your own tracks, speed, passage loop and recording
  audio/                    pitch maths, sound output, microphone, track files and recorder
  widgets/                  shared UI pieces
  l10n/                     translations (app_en.arb, app_it.arb, app_es.arb, app_fr.arb, app_de.arb, app_pt.arb)
test/                       automated tests (test/review: layouts, languages, text sizes)
test_screenshots/           screenshot harness used to review every screen
tool/                       scripts that make the icons, feature graphics and piano samples
assets/                     piano samples, fonts and the logo
store/                      Google Play listing: texts, graphics, checklist
docs/                       user guide, architecture, style sheet, internal themes, offline check, assistant actions
```

All colours, shapes and text styles live in `lib/app/theme.dart` (always dark). `LowEndBrand.palette` in `lib/app/brand.dart` chooses one four-colour palette (brand, accent, dark, light) for the interface, icons and startup: Ebony & Bronze, with the earlier red theme available. See [the four-colour themes](docs/specs/tema-ebano-bronzo.md) for regeneration and previews.

## Run it

With Flutter installed and an Android phone connected (USB debugging on):

```
flutter pub get
flutter test tool/make_icons_test.dart # sync icons/startup with LowEndBrand.palette
flutter run
```

Before opening a pull request run `dart format lib test`, `flutter analyze` and `flutter test`.

To build an APK to share with friends:

```
flutter build apk --release --split-per-abi
```

Send the `arm64-v8a` file: it fits almost every phone from the last ten years. To measure how fast the app opens, run `flutter run --profile --trace-startup`: the times are written to `build/start_up_info.json` (`timeToFirstFrameMicros` is what you feel).

### Web app (iPhone)

The same code also runs in a browser: `.github/workflows/web.yml` publishes it on every push to `main` at https://luigir86.github.io/low-end/. On an iPhone, open it in Safari, choose *Share › Add to Home Screen* at once, and from then on open it from its icon (it keeps its files apart from Safari's). What it can and cannot do there, and how to build it by hand, is in [docs/web.md](docs/web.md).

### Google Play

`flutter build appbundle --release` makes the bundle for the store. It is signed with the upload key named in `android/key.properties` (git-ignored); without that file a release build stops with an error, so nothing is ever signed with the debug key by mistake. The listing texts, graphics and the console checklist are in [store/](store/README.md). GitHub can also build it and upload it to Play as a draft: [docs/play-release.md](docs/play-release.md).

## Translations

Texts live in `lib/l10n/app_en.arb` (English, the reference), `app_it.arb` (Italian), `app_es.arb` (Spanish), `app_fr.arb` (French), `app_de.arb` (German) and `app_pt.arb` (Portuguese, written as in Brazil): a new text goes in all six. After changing them, run `flutter gen-l10n`.

## Documentation

What the app does is written once, with a code for each behaviour (`RF-ARM-07`, `RNF-AVV-01`…), in [docs/specs/requisiti.md](docs/specs/requisiti.md) (in Italian). This README, the user guides, `llm.md` and the store listing tell it to different readers; where one of them says something else, the requirements are right and the other is to be fixed.

| Document | For |
| --- | --- |
| [docs/user-guide.md](docs/user-guide.md) (English), [docs/manuale-utente.md](docs/manuale-utente.md) (Italiano) | Players: what every control does |
| [docs/architecture.md](docs/architecture.md) | Developers: how the app is built |
| [docs/roadmap.md](docs/roadmap.md) (in Italian) | Everyone: what is in progress, what comes next and what was decided against |
| [docs/specs/](docs/specs/README.md) (in Italian) | Everyone who changes the app: the requirements, the architecture as it is, its evaluation and the improvement plan |
| [docs/style.md](docs/style.md), [docs/specs/tema-ebano-bronzo.md](docs/specs/tema-ebano-bronzo.md) (the second in Italian) | Developers and designers: sizes, shapes and the Ebony & Bronze theme (the earlier red one is in [docs/archivio/tema-ffm.md](docs/archivio/tema-ffm.md)) | |
| [docs/offline.md](docs/offline.md) | Proof that the app needs no internet, and how to check it |
| [docs/llm.md](docs/llm.md) | Assistants and automation: the `lowend://` actions |
| [docs/web.md](docs/web.md) | The web app for iPhone: installing it, its limits, how it is built |
| [PRIVACY.md](PRIVACY.md) | Privacy policy: no data collected |
| [LICENSE](LICENSE), [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md) | The app's licence and those of everything it uses |
| [store/README.md](store/README.md) | Google Play listing and checklist |
| [CONTRIBUTING.md](CONTRIBUTING.md), [CODE_OF_CONDUCT.md](CODE_OF_CONDUCT.md) | How to help, and how to behave here |
| [ACCESSIBILITY.md](ACCESSIBILITY.md) | Accessibility: what is done, known limits, how to report a barrier |
| [SECURITY.md](SECURITY.md) | How to report a security problem privately |
