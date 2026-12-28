import '../../app/settings.dart';
import '../harmony/harmony.dart';
import '../harmony/harmony_controller.dart';
import '../metronome/metronome_controller.dart';
import 'song.dart';
import 'song_book.dart';

/// Applies [song] as a preset, as [applyOwnSong] does one of the player's
/// own, and its subdivision and click on 2 and 4 if it has them. What
/// touching it in the list of example songs does, and the `song` of the
/// actions; the player may change any of it afterwards. With [settings], the
/// bars open over the circle close: a song chosen starts with them closed
/// (Luigi, 28/12).
void applySong(
  ExampleSong song, {
  required HarmonyController harmony,
  required MetronomeController metronome,
  SongBook? songs,
  AppSettings? settings,
}) {
  settings?.setAllBars(false);
  playSong(
    Song(
      title: song.title,
      pitchClass: song.pitchClass,
      // An example leaves the key written as the player writes it.
      flat: harmony.music.spelledFlat(song.pitchClass),
      giro: song.progression.giro,
      bpm: song.bpm,
      signature: song.signature,
      style: song.style,
    ),
    harmony: harmony,
    metronome: metronome,
    also: () {
      if (song.subdivision case final s?) metronome.setSubdivision(s);
      if (song.backbeat case final b?) metronome.setBackbeat(b);
    },
  );
  songs?.load(song.title, own: false);
}

/// Applies [song], one of the player's own, and remembers in [songs] that it
/// is the one on screen; with [settings], as [applySong].
void applyOwnSong(
  Song song, {
  required HarmonyController harmony,
  required MetronomeController metronome,
  required SongBook songs,
  AppSettings? settings,
}) {
  settings?.setAllBars(false);
  playSong(song, harmony: harmony, metronome: metronome);
  songs.load(song.title, own: true);
}

/// Sets Harmony and the metronome to [song]: its key, giro and style on the
/// piano (the held tone gives way to it), and on the metronome its time
/// signature and tempo, with [also] what else of the metronome it sets.
/// Playing, the old song goes on, quieter, to the bar line, and the new one
/// comes in there (RF-ARM-15). With the metronome playing too, the clicks
/// keep the old tempo until that same bar line and change with the piano, as
/// a band does, instead of jumping at the touch. [voicing] and [continuous]
/// are for giving back what Harmony had before a song (see SongDraft).
void playSong(
  Song song, {
  required HarmonyController harmony,
  required MetronomeController metronome,
  void Function()? also,
  HarmonyVoicing voicing = HarmonyVoicing.progression,
  bool continuous = false,
}) {
  void chords() => harmony
    ..setPitchClass(song.pitchClass)
    ..setSpelling(song.pitchClass, flat: song.flat)
    ..setGiro(song.giro)
    ..setVoicing(voicing)
    ..setContinuous(continuous)
    ..setStyle(song.style);
  void clicks() {
    metronome
      ..setSignature(song.signature)
      ..setBpm(song.bpm);
    also?.call();
  }

  if (harmony.isPlaying && metronome.isPlaying) {
    // The piano first: it picks the bar line, on the clicks still at the
    // old tempo; then the clicks are told to change there too. The piano's
    // new loop is mixed after this, at the new tempo.
    harmony.applyAll(chords);
    metronome.changeAtBarLine(clicks);
    return;
  }
  // All at once: the piano gets one loop ready, for the whole song.
  harmony.applyAll(() {
    chords();
    clicks();
  });
}
