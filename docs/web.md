# The web app (for iPhone and computers)

Low End also runs in a browser, from the same code as the Android app. On an iPhone it is added to the Home Screen and opens full screen, like an app, with no App Store. It is published for free on GitHub Pages:

**https://luigir86.github.io/low-end/**

The Android app stays the main one: the web app has the same four sections, but an iPhone does not let a web page do everything an app can (see *Limits*).

## Installing it

- **iPhone or iPad:** open the address in **Safari**, tap *Share* (the square with the arrow), then *Add to Home Screen*, and from then on open it from its icon. Safari 16.4 (iOS 16.4) or later. Best done at once, at the first opening: on an iPhone the app on the Home Screen keeps its files apart from Safari's, so what a Safari tab has kept is downloaded again for it. The app on the Home Screen also asks the phone to keep its files when space runs short (Safari may otherwise clear a site's files after some weeks without a visit); a page in a tab does not ask.
- **Android, Windows, Mac:** open it in Chrome or Edge; it works at once, and *Install app* in the browser's menu puts it among the apps.
- **The app's own button** (December 2026): in a browser tab that can install it, an icon at the top left (a phone with an arrow, or a screen on a computer) and *Install the app* in the settings do it from inside. Chrome, Edge and Samsung Internet open their install window; iPhone, iPad, Safari on a Mac (File › Add to Dock) and Firefox on Android get the steps instead, since they have no way for a page to install itself. Once installed, or in Firefox on a computer, neither shows. `web/index.html` keeps the browser's `beforeinstallprompt` event, which can come before Flutter starts, and stops Chrome's own banner at the bottom; `lib/app/install_app_web.dart` reads it.

The files are then kept on the phone: from the second opening it starts fast and works with no network. The very first opening reloads itself once, a moment after it appears, so that the sound is steady from the start (see *Sound* below). The recordings of the piano and the double bass (13 MB) are kept afterwards, in the background; until they all are, a sound not yet kept needs the network. The licences (1.5 MB) and the holiday pictures of the loading screen are kept only once they are first shown; offline, a holiday picture not seen yet gives way to the usual lion, and the licences open only once they have been opened online. A new picture or licence still counts in the version, so it reaches the phones (`test/web_offline_test.dart`). A new version arrives by itself and is used from the opening after.

## A song sent by a friend

`web/song.html` is the page the link of a shared song opens (`…/low-end/song.html#title=…&key=…&chords=…`, `lib/features/songs/song_link.dart`): a small static page, in the six languages of the app, that reads the song after the `#` (which the browser does not send to the site) and passes it on. On Android *Open in Low End* is an `intent://` link to the app, with Google Play for whoever does not have it; everywhere *Play in the browser* opens the web app on the page of that song. The web app on an iPhone's Home Screen keeps its own files and no link opens it, so there the page also has *Copy the song*, and the song is taken with *Import*, *From the copied link* in Harmony, Songs, My songs. The picture with the song's QR code is the shorter way there: *Import*, *From a picture with a QR code*. `test/web_song_page_test.dart` keeps the page's words and fields equal to the app's.

While the page of a song received is open its link stays in the address, so that it comes back if the browser opens the page again (as the app itself does on a first visit, see *Sound*); a song being written makes that reload wait.

The page is part of the site: until a build that has it is published from `main`, the links of the songs shared open nothing.

## Limits

| | Android app | Web app on iPhone |
| --- | --- | --- |
| Sound with the screen locked or in another app | Yes, with the media notification | No: iOS pauses the page's sound |
| Media notification, headphone buttons | Yes | No |
| Stops when the headphones come out | Yes | No |
| Beat light in time over Bluetooth | Yes (`AudioRoute`) | As far as the browser knows: the light waits for the delay the browser gives for its own sound (`SpeakerAudioRoute`) |
| Silent switch | Ignored (media volume) | Ignored too, with Safari's audio session (`web_audio_session.dart`) |
| Microphone permission | Asked once | iOS may ask again, even at every opening |
| "Open settings" after a no to the microphone | Yes | No: the message says where to allow it |
| Keeps the screen on | Yes | Yes, from iOS 18.4 for an app on the Home Screen |
| Player: choosing a file | Android's file chooser, the right to read the file is kept | The browser's file chooser, from a touch only (`player_open` fails); the track lasts as long as the page. An MP3 with no Xing/Info/VBRI frame gets one in the copy given to the audio element (`lib/audio/mp3_length_frame.dart`): without it Safari on the iPhone never tells its length. A track whose length does not come in 15 s is unreadable |
| Player: wave in the ring | Decoded on a background thread, filling the ring as the file is read | Decoded by the browser (`OfflineAudioContext` at 8 kHz, `lowEndPeaks` in `web/flutter_bootstrap.js`), only for tracks up to 15 minutes and 40 MB; longer ones play with no wave |
| Player: remembering the track | The last track, speed and passage come back at the next launch (`player` in the settings); tags of any format | Nothing is remembered (a blob does not outlive the page); only the ID3v2 tag of an MP3 gives a title and artist |
| Player with the screen locked or a call | Plays on with the notification; a call or another player pauses it | The page's audio element: it may play on where the engine's sound stops (not yet tried on an iPhone), and a call may pause it without the app being told, so the middle can say Pause while nothing sounds: two touches play it again |
| First opening | Instant | A few seconds (3.5 to 4 MB), then fast |
| Action links | `lowend://action/...` | `https://luigir86.github.io/low-end/#/action/...` |

