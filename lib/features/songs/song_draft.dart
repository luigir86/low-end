import 'dart:async';

import 'package:flutter/foundation.dart';

import '../harmony/harmony.dart';
import '../harmony/harmony_controller.dart';
import '../metronome/metronome_controller.dart';
import '../metronome/time_signature.dart';
import 'example_song.dart';
import 'song.dart';
import 'song_book.dart';

/// What a song sets beside its chords, on the page of a song.
enum SongField { key, signature, bpm, style }

/// The song being written on its page (SongEditorPage). Harmony and the
/// metronome play it as it is written, so that "Listen" plays what is on
/// screen and a chord changed while it plays is heard on the next bar line.
///
/// While the page is open the draft leads: what a link or an assistant
/// changes in Harmony or in the metronome is put back at once. Closing the
/// page without saving gives Harmony back as it was ([giveBack]).
class SongDraft extends ChangeNotifier {
  /// Starts from what Harmony has now, or from [song]; [saved] is the song
  /// of the player's this one will replace. [artist] is that of the example
  /// a new one starts from.
  SongDraft({
    required this.harmony,
    required this.metronome,
    required this.songs,
    Song? song,
    this._saved,
    String artist = '',
  }) : _before = (
         harmony: harmony.setup,
         startBar: harmony.music.startBar,
         signature: metronome.signature,
         bpm: metronome.bpm,
         playing: harmony.isPlaying,
       ) {
    _song = song ?? _heard.retitled('', artist: _saved?.artist ?? artist);
    _opened = _song;
    if (_saved case final saved?) {
      _moved = {
        if (saved.pitchClass != _song.pitchClass || saved.flat != _song.flat)
          SongField.key,
        if (saved.signature != _song.signature) SongField.signature,
        if (saved.bpm != _song.bpm) SongField.bpm,
        if (saved.style != _song.style) SongField.style,
      };
    }
    songs.editing = true;
    _play();
    harmony.addListener(_follow);
    metronome.addListener(_follow);
  }

  final HarmonyController harmony;
  final MetronomeController metronome;
  final SongBook songs;

  /// What to give back when the page is closed without saving.
  final ({
    HarmonySetup harmony,
    int startBar,
    TimeSignature signature,
    int bpm,
    bool playing,
  })
  _before;

  /// The song as written so far; its title is the page's to know.
  Song get song => _song;
  late Song _song;

  /// The song as the page opened on it, to tell whether it changed.
  late Song _opened;

  /// The song of the player's this one replaces when saved, or null for a
  /// new one.
  Song? get saved => _saved;
  Song? _saved;

  /// Where Harmony had moved away from the [saved] song before the page
  /// opened (slowed down to practise, say), and nothing was chosen here
  /// since: the page says it, so that Save does not surprise.
  Set<SongField> get moved => Set.unmodifiable(_moved);
  var _moved = <SongField>{};

  Giro get giro => _song.giro;

  /// Whether no chord was chosen yet: every bar has the first chord of the
  /// key, however many they are.
  bool get isBlank => giro == blank(minor: giro.minor, length: giro.length);

  /// Whether there is something to lose. A new song whose chords were never
  /// touched has nothing.
  bool get changed =>
      _song != _opened &&
      !(_saved == null && isBlank && _song.artist == _opened.artist);

  /// Whether the chords are no longer those the page opened on, so that
  /// [restoreChords] has something to do. A song started from nothing has none
  /// to go back to.
  bool get chordsChanged {
    final was = _opened.giro;
    return giro != was && was != blank(minor: was.minor, length: was.length);
  }

  /// Takes back the chords, the bars and the mode the page opened on. The
  /// key, the tempo and the rest stay as they are now.
  void restoreChords() {
    _bars.clear();
    _halves.clear();
    _setGiro(_opened.giro);
  }

  /// Writes who made the song known; nothing of it is heard.
  void setArtist(String artist) {
    _song = _song.retitled(_song.title, artist: Song.tidyTitle(artist));
    notifyListeners();
  }

  /// The giro of a new song: [length] bars of its first chord.
  static Giro blank({required bool minor, int length = 4}) => Giro(
    List.filled(
      length,
      GiroChord(0, 0, minor ? ChordQuality.minor : ChordQuality.major),
    ),
    minor: minor,
  );

