import 'dart:async';
import 'dart:math' as math;

import 'package:clock/clock.dart' as wall;
import 'package:flutter/foundation.dart';

import '../../audio/latest_request.dart';
import '../../audio/loop_transport.dart';
import '../../audio/piano_output.dart';
import '../../audio/piano_sound.dart';
import '../../audio/pitch.dart';
import '../../audio/sound_clock.dart';
import '../../audio/sound_section.dart';
import '../../audio/tone_output.dart';
import '../metronome/bar_clock.dart';
import '../metronome/time_signature.dart';
import 'harmony.dart';
import 'harmony_music.dart';

export '../metronome/bar_clock.dart';
export 'harmony_music.dart' show DroneChord, DroneVoicing, HarmonyMusic;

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

/// 4/4 at 80 BPM, for when nothing else keeps time.
class _FixedBar implements BarClock {
  const _FixedBar();

  @override
  int get soundingBpm => 80;

  @override
  TimeSignature get signature => TimeSignature.fourFour;

  @override
  void addListener(VoidCallback listener) {}

  @override
  void removeListener(VoidCallback listener) {}

  @override
  Duration get barLength => const Duration(seconds: 3);

  @override
  double? get barPhase => null;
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

/// State and playback of the drone: the piano playing a note, a chord or a
/// progression, in time with the metronome, to practise on.
///
/// Without a piano (in tests) it falls back to a sustained tone.
class DroneController extends ChangeNotifier implements SoundSection {
  DroneController(
    this._output, {
    BarClock? clock,
    this._piano,
    Duration Function()? outputLatency,
  }) : _loopClock = SoundClock(wall.clock.stopwatch()),
       _clock = clock ?? const _FixedBar(),
       _outputLatency = outputLatency ?? _noLatency {
    _clock.addListener(_onClockChanged);
    _lastBpm = _clock.soundingBpm;
    _lastSignature = _clock.signature;
    // A loop mixed for a start that a stop (or a stop and a start) has
    // overtaken does not sound: the latest request plays its own.
    _piano?.stillWanted = () =>
        _playing && !_disposed && _generation == _playGeneration;
  }

  /// Counts the starts and stops, so that a loop mixed for one of them
  /// knows, once it is ready, whether another has come since (see
  /// PianoOutput.stillWanted).
  var _generation = 0;

  /// The [_generation] the piano loop being mixed was asked for in.
  var _playGeneration = 0;

  final ToneOutput _output;
  final PianoOutput? _piano;

  final BarClock _clock;

  /// How long after the engine plays a sound it is heard (see
  /// AudioRoute.outputLatency): the chord on screen changes that much
  /// later, with the sound.
  final Duration Function() _outputLatency;

  static Duration _noLatency() => Duration.zero;

  /// The one octave the root is played in (see HarmonyMusic.rootOctave).
  static const rootOctave = HarmonyMusic.rootOctave;

  /// How loud it all is, the phone's volume buttons aside.
  static const _fullVolume = 0.8;

  bool _playing = false;
  bool _audioFailed = false;

  /// What plays, as music (see HarmonyMusic): this controller plays it.
  HarmonyMusic _music = HarmonyMusic();

  /// What plays, as music: the note, the chord or the giro, the bar it
  /// starts from, how it is written.
  HarmonyMusic get music => _music;

  DroneStyle _style = DroneStyle.beat;
  int _step = 0;

  /// The half of the bar at [_step] heard: 0 for its first, 1 for its second
  /// when it holds two chords (see HarmonyMusic.splits).
  int _half = 0;

  /// Whether the next bar timer of the held tone is the change of chord in
  /// the middle of a bar, not its bar line (see [_scheduleBar]).
  var _halfNext = false;

  /// The bar of the progression the loop playing now starts from: the
  /// [startBar] chosen, or, after a change of style, the bar it came in on
  /// (the progression goes on where it was).
  int _from = 0;
  Timer? _barTimer;

  /// Whether the app has asked for the piano to be ready (see
  /// [preparePiano]): a change made while nothing plays then gets the new
  /// loop ready too, once the player has stopped changing things.
  var _readyWanted = false;
  Timer? _readyAgain;

  // The piano keeps its own count of bars (see [_scheduleBar]): where in
  // its loop the clock started, and how long it waited for the metronome's
  // next bar line before the first chord.
  final SoundClock _loopClock;
  late int _lastBpm;
  late TimeSignature _lastSignature;

  /// How the next piano loop comes in, as the changes made since the last
  /// one was asked for want it (see [_NextLoop]).
  final _next = _NextLoop();
  double _a4 = 440;
  var _disposed = false;

  /// Sound changes, one at a time (see [_sync]).
  late final _requests = LatestRequest(_play);

  @override
  bool get isPlaying => _playing;

  /// True when the last attempt to start sound failed on this device.
  bool get audioFailed => _audioFailed;

  /// Whether the first sound since [start] has yet to be heard: the
  /// recordings, or in a browser the audio engine itself, are still being
  /// read or downloaded. Meanwhile a progression stays on its first chord.
  bool get isStarting => _playing && !_soundStarted;

  /// Whether the hub says to wait: the first sound has taken longer than
  /// [waitShownAfter], so that a start that takes a moment does not flash.
  /// Also when a change waits on its bar line, the bar line has come and
  /// the new loop is not ready yet: the old one goes on, faded, meanwhile.
  bool get showsWait =>
      (isStarting && _waitShown) || (_handingOver && waitLeft == null);

  /// Whether the first sound has been on its way for a while (see
  /// [slowStart]): over a slow network, in a browser.
  bool get startsSlowly => isStarting && _slow;

  static const waitShownAfter = Duration(milliseconds: 400);

  /// How long the first sound may take before the hub says it is slow.
  static const slowStart = Duration(seconds: 5);
  var _soundStarted = false;
  var _waitShown = false;
  var _slow = false;
  Timer? _slowTimer;

  /// The note touched: the root, or the key of a progression.
  Note get note => _music.note;

  /// The octave the root is played in: always [rootOctave].
  int get octave => rootOctave;

