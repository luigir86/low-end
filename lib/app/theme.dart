import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'brand.dart';
import 'style.dart';

/// Low End's look, in one place: change a colour, a radius or a font weight
/// here and every screen follows, like the variables of a CSS stylesheet.
///
/// The colours come from one [BrandPalette] (four colours), chosen in
/// `LowEndBrand.palette` at build time, without a user setting.
abstract final class Palette {
  // Text.
  static const inkOnLight = Color(0xFF1E1C1A);
  static const inkOnDark = Color(0xFFF2E9DA);

  static const error = Color(0xFFE8735F);

  // Warm tuner colours against the dark dial, the same in every palette.
  static const inTune = Color(0xFFA9BC8B);
  static const close = Color(0xFFDEC27A);
  // Far off is the same terracotta as an error and REC: one warm red.
  static const off = error;
}

/// Colours the Material scheme has no name for.
@immutable
class LowEndColors extends ThemeExtension<LowEndColors> {
  const LowEndColors({
    required this.activeFill,
    required this.onActiveFill,
    required this.strobeIdle,
    required this.strobeOuter,
    required this.strobeInner,
    required this.navigationBackground,
    required this.navigationIndicator,
    required this.navigationInk,
    required this.bottomNavigationBackground,
    required this.bottomNavigationInk,
    required this.bottomNavigationSelectedInk,
    required this.bottomNavigationShadow,
    required this.bottomNavigationBorder,

    required this.inTune,
    required this.close,
    required this.off,
    required this.disc,
    required this.downbeat,
    required this.beatReceded,
    required this.beatSilent,
    required this.beatWeak,
    required this.pressFill,
    required this.onPressFill,
  });

  /// What is active: the first beat, the note sounding, a toggle that is on,
  /// the choice taken. Never a plain button: that is [pressFill].
  final Color activeFill;
  final Color onActiveFill;
  final Color strobeIdle;
  final Color strobeOuter;
  final Color strobeInner;
  final Color navigationBackground;
  final Color navigationIndicator;
  final Color navigationInk;

  /// Bottom navigation is independent of the header and landscape rail.
  final Color bottomNavigationBackground;
  final Color bottomNavigationInk;
  final Color bottomNavigationSelectedInk;

  /// The shadow under the open tab's icon.
  final Color bottomNavigationShadow;
  final Color bottomNavigationBorder;

  /// Within a few cents.
  final Color inTune;

  /// Within 15 cents.
  final Color close;

  /// Further off.
  final Color off;

  /// The disc of every dial: under the beats, the keys and the strobe.
  final Color disc;

  /// The first beat of the bar on the metronome's ring.
  final Color downbeat;

  /// The beats not lit while the metronome plays: they recede into the
  /// disc, as the harmony's silent notes do.
  final Color beatReceded;

  /// A beat left silent (1 and 3, with the click on 2 and 4) when it comes
  /// round: it only glows, so the place in the bar is still seen.
  final Color beatSilent;

  /// The weak pulses of a group (6/8) when they come round: softer than its
  /// first.
  final Color beatWeak;

  /// What is there to be touched: every button, the metronome's tempo wheel
  /// and the Player's wave; also the small accents (titles, invitations).
  final Color pressFill;
  final Color onPressFill;

  static LowEndColors of(BuildContext context) =>
      Theme.of(context).extension<LowEndColors>()!;

