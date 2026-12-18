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

export '../metronome/bar_clock.dart';

/// What the drone plays on its note: the note alone, a chord built on it,
/// or a progression in its key.
enum DroneVoicing { root, chord, progression }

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

/// A chord as the drone plays it.
typedef DroneChord = ({int root, ChordQuality quality});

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
    this.prefetchBass = false,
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

  /// Whether getting the piano ready (see [preparePiano]) also gets the
  /// double bass ready, whatever the style, once the piano is: then the
  /// walking bass, chosen later, starts at once.
  final bool prefetchBass;
  final BarClock _clock;

  /// How long after the engine plays a sound it is heard (see
  /// AudioRoute.outputLatency): the chord on screen changes that much
  /// later, with the sound.
  final Duration Function() _outputLatency;

  static Duration _noLatency() => Duration.zero;

  /// The one octave the root is played in (scientific numbering: A3 is
  /// 220 Hz, C3 131 Hz): low enough to sit with a bass or a cello, high
  /// enough for a guitar, a voice or a wind, and above what a phone speaker
  /// can hardly play (about 120 Hz).
  static const rootOctave = 3;

  /// How loud it all is, the phone's volume buttons aside.
  static const _fullVolume = 0.8;

  bool _playing = false;
  bool _audioFailed = false;
  Note _note = const Note(9, rootOctave);
  DroneVoicing _voicing = DroneVoicing.root;

  /// The last of [DroneVoicing.root] and [DroneVoicing.chord] chosen, to
  /// come back to from a progression.
  DroneVoicing _chordVoicing = DroneVoicing.root;
  ChordQuality _chord = ChordQuality.major;
  Progression _progression = Progression.values.first;
  DroneStyle _style = DroneStyle.beat;
  int _step = 0;

  /// The bar of the progression the loop starts from, 0 for the first (see
  /// [startBar]).
  int _startBar = 0;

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

  /// True when the next piano loop must start from its first chord, because
  /// what it plays has changed; false when only the tempo did, and it
  /// carries on from where it was.
  var _fromTheTop = true;

  /// True when the next piano loop, carrying on, must come in on the next
  /// beat: a new note or chord, struck as the old one would have been.
  var _onTheBeat = false;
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
  Note get note => _note;

  /// The octave the root is played in: always [rootOctave].
  int get octave => rootOctave;

  DroneVoicing get voicing => _voicing;

  /// What the chord menu holds: the note alone or a chord, the last chosen
  /// of the two, also while a progression is selected.
  DroneVoicing get chordVoicing => _chordVoicing;
  ChordQuality get chord => _chord;
  Progression get progression => _progression;

  DroneStyle get style => _style;

  /// What the player chose, to keep for the next launch.
  DroneSetup get setup => (
    pitchClass: _note.pitchClass,
    voicing: _voicing,
    chordVoicing: _chordVoicing,
    chord: _chord,
    progression: _progression,
    style: _style,
    continuous: continuous,
    flats: Set.unmodifiable(_flats),
  );

  /// Comes back to [setup], as kept at the last launch; only while nothing
  /// plays, as the app opens.
  void restore(DroneSetup setup) {
    if (_playing) return;
    _note = Note(setup.pitchClass % 12, rootOctave);
    _voicing = setup.voicing;
    _chordVoicing = setup.chordVoicing == DroneVoicing.progression
        ? DroneVoicing.chord
        : setup.chordVoicing;
    _chord = setup.chord;
    _progression = setup.progression;
    _style = setup.style;
    _continuous = setup.continuous;
    _flats
      ..clear()
      ..addAll(setup.flats.where(respellable.contains));
    _step = 0;
    _startBar = _from = 0;
    _fromTheTop = true;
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
      _voicing == DroneVoicing.chord && _style != DroneStyle.held;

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
        _voicing == DroneVoicing.progression &&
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
  int get step => _voicing == DroneVoicing.progression
      ? (_step + _from) % _progression.steps.length
      : _step;

  /// The bar a progression starts from, 0 for the first (RF-ARM-20): the
  /// loop plays from it to the end and round again, as a musician who
  /// starts a blues from its second line. Back to the first bar with
  /// another progression.
  int get startBar => _startBar;

  /// The progression's chords as the loop plays them, from [startBar].
  List<ProgressionStep> get _steps {
    final steps = _progression.steps;
    if (_from == 0) return steps;
    return [...steps.sublist(_from), ...steps.sublist(0, _from)];
  }

  /// The chord of [bar] of the progression as written (0 for the first),
  /// in the key touched, as it sounds (see [currentChord]).
  DroneChord barChord(int bar) => (
    root: (_note.pitchClass + _progression.steps[bar].offset) % 12,
    quality: _heldTone(_progression.steps[bar].quality),
  );

  /// The letter (0 = C … 6 = B) [bar] of the progression is spelled with.
  int barLetter(int bar) => (keyLetter + _progression.steps[bar].degree) % 7;

  /// Starts the progression from [bar] (0 for the first). While it plays,
  /// the loop goes there on the next bar line, as for a new progression.
  void setStartBar(int bar) {
    if (bar < 0 || bar >= _progression.steps.length) {
      throw RangeError.range(bar, 0, _progression.steps.length - 1, 'bar');
    }
    if (bar == _startBar) return;
    _update(
      () => _startBar = _from = bar,
      restart: true,
      atBarLine: _voicing == DroneVoicing.progression,
    );
  }

  /// While the progression plays, goes to [bar] on the next bar line and
  /// plays on from there, also when it is already the bar it started from
  /// (started from bar 2, touching bar 2 again while bar 4 plays goes back
  /// to it). While nothing plays, as [setStartBar].
  void goToBar(int bar) {
    if (!_playing || _voicing != DroneVoicing.progression) {
      setStartBar(bar);
      return;
    }
    if (bar < 0 || bar >= _progression.steps.length) {
      throw RangeError.range(bar, 0, _progression.steps.length - 1, 'bar');
    }
    final leaving = _leavingNow();
    _update(
      () {
        _startBar = _from = bar;
        // The same loop again, from its top: not "what already plays".
        _barAgain = true;
        _carriesOn = true;
      },
      restart: true,
      atBarLine: true,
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
    return (leaving.bar + crossed) % _progression.steps.length;
  }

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
          : (at.inMicroseconds ~/ bar + _from) % _progression.steps.length,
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
      void cross(Duration wait) => _crossTimer = Timer(wait, () {
        if (_disposed || leavingBar == null) return;
        _notify();
        cross(bar);
      });
      cross(bar - Duration(microseconds: into));
    }
    _notify();
  }

  /// The chord heard now: as [currentChord], but while the progression
  /// waits to go to another bar, the chord of the bar still playing
  /// ([leavingBar]); [currentChord] is then the one coming.
  DroneChord? get heardChord {
    final leaving = leavingBar;
    return leaving == null ? currentChord : barChord(leaving);
  }

  /// The letter the root of [heardChord] is spelled with.
  int get heardRootLetter {
    final leaving = leavingBar;
    return leaving == null ? rootLetter : barLetter(leaving);
  }

  /// The root of [heardChord].
  int get heardRoot => heardChord?.root ?? _note.pitchClass;

  /// The other notes of [heardChord].
  Set<int> get heardTones {
    final c = heardChord;
    if (c == null) return const {};
    return {for (final s in c.quality.semitones) (c.root + s) % 12};
  }

  /// Set by [goToBar]: the next loop starts again even if it is the one
  /// playing.
  var _barAgain = false;

  double get a4 => _a4;

  /// The chord sounding (or that would sound), or null for the note alone.
  DroneChord? get currentChord => _chordAt(_step);

  /// The Roman numerals of the progression by the pitch class of the root
  /// they stand on ("ii" on E in D, or "vi · VI" where two chords share a
  /// root); empty outside a progression. The notes they stand on are lit on
  /// the circle; the numerals themselves are in the hub and the key sheet.
  Map<int, String> get degreeLabels {
    if (_voicing != DroneVoicing.progression) return const {};
    final labels = <int, List<String>>{};
    for (final step in _progression.steps) {
      final root = (_note.pitchClass + step.offset) % 12;
      final list = labels.putIfAbsent(root, () => []);
      if (!list.contains(step.numeral)) list.add(step.numeral);
    }
    return {for (final e in labels.entries) e.key: e.value.join(' · ')};
  }

  DroneChord? _chordAt(int step) => switch (_voicing) {
    DroneVoicing.root => null,
    DroneVoicing.chord => (root: _note.pitchClass, quality: _chord),
    DroneVoicing.progression => (
      root: (_note.pitchClass + _steps[step].offset) % 12,
      quality: _heldTone(_steps[step].quality),
    ),
  };

  /// The chord a progression plays as the held tone: the 7♭9 without its
  /// ♭9, which held on is a half step that beats against the root and gets
  /// in the way of tuning. The piano plays it whole.
  ChordQuality _heldTone(ChordQuality quality) =>
      !usesPiano && quality == ChordQuality.dominantFlat9
      ? ChordQuality.dominant
      : quality;

  /// The letter (0 = C … 6 = B) the key is written with: C♯ or D♭, F♯ or
  /// G♭ as chosen (see [toggleSpelling]), the usual one for the others.
  /// A minor key on G♯/A♭ is G♯ minor (five sharps), as everyone writes
  /// it, not A♭ minor (seven flats); A♭ major stays A♭ (four flats).
  int get keyLetter => showsKey && keyIsMinor && _note.pitchClass == 8
      ? letterOf(7)
      : letterOf(_note.pitchClass, flat: spelledFlat(_note.pitchClass));

  /// The letter of the chord root at [step], counted up the scale from the
  /// key, so that each chord of a progression is spelled as in its key: in
  /// C♯ minor, II–V–I is D♯ø G♯7 C♯m, not E♭ø A♭7 C♯m.
  int letterAt(int step) => _voicing == DroneVoicing.progression
      ? (keyLetter + _steps[step].degree) % 7
      : keyLetter;

  /// The letter of the root sounding now.
  int get rootLetter => letterAt(_step);

  /// The black keys that may be written either way, C♯/D♭ and F♯/G♭, and
  /// which of them are written with a flat.
  static const respellable = {1, 6};
  final _flats = <int>{};

  /// True when [pitchClass] is written with a flat (D♭, G♭).
  bool spelledFlat(int pitchClass) => _flats.contains(pitchClass);

  /// Writes [pitchClass] the other way, C♯ as D♭ and back, if it can be.
  void toggleSpelling(int pitchClass) {
    if (!respellable.contains(pitchClass)) return;
    if (!_flats.remove(pitchClass)) _flats.add(pitchClass);
    _notify();
  }

  static const _majorScale = [0, 2, 4, 5, 7, 9, 11];
  static const _minorScale = [0, 2, 3, 5, 7, 8, 10];

  /// Whether the circle shows the key: with a progression selected, the
  /// note chosen is its key, playing or not.
  bool get showsKey => _voicing == DroneVoicing.progression;

  /// The key is minor (see [Progression.minor]).
  bool get keyIsMinor => _progression.minor;

  /// The seven notes of the key (natural minor for a minor key), as pitch
  /// classes; empty when the circle shows no key.
  Set<int> get keyNotes => showsKey
      ? {
          for (final s in keyIsMinor ? _minorScale : _majorScale)
            (_note.pitchClass + s) % 12,
        }
      : const {};

  /// The letter (0 = C … 6 = B) [pitchClass] is written with in the key, so
  /// that each letter is used once (G♭ major has C♭, not B), or null if the
  /// note is not in the key.
  int? keyLetterOf(int pitchClass) {
    if (!showsKey) return null;
    final degree = (keyIsMinor ? _minorScale : _majorScale).indexOf(
      (pitchClass - _note.pitchClass + 12) % 12,
    );
    return degree < 0 ? null : (keyLetter + degree) % 7;
  }

  /// The root sounding now: the note, or the root of the current chord.
  int get rootPitchClass => currentChord?.root ?? _note.pitchClass;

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

  List<double> _frequenciesOf(DroneChord? c) {
    final root = Note(
      c?.root ?? _note.pitchClass,
      rootOctave,
    ).frequency(a4: _a4);
    final ratios = c == null ? [1.0] : c.quality.ratios;
    return [for (final r in ratios) root * r];
  }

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
    _from = _startBar;
    _fromTheTop = true;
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
    _apply(restart: _restartWanted);
  }

  /// Whether the next loop is awaited by the player (a hand-over, see
  /// [_handOver]): in a page it is mixed a slice at a time.
  var _patient = false;

  /// How many [applyAll] are under way: each setting waits for the others.
  var _batching = 0;

  /// Whether a setting changed during [applyAll], and whether one of them
  /// starts a progression again from its first chord.
  var _changed = false;
  var _restartWanted = false;

  /// True when the next piano loop comes in on a bar line, the one playing
  /// let down under it (see PianoOutput.beginHandOver): a new song,
  /// progression, style or key, as a band changes them.
  var _handOverWanted = false;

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
    _patient = false;
    _handOverWanted = _handingOver = false;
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
    _barAgain = false;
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
    if (_playing && _note.pitchClass == pitchClass) return stop();
    setPitchClass(pitchClass);
    return _playing ? Future.value() : start();
  }

  void setPitchClass(int pitchClass) {
    if (pitchClass == _note.pitchClass) return;
    _update(
      () => _note = Note(pitchClass, rootOctave),
      restart: true,
      onTheBeat: _keepsTheBeat,
      // A progression's key: a new tune, on the bar line.
      atBarLine: _voicing == DroneVoicing.progression,
    );
  }

  void setVoicing(DroneVoicing voicing) {
    if (voicing == _voicing) return;
    _update(
      () {
        _voicing = voicing;
        if (voicing != DroneVoicing.progression) _chordVoicing = voicing;
      },
      restart: true,
      atBarLine: true,
    );
  }

  void setChord(ChordQuality chord) {
    if (chord == _chord) return;
    _update(() => _chord = chord, onTheBeat: _keepsTheBeat);
  }

  void setProgression(Progression progression) {
    if (progression == _progression) return;
    _update(
      () {
        _progression = progression;
        _startBar = _from = 0;
      },
      restart: true,
      atBarLine: _voicing == DroneVoicing.progression,
    );
  }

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
        _voicing == DroneVoicing.progression &&
        _patterned &&
        _soundStarted &&
        _batching == 0;
    final heard = _leavingNow();
    final pending = _handingOver;
    final toBar = goingToBar;
    final from = _from;
    _update(
      () {
        _style = style;
        // A change already waiting for its bar line: the new loop still
        // comes in there, from the bar it was to come in on.
        _keepPlace = keep && !pending;
        if (keep && pending) {
          _holdFrom = true;
          _from = from;
          // Still the same progression: not a reason to let the old loop
          // down (see [_handOver]).
          _carriesOn = true;
        }
      },
      restart: true,
      atBarLine: true,
    );
    if (keep && (_handingOver || _handOverWanted)) _leave(heard, toBar: toBar);
  }

  /// Set by [setStyle] while a change waits for its bar line: the bar the
  /// new loop comes in on stays (see [_update]).
  var _holdFrom = false;

  /// Set by [setStyle]: the loop that comes in carries on the progression
  /// from the bar it comes in on (see [_handOver]).
  var _keepPlace = false;

  /// Set by [goToBar], and by [setStyle] while a change waits for its bar
  /// line: the same progression carries on, from another bar or in another
  /// style, and the old loop is not let down (see [_handOver]).
  var _carriesOn = false;

  void setReferencePitch(double a4) {
    if (a4 == _a4) return;
    _update(() => _a4 = a4, carryOn: true);
  }

  /// Applies [change]; with [restart], a progression starts again from its
  /// first chord. With [carryOn] the piano carries on from where it is; with
  /// [onTheBeat] too, but the new chord comes in on its next beat. With
  /// [atBarLine], while the piano plays, the new loop comes in on the next
  /// bar line (at least a beat away), the old one let down under it
  /// meanwhile, with the beats to go counted (see [beatsLeft]).
  void _update(
    VoidCallback change, {
    bool restart = false,
    bool carryOn = false,
    bool onTheBeat = false,
    bool atBarLine = false,
  }) {
    // Any other change brings in the tone or the piano chosen at once.
    final tone = _continuousAtBar;
    _continuousAtBar = null;
    if (tone != null) _continuous = tone;
    _leaving = null;
    _goingToBar = false;
    _crossTimer?.cancel();
    _keepPlace = false;
    _holdFrom = false;
    _carriesOn = false;
    change();
    if (restart) _step = 0;
    // Started again: from the bar chosen, unless a new style carries on.
    if (restart && !_keepPlace && !_holdFrom) _from = _startBar;
    _holdFrom = false;
    if (atBarLine && _playing && _patterned && _soundStarted) {
      _handOverWanted = true;
    } else if (onTheBeat) {
      _onTheBeat = true;
    }
    if (!carryOn && !onTheBeat) _fromTheTop = true;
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
    _apply(restart: restart);
  }

  /// Brings the sound in line with a change made while playing.
  void _apply({required bool restart}) {
    _restartWanted = false;
    if (_handOverWanted && _patterned) {
      _handOver();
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
  void _handOver() {
    _barTimer?.cancel();
    _step = 0;
    _patient = true;
    // The same progression carried on (a new style, another bar of it):
    // the old loop plays on at its level to the bar line, as a band
    // changes feel; a new tune (key, progression, song) lets it down.
    final letDown = !(_keepPlace || _carriesOn);
    _carriesOn = false;
    if (_handingOver) {
      // A new tune while the same music waits to be carried on: let down
      // after all, by the same bar line.
      if (letDown) _piano?.letDownHandOver();
    } else {
      final clock = _clock;
      final beat = clock.barLength ~/ clock.signature.beats;
      final at = _loopClock.position;
      final wait = _piano?.beginHandOver(lead: beat, letDown: letDown);
      if (wait != null && _keepPlace && at != null) {
        // The bar the old loop would be on when the new one comes in: the
        // new loop starts from it.
        final bars =
            ((at + wait).inMicroseconds / clock.barLength.inMicroseconds)
                .round();
        _from = (bars + _from) % _progression.steps.length;
      }
      _keepPlace = false;
      if (wait != null) {
        _handingOver = true;
        _handOverWait = wait;
        _handOverClock
          ..reset()
          ..start();
      } else {
        // Nothing heard yet to hand over from: it simply starts.
        _handOverWanted = false;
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
    if (_voicing != DroneVoicing.progression || _patterned) return;
    final chords = [
      for (var i = 0; i < _steps.length; i++) _frequenciesOf(_chordAt(i)),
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
    final chords = _pianoChords;
    final walking =
        _style == DroneStyle.walking && _voicing != DroneVoicing.root;
    final signature = _clock.signature;
    // The piano first, and its loop mixed, for the touch that may come now
    // (which then waits for this loop rather than mixing its own); the
    // double bass after it, for a walking bass chosen later.
    Future.wait([
          piano.prepare(chords, bass: walking),
          piano.prerender(
            chords: chords,
            style: _pianoStyle,
            bpm: _clock.soundingBpm * signature.pulsesPerBeat,
            signature: signature,
            a4: _a4,
            phase: _phase,
          ),
        ])
        .then((_) {
          if (walking || !prefetchBass || _playing || _disposed) return null;
          return piano.prepare(chords, bass: true);
        })
        .catchError((Object error) {
          debugPrint('Drone could not prepare the piano: $error');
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
      _voicing == DroneVoicing.root ? PianoStyle.drone : _style.piano;

  /// Gets the double bass of the walking bass ready (a few megabytes, read
  /// the first time only), as the list of songs opens: a walked song then
  /// starts without waiting for it, playing or not.
  void prepareBass() {
    final piano = _piano;
    if (piano == null || !usesPiano) return;
    piano.prepare(_pianoChords, bass: true).catchError((Object error) {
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
    if (!_playing || _voicing != DroneVoicing.progression) return;
    // Not yet heard: the first chord stays until it is.
    if (!_soundStarted) return;
    final bar = _clock.barLength;
    Duration wait;
    if (_patterned) {
      final at = _loopClock.position;
      if (at == null) {
        // Still waiting to come in: the first chord is up on the screen.
        final left = _loopClock.waitLeft ?? Duration.zero;
        wait = left + bar;
        // Going to another bar: the bar heard till now goes out of the
        // screen when the new one comes in (see [leavingBar]).
        if (_leaving != null) {
          _landTimer?.cancel();
          _landTimer = Timer(left, () {
            if (!_disposed) _notify();
          });
        }
      } else {
        wait =
            bar -
            Duration(microseconds: at.inMicroseconds % bar.inMicroseconds);
      }
      if (wait < const Duration(milliseconds: 40)) wait += bar;
    } else {
      final phase = _clock.barPhase;
      wait = phase == null ? bar : bar * (1 - phase);
      // Just after a bar line, wait for the next one rather than cut short
      // the chord that has only just started.
      if (wait < const Duration(milliseconds: 150)) wait += bar;
    }
    _barTimer = Timer(wait, () {
      if (!_playing || _disposed) return;
      final steps = _progression.steps.length;
      // On the piano, the bar the loop is in as it is heard, read from its
      // clock rather than counted: a timer late by more than a bar (a page
      // in the background, a phone held up), or a bar line skipped because
      // a change of tempo landed just before it, does not leave the chords
      // shown behind the sound. A timer a little early still counts as on
      // its bar line.
      final at = _patterned ? _loopClock.position : null;
      _step = at == null
          ? (_step + 1) % steps
          : ((at + const Duration(milliseconds: 40)).inMicroseconds ~/
                    bar.inMicroseconds) %
                steps;
      // The tone or the piano chosen meanwhile takes over here, on from
      // this bar.
      final tone = _continuousAtBar;
      if (tone != null) {
        final from = step;
        _update(() {
          _continuous = tone;
          _from = from;
          _keepPlace = true;
          // The piano is not heard until its loop comes in.
          if (!tone) _soundStarted = false;
        }, restart: true);
        return;
      }
      _notify();
      if (!_patterned) _sync();
      _scheduleBar();
    });
  }

  /// The metronome changed its tempo, its time signature: the
  /// piano follows, carrying on from where it was for a change of tempo,
  /// from the top of the bar for another time signature.
  void _onClockChanged() {
    final bpm = _clock.soundingBpm, signature = _clock.signature;
    final changed = bpm != _lastBpm || signature != _lastSignature;
    if (signature != _lastSignature) _fromTheTop = true;
    _lastBpm = bpm;
    _lastSignature = signature;
    if (!changed || !_playing || !_patterned || _disposed || _batching > 0) {
      return;
    }
    _sync();
  }

  /// The chords of the loop, one per bar, as the piano plays them.
  List<PianoChord> get _pianoChords {
    // MIDI numbers: the root in its octave, and the octave of keys from C4
    // up where the rest of every chord sits, clear of the root.
    const bass = (rootOctave + 1) * 12;
    const floor = bass + 12;

    // The root as the bass, the other notes close together above it, in one
    // place on the keyboard whatever the chord: from one chord to the next
    // they move as little as they can, as a pianist's hand does.
    List<int> notes(DroneChord? c) {
      // A single note: the piano plays the root alone.
      if (c == null) return [bass + _note.pitchClass];
      final upper = [
        for (final s in c.quality.semitones) floor + (c.root + s - floor) % 12,
      ]..sort();
      return [bass + c.root, ...upper];
    }

    // In the order written, from the first bar: the loop is mixed as the
    // progression goes (the walking bass closes it on its own last bar) and
    // heard from [startBar] (see [_phase]).
    final len = _steps.length;
    return [
      if (_voicing == DroneVoicing.progression)
        for (var i = 0; i < len; i++) notes(_chordAt((i - _from) % len))
      else
        notes(_chordAt(0)),
    ];
  }

  /// The bar of [_pianoChords] the piano's loop starts from (RF-ARM-20).
  int get _phase => _voicing == DroneVoicing.progression ? _from : 0;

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
  String _loopKey(List<PianoChord> chords, int bpm, TimeSignature signature) =>
      '$chords $_phase ${_pianoStyle.name} $bpm ${signature.numerator}/'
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
    final handOver = _handOverWanted;
    final fromTheTop = _fromTheTop || handOver;
    final onTheBeat = _onTheBeat && !handOver;
    final patient = _patient;
    _fromTheTop = false;
    _onTheBeat = false;
    _patient = false;
    _handOverWanted = false;
    final chords = _pianoChords;
    final bpm = _lastBpm = _clock.soundingBpm;
    final signature = _lastSignature = _clock.signature;
    // What the change asks for is what already plays (changed and changed
    // back, or set to what it was): the loop goes on, not mixed again.
    final wanted = _loopKey(chords, bpm, signature);
    final again = _barAgain;
    _barAgain = false;
    if (wanted == _sounding && !(fromTheTop && !handOver) && !again) {
      if (handOver) {
        _piano!.cancelHandOver();
        _handingOver = false;
        _handOverClock.stop();
        // The chords shown go back to the one the loop is on.
        final at = _loopClock.position;
        if (_voicing == DroneVoicing.progression && at != null) {
          _step =
              (at.inMicroseconds ~/ _clock.barLength.inMicroseconds) %
              chords.length;
        }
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
        style: _pianoStyle,
        // The piano counts pulses, like the clicks: three a beat in 6/8.
        bpm: bpm * signature.pulsesPerBeat,
        signature: signature,
        a4: _a4,
        phase: _phase,
        volume: _fullVolume,
        startAt: fromTheTop ? Duration.zero : null,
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
    final bar = _clock.barLength;
    // Lined up with the sound as it is heard, as the metronome does.
    _loopClock.heard(started, latency: _outputLatency(), fresh: fromTheTop);
    _soundStarted = true;
    _slowTimer?.cancel();
    if (_voicing == DroneVoicing.progression) {
      // Waiting for the metronome, the first chord is still to come.
      _step = started.delay > Duration.zero
          ? 0
          : (_loopClock.startedAt.inMicroseconds / bar.inMicroseconds).floor() %
                chords.length;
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