  DroneVoicing get voicing => _music.voicing;

  /// What the chord menu holds: the note alone or a chord, the last chosen
  /// of the two, also while a progression is selected.
  DroneVoicing get chordVoicing => _music.chordVoicing;
  ChordQuality get chord => _music.chord;
  Progression get progression => _music.progression;

  DroneStyle get style => _style;

  /// What the player chose, to keep for the next launch.
  DroneSetup get setup => (
    pitchClass: _music.pitchClass,
    voicing: _music.voicing,
    chordVoicing: _music.chordVoicing,
    chord: _music.chord,
    progression: _music.progression,
    style: _style,
    continuous: continuous,
    flats: _music.flats,
  );

  /// Comes back to [setup], as kept at the last launch; only while nothing
  /// plays, as the app opens.
  void restore(DroneSetup setup) {
    if (_playing) return;
    _music = HarmonyMusic(
      pitchClass: setup.pitchClass % 12,
      voicing: setup.voicing,
      chordVoicing: setup.chordVoicing == DroneVoicing.progression
          ? DroneVoicing.chord
          : setup.chordVoicing,
      chord: setup.chord,
      progression: setup.progression,
      flats: setup.flats,
    );
    _style = setup.style;
    _continuous = setup.continuous;
    _step = 0;
    _half = 0;
    _from = 0;
    _next.fromTheTop = true;
    _notify();
  }

  /// True when the piano plays: always, except in tests and when the player
  /// chose a continuous tone (see the class).
  bool get _patterned => usesPiano;

  /// True when a new note or chord should keep the piano's place in the
  /// bar: struck on every beat (or arpeggiated), the pulse carries on and
  /// the new chord comes in on it, rather than the bar starting over (or
  /// waiting for the metronome's "one") with a stumble in the beat. Struck
  /// once a bar, or as a progression, it starts from the top.
  bool get _keepsTheBeat =>
      _music.voicing == DroneVoicing.chord && _style != DroneStyle.held;

  /// Whether the piano can play at all (the styles are offered only then).
  bool get hasPiano => _piano != null;

  var _continuous = false;

  /// Whether the player chose a continuous tone instead of the piano struck
  /// again and again.
  bool get continuous => _continuousAtBar ?? _continuous;

  /// The tone or the piano chosen while a progression plays: it comes in
  /// on the next bar line and carries the progression on from the bar
  /// there, as a new style does (see [setContinuous]).
  bool? _continuousAtBar;

  /// True when the sound is the piano, false when it is the sustained tone.
  bool get usesPiano => _piano != null && !_continuous;

  /// Whether the tone (not the piano) has been started and may still sound.
  var _toneSounding = false;

  /// Chooses between the piano struck again and again, and a tone that
  /// holds on. While a progression plays, the choice comes in on the next
  /// bar line and carries the progression on from the bar there, as a new
  /// style does; at once while another change waits for its bar line.
  void setContinuous(bool continuous) {
    if (continuous == this.continuous) return;
    if (_playing &&
        _music.showsKey &&
        _piano != null &&
        _soundStarted &&
        !_handingOver &&
        !_handOverWanted &&
        _batching == 0) {
      _continuousAtBar = continuous == _continuous ? null : continuous;
      _notify();
      return;
    }
    _update(() => _continuous = continuous, restart: true);
  }

  /// The bar of the progression playing now, 0 for the first: counted in
  /// the progression as written, whatever bar the loop started from.
  int get step => _music.showsKey ? _bar(_step) : _step;

  /// The bar of the giro as written of [step], counted from the bar the
  /// loop playing starts from.
  int _bar(int step) => (step + _from) % _music.bars;

  /// The half of the bar playing now (see [step]): 0 for its first, 1 for
  /// its second when it holds two chords (RF-ARM-21).
  int get half => _half;

  /// Where in a bar of two chords the second comes in, as a share of the
  /// bar (see TimeSignature.chordChange): halfway in 4/4, after two beats
  /// of three in 3/4.
  double get _changeShare {
    final signature = _clock.signature;
    return signature.chordChange / signature.numerator;
  }

  /// The half of [bar] of the giro as written heard [into] it.
  int _halfOf(int bar, Duration into) =>
      _music.splits(bar) && into >= _clock.barLength * _changeShare ? 1 : 0;

  /// Whether [bar] of the progression holds two chords (see
  /// HarmonyMusic.splits).
  bool splits(int bar) => _music.splits(bar);

  /// The chord [bar] of the progression changes to halfway through, as it
  /// sounds; null for a bar of one chord.
  DroneChord? secondHalfChord(int bar) =>
      _music.secondHalfChord(bar, held: !usesPiano);

  /// The letter the root of [secondHalfChord] is spelled with.
  int secondHalfLetter(int bar) => _music.secondHalfLetter(bar);

  /// The bar a progression starts from, 0 for the first (RF-ARM-20): the
  /// loop plays from it to the end and round again, as a musician who
  /// starts a blues from its second line. Back to the first bar with
  /// another progression.
  int get startBar => _music.startBar;

  /// The chord of [bar] of the progression as written (0 for the first),
  /// in the key touched, as it sounds (see [currentChord]).
  DroneChord barChord(int bar) => _music.barChord(bar, held: !usesPiano);

  /// The letter (0 = C … 6 = B) [bar] of the progression is spelled with.
  int barLetter(int bar) => _music.barLetter(bar);

  /// Starts the progression from [bar] (0 for the first). While it plays,
  /// the loop goes there on the next bar line, as for a new progression.
  void setStartBar(int bar) {
    if (bar < 0 || bar >= _music.bars) {
      throw RangeError.range(bar, 0, _music.bars - 1, 'bar');
    }
    if (bar == _music.startBar) return;
    _update(
      () {
        _music = _music.copyWith(startBar: bar);
        _from = bar;
      },
      restart: true,
      atBarLine: _music.showsKey,
    );
  }

