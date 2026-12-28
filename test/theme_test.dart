import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:low_end/app/brand.dart';
import 'package:low_end/app/theme.dart';
import 'package:low_end/features/harmony/fifths_ring.dart' show RingShades;
import 'package:material_ui/material_ui.dart';

String _hex(Color c) =>
    '#${(c.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase()}';

double contrast(Color a, Color b) {
  final la = a.computeLuminance(), lb = b.computeLuminance();
  return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05);
}

void main() {
  test('the product theme is built from the central palette', () {
    final active = LowEndTheme.forPalette(LowEndBrand.palette).colorScheme;
    expect(LowEndTheme.dark.colorScheme, active);
    expect(LowEndBrand.palettes, contains(LowEndBrand.palette));
  });

  test('the red palette keeps the anthracite theme of 7 November', () {
    final theme = LowEndTheme.forPalette(LowEndBrand.red);
    final c = theme.colorScheme;
    final e = theme.extension<LowEndColors>()!;
    expect(_hex(c.surface), '#242424');
    // Since 9 November the dials sit on the ground in every palette.
    expect(e.disc, c.surface);
    expect(_hex(c.surfaceContainerHigh), '#303030');
    expect(LowEndBrand.red.startup, LowEndBrand.red.dark);
    // Since 9 November the tabs sit on the ground in every palette.
    expect(e.bottomNavigationBackground, c.surface);
    expect(e.pressFill, LowEndBrand.ffmRed);
    expect(e.activeFill, LowEndBrand.red.light);
  });

  test('Ebony & Bronze uses the four approved colours', () {
    const p = LowEndBrand.ebonyAndBronze;
    expect(_hex(p.brand), '#18140F');
    expect(_hex(p.accent), '#D4A373');
    expect(_hex(p.dark), '#18140F');
    expect(_hex(p.light), '#F1E8D5');
    expect(p.mark, LowEndBrand.warmIvory);
    final theme = LowEndTheme.forPalette(p);
    final e = theme.extension<LowEndColors>()!;
    expect(theme.colorScheme.surface, p.dark);
    // Ebony ink on bronze buttons; the tabs on ebony, the open one ivory.
    expect(e.bottomNavigationBackground, p.dark);
    expect(e.onPressFill, Palette.inkOnLight);
    expect(contrast(e.onPressFill, p.accent), greaterThanOrEqualTo(4.5));
    expect(e.bottomNavigationSelectedInk, p.light);
    expect(
      contrast(e.bottomNavigationSelectedInk, p.dark),
      greaterThanOrEqualTo(4.5),
    );
  });

  test('Android and web share a variant-independent launch background', () {
    final launch = RegExp(r'#[0-9A-Fa-f]{6}')
        .firstMatch(
          File('android/app/src/main/res/values/colors.xml').readAsStringSync(),
        )![0]!
        .toUpperCase();
    expect(launch, _hex(LowEndBrand.palette.brand));
    expect(
      File('android/app/src/main/res/values/ic_launcher_background.xml')
          .readAsStringSync(),
      contains(launch),
    );
    expect(
      File('android/app/src/main/res/values/colors.xml').readAsStringSync(),
      contains(
        '<color name="app_background">${_hex(LowEndBrand.palette.startup)}</color>',
      ),
    );
    final manifest = jsonDecode(File('web/manifest.json').readAsStringSync());
    expect((manifest['background_color'] as String).toUpperCase(), launch);
    expect(
      (manifest['theme_color'] as String).toUpperCase(),
      _hex(LowEndBrand.palette.startup),
    );
    final html = File('web/index.html').readAsStringSync();
    expect(html, contains('background: $launch'));
    expect(
      html,
      contains(
        'name="theme-color" content="${_hex(LowEndBrand.palette.startup)}"',
      ),
    );
    expect(
      Directory('android/app/src/main/res/values-night').existsSync(),
      isFalse,
    );
  });

  for (final palette in LowEndBrand.palettes) {
    group(palette.name, () {
      final theme = LowEndTheme.forPalette(palette);
      final c = theme.colorScheme;
      final e = theme.extension<LowEndColors>()!;
      test('text and informative shapes retain WCAG contrast', () {
        for (final surface in [
          c.surface,
          c.surfaceContainerHigh,
          c.surfaceContainerHighest,
        ]) {
          expect(contrast(c.primary, surface), greaterThanOrEqualTo(4.5));
          expect(contrast(c.onSurface, surface), greaterThanOrEqualTo(4.5));
          expect(
            contrast(c.onSurfaceVariant, surface),
            greaterThanOrEqualTo(4.5),
          );
        }
        for (final pair in [
          (c.onPrimary, c.primary),
          (c.onSecondary, c.secondary),
          (c.onPrimaryContainer, c.primaryContainer),
          (c.onSecondaryContainer, c.secondaryContainer),
          (e.onActiveFill, e.activeFill),
          (e.onPressFill, e.pressFill),
          (e.navigationInk, e.navigationBackground),
          (e.navigationInk, e.navigationIndicator),
          // The notice: its message and its action on the ivory.
          (c.onInverseSurface, c.inverseSurface),
          (c.inversePrimary, c.inverseSurface),
        ]) {
          expect(contrast(pair.$1, pair.$2), greaterThanOrEqualTo(4.5));
        }
        for (final shape in [
          c.outline,
          c.secondary,
          e.strobeIdle,
          e.strobeOuter,
          e.strobeInner,
        ]) {
          expect(contrast(shape, e.disc), greaterThanOrEqualTo(3));
        }
        // The institutional red fill is identified by a readable border,
        // white label and bold type, rather than fill contrast alone.
        expect(contrast(c.outline, c.surface), greaterThanOrEqualTo(3));
        for (final verdict in [e.inTune, e.close, e.off]) {
          expect(contrast(verdict, e.disc), greaterThanOrEqualTo(3));
          expect(contrast(verdict, c.surface), greaterThanOrEqualTo(3));
        }
      });
      test('a notice\'s action stands apart from its message', () {
        expect(c.inversePrimary, isNot(c.onInverseSurface));
      });

      test('the waiting circle has the current Material look', () {
        expect(theme.progressIndicatorTheme.strokeCap, StrokeCap.round);
      });

      test('the Harmony ring keeps its names readable', () {
        // Two inks only: dark on the chord's sand, ivory on the notes
        // that recede and on the giro's notes.
        expect(contrast(c.onSecondary, c.secondary), greaterThanOrEqualTo(4.5));
        expect(
          contrast(c.onSurface, RingShades.receded(c, e.disc)),
          greaterThanOrEqualTo(4.5),
        );
        // The tab under C♯ and F♯ keeps its edge against the disc.
        expect(contrast(c.outline, e.disc), greaterThanOrEqualTo(3));
        expect(
          contrast(c.onSurface, c.outlineVariant),
          greaterThanOrEqualTo(4.5),
        );
        // The Roman numerals of the chord row, in the quiet ink on the
        // fill of a bar not playing (were 4.47 : 1 until 24 December 2026).
        expect(
          contrast(c.onSurfaceVariant, c.outlineVariant),
          greaterThanOrEqualTo(4.5),
        );
        // The ivory edge of the notes sounding stands out from the disc.
        expect(contrast(c.onSurface, e.disc), greaterThanOrEqualTo(3));
      });
      test('idle strobe is quiet and verdicts remain semantic', () {
        // A grey of the palette, far less saturated than any verdict.
        for (final color in [e.strobeIdle, e.strobeOuter]) {
          expect(HSLColor.fromColor(color).saturation, lessThan(0.2));
        }
        for (final verdict in [e.inTune, e.close, e.off]) {
          expect(HSLColor.fromColor(verdict).saturation, greaterThan(0.25));
        }
        expect(e.inTune, Palette.inTune);
        expect(e.close, Palette.close);
        expect(e.off, Palette.off);
        expect(e.off, isNot(e.activeFill));
        expect(e.downbeat, e.activeFill);
        expect(contrast(c.outline, e.disc), greaterThanOrEqualTo(3));
        expect(contrast(e.onPressFill, e.pressFill), greaterThanOrEqualTo(4.5));
        expect(e.strobeInner, isNot(e.off));
      });
      test('extension copies and interpolates all semantic roles', () {
        List<Color> roles(LowEndColors x) => [
          x.activeFill,
          x.onActiveFill,
          x.strobeIdle,
          x.strobeOuter,
          x.strobeInner,
          x.navigationBackground,
          x.navigationIndicator,
          x.navigationInk,
          x.bottomNavigationBackground,
          x.bottomNavigationInk,
          x.bottomNavigationSelectedInk,
          x.bottomNavigationShadow,
          x.bottomNavigationBorder,

          x.inTune,
          x.close,
          x.off,
          x.disc,
          x.downbeat,
          x.beatReceded,
          x.beatSilent,
          x.beatWeak,
          x.pressFill,
          x.onPressFill,
        ];
        expect(roles(e.copyWith()), roles(e));
        final other = LowEndTheme.forPalette(
          palette == LowEndBrand.red
              ? LowEndBrand.ebonyAndBronze
              : LowEndBrand.red,
        ).extension<LowEndColors>()!;
        expect(roles(e.lerp(other, 0)), roles(e));
        expect(roles(e.lerp(other, 1)), roles(other));
        final mid = roles(e.lerp(other, 0.5));
        for (var i = 0; i < mid.length; i++) {
          expect(mid[i], Color.lerp(roles(e)[i], roles(other)[i], 0.5));
        }
      });
    });
  }

  test(
    'the current accent colours the frame with readable tabs on the ground',
    () {
      final theme = LowEndTheme.dark;
      final c = theme.colorScheme;
      final e = theme.extension<LowEndColors>()!;
      expect(e.pressFill, LowEndBrand.accent);
      expect(c.primaryContainer, e.activeFill);
      expect(e.activeFill, isNot(e.pressFill));
      expect(
        theme.navigationBarTheme.backgroundColor,
        e.bottomNavigationBackground,
      );
      expect(e.bottomNavigationBorder, e.pressFill);
      // A dark shadow under the open tab's icon (20 December 2026), no
      // pill: seen on the ground but quieter than the idle icons, so it
      // reads as a shadow and not as a second icon; the open icon stays
      // readable over it. The open tab is also the light colour, clearly
      // brighter than the others (and its icon is filled).
      expect(theme.navigationBarTheme.indicatorColor, Colors.transparent);
      expect(theme.navigationRailTheme.indicatorColor, Colors.transparent);
      expect(e.bottomNavigationShadow.a, 1);
      expect(e.bottomNavigationShadow, isNot(e.bottomNavigationBackground));
      expect(
        contrast(e.bottomNavigationShadow, e.bottomNavigationBackground),
        lessThan(contrast(e.bottomNavigationInk, e.bottomNavigationBackground)),
      );
      expect(
        contrast(e.bottomNavigationSelectedInk, e.bottomNavigationShadow),
        greaterThanOrEqualTo(4.5),
      );
      expect(
        contrast(e.bottomNavigationSelectedInk, e.bottomNavigationBackground),
        greaterThan(
          2 * contrast(e.bottomNavigationInk, e.bottomNavigationBackground),
        ),
      );
      expect(
        contrast(e.bottomNavigationSelectedInk, e.bottomNavigationBackground),
        greaterThanOrEqualTo(4.5),
      );
      expect(
        contrast(e.bottomNavigationInk, e.bottomNavigationBackground),
        greaterThanOrEqualTo(4.5),
      );
      // The rail in landscape is the same ground as the bottom bar; the
      // top of the screen is the ground too, no accent band.
      expect(
        theme.navigationRailTheme.backgroundColor,
        e.bottomNavigationBackground,
      );
      expect(e.navigationBackground, theme.colorScheme.surface);
    },
  );

  for (final accent in [
    LowEndBrand.ffmRed,
    LowEndBrand.bronze,
    const Color(0xFFB97858),
    const Color(0xFF438C87),
    const Color(0xFF608DB4),
    const Color(0xFF987493),
  ]) {
    test('accent ${_hex(accent)} preserves neutrals and readable controls', () {
      // On the neutral anthracite, where a hue shift would show.
      final theme = _withAccent(accent, on: LowEndBrand.red);
      final c = theme.colorScheme;
      final e = theme.extension<LowEndColors>()!;
      final red = LowEndTheme.forPalette(LowEndBrand.red);
      final base = red.colorScheme;
      expect(c.surface, base.surface);
      expect(c.surfaceContainerHighest, base.surfaceContainerHighest);
      expect(c.outline, base.outline);
      // Only what is touched takes the accent; what is active does not.
      final own = red.extension<LowEndColors>()!;
      expect(e.pressFill, accent);
      expect(e.activeFill, own.activeFill);
      expect(e.downbeat, own.activeFill);
      expect(c.secondary, base.secondary);
      expect(contrast(c.secondary, e.disc), greaterThanOrEqualTo(3));
      expect(c.primaryContainer, own.activeFill);
      expect(e.navigationBackground, c.surface);
      expect(e.bottomNavigationBorder, accent);
      expect(theme.badgeTheme.backgroundColor, e.pressFill);
      for (final pair in [
        (e.onPressFill, accent),
        (c.onSecondary, c.secondary),
        (e.navigationInk, e.navigationIndicator),
        (e.bottomNavigationSelectedInk, e.bottomNavigationBackground),
      ]) {
        expect(contrast(pair.$1, pair.$2), greaterThanOrEqualTo(4.5));
      }
      expect(e.off, Palette.off);
      expect(e.close, Palette.close);
      expect(e.inTune, Palette.inTune);
    });
  }

  test('bronze is for the touch, ivory for what is active', () {
    final theme = LowEndTheme.forPalette(LowEndBrand.ebonyAndBronze);
    final c = theme.colorScheme;
    final e = theme.extension<LowEndColors>()!;
    expect(_hex(e.pressFill), '#D4A373');
    expect(_hex(e.activeFill), '#EDDEC6');
    expect(contrast(e.onActiveFill, e.activeFill), greaterThanOrEqualTo(7));
    // The first beat and the root stand out from the others by more than
    // their width: bronze and sand were 1.08 apart.
    expect(contrast(e.activeFill, c.secondary), greaterThanOrEqualTo(1.7));
    // The second ivory is warm, not a grey.
    expect(HSLColor.fromColor(c.secondary).saturation, greaterThan(0.25));
  });

  test('bronze and FFM red keep their values and choose readable ink', () {
    expect(_hex(LowEndBrand.ffmRed), '#A6282C');
    expect(_hex(LowEndBrand.bronze), '#D4A373');
    final bronze = _withAccent(LowEndBrand.bronze).extension<LowEndColors>()!;
    expect(bronze.onPressFill, Palette.inkOnLight);
    final red = _withAccent(LowEndBrand.ffmRed).extension<LowEndColors>()!;
    expect(red.onPressFill, Palette.inkOnDark);
  });
}

/// Another accent previewed on the neutrals of a palette (the active one
/// unless [on] says otherwise).
ThemeData _withAccent(Color accent, {BrandPalette? on}) {
  final base = on ?? LowEndBrand.palette;
  return LowEndTheme.forPalette(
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
