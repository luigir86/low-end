import 'package:material_ui/material_ui.dart';

/// The style sheet of Low End: the few sizes the screens are made from.
///
/// Colours live in `theme.dart` (`Palette`); the written version of all of
/// it, with where each size is used, is `docs/style.md`. A test
/// (`style_test.dart`) keeps font sizes from being written anywhere else,
/// so a new screen picks one of these instead of inventing a size.
abstract final class LowEndType {
  /// The value in the middle of every dial: the note, the tempo.
  static const display = 45.0;

  /// The verdict under the note on the tuner.
  static const headline = 24.0;

  /// A value on a control: the time signature, TAP.
  static const title = 22.0;

  /// Names of notes and chords on the keys, the chord on the dial, titles.
  static const body = 16.0;

  /// Hints and captions: "Tap to start", "Play a note", the labels of the
  /// settings.
  static const caption = 14.0;

  /// The smallest text anywhere: names under icons, the label of a button.
  /// Nothing is set smaller, whatever the screen.
  static const small = 13.0;

  /// The octave next to a note name, as a fraction of the note's size.
  static const octaveScale = 0.4;

  /// The sizes above in the roles of Material's text theme, which every
  /// `Text` picks up (see `LowEndTheme`). Every role has one of them, so a
  /// Material component never falls back to a size of its own (the large
  /// title of the settings is a headline).
  static const textTheme = TextTheme(
    displayLarge: TextStyle(fontSize: display),
    displayMedium: TextStyle(fontSize: display),
    displaySmall: TextStyle(fontSize: display),
    headlineLarge: TextStyle(fontSize: headline),
    headlineMedium: TextStyle(fontSize: headline),
    headlineSmall: TextStyle(fontSize: headline),
    titleLarge: TextStyle(fontSize: title),
    titleMedium: TextStyle(fontSize: body),
    titleSmall: TextStyle(fontSize: caption),
    bodyLarge: TextStyle(fontSize: body),
    bodyMedium: TextStyle(fontSize: caption),
    labelLarge: TextStyle(fontSize: caption),
    bodySmall: TextStyle(fontSize: small),
    labelMedium: TextStyle(fontSize: small),
    labelSmall: TextStyle(fontSize: small),
  );

  /// The style of the octave beside a note written in [note].
  static TextStyle octave(TextStyle? note) =>
      TextStyle(fontSize: (note?.fontSize ?? display) * octaveScale);
}

/// Shapes and sizes of the controls.
abstract final class LowEndShape {
  /// Corner radius of the outlined fields (the drop-down menus): Material
  /// 3's medium shape, soft like the pill buttons (10 December 2026).
  static const fieldRadius = 12.0;

  /// Corner radius of buttons, cards and menus.
  static const radius = 16.0;

  /// Shared baseline height of the three control rows and bottom tabs.
  static const controlRowHeight = 64.0;

  /// Height of the bottom tab bar, icons only, over three-button navigation
  /// or with no system bar: one touch target.
  static const navigationBarHeight = 48.0;

  /// How far the shadow of the open tab's icon falls, down and to the right.
  static const tabShadowOffset = 3.0;

  /// With gesture navigation the bar reaches the bottom edge and its icons
  /// centre in all of it: this much of the bar lies over the thin strip of
  /// the home gesture, which is only swiped, so the band is lower than a
  /// 48 dp bar above the strip.
  static const navigationGestureOverlap = 8.0;

  /// Height of the empty app bar at the top: it only sets the system bars.
  static const navigationBaseLine = 2.0;

  /// The accent line between the tabs and the screen.
  static const navigationLine = 1.0;

  /// How far the accent of that line fades into the ground of the tabs,
  /// ending before their icons.
  static const navigationGlow = 12.0;

  /// Width of the rail of the tabs, in landscape, however long the names:
  /// they shrink to fit.
  static const railWidth = 96.0;
}