## How it works

Nothing is a second app: `web/` holds the page, its icons (made by `tool/make_icons_test.dart`) and the start-up script, and a few classes have a web version.

- **Sound.** flutter_soloud ships the same engine compiled to WebAssembly. It has two builds: one mixes on its own thread (an AudioWorklet) and needs the page to be *cross-origin isolated*, the other mixes on the page's thread, where a slow frame can make it crackle. GitHub Pages cannot send the two headers isolation needs (COOP and COEP), so our service worker adds them. On the very first opening the worker only starts once the page is up: the page then reloads itself once, under the worker, unless a sound or the microphone has already started (`web/flutter_bootstrap.js`). So the steady build is used from the start, and the other only if the player touches play in that first moment. A forced reload (Ctrl+Shift+R, or Shift with the reload button) opens the page past the worker, which, already in, would never take it over: the page opens itself again at once, as a new opening (not a reload, so only once), unless a sound has already started. The worker takes over as soon as it keeps the app itself (3 MB, mostly already in the browser's cache), and only then the recordings, two at a time, asked for by the page a few seconds after each opening until they are all kept; they sit in a cache of their own, which a new version of the app keeps when they have not changed. Measured in Chromium: the page is isolated 7 s after it opens in 4G, 28 s in a slow 4G; before, the reload waited for all 17 MB, 22 s and 93 s.
- **Starting fast.** `web/flutter_bootstrap.js` loads the audio engine only after the first frame, so the dial appears without waiting for it; a sound asked for before then loads it at once (`lib/audio/web_audio_engine.dart`). The service worker keeps only the drawing engine and app build this browser uses (Flutter ships several engines, 37 MB together) and none of the audio engine's spare build.
- **The first sound.** A browser lets the audio engine sound only after a touch, but it may start before one, held silent. Once the page is isolated (from the second opening), the engine starts a moment after the first frame, once the sections are still (`LowEndApp`), and the first touch of any kind (a swipe, a menu, play itself) only wakes it (`web/flutter_bootstrap.js`), so the first sound need not wait for the engine. Measured in WebKit (Safari's engine) on a processor like an iPhone 11's, with the play touched 3 s after opening: the first click came 1.3 to 1.4 s after the touch when the engine started at the touch, 0.55 to 0.85 s now, and the first chord 0.65 to 0.9 s against 1.05 to 1.2 s (the walking progression, still mixing its loop then, 1.2 to 1.5 s against 1.4 to 2 s). After a sleep (see below) a touch wakes it in about a quarter of a second. In a page the engine warms up 100 ms before its first sound, against 300 ms on Android, where the speaker ramps up as it starts (`engineWarmUp`).
- **Asleep and interrupted.** With nothing to play the engine still mixes silence: 20 seconds after the last sound the page puts it to sleep, and the next touch wakes it. Safari on the iPhone also cuts the page's sound by itself, for a call, Siri, an alarm or the locked screen ("interrupted"): the app then stops what played and says so, with *Resume*, instead of looking as if it played on unheard (`SpeakerAudioRoute.interrupted`), and the next touch wakes the engine. Before each sound the app asks the page to wake the engine and waits until it plays (`ensureSoLoud`).
- **The engine's memory.** The engine's own thread shares its memory with the page, asked for with room to grow to 2 GB. Safari on the iPhone has refused shared memories that large (WebKit bug 255103), which would leave the app silent; `web/flutter_bootstrap.js` then asks again with room for 1 GB, then less: the engine needs far less (64 MB at start).
- **Drawing.** The app is built twice (`--wasm`), and Flutter's loader picks for each browser. Chrome, Edge and Samsung Internet run the app compiled to WebAssembly with Skwasm, which draws on its own thread when the page is isolated: the page's thread only builds the frames, so changing section and the turning strobe stay smoother. Safari (every browser on the iPhone) runs the WebAssembly build too, since December 2026 after a trial on an iPhone, with the heavier Skwasm that brings its own image decoders and line breaking (`skwasm_heavy`). Flutter 3.50 supports it from Safari 26.2; an older Safari falls back to the JavaScript build with CanvasKit, which draws on the page's thread, by itself. Firefox runs the JavaScript build. The service worker keeps only the pair this page took: the page registers it as `sw.js?motore=wasm` when it got WebAssembly outside Chrome (no `main.dart.js` script tag), so an older Safari keeps JavaScript for offline use. **Going back:** opening the address once with `?motore=js` (for example `https://luigir86.github.io/low-end/?motore=js`) makes that browser take the JavaScript build until it is opened with `?motore=wasm`, which also lets Firefox try WebAssembly. The choice is kept in the browser (`localStorage`); on an iPhone, Safari and the app on the Home Screen keep their choices apart. Measured in Chromium with the processor slowed four times: over six changes of section the page's thread went from about 8 seconds of long tasks to none. While the sections slide, each section fades as one layer (`SectionFloat.page`), not its ring and each row apart: the browser blends two layers at each frame instead of eight.
- **Heavy work.** The piano's loops and the held tone are made in an isolate on the phone; a page has none, so `offThread` (`lib/audio/off_thread.dart`) makes them on the page's thread there. The loop a touch would play is mixed before the touch (`PianoOutput.prerender`, called by `HarmonyController.preparePiano` and again 0.4 s after the last change made while nothing plays); in a page a slice of a few milliseconds at a time (`lib/audio/in_steps.dart`), the screen drawn in between, and at full speed if the touch comes first. Measured in Chromium with the processor slowed twice (about a Galaxy S20 FE): the walking bass sounded 0.7 s after a touch 5 s after opening, against 3.2 s. The held tone is made by turning its waves a step at a time (no sine per sample: in a page each one is a call out to JavaScript), and the room (`Freeverb`) runs one filter at a time over the whole loop: the same sound, sample for sample (`test/same_sound_test.dart`). Before the first loop of a page the room runs once on a tenth of a second of silence (`Freeverb.warmUp`): met first on a whole loop, the browser keeps a version of its filters twice as slow for the rest of the visit. Getting the piano ready (decoding its recordings, a few seconds there) waits until the sections stop sliding (`AppNavigation.sliding`), and in a page the recordings then stay while it is open (`PianoOutput`), so that this happens once, with the finger still. Measured on a Galaxy S20 FE in Chrome over USB: the slide itself shows about 84 frames a second; the stall was this work, about 4 seconds on reaching the harmony.
- **Microphone.** The `record` package listens through the browser (getUserMedia) and gives the tuner the same 16 kHz samples, with automatic gain, echo cancelling and noise suppression switched off. On the iPhone the page tells Safari its sound is music ("playback" audio session) so that the silent switch does not mute it; Safari refuses the microphone outright while the session says so, without asking the player. So the session becomes "play-and-record" before the microphone is even asked for, and goes back to music after a no or when listening ends (`askForMicrophone`, `lib/audio/web_audio_session.dart`).
- **Where the sound goes.** `SpeakerAudioRoute` stands in for `AndroidAudioRoute`; `MediaNotificationAudio` does nothing on the web.
- **Links.** On the web the page address carries the action after `#`: `…/low-end/#/action/harmony_play?note=A`. `LowEndApp` runs it as on Android, with the same rules, and puts the address back to the plain one so that a reload does not run it again.
- **Accessibility.** Flutter shows a web page to screen readers only when asked: `main.dart` asks at start.
- **No network after the first opening.** Everything comes from the site, nothing from Google's servers (`--no-web-resources-cdn`, `canvasKitBaseUrl` in `web/flutter_bootstrap.js`). `tool/web_offline.dart` writes `sw.js`, the service worker that keeps the files on the phone, and adds the COOP and COEP headers.

## Building and publishing

`.github/workflows/web.yml` builds and publishes the web app on every push to `main`. It needs GitHub Pages switched on once: *Settings › Pages › Build and deployment › Source: GitHub Actions*.

To build it by hand:

```
flutter build web --wasm --release --no-web-resources-cdn --base-href /low-end/
dart run tool/web_offline.dart build/web
```

To try it on the computer, `flutter run -d chrome` (no service worker, no isolation) or serve `build/web` under `/low-end/`.

## Tests in Safari's engine

`test_web/iphone_test.mjs` and `test_web/iphone_files_test.mjs` (the Player's takes and tracks, and the app kept for no network; helpers in `test_web/app.mjs`) open the built web app in WebKit, the engine of Safari and of every browser on the iPhone (WebKitGTK's MiniBrowser, driven by WebDriver), with the iPhone's rules switched on: Web Audio and audio elements sound only after a touch. `test_web/iphone.js`, put first in the page by `test_web/server.mjs`, adds the rules Apple keeps out of WebKit's shared code: the audio session (`navigator.audioSession`), whose "playback" type makes Safari refuse the microphone without asking, and a microphone permission that reads "prompt" until it is allowed. It also notes what happened (errors, microphone, the first audible sample, audio elements, file choosers). The two files run side by side, each with its own server and browser. The CI `web` job runs them on every pull request; a failed test leaves a screenshot and the page's notes in the `iphone-tests` artifact.

What it checks: the app opens without errors; Harmony and the metronome sound after a touch; the tuner gets the microphone and reads a note (WebKit's mock microphone plays tones), listens again when it comes back on screen, and after a no says so and leaves the sound as music; the Player's REC records a take that plays; a sound cut by the phone offers *Resume*, which plays again; the first opening sounds at once and is not reloaded under the sound; *Choose a track* asks for audio files by their extensions, not `audio/*` (which Safari on the iPhone reads as video); with no network the app opens again from the phone, and the metronome and tuner work; a new version is kept whole and opens in place of the old one (the old one thrown away, the piano recordings kept); a take is saved as a .wav file under its name, and shared as an audio file while the touch is still on (Safari refuses to share otherwise); a browser that cannot share says to save the file instead; the QR code of a song is shared as a picture, and read back from the picture chosen. The site is turned offline or to a new version by `server.mjs` (`/__site`); saving and sharing are noted by `iphone.js` without opening the save or share window.

Safari takes the app in WebAssembly with Skwasm, but WebKitGTK cannot hand Skwasm its canvas (a `DataCloneError` on the OffscreenCanvas), so the tests run the JavaScript build, the one an older Safari takes (`lowEndEngine` set to `js` before opening), and one test checks that Safari's engine is offered the WebAssembly build and that its service worker keeps it.

What it cannot check: the iPhone's speaker and silent switch, a real call or lock screen ("interrupted"), the Home Screen app, the file chooser itself, the share window and where the file ends up. Those stay in *Trying it on an iPhone* below.

The same tests run in Chrome too, the browser of Android phones (`LOW_END_WEB_BROWSER=chrome`, through ChromeDriver; the CI job runs both): there the iPhone's audio session is left out, as Android has none, and Chrome's own rule that sound waits for a touch is on. Chrome's microphone is a held A (440 Hz) from a WAV file the tests write (`--use-file-for-fake-audio-capture`): its own fake microphone only beeps, too briefly for the tuner to settle on a note, and the tuner tests failed in Chrome now and then because of it (fixed on 9/12/2026).

To run it (Ubuntu or WSL; Node 20 or later):

```
sudo apt-get install webkit2gtk-driver libwebkit2gtk-4.1-0 xvfb
flutter build web --wasm --release --no-web-resources-cdn --base-href /low-end/
dart run tool/web_offline.dart build/web
xvfb-run -a node --test --test-reporter=spec test_web/iphone_test.mjs test_web/iphone_files_test.mjs
LOW_END_WEB_BROWSER=chrome node --test --test-reporter=spec test_web/iphone_test.mjs test_web/iphone_files_test.mjs   # Chrome and its chromedriver of the same version
```

## Trying it on an iPhone

Only a real iPhone tells how the web app sounds there; a Windows PC has no Safari. **Diagnosis without a Mac:** open the address once with `?diagnosi=1` (`https://luigir86.github.io/low-end/?diagnosi=1`): the page then writes at the top of the screen what its sound does (the Player's audio element and its `play()` answer, the microphone and the audio session, AudioContexts, errors), until it is opened with `?diagnosi=0`; a screenshot says what went wrong (`web/flutter_bootstrap.js`). Things to check, in Safari and from the Home Screen:

1. The metronome at 80, 160 and 240: are the clicks even? Does it crackle when the screen changes (swiping between sections)?
2. With the silent switch on: is the click heard?
3. Harmony: how long does the first chord take? Do chords change on the beat?
4. Tuner: does it read a low E (41 Hz) and a high note? Does iOS ask for the microphone at every opening? The Player's REC: does iOS ask for the microphone, and does the take play back?
5. Lock the screen while it plays, then come back: does it show *Paused: the sound was interrupted*, and does *Resume* play again? The same with a call or an alarm.
6. Close it, turn on airplane mode, open it again: does it start?
7. Open it, wait a few seconds, then touch play: how long does the first click take? And after a minute with nothing playing?
8. With Spotify or Music playing, open the app and touch nothing: does the music go on? (It should stop only at the app's first sound.)
9. Close it and open it again several times: is there sound every time? (Safari's memory refusal would show from the second opening.)
10. WebAssembly (the default in Safari since December 2026): open the web app in Safari and from the Home Screen, then close and reopen it twice. Does it draw, and do metronome, Harmony and tuner sound and listen? With no network, does it still open? If something breaks, `?motore=js` goes back to JavaScript in that browser.
11. *Install the app*: in Safari the icon at the top left shows the steps; after adding it to the Home Screen and opening it from there, the icon is gone. On Android in Chrome, the icon opens Chrome's install window, and in the installed app it is gone too.
