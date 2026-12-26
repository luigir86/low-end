import '../../audio/piano_sound.dart';
import 'harmony.dart';
import 'harmony_music.dart';

/// How the drone plays on the piano, in time with the metronome's tempo and
/// time signature: the chord struck once a bar, on every beat, one note of
/// it on every beat (an arpeggio), or a double bass walking under it with
/// the piano comping above.
enum DroneStyle {
  /// Struck on the "one" and left to ring.
  held(PianoStyle.bar),
  beat(PianoStyle.beat),
  arpeggio(PianoStyle.arpeggio),
  walking(PianoStyle.walking);

  const DroneStyle(this.piano);

  final PianoStyle piano;
}

/// What the player chose in the harmony, kept between launches as the
/// metronome's tempo is: the note, what is played on it and how, and the
/// black keys written with a flat. Whether it plays and where a progression
/// is are not part of it: the app never starts a sound by itself.
typedef DroneSetup = ({
  int pitchClass,
  DroneVoicing voicing,
  DroneVoicing chordVoicing,
  ChordQuality chord,
  Progression progression,
  DroneStyle style,
  bool continuous,
  Set<int> flats,
});

/// [setup] as JSON, in the songs' words ([ExampleSong.toJson]): the key as
/// a pitch class, the progression and the style by name.
Map<String, Object> droneSetupToJson(DroneSetup setup) => {
  'key': setup.pitchClass,
  'voicing': setup.voicing.name,
  'chordVoicing': setup.chordVoicing.name,
  'chord': setup.chord.name,
  'progression': setup.progression.name,
  'style': setup.style.name,
  'continuous': setup.continuous,
  'flats': [...setup.flats]..sort(),
};

/// Reads what [droneSetupToJson] wrote, or null without a key from 0 to
/// 11: any other part that cannot be read falls back to its default.
DroneSetup? droneSetupFromJson(Object? json) {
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
    voicing: pick(DroneVoicing.values, 'voicing', DroneVoicing.chord),
    chordVoicing: pick(DroneVoicing.values, 'chordVoicing', DroneVoicing.chord),
    chord: pick(ChordQuality.values, 'chord', ChordQuality.major),
    progression: pick(
      Progression.values,
      'progression',
      Progression.values.first,
    ),
    style: pick(DroneStyle.values, 'style', DroneStyle.beat),
    continuous: json['continuous'] == true,
    flats: {
      if (flats is List)
        for (final f in flats)
          if (f is int && f >= 0 && f < 12) f,
    },
  );
}
