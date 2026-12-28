/// How Harmony sounds, in pictures and words: the lines of the style menu,
/// and the same for the songs, which name the style they are played in.
library;

import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../../widgets/style_icons.dart';
import 'harmony_controller.dart';

/// The lines of the style menu: the four ways the piano plays, at the
/// metronome's tempo, then the held tone and, apart, the legend.
enum StyleLine {
  held(HarmonyStyle.held),
  beat(HarmonyStyle.beat),
  arpeggio(HarmonyStyle.arpeggio),
  walking(HarmonyStyle.walking),
  tone(null),
  legend(null);

  const StyleLine(this.piano);

  /// The style of the piano, null for the held tone and the legend.
  final HarmonyStyle? piano;

  /// The line of what Harmony plays now.
  static StyleLine of(HarmonyController harmony) => harmony.usesPiano
      ? values.firstWhere((l) => l.piano == harmony.style)
      : tone;
}

/// The picture of a line: the piano's chord written as in a score (whole
/// notes held a bar, quarter notes on every beat, quarter notes one after
/// the other for the arpeggio), footprints for the walking bass, a wave for
/// the held tone.
Widget styleLineIcon(StyleLine line) => switch (line) {
  StyleLine.held => const StyleIcon(StyleGlyph.heldChord),
  StyleLine.beat => const StyleIcon(StyleGlyph.struckChord),
  StyleLine.arpeggio => const StyleIcon(StyleGlyph.arpeggio),
  StyleLine.walking => const StyleIcon(StyleGlyph.footprints),
  StyleLine.tone => const StyleIcon(StyleGlyph.wave),
  StyleLine.legend => const Icon(Icons.info_outline),
};

String styleLineName(AppLocalizations l10n, StyleLine line) => switch (line) {
  StyleLine.held => l10n.styleHeld,
  StyleLine.beat => l10n.styleBeat,
  StyleLine.arpeggio => l10n.styleArpeggio,
  StyleLine.walking => l10n.styleWalking,
  StyleLine.tone => l10n.continuousToneTitle,
  StyleLine.legend => l10n.legendButton,
};

/// The picture of a piano style, the same as in the style menu.
Widget styleIconOf(HarmonyStyle style) => styleLineIcon(_lineOf(style));

/// The name of a piano style, as in the style menu.
String styleNameOf(AppLocalizations l10n, HarmonyStyle style) =>
    styleLineName(l10n, _lineOf(style));

/// The name of [style] for a narrow field that shows its icon too: "Every
/// bar" for "Chord every bar".
String styleShortNameOf(AppLocalizations l10n, HarmonyStyle style) =>
    switch (style) {
      HarmonyStyle.held => l10n.styleHeldShort,
      HarmonyStyle.beat => l10n.styleBeatShort,
      _ => styleNameOf(l10n, style),
    };

StyleLine _lineOf(HarmonyStyle style) =>
    StyleLine.values.firstWhere((l) => l.piano == style);
