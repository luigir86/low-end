import 'dart:ui' show Locale;

import '../../audio/pitch.dart';
import '../../l10n/app_localizations.dart';
import 'harmony.dart';
import 'harmony_controller.dart';

// How chords, progressions, keys and degrees are written on screen, in the
// player's language: one place for every name the Harmony shows.

/// The name of a kind of chord, as listed in the chord menu.
String chordName(AppLocalizations l10n, ChordQuality chord) => switch (chord) {
  ChordQuality.major => l10n.chordMajor,
  ChordQuality.minor => l10n.chordMinor,
  ChordQuality.dominant => l10n.chordDominant,
  ChordQuality.dominantFlat9 => l10n.chordDominantFlat9,
  ChordQuality.major7 => l10n.chordMajor7,
  ChordQuality.minor7 => l10n.chordMinor7,
  ChordQuality.halfDiminished => l10n.chordHalfDiminished,
  ChordQuality.diminished => l10n.chordDiminished,
  ChordQuality.sus4 => l10n.chordSus4,
};

/// A chord on [note], as musicians write it: "A major", "La minore", "A7",
/// "Rem7", "Domaj7"; its words in the language of [names].
String chordSymbol(HarmonyChord chord, String note, NoteNames names) =>
    _chordSymbol(chordWords(names), chord, note, names);

/// The same chord as a screen reader says it, with its seventh and its
/// suspended fourth in words too: "A minor 7th", "Re settima maggiore".
String chordSpoken(HarmonyChord chord, String note, NoteNames names) {
  final words = chordWords(names);
  return switch (chord.quality) {
    ChordQuality.dominant => words.chordSpokenSeventh(note),
    ChordQuality.dominantFlat9 => words.chordSpokenFlat9(note),
    ChordQuality.major7 => words.chordSpokenMajor7(note),
    ChordQuality.minor7 => words.chordSpokenMinor7(
      names == NoteNames.german ? note.toLowerCase() : note,
    ),
    ChordQuality.sus4 => words.chordSpokenSus4(note),
    _ => chordSymbol(chord, note, names),
  };
}

/// A chord as a lead sheet writes it ("Re−7") and as a screen reader says it
/// ("Re minore settima"), its root written with [letter] in [names].
({String sign, String words}) writtenChord(
  HarmonyChord chord,
  int letter,
  NoteNames names,
) {
  final root = spell(chord.root, letter, names);
  return (sign: chordSign(chord, root), words: chordSpoken(chord, root, names));
}

/// What a lead sheet writes after the root, as iReal Pro does: "−7",
/// "Δ7", "ø", "°", nothing for a major triad. Signs, not words, so the same
/// in every language and beside any note names. The minor is the minus sign,
/// not a hyphen: a hyphen is a speck at the size of the dial.
String chordSuffix(ChordQuality chord) => switch (chord) {
  ChordQuality.major => '',
  ChordQuality.minor => '−',
  ChordQuality.dominant => '7',
  ChordQuality.dominantFlat9 => '7♭9',
  ChordQuality.major7 => 'Δ7',
  ChordQuality.minor7 => '−7',
  ChordQuality.halfDiminished => 'ø',
  ChordQuality.diminished => '°',
  ChordQuality.sus4 => 'sus4',
};

/// A chord on [note] in the signs of a lead sheet: "G7", "Re−7", "Mi♭Δ7".
String chordSign(HarmonyChord chord, String note) =>
    '$note${chordSuffix(chord.quality)}';

/// The words round a chord or key name ("major", "maggiore") follow the
/// note names, never letters with other words: C D E go with English words
/// (C♯ major), Do Re Mi with those of its language (Do♯ maggiore, Do♯ mayor,
/// Do♯ majeur).
AppLocalizations chordWords(NoteNames names) =>
    lookupAppLocalizations(Locale(names.words));

/// A minor chord or key written out in [names]: German writes its root in
/// small letters (a-Moll, f♯-Moll, b-Moll), the others as they are.
String _minor(AppLocalizations l10n, String note, NoteNames names) => l10n
    .harmonyChordMinor(names == NoteNames.german ? note.toLowerCase() : note);

