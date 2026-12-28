import '../../audio/piano_sound.dart';
import 'giro_text.dart';
import 'harmony.dart';
import 'harmony_music.dart';

/// How the harmony plays on the piano, in time with the metronome's tempo and
/// time signature: the chord struck once a bar, on every beat, one note of
/// it on every beat (an arpeggio), or a double bass walking under it with
/// the piano comping above.
enum HarmonyStyle {
  /// Struck on the "one" and left to ring.
  held(PianoStyle.bar),
  beat(PianoStyle.beat),
  arpeggio(PianoStyle.arpeggio),
  walking(PianoStyle.walking);

  const HarmonyStyle(this.piano);

  final PianoStyle piano;
}

/// What the player chose in the harmony, kept between launches as the
/// metronome's tempo is: the note, what is played on it and how, and the
/// black keys written with a flat. Whether it plays and where a progression
/// is are not part of it: the app never starts a sound by itself.
typedef HarmonySetup = ({
  int pitchClass,
  HarmonyVoicing voicing,
  HarmonyVoicing chordVoicing,
  ChordQuality chord,
  Giro giro,
  HarmonyStyle style,
  bool continuous,
  Set<int> flats,
});

/// [setup] as JSON, in the words of the actions: the key as
/// a pitch class, the progression and the style by name; a giro the player
/// wrote, which has no name, by its chords.
Map<String, Object> harmonySetupToJson(HarmonySetup setup) => {
  'key': setup.pitchClass,
  'voicing': setup.voicing.name,
  'chordVoicing': setup.chordVoicing.name,
  'chord': setup.chord.name,
  if (Progression.of(setup.giro) case final p?)
    'progression': p.name
  else ...{
    'chords': giroToText(setup.giro),
    'minor': setup.giro.minor,
  },
  'style': setup.style.name,
  'continuous': setup.continuous,
  'flats': [...setup.flats]..sort(),
};

/// Reads what [harmonySetupToJson] wrote, or null without a key from 0 to
/// 11: any other part that cannot be read falls back to its default.
HarmonySetup? harmonySetupFromJson(Object? json) {
  if (json is! Map) return null;
  final key = json['key'];
  if (key is! int || key < 0 || key > 11) return null;
  T pick<T extends Enum>(List<T> values, String name, T fallback) =>
      switch (json[name]) {
        final String text => values.asNameMap()[text] ?? fallback,
        _ => fallback,
      };
  final flats = json['flats'];
  return (
    pitchClass: key,
    voicing: pick(HarmonyVoicing.values, 'voicing', HarmonyVoicing.chord),
    chordVoicing: pick(
      HarmonyVoicing.values,
      'chordVoicing',
      HarmonyVoicing.chord,
    ),
    chord: pick(ChordQuality.values, 'chord', ChordQuality.major),
    giro:
        _writtenGiro(json) ??
        (Progression.byName(json['progression']) ?? Progression.values.first)
            .giro,
    style: pick(HarmonyStyle.values, 'style', HarmonyStyle.beat),
    continuous: json['continuous'] == true,
    flats: {
      if (flats is List)
        for (final f in flats)
          if (f is int && f >= 0 && f < 12) f,
    },
  );
}

/// The giro kept by its chords, or null without them, or when they cannot
/// be read.
Giro? _writtenGiro(Map<Object?, Object?> json) {
  final chords = json['chords'];
  if (chords is! String) return null;
  try {
    return giroFromText(chords, minor: json['minor'] == true);
  } on FormatException {
    return null;
  }
}