  /// While the progression plays, goes to [bar] on the next bar line and
  /// plays on from there, also when it is already the bar it started from
  /// (started from bar 2, touching bar 2 again while bar 4 plays goes back
  /// to it). While nothing plays, as [setStartBar].
  void goToBar(int bar) {
    if (!_playing || !_music.showsKey) {
      setStartBar(bar);
      return;
    }
    if (bar < 0 || bar >= _music.bars) {
      throw RangeError.range(bar, 0, _music.bars - 1, 'bar');
    }
    final leaving = _leavingNow();
    _update(
      () {
        _music = _music.copyWith(startBar: bar);
        _from = bar;
        // The same loop again, from its top: not "what already plays".
        _next.again = true;
      },
      restart: true,
      atBarLine: true,
      from: _From.asSet,
    );
    if (_handingOver || _handOverWanted) _leave(leaving, toBar: true);
  }

  /// The bar still heard while the progression waits for its bar line to
  /// go to another one (see [goToBar]) or to carry on in another style
  /// (see [setStyle]); null otherwise. It moves on with the old loop when
  /// the wait crosses a bar line of its own (a change asked for late in a
  /// bar waits for the bar line after the next).
  int? get leavingBar {
    final leaving = _leaving;
    if (leaving == null || !_playing) return null;
    if (!_handOverWanted && waitLeft == null) return null;
    final bar = _clock.barLength.inMicroseconds;
    final crossed = bar <= 0
        ? 0
        : (leaving.into + leaving.clock.elapsed).inMicroseconds ~/ bar;
    return (leaving.bar + crossed) % _music.bars;
  }

  /// The half of [leavingBar] heard (see [half]); 0 when nothing waits.
  int get leavingHalf {
    final leaving = _leaving, bar = leavingBar;
    final length = _clock.barLength.inMicroseconds;
    if (leaving == null || bar == null || length <= 0) return 0;
    final into = (leaving.into + leaving.clock.elapsed).inMicroseconds % length;
    return _halfOf(bar, Duration(microseconds: into));
  }

  /// The half of the bar heard: of [leavingBar] while the progression waits
  /// to go to another bar, of [step] otherwise.
  int get heardHalf => leavingBar == null ? _half : leavingHalf;

  /// Whether the bar coming in after [leavingBar] is one the player went
  /// to (see [goToBar]), to be shown as such; not for a new style, which
  /// carries on to the bar that follows.
  bool get goingToBar => _goingToBar && leavingBar != null;
  var _goingToBar = false;

  /// The bar heard when the wait began, how far into it, and the time since.
  ({int bar, Duration into, Stopwatch clock})? _leaving;
  Timer? _landTimer;

  /// Shows the old loop's bar going by while the wait lasts.
  Timer? _crossTimer;

  /// Where the progression is heard now, for [_leave]: the wait under way
  /// keeps its own (a second change while the first waits).
  ({int bar, Duration into, Stopwatch clock}) _leavingNow() {
    final under = _leaving;
    if (under != null && leavingBar != null) return under;
    final at = _patterned ? _loopClock.position : null;
    final bar = _clock.barLength.inMicroseconds;
    return (
      // Read from the loop as it is heard, as the bar timer does.
      bar: at == null || bar <= 0
          ? step
          : (at.inMicroseconds ~/ bar + _from) % _music.bars,
      into: at == null || bar <= 0
          ? Duration.zero
          : Duration(microseconds: at.inMicroseconds % bar),
      clock: wall.clock.stopwatch()..start(),
    );
  }

  void _leave(
    ({int bar, Duration into, Stopwatch clock}) leaving, {
    required bool toBar,
  }) {
    _leaving = leaving;
    _goingToBar = toBar;
    _crossTimer?.cancel();
    final bar = _clock.barLength;
    if (bar > Duration.zero) {
      final into =
          (leaving.into + leaving.clock.elapsed).inMicroseconds %
          bar.inMicroseconds;
      // At each bar line of the old loop, and at the change of chord in
      // the middle of its bars of two.
      final change = (bar * _changeShare).inMicroseconds;
      void cross(int into) {
        final next = into < change ? change : bar.inMicroseconds;
        _crossTimer = Timer(Duration(microseconds: next - into), () {
          if (_disposed || leavingBar == null) return;
          _notify();
          cross(next == change ? change : 0);
        });
      }

      cross(into);
    }
    _notify();
  }

  /// The chord heard now: as [currentChord], but while the progression
  /// waits to go to another bar, the chord of the bar still playing
  /// ([leavingBar]); [currentChord] is then the one coming.
  DroneChord? get heardChord {
    final leaving = leavingBar;
    return leaving == null
        ? currentChord
        : _music.chordAt(leaving, held: !usesPiano, half: leavingHalf);
  }

  /// The letter the root of [heardChord] is spelled with.
  int get heardRootLetter {
    final leaving = leavingBar;
    return leaving == null
        ? rootLetter
        : _music.letterAt(leaving, half: leavingHalf);
  }

  /// The root of [heardChord].
  int get heardRoot => heardChord?.root ?? _music.pitchClass;

  /// The other notes of [heardChord].
  Set<int> get heardTones {
    final c = heardChord;
    if (c == null) return const {};
    return {for (final s in c.quality.semitones) (c.root + s) % 12};
  }

  double get a4 => _a4;

  /// The chord sounding (or that would sound), or null for the note alone.
  DroneChord? get currentChord => _chordAt(_step, _half);

  /// The Roman numerals of the progression by the pitch class of the root
  /// they stand on (see HarmonyMusic.degreeLabels). The notes they stand on
  /// are lit on the circle; the numerals themselves are in the hub and the
  /// key sheet.
  Map<int, String> get degreeLabels => _music.degreeLabels;

  /// What sounds at [step], counted from the bar the loop starts from; as
  /// the held tone plays it when the piano does not play.
  DroneChord? _chordAt(int step, [int half = 0]) => _music.chordAt(
    _music.showsKey ? _bar(step) : 0,
    held: !usesPiano,
    half: half,
  );

  /// The letter (0 = C … 6 = B) the key is written with (see
  /// HarmonyMusic.keyLetter).
  int get keyLetter => _music.keyLetter;