  @override
  LowEndColors copyWith({
    Color? activeFill,
    Color? onActiveFill,
    Color? strobeIdle,
    Color? strobeOuter,
    Color? strobeInner,
    Color? navigationBackground,
    Color? navigationIndicator,
    Color? navigationInk,
    Color? bottomNavigationBackground,
    Color? bottomNavigationInk,
    Color? bottomNavigationSelectedInk,
    Color? bottomNavigationShadow,
    Color? bottomNavigationBorder,

    Color? inTune,
    Color? close,
    Color? off,
    Color? disc,
    Color? downbeat,
    Color? beatReceded,
    Color? beatSilent,
    Color? beatWeak,
    Color? pressFill,
    Color? onPressFill,
  }) => LowEndColors(
    activeFill: activeFill ?? this.activeFill,
    onActiveFill: onActiveFill ?? this.onActiveFill,
    strobeIdle: strobeIdle ?? this.strobeIdle,
    strobeOuter: strobeOuter ?? this.strobeOuter,
    strobeInner: strobeInner ?? this.strobeInner,
    navigationBackground: navigationBackground ?? this.navigationBackground,
    navigationIndicator: navigationIndicator ?? this.navigationIndicator,
    navigationInk: navigationInk ?? this.navigationInk,
    bottomNavigationBackground:
        bottomNavigationBackground ?? this.bottomNavigationBackground,
    bottomNavigationInk: bottomNavigationInk ?? this.bottomNavigationInk,
    bottomNavigationSelectedInk:
        bottomNavigationSelectedInk ?? this.bottomNavigationSelectedInk,
    bottomNavigationShadow:
        bottomNavigationShadow ?? this.bottomNavigationShadow,
    bottomNavigationBorder:
        bottomNavigationBorder ?? this.bottomNavigationBorder,

    inTune: inTune ?? this.inTune,
    close: close ?? this.close,
    off: off ?? this.off,
    disc: disc ?? this.disc,
    downbeat: downbeat ?? this.downbeat,
    beatReceded: beatReceded ?? this.beatReceded,
    beatSilent: beatSilent ?? this.beatSilent,
    beatWeak: beatWeak ?? this.beatWeak,
    pressFill: pressFill ?? this.pressFill,
    onPressFill: onPressFill ?? this.onPressFill,
  );

  @override
  LowEndColors lerp(LowEndColors? other, double t) {
    if (other == null) return this;
    return LowEndColors(
      activeFill: Color.lerp(activeFill, other.activeFill, t)!,
      onActiveFill: Color.lerp(onActiveFill, other.onActiveFill, t)!,
      strobeIdle: Color.lerp(strobeIdle, other.strobeIdle, t)!,
      strobeOuter: Color.lerp(strobeOuter, other.strobeOuter, t)!,
      strobeInner: Color.lerp(strobeInner, other.strobeInner, t)!,
      navigationBackground: Color.lerp(
        navigationBackground,
        other.navigationBackground,
        t,
      )!,
      navigationIndicator: Color.lerp(
        navigationIndicator,
        other.navigationIndicator,
        t,
      )!,
      navigationInk: Color.lerp(navigationInk, other.navigationInk, t)!,
      bottomNavigationBackground: Color.lerp(
        bottomNavigationBackground,
        other.bottomNavigationBackground,
        t,
      )!,
      bottomNavigationInk: Color.lerp(
        bottomNavigationInk,
        other.bottomNavigationInk,
        t,
      )!,
      bottomNavigationSelectedInk: Color.lerp(
        bottomNavigationSelectedInk,
        other.bottomNavigationSelectedInk,
        t,
      )!,
      bottomNavigationShadow: Color.lerp(
        bottomNavigationShadow,
        other.bottomNavigationShadow,
        t,
      )!,
      bottomNavigationBorder: Color.lerp(
        bottomNavigationBorder,
        other.bottomNavigationBorder,
        t,
      )!,

      inTune: Color.lerp(inTune, other.inTune, t)!,
      close: Color.lerp(close, other.close, t)!,
      off: Color.lerp(off, other.off, t)!,
      disc: Color.lerp(disc, other.disc, t)!,
      downbeat: Color.lerp(downbeat, other.downbeat, t)!,
      beatReceded: Color.lerp(beatReceded, other.beatReceded, t)!,
      beatSilent: Color.lerp(beatSilent, other.beatSilent, t)!,
      beatWeak: Color.lerp(beatWeak, other.beatWeak, t)!,
      pressFill: Color.lerp(pressFill, other.pressFill, t)!,
      onPressFill: Color.lerp(onPressFill, other.onPressFill, t)!,
    );
  }
}

abstract final class LowEndTheme {
  static final dark = forPalette(LowEndBrand.palette);

  static const radius = LowEndShape.radius;