String _chordSymbol(
  AppLocalizations l10n,
  HarmonyChord chord,
  String note,
  NoteNames names,
) => switch (chord.quality) {
  ChordQuality.major => l10n.harmonyChordMajor(note),
  ChordQuality.minor => _minor(l10n, note, names),
  ChordQuality.dominant => l10n.harmonyChordSeventh(note),
  ChordQuality.dominantFlat9 => '${note}7♭9',
  ChordQuality.major7 => '${note}maj7',
  ChordQuality.minor7 => '${note}m7',
  ChordQuality.halfDiminished => l10n.harmonyChordHalfDiminished(note),
  ChordQuality.diminished => l10n.harmonyChordDiminished(note),
  ChordQuality.sus4 => '${note}sus4',
};

/// The name of a progression, as listed in its menu.
String progressionName(AppLocalizations l10n, Progression p) => switch (p) {
  Progression.twoFiveOne => 'ii–V–I',
  Progression.minorTwoFiveOne => l10n.progressionMinorTwoFiveOne,
  Progression.circleOfFifths => l10n.progressionCircleOfFifths,
  Progression.oneSixTwoFive => l10n.progressionTurnaround,
  // The name jazz musicians give it in every language.
  Progression.rhythmChanges => 'Rhythm changes',
  Progression.blues => l10n.progressionBlues,
  Progression.minorBlues => l10n.progressionMinorBlues,
  Progression.oneSixFourFive => l10n.progressionFifties,
  Progression.oneFiveSixFour => 'I–V–vi–IV',
  Progression.andalusian => l10n.progressionAndalusian,
  Progression.pachelbel => l10n.progressionPachelbel,
  Progression.mixolydian => l10n.progressionMixolydian,
  Progression.minorCircleOfFifths => l10n.progressionMinorCircleOfFifths,
  Progression.jazzBlues => l10n.progressionJazzBlues,
};

/// The name of any giro: that of the menu's progression with its chords, or
/// for one the player wrote its numerals ("I–vi–ii–V"), a bar with two
/// chords as "IV V".
String giroName(AppLocalizations l10n, Giro giro) =>
    switch (Progression.of(giro)) {
      final p? => progressionName(l10n, p),
      null => [
        for (final (i, c) in giro.bars.indexed)
          [c, ?giro.secondHalf(i)].map((c) => c.numeral).join(' '),
      ].join('–'),
    };

/// The chords of [music]'s giro written out in its key, as on a lead sheet:
/// "Sol | Mi− | Do Re | Sol". [chord] writes each of them, by default in its
/// signs.
String giroChords(
  HarmonyMusic music,
  NoteNames names, {
  String Function(HarmonyChord chord, String root) chord = chordSign,
}) => [
  for (var bar = 0; bar < music.giro.length; bar++)
    [
      chord(
        music.barChord(bar),
        spell(music.barChord(bar).root, music.barLetter(bar), names),
      ),
      if (music.secondHalfChord(bar) case final second?)
        chord(second, spell(second.root, music.secondHalfLetter(bar), names)),
    ].join(' '),
].join(' | ');

/// The well-known song a progression is named after in the menu.
String progressionSong(Progression p) => switch (p) {
  Progression.twoFiveOne => 'Tune Up',
  Progression.minorTwoFiveOne => 'Blue Bossa',
  Progression.circleOfFifths => 'Autumn Leaves',
  Progression.oneSixTwoFive => 'I Got Rhythm',
  Progression.rhythmChanges => 'I Got Rhythm',
  Progression.blues => 'Sweet Home Chicago',
  Progression.minorBlues => 'Mr. P.C.',
  Progression.oneSixFourFive => 'Stand by Me',
  Progression.oneFiveSixFour => 'With or Without You',
  Progression.andalusian => 'Hit the Road Jack',
  Progression.pachelbel => 'Canon in D',
  Progression.mixolydian => 'Hey Jude',
  Progression.minorCircleOfFifths => 'Fly Me to the Moon',
  Progression.jazzBlues => "Billie's Bounce",
};

/// The heading of a section of the progression menu.
String progressionSectionName(AppLocalizations l10n, ProgressionSection s) =>
    switch (s) {
      ProgressionSection.popRock => l10n.progressionSectionPopRock,
      ProgressionSection.blues => l10n.progressionSectionBlues,
      ProgressionSection.jazz => l10n.progressionSectionJazz,
    };

/// A progression by the numerals of its bars: "I–vi–IV–V".
String progressionNumerals(Progression p) =>
    p.steps.map((s) => s.numeral).join('–');

