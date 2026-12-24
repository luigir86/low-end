import 'package:material_ui/material_ui.dart';

/// The four colours a theme is made of. Every other shade (surfaces,
/// borders, controls that are off, readable variants of the accent) is
/// derived from them in `lib/app/theme.dart`. The tuner's verdict colours
/// and the neutral strobe stay independent of any palette.
@immutable
final class BrandPalette {
  const BrandPalette({
    required this.name,
    required this.brand,
    required this.accent,
    required this.dark,
    required this.light,
    Color? mark,
    this.active,
    this.activeSoft,
    this.tint,
  }) : mark = mark ?? light;

  final String name;

  /// The launcher icon and every startup surface (Android, web, Flutter).
  final Color brand;

  /// What is there to be touched: buttons, the Player's wave, and the small
  /// accents (titles, the line of the tabs).
  final Color accent;

  /// The ground of every screen; the dial's disc is a little darker.
  final Color dark;

  /// The open tab and, unless [active] says otherwise, whatever is active.
  final Color light;

  /// The lion; the light colour unless a palette keeps its own.
  final Color mark;

  /// What is active now: the first beat, the note sounding, the bar playing,
  /// a toggle that is on, the choice taken; [light] unless a palette keeps
  /// its own.
  final Color? active;

  /// What is active beside the main thing: the other beats, the other notes
  /// of a chord. Otherwise [active] dimmed towards [dark].
  final Color? activeSoft;

  /// The colour the greys (borders, dark fills, the strobe at rest, muted
  /// text) are mixed towards from [dark], when a palette keeps its own;
  /// otherwise [light].
  final Color? tint;

  /// The surface before Flutter draws (Android window, browser chrome).
  /// The ground itself since 9 November 2026: a darker shade showed as a
  /// cold band of old ebony in the browser's bar above the web app.
  Color get startup => dark;

  /// The soft accent glow behind the lion on the icon and the store
  /// graphic: [glow] at its centre, [glowMid] halfway, [brand] at the edge.
  Color get glow => Color.lerp(brand, accent, 0.16)!;
  Color get glowMid => Color.lerp(brand, accent, 0.06)!;
}

/// The palettes of the app, chosen in one place: [palette]. After changing
/// it, run `flutter test tool/make_icons_test.dart` before a local build. CI
/// runs it automatically, including the Pages publication.
abstract final class LowEndBrand {
  static const ffmRed = Color(0xFFA6282C);
  static const bronze = Color(0xFFD4A373);

  /// The Santa hat's red, from Luigi's draft (lib/app/festive.dart), and
  /// the Valentine heart's.
  static const santaRed = Color(0xFFB71F20);

  /// The other holidays on the lion (lib/app/festive.dart, 2 December
  /// 2026): warm shades next to Ebony & Bronze, the gold and the sage of
  /// the tuner among them.
  static const festiveGold = Color(0xFFDEC27A);
  static const festiveSage = Color(0xFFA9BC8B);
  static const festiveWine = Color(0xFF6E2238);
  static const festivePumpkin = Color(0xFFC8661E);

  /// A touch warmer than a neutral black (9 November 2026, was #141312).
  static const ebony = Color(0xFF18140F);
  static const ivory = Color(0xFFF1E8D5);

  /// Ivory with 15% of bronze (9 November 2026): warm on the ebony, where
  /// ivory dimmed towards it looked grey, and less glaring than ivory.
  static const warmIvory = Color(0xFFEDDEC6);

  /// A second ivory, darker and warm (23 December 2026): the beats after the
  /// first and the other notes of a chord. Ivory simply dimmed towards the
  /// ebony looked grey.
  static const softIvory = Color(0xFFBFA782);

  /// Ivory with 40% of bronze: the greys of Ebony & Bronze lean to it, so
  /// borders and dark fills read as wood and sand rather than grey.
  static const sand = Color(0xFFE3C9A6);

  /// The theme of 7 November 2026: FFM red on anthracite.
  static const red = BrandPalette(
    name: 'Red',
    brand: ffmRed,
    accent: ffmRed,
    dark: Color(0xFF242424),
    light: Color(0xFFECECE9),
    mark: Color(0xFFFFF5E3),
  );

  /// Ebony & Bronze (8 November 2026): bronze on ebony, ivory light surfaces.
  static const ebonyAndBronze = BrandPalette(
    name: 'Ebony & Bronze',
    brand: ebony,
    accent: bronze,
    dark: ebony,
    light: ivory,
    mark: warmIvory,
    active: warmIvory,
    activeSoft: softIvory,
    tint: sand,
  );

  static const palettes = [red, ebonyAndBronze];

  /// The one place that chooses the theme, the icon and the startup.
  static const palette = ebonyAndBronze;

  static Color get accent => palette.accent;

  static const mark = 'assets/brand/mark.png';
  static const splashExtent = 288.0;
  static const transition = Duration(milliseconds: 180);

  /// How long the lion stays whole at startup on a holiday, before it fades.
  /// About half of it goes under Android's own splash, which is still
  /// leaving: what is seen is about two tenths of a second.
  static const festiveHold = Duration(milliseconds: 400);
}