  Song get _heard => Song(
    title: '',
    pitchClass: harmony.music.pitchClass,
    flat: harmony.music.spelledFlat(harmony.music.pitchClass),
    giro: harmony.music.giro,
    bpm: metronome.bpm,
    signature: metronome.signature,
    style: harmony.style,
  );

  /// True while the draft itself changes Harmony and the metronome.
  var _leading = false;

  void _lead(VoidCallback change) {
    _leading = true;
    try {
      change();
    } finally {
      _leading = false;
    }
  }

  void _play() =>
      _lead(() => playSong(_song, harmony: harmony, metronome: metronome));

  /// Harmony or the metronome changed: from a new bar, or from outside.
  void _follow() {
    if (_leading) return;
    final heard = _heard.retitled(_song.title, artist: _song.artist);
    if (heard != _song || !harmony.music.showsKey || harmony.continuous) {
      _play();
    }
    notifyListeners();
  }

  void _write({
    int? pitchClass,
    bool? flat,
    Giro? giro,
    TimeSignature? signature,
    int? bpm,
    HarmonyStyle? style,
  }) => _song = Song(
    title: _song.title,
    artist: _song.artist,
    pitchClass: pitchClass ?? _song.pitchClass,
    flat: flat ?? _song.flat,
    giro: giro ?? _song.giro,
    signature: signature ?? _song.signature,
    bpm: bpm ?? _song.bpm,
    style: style ?? _song.style,
  );

  /// The key; [flat] writes C♯ as D♭ and F♯ as G♭, otherwise it is written
  /// as Harmony writes it now.
  void setKey(int pitchClass, {bool? flat}) {
    _moved.remove(SongField.key);
    final written = flat ?? harmony.music.spelledFlat(pitchClass);
    _write(pitchClass: pitchClass, flat: written);
    _lead(
      () => harmony
        ..setPitchClass(pitchClass)
        ..setSpelling(pitchClass, flat: written),
    );
    notifyListeners();
  }

  /// Whether the key is minor. The chords stay the ones written; those of a
  /// new song, none chosen yet, become minor with it.
  void setMinor(bool minor) => _setGiro(
    isBlank
        ? blank(minor: minor, length: giro.length)
        : Giro(giro.bars, secondHalves: giro.secondHalves, minor: minor),
  );

  void setSignature(TimeSignature signature) {
    _moved.remove(SongField.signature);
    _lead(() => metronome.setSignature(signature));
    // A tempo of 7/8 may be too fast for the new bar.
    _write(signature: signature, bpm: metronome.bpm);
    notifyListeners();
  }

  void setBpm(int bpm) {
    _moved.remove(SongField.bpm);
    _write(bpm: bpm);
    _lead(() => metronome.setBpm(bpm));
    notifyListeners();
  }

  void setStyle(HarmonyStyle style) {
    _moved.remove(SongField.style);
    _write(style: style);
    _lead(() => harmony.setStyle(style));
    notifyListeners();
  }

  /// Plays the song from [bar], the one whose chord is being chosen, or from
  /// the top; playing, stops it.
  void listen({int? bar}) {
    if (!harmony.isPlaying) _lead(() => harmony.setStartBar(bar ?? 0));
    unawaited(harmony.toggle());
  }

  void _setGiro(Giro giro) {
    _write(giro: giro);
    _lead(() => harmony.editGiro(giro));
    notifyListeners();
  }

  List<GiroChord?> get _seconds => [
    for (var bar = 0; bar < giro.length; bar++) giro.secondHalf(bar),
  ];

  /// The chord of [bar], or of its second half ([half] 1).
  GiroChord chord(int bar, int half) =>
      half == 1 ? giro.secondHalf(bar)! : giro.bars[bar];

  void setChord(int bar, int half, GiroChord chord) => _setGiro(
    half == 1
        ? Giro(
            giro.bars,
            secondHalves: _seconds..[bar] = chord,
            minor: giro.minor,
          )
        : Giro(
            [...giro.bars]..[bar] = chord,
            secondHalves: giro.secondHalves,
            minor: giro.minor,
          ),
  );

