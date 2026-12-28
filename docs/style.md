# Style sheet

One place that says what Low End looks like, so that a new screen is built from the same few pieces. The sizes live in `lib/app/style.dart`, the colours in `lib/app/theme.dart` (`Palette`), the geometry of the dials in `lib/widgets/dial.dart`. `test/style_test.dart` fails if a font size is written anywhere else, or if any text in the theme is below the minimum.

## Harmony between the sections

The metronome, the harmony and the tuner do different things, but they must look like one app: **share shapes and proportions as much as possible, and when in doubt make a section look like the others, not like itself.** In practice:

- The dial is the same size, in the same place, on all three tabs; its middle is the button and says the state in the same two sizes (display, then caption).
- Under it, the same three rows. The first holds the tempo scale on the metronome and the chord row on Harmony (`ChordRow`, dimmed in Chord mode), so that their controls sit lower, near the thumb, and holds the cents scale on the tuner, next to the strobe. The second is the same on every tab, fields with their name on the border (`LabeledField`): on the metronome two side by side, Time signature and Subdivision (what fills the beat, note figures drawn by `NoteIcon`: a quarter, two eighths beamed, a beamed triplet under a 3, four sixteenths beamed, and the swung ones with the word "Swing" beside them); on the harmony Mode (Chord or Progression, from a menu that says what each does), the tempo and the button of the style; on the tuner the Instrument field (`LabeledField`, Chromatic first in its menu, like the note alone in the chord menu). The third is the row of controls: TAP, then − and + side by side, on the metronome; on the harmony the chord menu, or the progression menu between the songs and the pencil that writes one; the reference A on the tuner.
- The row of controls is built from the same pieces everywhere (`lib/widgets/row_controls.dart`): a **field with its name on the border** (the reference A, the chord or progression menu; `LabeledField(showLabel: false)` hides the name on the border but keeps it for screen readers), **buttons** (`RowButton`: TAP, −, +) and an **icon button** at the end (the sound options), or at the start (`RowIconButton(leads: true)`: the example songs before the progression menu). A new control is made from these; if none fits, change them for everyone.
- **Bronze is for the touch, ivory for what is active** (23 December 2026; [the rule in full](specs/tema-ebano-bronzo.md)). A button that does one thing is filled in `pressFill`, round, and squares off while it is pressed: TAP, − and +, the example songs and the style, the take's Save and Share, the Player's Clear A and B (an action, never an edge). An action that cannot be done yet (Clear A and B with no point set) is only a grey edge, as a switch that is off, so that it does not draw the eye. A button with two states (`RowButton(toggled: …)`: the tuning fork, the Player's loop) has only a bronze edge and is round while off, `activeFill` and square while on, and says its state to a screen reader. The loop keeps its bronze edge while A is marked and B is to come: ivory only while it plays. REC has the same edge (`RowButton(outlined: true)`) and turns into a square terracotta Stop while it records, in the very same place at the end of its row. The pairs keep the contrast checked by `theme_test.dart` and `accessibility_test.dart`.
- **Twelve keys** (`lib/widgets/twelve_keys.dart`): twelve notes, or a chord on each, six to a line, 48 dp tall; the usual ones bold on the lighter ground, the one chosen ivory. The key of a song and the chords of a bar use it.
- − and + step a value; a touch on the field types it or chooses from a list. Where holding − or + runs the value (the metronome's tempo, the tuner's reference A), the chips have no tooltip, which a hold would open: their name is a semantics label. A touch counts as a hold after `kLongPressTimeout`, like every long press on the phone.

## Type

Font: Edwin (Noto Music for ♩ ♫ ♬), which has only a regular and a bold weight: write `FontWeight.w400` or `w700`, no other. Sizes in sp, they grow with the phone's text size and shrink to fit where needed (`FittedBox`, never overflow).

| Role | sp | Text style | Used for |
| --- | --- | --- | --- |
| display | 45 | `displayMedium` | The value in the middle of a dial: the tempo, the note on the tuner, the note or chord on the harmony. The octave beside the tuner's note is 0.4 of it; Harmony shows the name alone (its octave never changes). |
| headline | 24 | `headlineSmall` | The verdict on the tuner ("Flat −20 cents"); the kind of chord raised beside its root on the harmony dial ("Re−7", "Mi♭Δ7", signs as in iReal Pro). |
| title | 22 | `titleLarge`, weight 700 | A value on a control: the time signature, TAP. |
| body | 16 | `titleMedium`, `bodyLarge` | The chord while the harmony waits to come in, the notes on the keys, the chord menu, dialog titles. |
| caption | 14 | `bodyMedium`, `titleSmall`, `labelLarge` | Hints in the middle of a dial ("Tap to start", "Play a note", "Listen"), the unit under the tempo, messages, settings. |
| small | 13 | `labelMedium`, `labelSmall`, `bodySmall`, tab labels | The smallest text anywhere: the names of the tabs, the note under a progression's name in the menu ("Jazz standard, like Autumn Leaves"), the second name of a note (D♭). Nothing is smaller. |

Rules: pick a role, never a number; the three dials show their value in `display`, and their hint in `caption`; text smaller than `small` is not allowed, so if something does not fit, shorten it or let it shrink with the user's text size, do not make it tiny.

## Shapes

| What | Value |
| --- | --- |
| Corner radius of cards, menus | 16 (`LowEndShape.radius`) |
| Buttons | a pill; 12 dp corners while pressed, 16 dp for a toggle that is on: Material 3 Expressive's own shapes for a medium button, never set by hand |
| Round or rounded control | at least 48 × 48, the smallest touch target |
| Rows under a dial | three rows of the same height (`DialLayout.rowHeight`, 64) with 16 dp between them, on every tab: a dial and three rows. Second row: one or two `LabeledField`s, as tall as the field under them: the metronome's Time signature and Subdivision, the harmony's Mode, the tuner's Instrument. Third row: the row of controls. First row: the tempo scale on the metronome, the chord row on Harmony (four bars of the progression; in Chord mode it stays in its place, dimmed, RF-ARM-20), the same height, so that their controls sit where the tuner's do; on the tuner the cents scale, drawn as the tempo's (`ScaleLook`: ticks standing on an axis, numbers under it, a drop, as a map's pin, with its tip on the axis), but still while its mark moves: the same ten ticks from a number to the next (one every 2.5 cents), numbers at 0, ±25 and ±50; its ends fade like the tempo's (the ticks; a number only in its last few pixels, as it comes in or goes, so that every number that can be read keeps the contrast of text), because a string can be further off (the mark stops at 60); the drop takes the verdict's colour, its place says how far off the note is and the middle of the dial says it in words; grey while a note is only held. The row of controls is the field, buttons and icon button of `row_controls.dart`, with one gap between them (`rowGap`, 8), all as tall as a line of text with the same padding (so they grow together with large text): TAP, −, + on the metronome, − and + where Harmony has its songs and its style, and as large; chord / progression, options on the harmony; reference A, tuning fork, −, + on the tuner (− beside + at the right end on both tabs, so that the thumb does not cover the pitch and the two are in the same place; Luigi, 28/12) |
| Dial and rows | the dial at the same height on every tab; the controls sit lower, nearer the thumb, with only a little room left under them for a row that grows (`DialLayout`) |
| Dial | one disc, a ring from 0.55 to 0.97 of the radius, a hub of 0.52 (about 85 dp on a 360 dp phone); the same position, size and hub on every tab (`DialGeometry`, `dial_alignment_test.dart`). The Player keeps a 28 dp band of times outside its ring, with a track or without (only clock marks when empty), so that the ring never changes size; the ring is only its two edges, and the wave one continuous shape between them (`RingWave`; bars from 26 to 28 December 2026) standing on the inner edge, so that its middle is as big as the other dials' |
| Ring segments | metronome: the whole ring, one segment per beat, which keeps its size when lit (the colour tells it), a bar of one beat is a whole ring that flashes; harmony: the whole ring, twelve keys; tuner: two bands of thin segments. Corners of 9, 6 and 5 dp |

