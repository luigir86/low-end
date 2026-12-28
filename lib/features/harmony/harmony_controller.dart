import 'dart:async';
import 'dart:math' as math;

import 'package:clock/clock.dart' as wall;
import 'package:flutter/foundation.dart';

import '../../audio/latest_request.dart';
import '../../audio/loop_transport.dart';
import '../../audio/piano_mixer.dart' show PianoLoop, allChords, pianoLoopKey;
import '../../audio/piano_output.dart';
import '../../audio/piano_sound.dart';
import '../../audio/pitch.dart';
import '../../audio/sound_clock.dart';
import '../../audio/sound_section.dart';
import '../../audio/tone_output.dart';
import '../metronome/bar_clock.dart';
import '../metronome/time_signature.dart';
import 'bar_still_heard.dart';
import 'harmony.dart';
import 'harmony_music.dart';
import 'harmony_setup.dart';

export '../metronome/bar_clock.dart';
export 'harmony_music.dart' show HarmonyChord, HarmonyVoicing, HarmonyMusic;
export 'harmony_setup.dart';

part 'harmony_playback.dart';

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

/// State and playback of Harmony: the piano playing a note, a chord or a
/// progression, in time with the metronome, to practise on, or a held tone
/// instead (the only sound without a piano, as in tests).
///
/// What it can be doing, at a glance:
///
/// - **stopped**: [isPlaying] false; the settings may change freely.
/// - **starting**: playing, the first sound not heard yet ([isStarting]):
///   the samples or, in a browser, the audio engine are still on their way.
/// - **playing**: the loop sounds; [step] and [half] follow the bar heard.
/// - **a change waiting for its bar line**, on top of playing: a new key,
///   progression, style or bar comes in on the next bar line, the old loop
///   let down meanwhile ([waitLeft], [beatsLeft]), the bar still heard on
///   screen ([leavingBar], see BarStillHeard).
/// - **the tone or the piano chosen for the next bar line**, on top of
///   playing a progression ([continuous], see [setContinuous]).
///
/// How the sound is played lives in harmony_playback.dart; what plays, as
/// music, in [HarmonyMusic]; the settings kept between launches in
/// harmony_setup.dart.
class HarmonyController extends ChangeNotifier implements SoundSection {
  HarmonyController(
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

  /// How loud it all is, the phone's volume buttons aside.
  static const _fullVolume = 0.8;

  bool _playing = false;
  bool _audioFailed = false;

  /// What plays, as music (see HarmonyMusic): this controller plays it.
  HarmonyMusic _music = HarmonyMusic();

  /// What plays, as music: the note, the chord or the giro, the bar it
  /// starts from, how it is written.
  HarmonyMusic get music => _music;

  HarmonyStyle _style = HarmonyStyle.beat;
  int _step = 0;

  /// The half of the bar at [_step] heard: 0 for its first, 1 for its second
  /// when it holds two chords (see HarmonyMusic.splits).
  int _half = 0;

  /// Whether the next bar timer of the held tone is the change of chord in
  /// the middle of a bar, not its bar line (see [_scheduleBar]).
  var _halfNext = false;

  /// The bar of the progression the loop playing now starts from: the
  /// [HarmonyMusic.startBar] chosen, or, after a change of style, the bar
  /// it came in on (the progression goes on where it was).
  int _from = 0;
  Timer? _barTimer;

  /// Whether the app has asked for the piano to be ready (see
  /// [preparePiano]): a change made while nothing plays then gets the new
  /// loop ready too, once the player has stopped changing things.
  var _readyWanted = false;
  Timer? _readyAgain;

  /// Lets the continuous tone go once the piano that takes over from it is
  /// heard (see [_playPiano]).
  Timer? _toneHandedOver;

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

  HarmonyStyle get style => _style;

  /// What the player chose, to keep for the next launch.
  HarmonySetup get setup => (
    pitchClass: _music.pitchClass,
    voicing: _music.voicing,
    chordVoicing: _music.chordVoicing,
    chord: _music.chord,
    giro: _music.giro,
    style: _style,
    continuous: continuous,
    flats: _music.flats,
  );

  /// Comes back to [setup], as kept at the last launch; only while nothing
  /// plays, as the app opens.
  void restore(HarmonySetup setup) {
    if (_playing) return;
    _music = HarmonyMusic(
      pitchClass: setup.pitchClass % 12,
      voicing: setup.voicing,
      chordVoicing: setup.chordVoicing == HarmonyVoicing.progression
          ? HarmonyVoicing.chord
          : setup.chordVoicing,
      chord: setup.chord,
      giro: setup.giro,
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

  /// True when a new note or chord should keep the piano's place in the
  /// bar: struck on every beat (or arpeggiated), the pulse carries on and
  /// the new chord comes in on it, rather than the bar starting over (or
  /// waiting for the metronome's "one") with a stumble in the beat. Struck
  /// once a bar, or as a progression, it starts from the top.
  bool get _keepsTheBeat =>
      _music.voicing == HarmonyVoicing.chord && _style != HarmonyStyle.held;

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

  /// The chord [bar] of the progression changes to halfway through, as it
  /// sounds; null for a bar of one chord.
  HarmonyChord? secondHalfChord(int bar) =>
      _music.secondHalfChord(bar, held: !usesPiano);

  /// The chord of [bar] of the progression as written (0 for the first),
  /// in the key touched, as it sounds (see [currentChord]).
  HarmonyChord barChord(int bar) => _music.barChord(bar, held: !usesPiano);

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

  /// The progression starts from its first bar the next time; while it
  /// plays, the music goes on where it is.
  void startFromTheTop() {
    if (_music.startBar == 0) return;
    if (!_playing) {
      setStartBar(0);
      return;
    }
    _music = _music.copyWith(startBar: 0);
    _notify();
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
    if (_handingOver || _handOverWanted) _heard.follow(leaving, toBar: true);
  }

  /// The bar still heard while the progression waits for its bar line to
  /// go to another one (see [goToBar]) or to carry on in another style
  /// (see [setStyle]); null otherwise. It moves on with the old loop when
  /// the wait crosses a bar line of its own (a change asked for late in a
  /// bar waits for the bar line after the next).
  int? get leavingBar {
    if (_heard.place == null || !_playing) return null;
    if (!_handOverWanted && waitLeft == null) return null;
    return _heard.barOf(_music.bars);
  }

  /// The half of [leavingBar] heard (see [half]); 0 when nothing waits.
  int get _leavingHalf {
    final bar = leavingBar, into = _heard.intoBar;
    if (bar == null || into == null) return 0;
    return _halfOf(bar, into);
  }

  /// The half of the bar heard: of [leavingBar] while the progression waits
  /// to go to another bar, of [step] otherwise.
  int get heardHalf => leavingBar == null ? _half : _leavingHalf;

  /// Whether the bar coming in after [leavingBar] is one the player went
  /// to (see [goToBar]), to be shown as such; not for a new style, which
  /// carries on to the bar that follows.
  bool get goingToBar => _heard.toBar && leavingBar != null;

  /// The bar still heard while a change waits (see [leavingBar]).
  late final _heard = BarStillHeard(
    barLength: () => _clock.barLength,
    changeShare: () => _changeShare,
    stillHeard: () => leavingBar != null,
    onChange: _notify,
  );

  /// Where the progression is heard now, for [BarStillHeard.follow]: a
  /// wait under way keeps its own (a second change while the first waits).
  HeardPlace _leavingNow() {
    final under = _heard.place;
    if (under != null && leavingBar != null) return under;
    final at = usesPiano ? _loopClock.position : null;
    final bar = _clock.barLength.inMicroseconds;
    return (
      bars: _music.bars,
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

  /// The chord heard now: as [currentChord], but while the progression
  /// waits to go to another bar, the chord of the bar still playing
  /// ([leavingBar]); [currentChord] is then the one coming.
  HarmonyChord? get heardChord {
    final leaving = leavingBar;
    return leaving == null
        ? currentChord
        : _music.chordAt(leaving, held: !usesPiano, half: _leavingHalf);
  }

  /// The letter the root of [heardChord] is spelled with.
  int get _heardRootLetter {
    final leaving = leavingBar;
    return leaving == null
        ? rootLetter
        : _music.letterAt(leaving, half: _leavingHalf);
  }

  /// The root of [heardChord].
  int get heardRoot => heardChord?.root ?? _music.pitchClass;

  /// The other notes of [heardChord].
  Set<int> get heardTones {
    final c = heardChord;
    if (c == null) return const {};
    return {for (final s in c.quality.semitones) (c.root + s) % 12};
  }

  /// The chord sounding (or that would sound), or null for the note alone.
  HarmonyChord? get currentChord => _chordAt(_step, _half);

  /// What sounds at [step], counted from the bar the loop starts from; as
  /// the held tone plays it when the piano does not play.
  HarmonyChord? _chordAt(int step, [int half = 0]) => _music.chordAt(
    _music.showsKey ? _bar(step) : 0,
    held: !usesPiano,
    half: half,
  );

  /// The letter of the chord root at [step], counted from the bar the loop
  /// starts from (see HarmonyMusic.barLetter).
  int _letterAt(int step, [int half = 0]) =>
      _music.letterAt(_music.showsKey ? _bar(step) : 0, half: half);

  /// The letter of the root sounding now.
  int get rootLetter => _letterAt(_step, _half);

  /// The sound now comes out elsewhere, sooner or later than before: the
  /// chord shown follows it.
  void realign() {
    if (!_playing || !usesPiano || !_soundStarted) return;
    _loopClock.realign(_outputLatency());
    _scheduleBar();
    _notify();
  }

  /// The black keys that may be written either way, C♯/D♭ and F♯/G♭.
  static const respellable = HarmonyMusic.respellable;

  /// Writes [pitchClass] the other way, C♯ as D♭ and back, if it can be.
  void toggleSpelling(int pitchClass) {
    _music = _music.respelled(pitchClass);
    _notify();
  }

  /// Writes [pitchClass] with a [flat] or with a sharp, if it can be either.
  void setSpelling(int pitchClass, {required bool flat}) {
    if (respellable.contains(pitchClass) &&
        _music.spelledFlat(pitchClass) != flat) {
      toggleSpelling(pitchClass);
    }
  }

  /// The letter [pitchClass] is written with on the circle now, by the key
  /// and the chord heard (see HarmonyMusic.circleLetter).
  int circleLetterOf(int pitchClass) => _music.circleLetter(
    pitchClass,
    heard: isPlaying ? heardChord : null,
    heardLetter: _heardRootLetter,
  );

  /// The root sounding now: the note, or the root of the current chord.
  int get rootPitchClass => currentChord?.root ?? _music.pitchClass;

  /// Frequency of the root sounding, in Hz.
  double get frequency =>
      Note(rootPitchClass, HarmonyMusic.rootOctave).frequency(a4: _a4);

  /// Frequencies currently sounding: the root, then the rest of the chord.
  List<double> get frequencies => _frequenciesOf(currentChord);

  List<double> _frequenciesOf(HarmonyChord? c) =>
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

  /// From such a change until the new loop is scheduled: how long it was
  /// to its bar line (`wait`), and the time since (`clock`).
  ({Stopwatch clock, Duration wait})? _handOverDue;

  /// True while a hand-over waits for its bar line (see [_handOverDue]).
  bool get _handingOver => _handOverDue != null;

  /// Forgets a hand-over asked for or under way (see [_handOver]): the
  /// sound stopped, failed, started again or became the continuous tone,
  /// none of which comes in on the bar line. The piano's own loop, if any,
  /// is let go by whoever stops it.
  void _endHandOver() {
    _next.endHandOver();
    _handOverDue = null;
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
    if (!usesPiano) _scheduleBar();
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
    _heard.cancelTimers();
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
    final due = _handOverDue;
    if (due != null) {
      final left = due.wait - due.clock.elapsed;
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

  void setVoicing(HarmonyVoicing voicing) {
    if (voicing == _music.voicing) return;
    _update(
      () => _music = _music.copyWith(
        voicing: voicing,
        chordVoicing: voicing == HarmonyVoicing.progression ? null : voicing,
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

  void setProgression(Progression progression) => setGiro(progression.giro);

  /// Another giro, from its first bar: one of the menu's, or one the player
  /// wrote.
  void setGiro(Giro giro) {
    if (giro == _music.giro) return;
    _update(
      () {
        _music = _music.withGiro(giro);
        _from = 0;
      },
      restart: true,
      atBarLine: _music.showsKey,
    );
  }

  /// The giro changed under the player's hands, a chord of it or how many
  /// bars it has: while it plays it goes on, and the change comes in on the
  /// next bar line, on the bar that follows, as a new style does.
  void editGiro(Giro giro) {
    if (giro == _music.giro) return;
    _carryOn(() {
      _music = _music.withGiro(
        giro,
        startBar: _music.startBar < giro.length ? _music.startBar : 0,
      );
      _from %= giro.length;
    }, atBarLine: _music.showsKey);
  }

  /// A new style. While a progression plays, it comes in on the next bar
  /// line, on the bar that follows: the progression goes on where it was
  /// (the blues on its seventh bar), not from the top. The bar chosen to
  /// start from ([HarmonyMusic.startBar]) stays.
  void setStyle(HarmonyStyle style) {
    if (style == _style) return;
    // The held tone plays on: the piano's style waits for it to come back.
    if (_continuous && _playing) {
      _style = style;
      _notify();
      return;
    }
    _carryOn(() => _style = style, atBarLine: true);
  }

  /// Makes [change] while the progression goes on: it comes in on the next
  /// bar line, on the bar the old loop would be on then (see
  /// [_From.barLine]); without a progression playing, from the top.
  void _carryOn(VoidCallback change, {required bool atBarLine}) {
    final keep =
        _playing &&
        _music.showsKey &&
        usesPiano &&
        _soundStarted &&
        _batching == 0;
    final heard = _leavingNow();
    final toBar = goingToBar;
    _update(
      change,
      restart: true,
      atBarLine: atBarLine,
      from: keep ? _From.barLine : _From.startBar,
    );
    if (keep && (_handingOver || _handOverWanted)) {
      _heard.follow(heard, toBar: toBar);
    }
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
    _heard.forget();
    change();
    if (restart) {
      _step = 0;
      _half = 0;
    }
    // Started again: from the bar chosen, unless the music carries on.
    if (restart && from == _From.startBar) _from = _music.startBar;
    if (atBarLine && _playing && usesPiano && _soundStarted) {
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
    if (_handOverWanted && usesPiano) {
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
    if (from != _From.barLine) _next.fixedBar = true;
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
      final at = _loopPlace;
      final wait = _piano?.beginHandOver(lead: beat, letDown: letDown);
      if (wait != null && from == _From.barLine && at != null) {
        // The bar the old loop would be on when the new one comes in: the
        // new loop is mixed from it. If it is ready too late for that bar
        // line, it is moved on when it lands (see [_playPiano]).
        final bars =
            ((at + wait).inMicroseconds / clock.barLength.inMicroseconds)
                .round();
        _from = _barAfter(bars) ?? _from;
      }
      if (wait != null) {
        _handOverDue = (clock: wall.clock.stopwatch()..start(), wait: wait);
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

  /// The loop the piano was given last: the bar of the giro it was mixed
  /// from, and how many the giro had. The bars of what carries on from it
  /// are counted there, not in a giro changed since.
  ({int from, int bars})? _given;

  /// The bar of the giro as it is now, [bars] after the start of the loop
  /// playing ([_given]); null when none plays.
  int? _barAfter(int bars) {
    final given = _given;
    return given == null
        ? null
        : (given.from + bars) % given.bars % _music.bars;
  }

  /// How far into its loop the piano is, as heard; before its start while
  /// it waits to come in; null when stopped.
  Duration? get _loopPlace {
    final at = _loopClock.position;
    if (at != null) return at;
    final left = _loopClock.waitLeft;
    return left == null ? null : _loopClock.startedAt - left;
  }

  /// The beats (pulses of the bar) until a waiting sound comes in, for the
  /// countdown in the middle of the dial; null when nothing waits.
  int? get beatsLeft {
    final left = waitLeft;
    if (left == null) return null;
    final pulse = _clock.barLength.inMicroseconds / _clock.signature.beats;
    return math.max(1, (left.inMicroseconds / pulse).ceil());
  }

  /// Gets the piano ready, while nothing plays, for what a touch would play
  /// now: the first chord then starts sooner.
  void preparePiano() {
    _readyWanted = true;
    _readyAgain?.cancel();
    final piano = _piano;
    if (piano == null || !usesPiano || _playing) return;
    final loop = _pianoLoop();
    final walking =
        _style == HarmonyStyle.walking && _music.voicing != HarmonyVoicing.root;
    // The piano, and its loop mixed, for the touch that may come now (which
    // then waits for this loop rather than mixing its own); the double bass
    // only for the walking bass (see [prepareBass]).
    Future.wait([
      piano.prepare(allChords(loop), bass: walking),
      piano.prerender(
        chords: loop.chords,
        secondHalves: loop.secondHalves,
        style: loop.style,
        bpm: loop.bpm,
        signature: loop.signature,
        a4: loop.a4,
        phase: loop.phase,
      ),
    ]).catchError((Object error) {
      debugPrint('Harmony could not prepare the piano: $error');
      return const <void>[];
    });
  }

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
          debugPrint('Harmony could not prepare the double bass: $error');
        });
  }

  /// How early a bar timer may fire and still count as on its bar line.
  static const _early = Duration(milliseconds: 40);

  /// The loop the piano plays now (see [pianoLoopKey]), or null when it plays
  /// nothing, or something being replaced.
  String? _sounding;

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _playing = false;
    _slowTimer?.cancel();
    _barTimer?.cancel();
    _heard.cancelTimers();
    _readyAgain?.cancel();
    _toneHandedOver?.cancel();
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
/// when that loop is asked for (see HarmonyController._playPiano).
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

  /// On the bar it was mixed from, whichever bar line it lands on (a new
  /// tune, a bar the player chose), rather than on the bar that follows the
  /// one heard then.
  var fixedBar = false;

  /// Awaited by the player (a hand-over): in a page it is mixed a slice at
  /// a time.
  var patient = false;

  /// Even if it is the one playing (another bar of it, see
  /// [HarmonyController.goToBar]).
  var again = false;

  /// Nothing waits for a bar line any more.
  void endHandOver() {
    handOver = false;
    patient = false;
    fixedBar = false;
  }

  /// What the next loop wants, as a hand-over overrides it; then a fresh
  /// start for the one after.
  ({
    bool handOver,
    bool fromTheTop,
    bool onTheBeat,
    bool patient,
    bool again,
    bool fixedBar,
  })
  take() {
    final wanted = (
      handOver: handOver,
      fromTheTop: fromTheTop || handOver,
      onTheBeat: onTheBeat && !handOver,
      patient: patient,
      again: again,
      fixedBar: fixedBar,
    );
    fromTheTop = onTheBeat = handOver = patient = again = fixedBar = false;
    return wanted;
  }
}
