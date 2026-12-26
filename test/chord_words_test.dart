import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:low_end/actions/app_actions.dart';
import 'package:low_end/app/settings.dart';
import 'package:low_end/audio/pitch.dart';
import 'package:low_end/features/harmony/harmony.dart';
import 'package:low_end/features/harmony/harmony_controller.dart';
import 'package:low_end/features/harmony/harmony_names.dart';

void main() {
  // The words of a chord follow the note names, not the app's language:
  // with C D E in an Italian app, C♯ major, not C♯ maggiore.
  test('letters go with English words, Do Re Mi with Italian ones', () {
    const major = (root: 1, quality: ChordQuality.major);
    const minor = (root: 9, quality: ChordQuality.minor);
    const dim = (root: 11, quality: ChordQuality.diminished);
    expect(chordSymbol(major, 'C♯', NoteNames.letters), 'C♯ major');
    expect(chordSymbol(minor, 'A', NoteNames.letters), 'A minor');
    expect(chordSymbol(major, 'Do♯', NoteNames.solfege), 'Do♯ maggiore');
    expect(chordSymbol(minor, 'La', NoteNames.solfege), 'La minore');
    expect(chordSymbol(dim, 'B', NoteNames.letters), 'B diminished');
    expect(chordSymbol(dim, 'Si', NoteNames.solfege), 'Si diminuito');
  });

  // On the dial a chord is written as on a lead sheet, in iReal Pro's
  // signs: the same in every language and with any note names.
  test('the dial writes chords in lead-sheet signs', () {
    HarmonyChord c(ChordQuality q) => (root: 0, quality: q);
    expect(chordSign(c(ChordQuality.major), 'Do'), 'Do');
    expect(chordSign(c(ChordQuality.minor), 'Fa♯'), 'Fa♯−');
    expect(chordSign(c(ChordQuality.minor7), 'D'), 'D−7');
    expect(chordSign(c(ChordQuality.dominant), 'Sol'), 'Sol7');
    expect(chordSign(c(ChordQuality.dominantFlat9), 'A'), 'A7♭9');
    expect(chordSign(c(ChordQuality.major7), 'Mi♭'), 'Mi♭Δ7');
    expect(chordSign(c(ChordQuality.halfDiminished), 'Ré'), 'Réø');
    expect(chordSign(c(ChordQuality.diminished), 'B'), 'Bo');
    expect(chordSign(c(ChordQuality.sus4), 'G'), 'Gsus4');
    // The minus sign, not a hyphen, which is a speck at the dial's size.
    expect(chordSuffix(ChordQuality.minor), isNot('-'));
  });

  test('Do Re Mi in Spanish and French take their own words and spelling', () {
    const major = (root: 2, quality: ChordQuality.major);
    const minor = (root: 9, quality: ChordQuality.minor);
    const half = (root: 11, quality: ChordQuality.halfDiminished);
    const re = Note(2, 4);
    expect(re.name(NoteNames.solfegeSpanish), 'Re');
    expect(re.name(NoteNames.solfegeFrench), 'Ré');
    expect(const Note(1, 4).name(NoteNames.solfegeFrench, flat: true), 'Ré♭');
    expect(chordSymbol(major, 'Re', NoteNames.solfegeSpanish), 'Re mayor');
    expect(chordSymbol(minor, 'La', NoteNames.solfegeSpanish), 'La menor');
    expect(
      chordSymbol(half, 'Si', NoteNames.solfegeSpanish),
      'Si semidisminuido',
    );
    expect(chordSymbol(major, 'Ré', NoteNames.solfegeFrench), 'Ré majeur');
    expect(chordSymbol(minor, 'La', NoteNames.solfegeFrench), 'La mineur');
    expect(chordSymbol(half, 'Si', NoteNames.solfegeFrench), 'Si demi-diminué');
    // Every solfège numbers octaves one lower by default: La3 = 440 Hz.
    expect(const Note(9, 4).label(NoteNames.solfegeFrench), 'La3');
  });

  // Brazil writes Dó, Ré, Fá and Lá with accents: "Dó maior", "Lá menor".
  test('Do Re Mi in Portuguese takes its accents and words', () {
    const p = NoteNames.solfegePortuguese;
    const major = (root: 0, quality: ChordQuality.major);
    const minor = (root: 9, quality: ChordQuality.minor);
    const dim = (root: 11, quality: ChordQuality.diminished);
    const half = (root: 11, quality: ChordQuality.halfDiminished);
    expect(const Note(0, 4).name(p), 'Dó');
    expect(const Note(5, 4).name(p), 'Fá');
    expect(const Note(6, 4).name(p), 'Fá♯');
    expect(const Note(10, 4).name(p, flat: true), 'Si♭');
    expect(const Note(9, 4).label(p), 'Lá3');
    expect(chordSymbol(major, 'Dó', p), 'Dó maior');
    expect(chordSymbol(minor, 'Lá', p), 'Lá menor');
    expect(chordSymbol(dim, 'Si', p), 'Si diminuto');
    expect(chordSymbol(half, 'Si', p), 'Si meio-diminuto');
    expect(writtenKey('Mi♭', p, minor: false), 'Mi♭ maior');
    expect(NoteNames.solfegeFor('pt'), p);
    expect(AppSettings().noteNames(const Locale('pt', 'BR')), p);
  });

  test('never letters with other words, whatever the language', () {
    final s = AppSettings();
    for (final lang in ['it', 'es', 'fr', 'pt']) {
      expect(s.noteNames(Locale(lang)).isSolfege, isTrue, reason: lang);
      expect(s.noteNames(Locale(lang)).words, lang);
    }
    expect(s.noteNames(const Locale('en')), NoteNames.letters);
    expect(s.noteNames(const Locale('pl')), NoteNames.letters);
    expect(s.noteNames(const Locale('de')), NoteNames.german);
    s.setNaming(NoteNaming.letters);
    for (final lang in ['en', 'it', 'es', 'fr', 'de', 'pt']) {
      expect(s.noteNames(Locale(lang)).words, 'en', reason: lang);
    }
    // Do Re Mi in an English app has Italian words: Do maggiore.
    s.setNaming(NoteNaming.solfege);
    expect(s.noteNames(const Locale('en')), NoteNames.solfege);
    expect(s.noteNames(const Locale('fr')), NoteNames.solfegeFrench);
  });

  // In German H is B natural and B is B♭; keys and chords take German
  // words, a minor root in small letters (a-Moll, b-Moll).
  test('the German letters write H and B, and C-Dur, a-Moll', () {
    const g = NoteNames.german;
    expect(const Note(11, 4).name(g), 'H');
    expect(const Note(10, 4).name(g), 'B');
    expect(const Note(10, 4).name(g, flat: true), 'B');
    expect(const Note(3, 4).name(g), 'E♭');
    expect(const Note(6, 4).name(g), 'F♯');
    expect(const Note(9, 4).label(g), 'A4');
    expect(g.isSolfege, isFalse);
    // B♭ spelled as A♯ stays A♯; C♭ is H♭… never: B♭ on the H line is B.
    expect(spell(10, 5, g), 'A♯');
    expect(spell(10, 6, g), 'B');
    expect(spell(0, 6, g), 'H♯');
    const major = (root: 0, quality: ChordQuality.major);
    const minor = (root: 9, quality: ChordQuality.minor);
    const dim = (root: 11, quality: ChordQuality.diminished);
    const half = (root: 11, quality: ChordQuality.halfDiminished);
    expect(chordSymbol(major, 'C', g), 'C-Dur');
    expect(chordSymbol(minor, 'A', g), 'a-Moll');
    expect(chordSymbol(minor, 'F♯', g), 'f♯-Moll');
    expect(chordSymbol(minor, 'B', g), 'b-Moll');
    expect(chordSymbol(dim, 'H', g), 'H vermindert');
    expect(chordSymbol(half, 'H', g), 'H halbvermindert');
    expect(writtenKey('E♭', g, minor: false), 'E♭-Dur');
    expect(writtenKey('H', g, minor: true), 'h-Moll');
    // The other systems keep their capitals in minor.
    expect(writtenKey('A', NoteNames.letters, minor: true), 'A minor');
    expect(chordSign((root: 10, quality: ChordQuality.minor7), 'B'), 'B−7');
  });

  test('German is chosen by hand or follows a German app', () {
    final s = AppSettings()..setNaming(NoteNaming.german);
    for (final lang in ['en', 'it', 'es', 'fr', 'de']) {
      expect(s.noteNames(Locale(lang)), NoteNames.german, reason: lang);
    }
    // Do Re Mi in a German app has Italian words, as in English.
    s.setNaming(NoteNaming.solfege);
    expect(s.noteNames(const Locale('de')), NoteNames.solfege);
  });

  test('assistants may write Ré, Dó, Fá and Lá', () {
    expect(parseNote('Ré')?.pitchClass, 2);
    expect(parseNote('Dó')?.pitchClass, 0);
    expect(parseNote('Fá#')?.pitchClass, 6);
    expect(parseNote('lá2'), (pitchClass: 9, octave: 2));
    expect(parseNote('réb2'), (pitchClass: 1, octave: 2));
  });
}