  /// The status bar and the navigation bar: see-through, the app drawn
  /// under them from edge to edge, light icons on the dark screen. The same on
  /// every Android version (from 15 it is the only way).
  static const systemBars = SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
    statusBarBrightness: Brightness.dark,
    systemNavigationBarColor: Colors.transparent,
    systemNavigationBarDividerColor: Colors.transparent,
    systemNavigationBarIconBrightness: Brightness.light,
    systemNavigationBarContrastEnforced: false,
  );

  /// The whole theme from the four colours of [p]. Every neutral is a
  /// mixture of the dark colour and the light one (or the palette's tint),
  /// so a warm palette has warm greys.
  static ThemeData forPalette(BrandPalette p) {
    final accent = p.accent;
    // The greys lean to the palette's tint (warm sand in Ebony & Bronze).
    final warm = p.tint ?? p.light;
    Color shade(double amount) => Color.lerp(p.dark, warm, amount)!;
    final ground = p.dark;
    // The dials sit on the ground itself: a darker disc read as a cold
    // patch of old ebony round the Player's ring (9 November 2026).
    final disc = p.dark;
    const ink = Palette.inkOnDark;
    // Borders: 3 : 1 on the disc.
    final outline = shade(0.585);
    // One rule for the whole app (Luigi, 23 December 2026): the accent is
    // what can be touched, the light colour is what is active. The first
    // beat and the root in full, the other beats and notes in a second,
    // darker light.
    final active = p.active ?? p.light;
    final onActive = _readableOn(active);
    final chord = p.activeSoft ?? Color.lerp(p.dark, active, 0.7)!;
    // A toggle that is off: the accent sunk into the ground.
    final toggleOff = Color.lerp(p.dark, accent, 0.35)!;
    final navigation = p.light;
    final onAccent = _readableOn(accent);
    return _build(
      ColorScheme(
        brightness: Brightness.dark,
        // Readable Material text; action fills use the shared accent.
        primary: ink,
        onPrimary: ground,
        primaryContainer: active,
        onPrimaryContainer: onActive,
        secondary: chord,
        onSecondary: _readableOn(chord),
        secondaryContainer: toggleOff,
        onSecondaryContainer: ink,
        error: Palette.error,
        onError: ground,
        surface: ground,
        onSurface: ink,
        onSurfaceVariant: shade(0.74),
        surfaceContainerLowest: p.startup,
        surfaceContainerLow: shade(0.02),
        surfaceContainer: shade(0.02),
        surfaceContainerHigh: shade(0.06),
        surfaceContainerHighest: shade(0.1),
        outline: outline,
        // Keys and beats that are off.
        outlineVariant: shade(0.18),
        // The action of a notice (ivory, the inverse surface): the accent,
        // darkened until it reads on the ivory, so "Resume" stands apart
        // from the message (it fell back to the ebony of the text).
        inversePrimary: _accentInk(accent, ink),
      ),
      LowEndColors(
        pressFill: accent,
        onPressFill: onAccent,
        activeFill: active,
        onActiveFill: onActive,
        // The strobe at rest is a quiet grey of the palette, far from the
        // saturated verdict colours.
        strobeIdle: shade(0.5),
        strobeOuter: shade(0.66),
        strobeInner: ink,
        // The tabs on the ground, like the rest of the screen, under a thin
        // line of the accent that fades into the ground: the open one is in
        // the light colour with its icon filled, the others a warm grey (more
        // than 4.5 : 1).
        bottomNavigationBackground: ground,
        bottomNavigationInk: Color.lerp(ground, navigation, 0.6)!,
        bottomNavigationSelectedInk: navigation,
        // A dark warm shadow under the open tab's filled icon, a little down
        // and to the right, as Threads marks it (20 December 2026; it took
        // the place of the pill, the names stay off).
        bottomNavigationShadow: Color.lerp(ground, navigation, 0.22)!,
        bottomNavigationBorder: accent,
        // The top of the screen is the ground too, up to the status bar:
        // the accent is carried by the line over the tabs.
        navigationBackground: ground,
        navigationIndicator: Color.lerp(ground, Colors.white, 0.18)!,
        navigationInk: navigation,
        // Pitch verdicts stay bright on the disc, independently of the
        // accent used for controls and navigation.
        inTune: Palette.inTune,
        close: Palette.close,
        off: Palette.off,
        disc: disc,
        downbeat: active,
        beatReceded: Color.lerp(disc, ground, 0.6)!,
        beatSilent: Color.alphaBlend(chord.withValues(alpha: 0.35), disc),
        beatWeak: Color.alphaBlend(chord.withValues(alpha: 0.6), disc),
      ),
    );
  }

  /// Preview another accent on the neutrals of a palette (the active one
  /// unless [on] says otherwise).
  static ThemeData withAccent(Color accent, {BrandPalette? on}) {
    final base = on ?? LowEndBrand.palette;
    return forPalette(
      BrandPalette(
        name: 'Preview',
        brand: accent,
        accent: accent,
        dark: base.dark,
        light: base.light,
        active: base.active,
        activeSoft: base.activeSoft,
        tint: base.tint,
      ),
    );
  }

  static ThemeData _build(ColorScheme scheme, LowEndColors colors) {
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(radius),
    );
    return ThemeData(
      // Edwin (SIL OFL), the text font of MuseScore, bundled in assets/fonts;
      // it has the ♭ and ♯. The ♩, which it lacks, comes from Noto Music.
      fontFamily: 'Edwin',
      fontFamilyFallback: const ['NotoMusic'],
      colorScheme: scheme,
      textTheme: LowEndType.textTheme,
      // The name written on the border of a field is never under the
      // smallest size: it is drawn at three quarters of this.
      inputDecorationTheme: InputDecorationTheme(
        floatingLabelStyle: TextStyle(fontSize: LowEndType.small / 0.75),
      ),
      scaffoldBackgroundColor: scheme.surface,
      // Android's page transition (the predictive back one, which fades
      // forwards on a tap) without pictures of the pages: on Luigi's phone,
      // opening Settings right after a back gesture showed two empty frames
      // (the wallpaper) and then the main page small in the top left corner
      // growing back (20 December 2026). The pages are simple enough to
      // animate live. The other platforms keep Material's defaults.
      pageTransitionsTheme: PageTransitionsTheme(
        builders: {
          ...const PageTransitionsTheme().builders,
          TargetPlatform.android: const PredictiveBackPageTransitionsBuilder(
            allowSnapshotting: false,
          ),
        },
      ),
      extensions: [colors],
      appBarTheme: AppBarTheme(
        // Otherwise a page with a title bar paints the navigation bar black.
        systemOverlayStyle: systemBars,
        backgroundColor: scheme.surface,
        foregroundColor: scheme.onSurface,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
        // The title of a page (the settings) at the size of a title, in bold.
        // It was built on `Typography.material2021().black`, which carries
        // colours but no sizes, so it came out at 14, smaller than the lines
        // under it (found 20 December 2026).
        titleTextStyle: TextStyle(
          fontFamily: 'Edwin',
          fontFamilyFallback: const ['NotoMusic'],
          fontSize: LowEndType.title,
          color: scheme.onSurface,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.2,
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => IconThemeData(
            color: states.contains(WidgetState.selected)
                ? colors.bottomNavigationSelectedInk
                : colors.bottomNavigationInk,
          ),
        ),
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => TextStyle(
            fontSize: LowEndType.small,
            color: states.contains(WidgetState.selected)
                ? colors.bottomNavigationSelectedInk
                : colors.bottomNavigationInk,
            fontWeight: states.contains(WidgetState.selected)
                ? FontWeight.w700
                : FontWeight.w400,
          ),
        ),
        backgroundColor: colors.bottomNavigationBackground,
        // No pill: the open tab is marked by its shadow.
        indicatorColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
      ),
      // The tabs in landscape, the same destinations as the bottom
      // bar, in the same colours.
      navigationRailTheme: NavigationRailThemeData(
        selectedIconTheme: IconThemeData(
          color: colors.bottomNavigationSelectedInk,
        ),
        unselectedIconTheme: IconThemeData(color: colors.bottomNavigationInk),
        backgroundColor: colors.bottomNavigationBackground,
        // No pill: the open tab is marked by its shadow.
        indicatorColor: Colors.transparent,
        minWidth: LowEndShape.railWidth,
        // The rail has room for the names, in the same inks; it does not
        // take the app's font by itself.
        selectedLabelTextStyle: TextStyle(
          fontFamily: 'Edwin',
          fontFamilyFallback: const ['NotoMusic'],
          fontSize: LowEndType.small,
          color: colors.bottomNavigationSelectedInk,
          fontWeight: FontWeight.w700,
        ),
        unselectedLabelTextStyle: TextStyle(
          fontFamily: 'Edwin',
          fontFamilyFallback: const ['NotoMusic'],
          fontSize: LowEndType.small,
          color: colors.bottomNavigationInk,
        ),
      ),
      // The dot on the tab of a section that is playing: the colour of what
      // is active, not the red of an error.
      badgeTheme: BadgeThemeData(
        backgroundColor: colors.activeFill,
        textColor: colors.onActiveFill,
      ),
      // The waiting circle as Material draws it today: round ends instead
      // of the square ones of 2023. (The `year2023` flag would do the same
      // but is deprecated; our circles spin with no value, so the ends are
      // all that change.)
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        strokeCap: StrokeCap.round,
      ),
      switchTheme: SwitchThemeData(
        // A tick on the thumb when on, as in Android's own settings: the
        // state reads without the colour.
        thumbIcon: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? Icon(Icons.check, color: colors.activeFill)
              : null,
        ),
        thumbColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.disabled)
              ? null
              : states.contains(WidgetState.selected)
              ? colors.onActiveFill
              : null,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.disabled)
              ? null
              : states.contains(WidgetState.selected)
              ? colors.activeFill
              : null,
        ),
      ),
      // The menu of every list of choices (`showChoiceMenu`): round corners
      // like the buttons, on the raised surface, with no tint.
      popupMenuTheme: PopupMenuThemeData(
        color: scheme.surfaceContainerHigh,
        surfaceTintColor: Colors.transparent,
        shape: shape,
        elevation: 3,
        menuPadding: const EdgeInsets.symmetric(vertical: 8),
      ),
      // Buttons are pills that square off while they are pressed, as in
      // Material 3 Expressive (Luigi, 23 December 2026); a toggle stays
      // square while it is on (`RowButton`). The shapes are Material's own.
      filledButtonTheme: FilledButtonThemeData(
        variant: StyleVariant.material3Expressive,
        style: FilledButton.styleFrom(
          backgroundColor: colors.pressFill,
          foregroundColor: colors.onPressFill,
        ),
      ),
      // Every outlined button alike: the ink of the text, a border that
      // reads on the disc, and both dimmed at the end of a range.
      outlinedButtonTheme: OutlinedButtonThemeData(
        variant: StyleVariant.material3Expressive,
        style:
            OutlinedButton.styleFrom(
              foregroundColor: scheme.onSurface,
              disabledForegroundColor: scheme.onSurface.withValues(alpha: 0.38),
            ).copyWith(
              side: WidgetStateProperty.resolveWith(
                (states) => BorderSide(
                  color: states.contains(WidgetState.disabled)
                      ? scheme.outlineVariant
                      : scheme.outline,
                ),
              ),
            ),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: SegmentedButton.styleFrom(
          // As high as a finger.
          minimumSize: const Size(0, 48),
          selectedBackgroundColor: scheme.primaryContainer,
          selectedForegroundColor: scheme.onPrimaryContainer,
          // The choices not taken in the muted ink: the colour marks the one
          // that is.
          foregroundColor: scheme.onSurfaceVariant,
        ),
      ),
    );
  }
}