## Colour

The app is always dark. Its colours come from one four-colour palette (`BrandPalette`: brand, accent, dark, light) chosen with one constant, `LowEndBrand.palette`, never by the player: **Ebony & Bronze** (active: warm ebony `#18140F` ground, ivory `#F1E8D5` surfaces, bronze `#D4A373` accent) or **Red** (kept in reserve, one line to switch; [four-colour themes](specs/tema-ebano-bronzo.md), [Red redesign](archivio/tema-ffm.md)). Both share the same component builder, Edwin, shapes, sizes and layouts. Flat fills, no gradients or sheen.

| Meaning | Theme role |
| --- | --- |
| Small accent text/icons | `ColorScheme.primary`, light enough for text contrast |
| What is touched: buttons; titles and small accents | `LowEndColors.pressFill` / `onPressFill` |
| What is active: harmony root and bar sounding, a toggle that is on, the passage looping | `LowEndColors.activeFill` / `onActiveFill` |
| A toggle that is off, REC | only the edge and the ink, in `pressFill` |
| Other chord notes and lit beats | `secondary`; the first beat is `downbeat` |
| Chosen menu row / selected segmented controls | `primaryContainer` / `onPrimaryContainer` |
| Inactive segments / borders | `outlineVariant` / `outline` |
| Navigation bar and rail | `navigationBackground`, `navigationIndicator`, `navigationInk`; the bottom bar (`bottomNavigation*`) is on the ground (ebony) under a single bronze line that fades into the ebony, icons only (their names are tooltips and screen-reader labels), no pill: the open tab is the light colour with a filled icon, the others a warm grey; 48 dp (`LowEndShape.navigationBarHeight`) above three-button navigation, while with gesture navigation the icons centre in one band down to the edge, `navigationGestureOverlap` (8 dp) of it over the home strip; the landscape rail has the same ground, inks and line (on its side) and keeps the names, for which it has room; the line is a single bronze line that fades into the ebony, and there is no band along the top of the screen |
| Harmony's open bars | `surfaceContainerLow` over the circle, under the same bronze line as the tabs, which follows the round top corners and fades down the sides |
| Strobe | Grey `strobeIdle` without a live reading; both bands use the same `inTune`, `close`, `off` verdict as the symbol and cents scale |
| Tuner verdict | Sage green `#A9BC8B` in tune, honey `#DEC27A` near, terracotta `#E8735F` far off (the same terracotta as errors and REC); words, tick/arrows and cents mark, never colour alone |