  /// The letter of the chord root at [step], counted from the bar the loop
  /// starts from (see HarmonyMusic.barLetter).
  int letterAt(int step, [int half = 0]) =>
      _music.letterAt(_music.showsKey ? _bar(step) : 0, half: half);

  /// The letter of the root sounding now.
  int get rootLetter => letterAt(_step, _half);

  /// The black keys that may be written either way, C♯/D♭ and F♯/G♭.
  static const respellable = HarmonyMusic.respellable;

  /// True when [pitchClass] is written with a flat (D♭, G♭).
  bool spelledFlat(int pitchClass) => _music.spelledFlat(pitchClass);

  /// Writes [pitchClass] the other way, C♯ as D♭ and back, if it can be.
  void toggleSpelling(int pitchClass) {
    _music = _music.respelled(pitchClass);
    _notify();
  }

  /// Whether the circle shows the key: with a progression selected, the
  /// note chosen is its key, playing or not.
  bool get showsKey => _music.showsKey;

  /// The key is minor (see [Giro.minor]).
  bool get keyIsMinor => _music.keyIsMinor;

  /// The seven notes of the key (see HarmonyMusic.keyNotes).
  Set<int> get keyNotes => _music.keyNotes;

  /// The letter [pitchClass] is written with in the key (see
  /// HarmonyMusic.keyLetterOf).
  int? keyLetterOf(int pitchClass) => _music.keyLetterOf(pitchClass);

  /// The letter [pitchClass] is written with on the circle now, by the key
  /// and the chord heard (see HarmonyMusic.circleLetter).
  int circleLetterOf(int pitchClass) => _music.circleLetter(
    pitchClass,
    heard: isPlaying ? heardChord : null,
    heardLetter: heardRootLetter,
  );

  /// Whether [pitchClass] may be written the other way now (see
  /// HarmonyMusic.canRespell).
  bool canRespell(int pitchClass) => _music.canRespell(pitchClass);

  /// The letter [pitchClass] would be written with the other way (see
  /// HarmonyMusic.respellingLetter).
  int respellingLetter(int pitchClass) => _music.respellingLetter(pitchClass);

  /// The root sounding now: the note, or the root of the current chord.
  int get rootPitchClass => currentChord?.root ?? _music.pitchClass;

  /// Frequency of the root sounding, in Hz.
  double get frequency => Note(rootPitchClass, rootOctave).frequency(a4: _a4);

  /// The pitch classes of the other notes of the chord sounding.
  Set<int> get chordTones {
    final c = currentChord;
    if (c == null) return const {};
    return {for (final s in c.quality.semitones) (c.root + s) % 12};
  }

  /// Frequencies currently sounding: the root, then the rest of the chord.
  List<double> get frequencies => _frequenciesOf(currentChord);

  List<double> _frequenciesOf(DroneChord? c) =>
      _music.frequenciesOf(c, a4: _a4);

  /// The root a little louder than the notes above it.
  static List<double> _gainsFor(int voices) => [
    for (var i = 0; i < voices; i++) i == 0 ? 1.0 : 0.7,
  ];

  @override
  Future<void> start() {
    _generation++;
    _playing = true;
    _audioFailed = false;
    _step = 0;
    _half = 0;
    _from = _music.startBar;
    _next.fromTheTop = true;
    _endHandOver();
    // The chords move on once the first one is heard (see [_soundStarts]).
    _soundStarted = false;
    _waitShown = _slow = false;
    _slowTimer?.cancel();
    _slowTimer = Timer(waitShownAfter, () {
      _waitShown = true;
      _notify();
      _slowTimer = Timer(slowStart - waitShownAfter, () {
        _slow = true;
        _notify();
      });
    });
    _notify();
    _prepareProgression();
    return _sync();
  }

  /// Applies [changes] (settings of this controller, and of the metronome
  /// it follows) all at once, as a song does: the piano gets one loop ready,
  /// for all of them, instead of one for each setting in turn. Playing, the
  /// change is made as one (see [_update]): a new song comes in on the bar
  /// line, the old one dying away under it.
  void applyAll(VoidCallback changes) {
    final wasPlaying = _playing;
    _batching++;
    try {
      changes();
    } finally {
      _batching--;
    }
    if (_batching > 0 || !wasPlaying || !_playing || _disposed) return;
    if (!_changed) return;
    _changed = false;
    // Changes made together are a new tune: a song, an action.
    _apply(restart: _restartWanted, from: _From.startBar);
  }

  /// How many [applyAll] are under way: each setting waits for the others.
  var _batching = 0;

  /// Whether a setting changed during [applyAll], and whether one of them
  /// starts a progression again from its first chord.
  var _changed = false;
  var _restartWanted = false;

  /// True when the next piano loop comes in on a bar line, the one playing
  /// let down under it (see PianoOutput.beginHandOver): a new song,
  /// progression, style or key, as a band changes them.
  bool get _handOverWanted => _next.handOver;

  /// True from such a change until the new loop is scheduled: the time to
  /// its bar line then counts down on [_handOverClock].
  var _handingOver = false;
  final _handOverClock = Stopwatch();
  Duration _handOverWait = Duration.zero;

  /// Forgets a hand-over asked for or under way (see [_handOver]): the
  /// sound stopped, failed, started again or became the continuous tone,
  /// none of which comes in on the bar line. The piano's own loop, if any,
  /// is let go by whoever stops it.
  void _endHandOver() {
    _next.endHandOver();
    _handingOver = false;
    _handOverClock.stop();
  }

  /// True while a sound change waits for the end of the current event, so
  /// that the settings changed together in it make one change.
  var _syncSoon = false;

  /// The first sound since [start] is on its way out: a held progression
  /// counts its bars from now (the piano counts its own, see [_playPiano]).
  void _soundStarts() {
    if (_soundStarted) return;
    _soundStarted = true;
    _slowTimer?.cancel();
    if (!_patterned) _scheduleBar();
    _notify();
  }

