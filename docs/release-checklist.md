# Release checklist (Google Play)

What the repository says, and what only the owner can check. "TO VERIFY"
marks anything that cannot be confirmed from the code.

## 1. Version and build

- [ ] `pubspec.yaml`: `version: 1.9.4+44` (name `1.9.4`, versionCode `44`),
      and the same in `lib/app/version.dart` (shown in About; `version_test` checks it).
      1.0.0+1 went to the closed test on 2026-10-19, 1.3.0+4 on 2026-10-29;
      1.4.0+5 (2026-11-05) stayed on "Preparing sounds", fixed in 1.4.1+6;
      1.4.2+7 and 1.4.3+8 built on 2026-11-05, 1.5.0+9 on 2026-11-06;
      1.6.0+10 (Player, recording) built and uploaded by the owner;
      1.6.1+11 (Ebony & Bronze, take over the studied track) built on 2026-11-09;
      1.6.2+12 (icon-only tab bar, warmer theme, REC in the ring, A-B on
      the dial, Guava 33.7.2) prepared on 2026-11-09 as the candidate for
      production;
      1.6.3+13 (call pauses the sound, Bluetooth stays in music mode when
      recording, take discard with Undo, race fixes in Harmony and loops)
      built on 2026-11-10;
      1.6.4+14 (Share of a take copies the file) built on 2026-11-10;
      1.6.5+15 (share to WhatsApp keeps the name, Open with Low End) built on 2026-11-11;
      1.6.6+16 (takes shared as MP4 open with Low End, failed opens said) the
      first built and uploaded by Release Play (docs/play-release.md), 2026-11-12,
      and promoted to production;
      1.7.0+17 (audio engine fixes, Flutter 3.50.1 and all dependencies updated,
      CodeQL scan) uploaded to the closed test on 2026-11-20 and left there;
      1.7.1+18 (Harmony writes each chord once, in lead-sheet signs) prepared
      on 2026-11-20, stayed in the closed test;
      1.7.2+19 (German, Harmony centre as a lead sheet, bronze outline on the
      chosen note, click on 2 and 4 dimmed where not heard, "Leave a review",
      late piano tail dropped, tuner dot scale, flutter_soloud 5.4.0) prepared on 2026-11-27 for the internal test,
      then production (in production on 2026-11-28);
      1.7.3+20 (tuning fork for the reference A in the tuner, Settings with
      Rate and Share in a Low End section) uploaded as an internal draft on
      2026-11-29, replaced the same day by 1.7.3+21 (smaller tuning fork,
      Listen back in the middle of the tuner) for the
      internal test, and promoted to production on 2026-11-29;
      1.7.4+22 (Christmas hat on the lion inside the app from 20 December to
      6 January, small bronze light on touching the tuning fork) uploaded as a
      closed-test draft on 2026-12-01;
      1.7.5+23 (Portuguese, the language review of de, fr, es and pt, holidays
      on the lion with Christmas narrowed to 24-26 December) uploaded as a
      closed-test draft on 2026-12-02, replacing 1.7.4+22.
      1.7.6+24 (second review of the texts in all six languages, no text cut
      at 360 dp, Flutter 3.50.2, flutter_soloud 5.5.1, material_ui 1.12.0,
      Gradle 9.9.3, AGP 9.5.3) prepared on 2026-12-05 for the internal test.
      1.7.7+25 (Roman numerals in small letters for minor chords: i, iv,
      ii, vi, vii) uploaded as an internal draft on 2026-12-06, the candidate
      for production after 1.7.3+21: it carries everything since (Portuguese,
      the two text reviews, the fork's light, the libraries, the holidays and
      the Christmas hat, which must be live before 20 December); in production
      by 7 December.
      1.7.8+26 (the tuning fork plays a real violin's open A, simpler Harmony
      colours with the numeral under the note name and intervals in Chord
      mode, 95% in the Player's speed list, a chord chosen while the note
      alone plays no longer strikes the note again, flutter_soloud 5.5.2)
      uploaded as an internal draft on 2026-12-08.
      1.7.9+27 (everything in 1.7.8, plus the Harmony circle with note names
      only, intervals in the middle in Chord mode, four colours and a tab
      for C♯ and F♯; a soft chord change, a bigger tuner strobe with sage
      rails when in tune, a lit metronome beat that pushes outwards;
      stricter Harmony tests) prepared on 2026-12-09 for the internal test,
      in place of 1.7.8+26.
      1.7.10+28 (everything in 1.7.9, plus the key's seven notes lit on the
      Harmony circle, a bronze dot on the tonic, two cards that swap for
      C♯/D♭ and F♯/G♭, no ivory edge on the notes sounding; soft shapes
      across the app (rounded dial segments, pill buttons, rounder fields),
      material_ui 1.13.0; the Player's passage strip stays in place, off
      until a track is open) prepared on 2026-12-11 for the internal test,
      the candidate for production after 1.7.7+25 until the chord row came;
      uploaded as an internal draft on 2026-12-11, never promoted.
      1.8.0+29 (everything in 1.7.10, plus the Harmony chord row under the
      circle: four bars at a time with Roman numerals, the bar playing in
      bronze, tap a bar to start from it, the lit one to stop, "then B♭7" in
      the last bar of a line; a new style carries on the progression from the
      next bar; Roman numerals leave the middle of the circle) prepared on
      2026-12-11 for the internal test and production: called 1.8 because the
      chord row is the new way to read and play a progression. Uploaded as an
      internal draft on 2026-12-11, never promoted.
      1.8.1+30 (everything in 1.8.0, plus: a new style or another bar is not
      let down before the bar line, style and continuous tone carry the
      progression on at the bar line, the same loudness for every style, no
      bar number on the chord row's first line, a web forced-reload fix;
      Flutter 3.50.3, Gradle 9.9.4, transitive packages updated) prepared on
      2026-12-11 for the internal test and production. Uploaded as an
      internal draft on 2026-12-11, never promoted.
      1.8.2+31 (everything in 1.8.1, plus: a touch on the chord row only
      chooses the bar the progression starts from, the bronze outline always
      marks it, and only the middle of the circle starts and stops; the
      guide's legend says so in six languages) prepared on 2026-12-12 for the
      internal test and production. In production on 2026-12-12, with
      the new listing (screenshots and descriptions, six languages) sent the
      same day.
      1.8.3+32 (everything in 1.8.2, plus: the first launch asks what the
      player wants to do, launcher shortcuts for Tuner, Metronome and
      Harmony, the held tone no longer silent on an early touch, a style
      or key change during a style change lets the old loop down,
      flutter_soloud 5.6.0, material_ui 1.14.0, record_web 2.2.1, the app's
      own code instead of wakelock_plus and url_launcher, web reverb about
      twice as fast) prepared on 2026-12-18 for the internal test, uploaded
      as an internal draft on 2026-12-19.
      1.8.4+33 (everything in 1.8.3, plus: two chords in a bar in Harmony,
      shown as a split cell of the chord row with the bar number as a badge,
      two bars a line in those progressions; the new Rhythm changes
      progression and I Got Rhythm in 4/4; flutter_soloud 5.6.1 and
      transitive patches; store descriptions count ten progressions, store
      screenshots regenerated) prepared on 2026-12-20 for the internal test.
      1.8.5+34 (everything in 1.8.4, plus: Settings and example songs in
      rounded groups, a dark shadow under the open section's icon in place
      of the pill, the switch tick, the Settings title at 22, predictive
      Back, the round waiting circle, a bronze Resume on notices, and three
      Rhythm changes fixes from the review after #345; store screenshots
      regenerated for the new tab bar) prepared on 2026-12-20 for the
      internal test and production; 1.8.4+33 never promoted.
      1.8.6+35 (everything in 1.8.5, plus: the same 85 dp centre on all
      four dials, with the metronome ring, the Player's wave and A-B handles
      and the tuning fork's touch area fitted around it; page transitions
      that animate the live pages over an ebony ground, so the phone's
      wallpaper never shows when opening Settings; store and README
      screenshots regenerated) prepared on 2026-12-20 for the internal test
      and production; 1.8.5+34 never promoted.
      1.8.7+36 (everything in 1.8.6, plus: predictive Back turned off again,
      because opening Settings still blanked the whole window on Luigi's
      Samsung; release notes no longer name it) prepared on 2026-12-21 for
      the internal test and production; 1.8.6+35 never promoted; in
      production from 21 December.
      1.8.8+37 (bronze for the touch, ivory for what is active; a tempo
      scale to drag instead of the metronome's wheel, TAP between − and +;
      the tuning fork in the reference A row, − and + that run while held;
      REC that stays in place and an X while recording that can be undone;
      Roman numerals of the chord row at 4.5 : 1; predictive Back off on
      Android 16 too; Flutter 3.50.4; store and README screenshots
      regenerated) prepared on 2026-12-24 for the internal test and
      production; never promoted.
      1.8.9+38 (everything in 1.8.8, plus the Player's rows that stay still:
      the loop button three buttons wide with its words, Save and Share only
      after Stop, a question "Delete the recording?" with a terracotta
      Delete instead of five seconds of Undo; the Christmas hat until 29
      December; store and README screenshots regenerated) prepared on
      2026-12-24 for the internal test and production; promoted to
      production on 2026-12-24.
      1.8.10+39 (every sound at the same level, on headphones and on the
      phone's speaker: click, Harmony's styles, continuous tone and the
      tuner's violin A; the piano nearer the centre, PR #357) prepared on
      2026-12-25 for the internal test and production; promoted to
      production on 2026-12-25.
      1.9.0+40 (songs of your own: write, keep and share them by link or QR
      code; four new progressions with their songs; the Player's new ring;
      the fixes of the eight reviews of 27/12; the parallel branch of
      PR #359-#373 brought to main) prepared on 2026-12-28 for the internal
      test.
      1.9.1+41 (1.9.0 plus: the bars drawer keeps the next line in sight,
      starts closed with a new song, fades to ebony, arrows in the margin,
      PR #375; the Player draws a long track's wave at once, #376; Turnaround
      out of the menu, thirteen progressions, #377; − beside + in the tuner
      and the metronome, #378) prepared on 2026-12-28 for the internal test.
      1.9.2+42 (1.9.1 plus: the drawer's bronze glow follows its round
      corners, shorter and fainter, PR #380) prepared on 2026-12-28 for the
      internal test.
      1.9.3+43 (1.9.2 plus: a ⋮ menu beside each own song with Edit,
      Duplicate and Delete, and Import › From a link as a field that shows
      the song found, PR #381) prepared on 2026-12-29 for the internal test.
      1.9.4+44 (1.9.3 plus: the web app dependable in Safari, PR #382, whose
      shared code also reaches Android, and flutter_soloud 5.6.2) prepared on
      2027-01-01 for the internal test.
      Release notes in `store/listing/<locale>/release_notes.txt` are
      written for people coming from 1.8.10.
      The number after `+`
      must grow with every upload to Play.
- [ ] Target SDK: `flutter.targetSdkVersion` (36 with the current Flutter
      stable; minSdk 24, compileSdk 36). TO VERIFY in Play Console that 36 meets
      the current target-API deadline.
- [ ] Format: upload an **AAB**: `flutter build appbundle --release`
      (output: `build/app/outputs/bundle/release/app-release.aab`).
      The APK (`flutter build apk --release`) is for testing on the phone.
      Or, without the PC: GitHub > Actions > **Release Play** builds the same
      signed AAB from `main` and uploads it to Play as a draft
      ([docs/play-release.md](play-release.md)).
- [ ] `flutter build appbundle --release --analyze-size` once, to confirm that
      R8 / resource shrinking are active (the performance review could not
      confirm it; `build.gradle.kts` has no explicit minify setting).

## 2. Signing

- [ ] `android/app/build.gradle.kts` reads `android/key.properties`
      (git-ignored: `storeFile`, `storePassword`, `keyAlias`, `keyPassword`).
      With the file the release build is signed with that key; without it a
      release build stops with an error (`build.gradle.kts`), so nothing is
      signed with the debug key by mistake.
- [ ] In a git worktree `key.properties` is not present: copy it from the main
      checkout before building the AAB.
- [ ] TO VERIFY: the keystore (and its passwords) is backed up outside this PC
      and OneDrive-synced folders. Losing the upload key means a reset request
      to Play support. Enrol in Play App Signing when creating the app.
- [ ] After enrolment, the key in `key.properties` is the *upload* key; Play
      re-signs for users.

## 3. Permissions (AndroidManifest.xml) and how to justify them

| Permission | Why | Play declaration |
| --- | --- | --- |
| `RECORD_AUDIO` | The tuner listens to the instrument (analysed on the phone, never recorded or sent), and REC in the Player records a take into the app's private storage. Asked at run time, the first time either is used. | Data safety: no audio collected: it stays on the device, and leaves it only by the person's own Save or Share. |
| `FOREGROUND_SERVICE` + `FOREGROUND_SERVICE_MEDIA_PLAYBACK` | Metronome and harmony keep playing with the screen off (audio_service, type `mediaPlayback`). | Foreground-service form: type "Media playback"; core feature, user-started, shows a notification with the controls. |
| `POST_NOTIFICATIONS` | The foreground-service notification (Android 13+). | Nothing to declare beyond the above. |
| `WAKE_LOCK` | Keeps audio running with the screen off / screen on while playing. | Normal permission. |

- No `INTERNET` permission: the app cannot reach a network (docs/offline.md).
- `allowBackup="false"`; the media service of audio_service is not
  exported; its exported receiver only takes the headset and notification
  media buttons. The `lowend://action/...` deep link only
  does what the on-screen buttons do (docs/llm.md).
- Compliance note: the foreground-service declaration in Play Console asks for
  a short video of the feature (start a sound, lock the screen, it keeps
  playing). TO VERIFY / to record by the owner.

## 4. Store listing

- [ ] Texts: `store/listing/<locale>/` for en-US, it-IT, es-ES, fr-FR, de-DE and pt-BR (title ≤ 30,
      short ≤ 80, full ≤ 4000, release notes ≤ 500 characters; already within
      the limits, see store/README.md). Read them against
      `docs/specs/requisiti.md`: nothing promised that is not there, nothing
      said differently. Count characters, not bytes (accents and ♭ are one each):
      `node -e` with `[...text].length`, or Play Console itself.
- [ ] TO VERIFY: Spanish, French, German and Portuguese (Brazilian) were written by Claude; a musician
      who speaks each language reads the app texts and the listing.
- [ ] Graphics: `store/graphics/icon-512.png`, feature graphic 1024×500 per
      language, phone screenshots in `store/graphics/phone/<locale>/`.
      Regenerate with
      `flutter test test_screenshots/store_screenshots_test.dart --update-goldens`
      only if the UI changes (five per language since 1.6.0, the fifth the
      Player). TO VERIFY by eye that all screenshots (en, it, es, fr, de, pt)
      match the final UI. Regenerated on 2026-12-06 for the lowercase
      numerals (1_harmony, 2_progressions); the Play listing was last sent
      on 2026-11-29, so Portuguese, the reviewed texts and these screenshots
      reach Play only with a new Actions > Store listing run (validate, then
      managed, on the owner's go). Regenerated again on 2026-12-11 for 1.7.10+28
      (all five: seven notes lit and the tonic dot, soft shapes), sent to Play
      only with the production release. Regenerated a third time on 2026-12-11
      for 1.8.0+29 (1_harmony, 2_progressions: the chord row); the full
      descriptions name the chord row instead of the numerals in the middle.
      Regenerated again for 1.8.1+30 (1_harmony without the bar number).
      Regenerated for 1.8.2+31 (the start bar's outline); the full
      descriptions say a touch chooses the start.
- [ ] Privacy policy URL: Play needs a public URL. `PRIVACY.md` is in the
      repository; TO VERIFY that the repository (or a published page) is
      public and that the URL is entered in Play Console.
- [ ] Category, contact e-mail, content rating questionnaire, ads declaration
      (no ads), target audience: to be filled in by the owner.

## 5. Data safety form

Consistent with PRIVACY.md and the code (to be filled in by the owner):

- Data collected: **none**. Data shared: **none**.
- Microphone: the tuner processes it on device, not stored, not sent; a
  Player recording stays on the device and leaves it only by the person's
  own Save or Share: answer "no data collected".
- No accounts, no analytics, no ads, no crash reporting, no network.
- Settings kept in the app's own storage, removed with the app.
- Three links open outside the app (source code, the orchestra's Instagram,
  Low End's Google Play page to rate it, Android only); they leave the app
  through the browser or the Play Store and send nothing from the app.

## 6. Pre-upload checks

- [ ] `dart format --set-exit-if-changed lib test`, `flutter analyze`,
      `flutter test` green (CI runs the same).
- [ ] Release build installed on a real phone (Galaxy S20 FE tested by the
      developer): metronome, harmony (with the countdown), tuner and its
      "Resume" snackbar, Player (open a track, speed, passage loop, REC,
      Save, Share, delete the take and the studied track comes back), screen off for a few minutes with sound playing,
      incoming call / headphones unplugged, in each of the six languages.
      Before 1.7.8 goes to production, on the phone: the violin A of the
      tuning fork (also in the web app on iPhone), the new Harmony colours and
      numerals (also in bright light and with large text), 95% in the Player,
      and a chord chosen from the menu while the note alone plays (the note
      must not restart; the chord comes in on the countdown's bar line).
- [ ] Internal testing track first, then closed/open per Play's requirements
      for new personal accounts (TO VERIFY: the current testing requirements
      of the owner's developer account).

## 7. Known residual risks

- `ClickSound.bar` runs on the UI thread at each tempo, bar or subdivision
  change. Since 1.1.0 the clicks are made once and the WAV is written in one
  pass: about 5 ms for the slowest bar (30 BPM) on a desktop, three times
  less than before. Not measured on the phone.
- SoLoud is never de-initialised (negligible idle cost).
- Performance numbers are from code reading, not from `gfxinfo` on the
  phone (adb was not available to the review). Run
  `adb shell dumpsys gfxinfo com.luigir86.low_end` after a few minutes of play
  if you want a measure.
- The app has no crash reporting by design; the only feedback channel is the
  Play Console (Android vitals).
- Some audio devices may add latency (Bluetooth): not something the app can
  fix.
- Deep links `lowend://action/...` can be fired by any app on the phone; they
  only press the app's own buttons (no data is returned or read).