/// The line under the name in the menu: "Like With or Without You"; one
/// called by its common name (the '50s progression, the Andalusian cadence,
/// the Mixolydian, the turnaround) also says its numerals.
String progressionNote(AppLocalizations l10n, Progression p) => switch (p) {
  Progression.oneSixFourFive ||
  Progression.andalusian ||
  Progression.oneSixTwoFive => l10n.progressionNumeralsLike(
    progressionNumerals(p),
    progressionSong(p),
  ),
  Progression.rhythmChanges => l10n.progressionRhythmLike(progressionSong(p)),
  // Its last part, not its verses.
  Progression.mixolydian => l10n.progressionNumeralsLikeEnding(
    progressionNumerals(p),
    progressionSong(p),
  ),
  // Named after the Canon itself: where it comes from instead.
  Progression.pachelbel => l10n.progressionCanonNote,
  _ => l10n.progressionLike(progressionSong(p)),
};

/// The key written out: "La maggiore", "C minor", spelled as the key is
/// (D♭ major, not C♯). Its words are held together by no-break spaces, so
/// that a line that wraps does not leave "A" on one line and "major" on the
/// next; a word joiner after the hyphen holds German "A-Dur" together.
String keyName(HarmonyController harmony, NoteNames names) {
  final tonic = spell(
    harmony.music.note.pitchClass,
    harmony.music.keyLetter,
    names,
  );
  return writtenKey(
    tonic,
    names,
    minor: harmony.music.keyIsMinor,
  ).replaceAll(' ', '\u00A0').replaceAll('-', '-\u2060');
}

/// A key on [tonic] written out in the words of [names]: "La maggiore",
/// "C minor", "a-Moll".
String writtenKey(String tonic, NoteNames names, {required bool minor}) {
  final words = chordWords(names);
  return minor ? _minor(words, tonic, names) : words.harmonyChordMajor(tonic);
}

/// A progression by its numerals, or the name of the blues, which is too long
/// to list (the key says whether it is minor): "ii–V–I", "Blues".
String progressionShort(AppLocalizations l10n, Progression p) => switch (p) {
  Progression.minorTwoFiveOne => 'ii–V–i',
  Progression.oneSixFourFive ||
  Progression.andalusian ||
  Progression.mixolydian ||
  Progression.oneSixTwoFive => progressionNumerals(p),
  Progression.blues || Progression.minorBlues => l10n.progressionBluesShort,
  _ => progressionName(l10n, p),
};

/// The name of a degree of the scale, [degree] 0 for the tonic.
String degreeName(AppLocalizations l10n, int degree, {bool minor = false}) =>
    switch (degree) {
      0 => l10n.degreeName1,
      1 => l10n.degreeName2,
      2 => l10n.degreeName3,
      3 => l10n.degreeName4,
      4 => l10n.degreeName5,
      5 => l10n.degreeName6,
      _ => minor ? l10n.degreeName7Minor : l10n.degreeName7,
    };

/// The name of the degree [chord] stands on, as its numeral writes it: the
/// ♯iv is not the subdominant but the one raised a semitone. In a minor key
/// ♭III, ♭VI and ♭VII are the degrees of the key.
String stepName(AppLocalizations l10n, GiroChord chord, {required bool minor}) {
  final name = degreeName(l10n, chord.degree, minor: minor);
  if (chord.numeral.startsWith('♯')) return l10n.degreeRaised(name);
  if (chord.numeral.startsWith('♭') && (!minor || chord.degree == 1)) {
    return l10n.degreeLowered(name);
  }
  return name;
}

/// The key in as few letters as it can be: "Sol", "Mi minore".
String shortKeyName(HarmonyController harmony, NoteNames names) =>
    harmony.music.keyIsMinor
    ? keyName(harmony, names)
    : spell(harmony.music.note.pitchClass, harmony.music.keyLetter, names);

/// The progression's line in the middle of the dial while it plays: a
/// progression with a name says it with its key, a major one by its tonic
/// alone to keep the line short ("Blues in Fa", "Blues in Do minore"); one
/// named by its numerals says only the key ("Do minore"), because the
/// numerals are written bar by bar just below it.
String hubKeyLine(
  AppLocalizations l10n,
  HarmonyController harmony,
  NoteNames names,
) {
  final key = shortKeyName(harmony, names);
  return switch (harmony.music.progression) {
    final p? &&
        (Progression.blues ||
            Progression.minorBlues ||
            Progression.jazzBlues ||
            Progression.rhythmChanges ||
            Progression.circleOfFifths) =>
      l10n.keyLine(progressionShort(l10n, p), key),
    _ => keyName(harmony, names),
  };
}