`LowEndTheme.forPalette` derives every other shade: surfaces, borders, keys that are off and muted text are mixtures of the dark and light colours. Buttons use the exact accent; their labels choose dark or light ink (ebony on bronze), and selected text on the light bottom bar derives a readable accent shade. Tuner verdicts and the idle strobe stay independent. The icon and every startup surface use the palette's brand colour; run `flutter test tool/make_icons_test.dart` before a local build and commit what it writes (the release and web publication workflows run it too; the pull request checks only verify the committed files with `theme_test` and `brand_assets_test`). `theme_test.dart` checks both palettes and six accent previews for contrast. Beats left silent, weak pulses and receding beats retain named roles, with no theme conditionals in screens. Roman numerals stay on the notes they represent.

The strobe is grey while paused, waiting for a note, or holding the last note after the sound fades. With a live reading, both bands are sage green within the configured tolerance (default ±5 cents), honey beyond that up to ±15 cents, and terracotta further off. Colour transitions use `Durations.short4` and `Easing.standard`, or are immediate with reduced motion. Rotation still indicates flat/sharp and the exact offset; it stops only at zero cents, on a held note, or when listening stops. Reduced motion retains the static cents marker. Note names and verdict words stay light and readable.

## Landscape

When the screen is wider than tall (`DialLayout.isLandscape`) the same pieces are laid out in a row: **tab rail | dial | column of the three rows**. The portrait layout does not change.

- **Rail**: on the left, inside the safe areas, Material's `NavigationRail` with its labels, 96 dp wide (`LowEndShape.railWidth`; names shrink to fit), configured by `navigationRailTheme`, the same four tabs as the bottom bar; a tab only goes to its section.
- **Dial**: nearly the whole height (height − 56, at most 420), next to the rail, so it is not centred on the screen. It gets smaller (down to 160) on narrow phones to leave the column its minimum width, `DialLayout.columnMinWidth` (320).
- **Column**: the three rows of `DialLayout.rowHeight` (64), 16 dp apart, at the same place on every tab (the tuner has all three: the cents scale, the Instrument field, the reference A); it scrolls with large text. The **settings gear** is above it, top right.
- **Swipe**: up or down on the dial or the rail changes section (up: the next one), like a vertical page view; not on the column of rows, and not from the strips the system keeps along the top and bottom edges (status bar, notification shade, home gesture: `MediaQuery.viewPadding` and `systemGestureInsets`). It must go two pan slops (72 dp) within a long press (`kLongPressTimeout`, 500 ms), so that a resting finger or a slow drag does not change section; with the gestures locked in the settings it does nothing. In portrait the swipe stays horizontal. See `FlipDetector`.
- `dial_alignment_test.dart` and `test/review/` check this at 915 × 412, 640 × 360, 1280 × 800 and with large text.

