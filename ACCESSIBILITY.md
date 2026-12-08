# Accessibility

Low End should be usable by every musician, including those who use a screen reader, large text, or who do not tell colours apart. The aim is [WCAG 2.1](https://www.w3.org/TR/WCAG21/) level AA. Nobody requires it of a free hobby app: it is a choice, and no outside audit has been done.

## Where it runs

- **Android app** (from Google Play), with TalkBack, the system text size and "Remove animations".
- **Web app** for iPhone, iPad and computers (https://luigir86.github.io/low-end/), the same code in a browser: Safari 16.4 or later on iPhone and iPad, recent Chrome, Edge and Firefox. See [docs/web.md](docs/web.md).

## What is done

- Every control has a screen-reader label. The rings you drag on screen (the tempo ring, the Player's ring and its passage lines) can also be moved from the screen reader, without a drag.
- The tuner says the note and whether it is flat, sharp or in tune. Colour is never the only cue: words and arrows say the same thing.
- Text and controls keep a contrast of at least 3:1 (4.5:1 for normal text) on the dark background, and touch targets are at least 48 dp.
- Text follows the system size, up to the largest setting.
- With fewer animations asked for, the strobe stops turning and shows a still marker, and the launch screen does not fade.
- Every gesture has a button too: swiping between sections can be replaced by the tabs (and turned off with "Lock gestures"), and the tempo can be typed or moved with − and +.
- Everything the app can do is also an action that an assistant or an automation tool can call (see [docs/llm.md](docs/llm.md)).
- `test/accessibility_test.dart` checks labels, touch targets, contrast and text sizes on every screen, in every pull request.

## Known limitations

- The app is always dark; there is no light theme.
- It is an app for sound: the metronome lights a ring beat by beat, but Harmony and the Player have no visual stand-in for what they play.
- The tuner and recording need a microphone.
- On iPhone, the web app has the limits of a web page (no sound with the screen locked, the microphone permission may be asked again). VoiceOver in the web app is less tested than TalkBack on Android.
- Translations into Spanish, French, German and Portuguese have not all been checked by native speakers yet, so some labels may read oddly.

## Reporting a barrier

If something gets in your way, please say so: open an issue with the **Accessibility barrier** form at https://github.com/luigir86/low-end/issues/new/choose. Say which phone or browser, which assistive technology (TalkBack, VoiceOver, large text…) and what you tried to do. A barrier is treated as a bug, not as an idea.