  @override
  Future<void> stop() {
    _generation++;
    _playing = false;
    _next.again = false;
    final tone = _continuousAtBar;
    _continuousAtBar = null;
    if (tone != null) _continuous = tone;
    _landTimer?.cancel();
    _crossTimer?.cancel();
    _endHandOver();
    _slowTimer?.cancel();
    _barTimer?.cancel();
    _loopClock.stop();
    _notify();
    return _sync();
  }

  Future<void> toggle() => _playing ? stop() : start();

  /// How long until the piano comes in, when it waits for the metronome's
  /// next bar line, or null when it does not wait (or is not playing).
  Duration? get waitLeft {
    if (!_playing) return null;
    if (_handingOver) {
      final left = _handOverWait - _handOverClock.elapsed;
      return left > Duration.zero ? left : null;
    }
    return _loopClock.waitLeft;
  }

  /// What a note key does: plays [pitchClass], switches to it if another
  /// note is playing, or stops it if it is the one already playing.
  Future<void> tapNote(int pitchClass) {
    if (_playing && _music.pitchClass == pitchClass) return stop();
    setPitchClass(pitchClass);
    return _playing ? Future.value() : start();
  }

  void setPitchClass(int pitchClass) {
    if (pitchClass == _music.pitchClass) return;
    _update(
      () => _music = _music.copyWith(pitchClass: pitchClass),
      restart: true,
      onTheBeat: _keepsTheBeat,
      // A progression's key: a new tune, on the bar line.
      atBarLine: _music.showsKey,
    );
  }

  void setVoicing(DroneVoicing voicing) {
    if (voicing == _music.voicing) return;
    _update(
      () => _music = _music.copyWith(
        voicing: voicing,
        chordVoicing: voicing == DroneVoicing.progression ? null : voicing,
      ),
      restart: true,
      atBarLine: true,
    );
  }

  void setChord(ChordQuality chord) {
    if (chord == _music.chord) return;
    _update(
      () => _music = _music.copyWith(chord: chord),
      onTheBeat: _keepsTheBeat,
    );
  }

  void setProgression(Progression progression) {
    if (progression == _music.progression) return;
    _update(
      () {
        _music = _music.withProgression(progression);
        _from = 0;
      },
      restart: true,
      atBarLine: _music.showsKey,
    );
  }

  /// Plays [giro] in the place of the progression's own, from its first
  /// bar: for tests of giri no menu entry has, such as bars of one and of
  /// two chords mixed (the shape a personal giro of 1.9 can take).
  @visibleForTesting
  void debugPlayGiro(Giro giro) => _update(
    () {
      _music = _music.withGiro(giro);
      _from = 0;
    },
    restart: true,
    atBarLine: _music.showsKey,
  );

  /// A new style. While a progression plays, it comes in on the next bar
  /// line, on the bar that follows: the progression goes on where it was
  /// (the blues on its seventh bar), not from the top. The bar chosen to
  /// start from ([startBar]) stays.
  void setStyle(DroneStyle style) {
    if (style == _style) return;
    // The held tone plays on: the piano's style waits for it to come back.
    if (_continuous && _playing) {
      _style = style;
      _notify();
      return;
    }
    final keep =
        _playing &&
        _music.showsKey &&
        _patterned &&
        _soundStarted &&
        _batching == 0;
    final heard = _leavingNow();
    final toBar = goingToBar;
    _update(
      () => _style = style,
      restart: true,
      atBarLine: true,
      // The progression carries on, from the bar the new loop comes in
      // on (see [_From.barLine]).
      from: keep ? _From.barLine : _From.startBar,
    );
    if (keep && (_handingOver || _handOverWanted)) _leave(heard, toBar: toBar);
  }

  void setReferencePitch(double a4) {
    if (a4 == _a4) return;
    _update(() => _a4 = a4, carryOn: true);
  }

  /// Applies [change]; with [restart], a progression starts again from its
  /// first chord. With [carryOn] the piano carries on from where it is; with
  /// [onTheBeat] too, but the new chord comes in on its next beat. With
  /// [atBarLine], while the piano plays, the new loop comes in on the next
  /// bar line (at least a beat away), the old one let down under it
  /// meanwhile, with the beats to go counted (see [beatsLeft]). [from] says
  /// which bar a restart comes in on (see [_From]).
  void _update(
    VoidCallback change, {
    bool restart = false,
    bool carryOn = false,
    bool onTheBeat = false,
    bool atBarLine = false,
    _From from = _From.startBar,
  }) {
    // Any other change brings in the tone or the piano chosen at once.
    final tone = _continuousAtBar;
    _continuousAtBar = null;
    if (tone != null) _continuous = tone;
    _leaving = null;
    _goingToBar = false;
    _crossTimer?.cancel();
    change();
    if (restart) {
      _step = 0;
      _half = 0;
    }
    // Started again: from the bar chosen, unless the music carries on.
    if (restart && from == _From.startBar) _from = _music.startBar;
    if (atBarLine && _playing && _patterned && _soundStarted) {
      _next.handOver = true;
    } else if (onTheBeat) {
      _next.onTheBeat = true;
    }
    if (!carryOn && !onTheBeat) _next.fromTheTop = true;
    _notify();
    if (!_playing) {
      _prepareAgain();
      return;
    }
    if (_batching > 0) {
      _changed = true;
      _restartWanted |= restart;
      return;
    }
    _apply(restart: restart, from: from);
  }

  /// Brings the sound in line with a change made while playing.
  void _apply({required bool restart, required _From from}) {
    _restartWanted = false;
    if (_handOverWanted && _patterned) {
      _handOver(from);
      return;
    }
    _prepareProgression();
    if (restart) _scheduleBar();
    _sync();
  }