/// The dark or the light ink, whichever reads better on [background].
Color _readableOn(Color background) {
  double ratio(Color a, Color b) {
    final l1 = a.computeLuminance(), l2 = b.computeLuminance();
    final hi = l1 > l2 ? l1 : l2, lo = l1 > l2 ? l2 : l1;
    return (hi + 0.05) / (lo + 0.05);
  }

  final ink =
      ratio(background, Palette.inkOnLight) >=
          ratio(background, Palette.inkOnDark)
      ? Palette.inkOnLight
      : Palette.inkOnDark;
  if (ratio(background, ink) >= 4.5) return ink;
  // Mid-tone accents sometimes need full black/white to meet text contrast.
  return ratio(background, Colors.black) >= ratio(background, Colors.white)
      ? Colors.black
      : Colors.white;
}

/// Keep the hue, but increase contrast for accent text on a light/dark surface.
/// Fills still use the exact chosen accent (not this accessible ink).
Color _accentInk(Color accent, Color surface, [double minimumContrast = 4.5]) {
  final target = _readableOn(surface);
  final background = surface.computeLuminance();
  for (var step = 0; step <= 100; step++) {
    final candidate = Color.lerp(accent, target, step / 100)!;
    final luminance = candidate.computeLuminance();
    final hi = luminance > background ? luminance : background;
    final lo = luminance > background ? background : luminance;
    if ((hi + 0.05) / (lo + 0.05) >= minimumContrast) return candidate;
  }
  return target;
}