  /// The bars taken off, and the second chords: they come back with more
  /// bars, or with two chords, as long as the page is open.
  final _bars = <int, (GiroChord, GiroChord?)>{};
  final _halves = <int, GiroChord>{};

  /// How many bars. More of them carry on with those taken off here, or
  /// else repeat the ones there are.
  void setLength(int length) {
    final was = giro.length;
    (GiroChord, GiroChord?) at(int bar) =>
        (giro.bars[bar], giro.secondHalf(bar));
    for (var bar = length; bar < was; bar++) {
      _bars[bar] = at(bar);
    }
    final bars = [
      for (var bar = 0; bar < length; bar++)
        bar < was ? at(bar) : _bars[bar] ?? at(bar % was),
    ];
    _setGiro(
      Giro(
        [for (final (first, _) in bars) first],
        secondHalves: [for (final (_, second) in bars) second],
        minor: giro.minor,
      ),
    );
  }

  /// Puts two chords in [bar], the second as it was before or else the same
  /// as the first, or goes back to one.
  void setSplit(int bar, {required bool split}) {
    if (giro.secondHalf(bar) case final second?) _halves[bar] = second;
    _setGiro(
      Giro(
        giro.bars,
        secondHalves: _seconds
          ..[bar] = split ? _halves[bar] ?? giro.bars[bar] : null,
        minor: giro.minor,
      ),
    );
  }

  /// Takes again from the [saved] song what had [moved].
  void putBack() {
    final saved = _saved!;
    T was<T>(SongField field, T Function(Song) of) =>
        of(_moved.contains(field) ? saved : _song);
    _write(
      pitchClass: was(SongField.key, (s) => s.pitchClass),
      flat: was(SongField.key, (s) => s.flat),
      signature: was(SongField.signature, (s) => s.signature),
      bpm: was(SongField.bpm, (s) => s.bpm),
      style: was(SongField.style, (s) => s.style),
    );
    _moved = {};
    _play();
    // A tempo of 7/8 may be too fast for the bar of the saved song.
    _write(bpm: metronome.bpm);
    notifyListeners();
  }

  /// Keeps the song as it is now as a new one under [title], or the next
  /// free one, and goes on with that; the one that was open stays as it was
  /// saved. Returns the new one.
  Song duplicate(String title) {
    final copy = songs.save(_song.retitled(title));
    _saved = copy;
    _opened = _song;
    _moved = {};
    notifyListeners();
    return copy;
  }

  /// Keeps the song under [title], in the place of the [saved] one if there
  /// is one: it is now the song Harmony plays. Returns it as kept. The page
  /// closes next.
  Song save(String title) {
    _letGo();
    // "Listen" may have started from the bar being written.
    harmony.startFromTheTop();
    final kept = songs.save(_song.retitled(title), replacing: _saved?.title);
    songs.load(kept.title, own: true);
    return kept;
  }

  /// Deletes the [saved] song; Harmony keeps what is on screen. The page
  /// closes next.
  void delete() {
    _letGo();
    songs.delete(_saved!.title);
  }

  /// The draft leads no more: the page takes a moment to leave the screen,
  /// and what Harmony does meanwhile (the loop it goes back to is ready) is
  /// not to be put back.
  void _letGo() {
    harmony.removeListener(_follow);
    metronome.removeListener(_follow);
    songs.editing = false;
  }

  /// Gives Harmony and the metronome back as they were when the page opened.
  /// The page closes next.
  void giveBack() {
    _letGo();
    final was = _before.harmony;
    if (harmony.isPlaying && !_before.playing) unawaited(harmony.stop());
    playSong(
      Song(
        title: '',
        pitchClass: was.pitchClass,
        flat: was.flats.contains(was.pitchClass),
        giro: was.giro,
        bpm: _before.bpm,
        signature: _before.signature,
        style: was.style,
      ),
      harmony: harmony,
      metronome: metronome,
      voicing: was.voicing,
      continuous: was.continuous,
    );
    for (final note in HarmonyController.respellable) {
      harmony.setSpelling(note, flat: was.flats.contains(note));
    }
    if (harmony.music.startBar != _before.startBar) {
      harmony.goToBar(_before.startBar);
    }
  }

  @override
  void dispose() {
    _letGo();
    super.dispose();
  }
}