  /// A change that comes in on the bar line: the old loop is let down by
  /// it, the chords stay on the first one of the new, and the new loop is
  /// mixed once the event that made the change is over, so that the
  /// settings changed together (a song, an action) make one loop.
  void _handOver(_From from) {
    _barTimer?.cancel();
    _step = 0;
    _half = 0;
    _next.patient = true;
    // The same progression carried on (a new style, another bar of it):
    // the old loop plays on at its level to the bar line, as a band
    // changes feel; a new tune (key, progression, song) lets it down.
    final letDown = from == _From.startBar;
    if (_handingOver) {
      // A new tune while the same music waits to be carried on: let down
      // after all, by the same bar line.
      if (letDown) _piano?.letDownHandOver();
    } else {
      final clock = _clock;
      final beat = clock.barLength ~/ clock.signature.beats;
      final at = _loopClock.position;
      final wait = _piano?.beginHandOver(lead: beat, letDown: letDown);
      if (wait != null && from == _From.barLine && at != null) {
        // The bar the old loop would be on when the new one comes in: the
        // new loop starts from it.
        final bars =
            ((at + wait).inMicroseconds / clock.barLength.inMicroseconds)
                .round();
        _from = (bars + _from) % _music.bars;
      }
      if (wait != null) {
        _handingOver = true;
        _handOverWait = wait;
        _handOverClock
          ..reset()
          ..start();
      } else {
        // Nothing heard yet to hand over from: it simply starts.
        _next.handOver = false;
      }
    }
    _notify();
    if (_syncSoon) return;
    _syncSoon = true;
    scheduleMicrotask(() {
      _syncSoon = false;
      if (_playing && !_disposed) _sync();
    });
  }

  /// The beats (pulses of the bar) until a waiting sound comes in, for the
  /// countdown in the middle of the dial; null when nothing waits.
  int? get beatsLeft {
    final left = waitLeft;
    if (left == null) return null;
    final pulse = _clock.barLength.inMicroseconds / _clock.signature.beats;
    return math.max(1, (left.inMicroseconds / pulse).ceil());
  }

  /// Gets every chord of the progression ready, so each change of chord
  /// sounds on time.
  void _prepareProgression() {
    if (!_music.showsKey || _patterned) return;
    final chords = [
      for (var i = 0; i < _music.bars; i++) ...[
        _frequenciesOf(_chordAt(i)),
        if (_music.splits(_bar(i))) _frequenciesOf(_chordAt(i, 1)),
      ],
    ];
    _output
        .prepare([for (final f in chords) (f, _gainsFor(f.length))])
        .catchError((Object error) {
          debugPrint('Drone could not prepare the progression: $error');
        });
  }

  /// Gets the piano ready, while nothing plays, for what a touch would play
  /// now: the first chord then starts sooner.
  void preparePiano() {
    _readyWanted = true;
    _readyAgain?.cancel();
    final piano = _piano;
    if (piano == null || !usesPiano || _playing) return;
    final chords = _music.pianoChords;
    final secondHalves = _music.pianoSecondHalves;
    final walking =
        _style == DroneStyle.walking && _music.voicing != DroneVoicing.root;
    final signature = _clock.signature;
    // The piano, and its loop mixed, for the touch that may come now (which
    // then waits for this loop rather than mixing its own); the double bass
    // only for the walking bass (see [prepareBass]).
    Future.wait([
      piano.prepare([...chords, ...secondHalves.nonNulls], bass: walking),
      piano.prerender(
        chords: chords,
        secondHalves: secondHalves,
        style: _pianoStyle,
        bpm: _clock.soundingBpm * signature.pulsesPerBeat,
        signature: signature,
        a4: _a4,
        phase: _phase,
      ),
    ]).catchError((Object error) {
      debugPrint('Drone could not prepare the piano: $error');
      return const <void>[];
    });
  }

  /// After a change made while nothing plays, gets the piano ready again
  /// for the new settings, if it was asked to be ready (see [preparePiano]);
  /// once the changes stop, so that trying chords does not mix every one.
  void _prepareAgain() {
    if (!_readyWanted || _disposed) return;
    _readyAgain?.cancel();
    _readyAgain = Timer(const Duration(milliseconds: 400), preparePiano);
  }

  /// How the piano plays the loop: a note on its own is kept sounding,
  /// whatever the style.
  PianoStyle get _pianoStyle =>
      _music.voicing == DroneVoicing.root ? PianoStyle.drone : _style.piano;

  /// Gets the double bass of the walking bass ready (a few megabytes, read
  /// the first time only), as the list of songs opens: a walked song then
  /// starts without waiting for it, playing or not.
  void prepareBass() {
    final piano = _piano;
    if (piano == null || !usesPiano) return;
    piano
        .prepare([
          ..._music.pianoChords,
          ..._music.pianoSecondHalves.nonNulls,
        ], bass: true)
        .catchError((Object error) {
          debugPrint('Drone could not prepare the double bass: $error');
        });
  }