## Dials

The middle of a dial is its button: touching it starts or stops the metronome, the harmony, or the tuner's listening. It is the only way to start or stop a sound by touch: the tabs and the swipes only navigate. What is written there is the state: the value (display), then one hint (caption) when stopped. On the tuner, while the metronome or the harmony plays, the hint adds that listening pauses them; touching the dial pauses them and a snackbar offers *Resume*.

When one starts while the other plays, it comes in on the other's next bar line: until then the middle of its dial counts the beats to go, large and in the muted ink (the metronome in place of the tempo, the harmony in place of the note, with the chord under it).

## Motion

No timings of our own: movement uses what Flutter and Material 3 provide, so the app moves like the rest of Android and follows it when it changes.

| What | Duration and curve |
| --- | --- |
| Settings page | the system page transition (`MaterialPageRoute` and the theme's `pageTransitionsTheme`), left as it is |
| Sheets, dialogs, snackbars | the Material defaults, left as they are |
| Slide to another section, tab bar indicator | `Durations.medium1` (250 ms), `Easing.standard` |
| Between sections: the disc and the hub | still, drawn once under the pages by `DialBackdrop`; the sections' own painters draw only the ring |
| Between sections: the ring and the hub's content | stay on the disc and fade (`SectionFloat.ring`), the one leaving out as the one coming in |
| Between sections: the three rows | fade and drift a fifth of the slide the way the finger goes (`SectionFloat.row`) |
| A state that changes in place: the rail's indicator, a control greyed out (`enabled`), the note that fades when only held | `Durations.short4` (200 ms), `Easing.standard` |

The page view still carries the swipe (and its snap), but the pages do not slide with it: `SectionFloat.page` takes the slide back, so every section sits where the dial is, and keeps a section that is not on screen out of the way (`Offstage`, not touched). The disc and the dial of a section come from the same measure (`DialLayout.dialRect`), so they cannot drift apart; in portrait with very large text the page scrolls, and the disc follows the page on screen.

Rules: write `Durations.*` and `Easing.*`, never a `Duration(milliseconds: …)` or a `Curves.*` for something the player sees. Every animation of a change takes zero time when `MediaQuery.disableAnimationsOf(context)` is true (the phone is set to fewer animations). What moves with the music (the beat ring, the strobe) is not a transition and follows the sound, not these values.

## Choices and typed numbers

Three gestures, each with one component, so a choice looks the same wherever it is made:

- **A short list** (chord, progression, what fills the beat, tuner instrument, reference A and in-tune zone in the settings): `showChoiceMenu` (`lib/widgets/choice_menu.dart`), a menu under the field (over it, upwards, for a field in the lower half of the screen, such as the rows under the dials, when the whole menu fits above it, so that it does not cover the tabs), as wide as it, with the card's round corners and raised surface (`popupMenuTheme`). Lines at least 48 dp, an optional explanation under the name, the chosen line in the active colour with a tick (never colour alone). The field that opens it is `LabeledField`. A field whose value is typed in a sheet of numbers (Harmony's tempo, the reference A under the tuner) shows a small pencil instead of the menu's caret (`typed: true`). Values and names on a field never end in "…": they shrink to fit (`test/large_text_test.dart`, six languages at 360 dp with large text); only a track's own title is cut.
- **A number to type** (tempo, reference A): `showNumberSheet` (`lib/widgets/number_sheet.dart`), a sheet from the bottom with the field, its range, the usual values and OK.
- **A long list with explanations** (time signature, example songs): a sheet from the bottom with a `titleLarge` header.

## Metronome tempo scale (RF-MET-09)

`TempoScale` fills the first row under the circle, where the tuner has its cents.
The scale slides under the finger, 7 dp for each BPM, behind a bronze mark
(`pressFill`) that stays still in the middle: 2 dp ticks and numbers on the
tens, shorter ones on the fives and the ones, all fading towards the ends. It
takes a drag across after 6 dp, before the pages do; a throw slows down and
stops on a whole tempo, and with animations off it goes there at once.