  /// Moves to the next chord at the next bar line.
  ///
  /// Held as one tone, the bar line is the metronome's "one" when it is
  /// counting, otherwise a bar of its tempo from now. On the piano, it is
  /// the loop's own: its first chord sounds on a bar line of the metronome
  /// (when it plays), and one chord follows each bar from there.
  void _scheduleBar() {
    _barTimer?.cancel();
    if (!_playing || !_music.showsKey) return;
    // Not yet heard: the first chord stays until it is.
    if (!_soundStarted) return;
    final bar = _clock.barLength;
    // In a bar of two chords (RF-ARM-21), the second comes in here.
    final change = bar * _changeShare;
    Duration wait;
    if (_patterned) {
      // The piano reads the half from its clock: nothing left from the held
      // tone (see the timer below).
      _halfNext = false;
      final at = _loopClock.position;
      if (at == null) {
        // Still waiting to come in: the first chord is up on the screen.
        final left = _loopClock.waitLeft ?? Duration.zero;
        wait = left + (_music.splits(_bar(_step)) ? change : bar);
        // Going to another bar: the bar heard till now goes out of the
        // screen when the new one comes in (see [leavingBar]).
        if (_leaving != null) {
          _landTimer?.cancel();
          _landTimer = Timer(left, () {
            if (!_disposed) _notify();
          });
        }
      } else {
        // The next bar line, or the change of chord before it, a little
        // ahead of now: what is that close counts as passed (see
        // [_placeAt]).
        final length = bar.inMicroseconds;
        final ahead = (at + _early).inMicroseconds;
        final into = ahead % length;
        final steps = _music.bars;
        final next =
            _music.splits(_bar((ahead ~/ length) % steps)) &&
                into < change.inMicroseconds
            ? change.inMicroseconds
            : length;
        wait = Duration(microseconds: ahead - into + next) - at;
      }
    } else {
      final phase = _clock.barPhase;
      final splits = _music.splits(_bar(_step));
      // Without the metronome the bar lines are this timer's own: a bar
      // from the last one.
      final into = phase == null
          ? (_half == 1 ? change : Duration.zero)
          : bar * phase;
      _halfNext = splits && _half == 0 && into < change;
      wait = (_halfNext ? change : bar) - into;
      // Just before a bar line, or the change of chord, wait for the next
      // one rather than cut short the chord that has only just started.
      if (wait < const Duration(milliseconds: 150)) {
        if (_halfNext) {
          _halfNext = false;
          wait += bar - change;
        } else {
          wait += splits ? change : bar;
          _halfNext = splits;
        }
      }
    }
    _barTimer = Timer(wait, () {
      if (!_playing || _disposed) return;
      // On the piano, the bar the loop is in as it is heard, read from its
      // clock rather than counted: a timer late by more than a bar (a page
      // in the background, a phone held up), or a bar line skipped because
      // a change of tempo landed just before it, does not leave the chords
      // shown behind the sound. A timer a little early still counts as on
      // its bar line.
      final at = _patterned ? _loopClock.position : null;
      if (at != null) {
        _placeAt(at + _early);
      } else if (_halfNext) {
        _half = 1;
      } else {
        _step = (_step + 1) % _music.bars;
        _half = 0;
      }
      // The tone or the piano chosen meanwhile takes over here, on from
      // this bar: on its bar line, not at a change of chord inside it.
      final tone = _continuousAtBar;
      if (tone != null && _half == 0) {
        final from = step;
        _update(
          () {
            _continuous = tone;
            _from = from;
            // The piano is not heard until its loop comes in.
            if (!tone) _soundStarted = false;
          },
          restart: true,
          from: _From.asSet,
        );
        return;
      }
      _notify();
      if (!_patterned) _sync();
      _scheduleBar();
    });
  }

  /// How early a bar timer may fire and still count as on its bar line.
  static const _early = Duration(milliseconds: 40);

  /// Puts [step] and [half] where the loop is at [at], read from its clock.
  void _placeAt(Duration at) {
    final length = _clock.barLength.inMicroseconds;
    if (length <= 0) return;
    // Rounded down: a loop carried on from its top is heard [latency] late,
    // so it starts a little before 0, in the last bar (see SoundClock.heard).
    _step = (at.inMicroseconds / length).floor() % _music.bars;
    _half = _halfOf(
      _bar(_step),
      Duration(microseconds: at.inMicroseconds % length),
    );
  }

  /// The metronome changed its tempo, its time signature: the
  /// piano follows, carrying on from where it was for a change of tempo,
  /// from the top of the bar for another time signature.
  void _onClockChanged() {
    final bpm = _clock.soundingBpm, signature = _clock.signature;
    final changed = bpm != _lastBpm || signature != _lastSignature;
    if (signature != _lastSignature) _next.fromTheTop = true;
    _lastBpm = bpm;
    _lastSignature = signature;
    if (!changed || !_playing || !_patterned || _disposed || _batching > 0) {
      return;
    }
    _sync();
  }

  /// The bar of the piano's chords (HarmonyMusic.pianoChords) its loop
  /// starts from (RF-ARM-20).
  int get _phase => _music.showsKey ? _from : 0;

  /// Brings the sound in line with [isPlaying] and the current settings.
  ///
  /// Starts and retunes run one after the other, each reading the state
  /// when its turn comes, so two quick changes never mix their voices; the
  /// first one starts at once, so sound begins without delay. Stopping
  /// happens at once too, and a start still under way stops again as soon
  /// as it is done, so a stop pressed while the audio engine is starting
  /// really silences it. Never throws: a failure shows in [audioFailed].
  ///
  /// Changes made while one is under way are applied all at once when it is
  /// done, as the metronome does: holding + renders the piano only as often
  /// as it can, always with the latest tempo, instead of catching up with
  /// every step in turn.
  Future<void> _sync() {
    if (!_playing || _disposed) return _silence();
    return _requests.run();
  }

  /// What the piano's loop is mixed from: two loops with the same are the
  /// same sound.
  String _loopKey(
    List<PianoChord> chords,
    List<PianoChord?> secondHalves,
    int bpm,
    TimeSignature signature,
  ) =>
      '$chords $secondHalves $_phase ${_pianoStyle.name} $bpm ${signature.numerator}/'
      '${signature.denominator} ${signature.groups} $_a4';

  /// The loop the piano plays now (see [_loopKey]), or null when it plays
  /// nothing, or something being replaced.
  String? _sounding;

  Future<void> _play() async {
    if (!_playing || _disposed) return;
    // The start or stop this run answers: what it ends with belongs to it,
    // not to one pressed since (a stop, or a stop and a start again).
    final generation = _generation;
    try {
      if (_patterned) {
        await _playPiano(generation);
      } else {
        // Not awaited when there is no piano: sound starts without delay.
        // The tone does not wait for a bar line: no hand-over to show.
        _endHandOver();
        final piano = _piano;
        if (piano != null) await piano.stop();
        final f = frequencies;
        _sounding = null;
        _toneSounding = true;
        try {
          await _output.play(f, _gainsFor(f.length), _fullVolume);
        } on LoopNotWanted {
          // Stopped while the tone was built: nothing started, and the
          // start that came since (if any) plays its own.
          return;
        }
        if (_playing && !_disposed && generation == _generation) {
          _soundStarts();
        }
      }
    } catch (error) {
      debugPrint('Drone could not start: $error');
      // Overtaken (a stop, or a stop and a start, came since): the failure
      // is not the new session's, which makes its own sound and shows its
      // own failure, if any.
      if (generation == _generation) {
        _playing = false;
        _audioFailed = true;
        _endHandOver();
        _slowTimer?.cancel();
        _barTimer?.cancel();
        _notify();
      }
    }
    // Stopped (or failed) while starting: voices that only started now
    // must not keep sounding unseen.
    if (!_playing || _disposed) await _silence();
  }

  /// Starts (or replaces) the piano's loop, and lines the chord shown up
  /// with it.
  Future<void> _playPiano(int generation) async {
    // Coming from the sustained tone: it must not go on under the piano,
    // but holds until the piano comes in (mixed, and on its bar line).
    final tone = _toneSounding;
    _toneSounding = false;
    final (:handOver, :fromTheTop, :onTheBeat, :patient, :again) = _next.take();
    final chords = _music.pianoChords;
    final secondHalves = _music.pianoSecondHalves;
    final bpm = _lastBpm = _clock.soundingBpm;
    final signature = _lastSignature = _clock.signature;
    // What the change asks for is what already plays (changed and changed
    // back, or set to what it was): the loop goes on, not mixed again.
    final wanted = _loopKey(chords, secondHalves, bpm, signature);
    if (wanted == _sounding && !(fromTheTop && !handOver) && !again) {
      if (handOver) {
        _piano!.cancelHandOver();
        _handingOver = false;
        _handOverClock.stop();
        // The chords shown go back to the one the loop is on.
        final at = _loopClock.position;
        if (_music.showsKey && at != null) _placeAt(at);
        _scheduleBar();
      }
      _notify();
      return;
    }
    _sounding = null;
    _playGeneration = _generation;
    final LoopStart started;
    try {
      started = await _piano!.play(
        chords: chords,
        secondHalves: secondHalves,
        style: _pianoStyle,
        // The piano counts pulses, like the clicks: three a beat in 6/8.
        bpm: bpm * signature.pulsesPerBeat,
        signature: signature,
        a4: _a4,
        phase: _phase,
        volume: _fullVolume,
        fromTheTop: fromTheTop,
        onTheBeat: onTheBeat,
        patient: patient,
        handOver: handOver,
      );
    } on LoopNotWanted {
      // Stopped, or stopped and started again, while it was mixed: nothing
      // sounds for it; the start that came since (if any) plays its own.
      if (tone) await _output.stop();
      return;
    } catch (_) {
      if (tone) await _output.stop();
      rethrow;
    }
    if (tone) {
      if (started.delay > Duration.zero) {
        Timer(started.delay, () {
          if (!_toneSounding) _output.stop();
        });
      } else {
        await _output.stop();
      }
    }
    _sounding = wanted;
    // Scheduled: from now on the wait is the loop's own (see [waitLeft]).
    if (handOver) {
      _handingOver = false;
      _handOverClock.stop();
    }
    if (!_playing || _disposed || generation != _generation) return;
    // Lined up with the sound as it is heard, as the metronome does.
    _loopClock.heard(started, latency: _outputLatency(), fresh: fromTheTop);
    _soundStarted = true;
    _slowTimer?.cancel();
    if (_music.showsKey) {
      // Waiting for the metronome, the first chord is still to come.
      if (started.delay > Duration.zero) {
        _step = 0;
        _half = 0;
      } else {
        _placeAt(_loopClock.startedAt);
      }
      _notify();
      _scheduleBar();
    } else {
      // Whoever shows the countdown (see [waitLeft]) hears of it now: the wait
      // is only known once the piano is scheduled.
      _notify();
    }
  }

  Future<void> _silence() async {
    _sounding = null;
    try {
      _toneSounding = false;
      // The piano first, before anything is awaited: it lets go of what
      // plays now, never of a loop a start pressed meanwhile brings in.
      final piano = _piano?.stop();
      await _output.stop();
      await piano;
    } catch (error) {
      debugPrint('Drone could not stop: $error');
    }
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _playing = false;
    _slowTimer?.cancel();
    _barTimer?.cancel();
    _landTimer?.cancel();
    _crossTimer?.cancel();
    _readyAgain?.cancel();
    _clock.removeListener(_onClockChanged);
    _sync();
    super.dispose();
  }
}

/// Which bar a change that starts the progression again comes in on.
enum _From {
  /// The bar the progression is set to start from: a new tune (a key, a
  /// progression, a song), and the old loop is let down under the new.
  startBar,

  /// The bar the old loop would be on when the new one comes in: a new
  /// style, the same progression carried on. A change already waiting for
  /// its bar line keeps the bar it was to come in on.
  barLine,

  /// The bar the change itself set: another bar of the progression, the
  /// held tone handing over on a bar.
  asSet,
}

/// How the next piano loop comes in: what the changes made since the last
/// one was asked for want, gathered in one place and taken all together
/// when that loop is asked for (see [DroneController._playPiano]).
class _NextLoop {
  /// From its first chord, because what it plays has changed; false when
  /// only the tempo did, and it carries on from where it was.
  var fromTheTop = true;

  /// Carrying on, on the next beat: a new note or chord, struck as the old
  /// one would have been.
  var onTheBeat = false;

  /// On a bar line, the one playing let down under it (see
  /// PianoOutput.beginHandOver).
  var handOver = false;

  /// Awaited by the player (a hand-over): in a page it is mixed a slice at
  /// a time.
  var patient = false;

  /// Even if it is the one playing (another bar of it, see
  /// [DroneController.goToBar]).
  var again = false;

  /// Nothing waits for a bar line any more.
  void endHandOver() {
    handOver = false;
    patient = false;
  }

  /// What the next loop wants, as a hand-over overrides it; then a fresh
  /// start for the one after.
  ({bool handOver, bool fromTheTop, bool onTheBeat, bool patient, bool again})
  take() {
    final wanted = (
      handOver: handOver,
      fromTheTop: fromTheTop || handOver,
      onTheBeat: onTheBeat && !handOver,
      patient: patient,
      again: again,
    );
    fromTheTop = onTheBeat = handOver = patient = again = false;
    return wanted;
  }
}
