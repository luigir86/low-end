import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import '../../audio/audio_format.dart';
import '../../audio/click_output.dart';
import '../../audio/click_sound.dart';
import '../../audio/latest_request.dart';
import '../../audio/sound_clock.dart';
import '../../audio/sound_section.dart';
import 'bar_clock.dart';
import 'subdivision.dart';
import 'time_signature.dart';

/// State and playback of the metronome.
class MetronomeController extends ChangeNotifier
    implements BarClock, SoundSection {
  MetronomeController(
    this._output, {
    Stopwatch? clock,
    Duration Function()? outputLatency,
  }) : _clock = SoundClock(clock),
       _outputLatency = outputLatency ?? _noLatency {
    _requests = LatestRequest(_apply);
  }

  final ClickOutput _output;

  /// How long after the engine plays a click it is heard (see
  /// AudioRoute.outputLatency): the beat on screen lags that much, so the
  /// light comes with the sound and not before it.
  final Duration Function() _outputLatency;

  static Duration _noLatency() => Duration.zero;

  /// The beat shown on screen, lined up with the sound as it is heard.
  final SoundClock _clock;

  /// Brings the sound in line with the settings, one run at a time.
  late final LatestRequest _requests;

  /// The tempo range, in beats per minute of the figure the tempo counts
  /// (see [TimeSignature.beatUnit]): quarters, or dotted quarters in 6/8.
  static const minBpm = 30;
  static const maxBpm = 250;

  /// In 7/8 the tempo counts eighths, and a fast Balkan bar needs more.
  static const maxEighthBpm = 400;
  static const startBpm = 80;

  /// The fastest tempo in [signature].
  static int maxBpmFor(TimeSignature signature) =>
      signature.beatUnit == BeatUnit.eighth ? maxEighthBpm : maxBpm;

  /// Taps further apart than this start a new count.
  static const _tapTimeout = Duration(seconds: 2);

  /// Intervals averaged by [tap]: enough to smooth a hand, few enough to
  /// follow a change.
  static const _tapsKept = 4;

  int _bpm = startBpm;

  /// The tempo the clicks (and the harmony) play at: [bpm] once the player
  /// has stopped choosing it (see [step], [nudge], [tap]).
  int _heardBpm = startBpm;

  /// Applies a tempo still being chosen, once the hand rests (see [_adjust]).
  Timer? _adjusting;

  /// How long − and + must rest before the tempo they chose is heard.
  static const adjustRest = Duration(milliseconds: 300);

  /// The least time TAP must rest before its tempo is heard.
  static const tapRest = Duration(milliseconds: 600);
  TimeSignature _signature = TimeSignature.fourFour;
  Subdivision _subdivision = Subdivision.quarters;
  bool _backbeat = false;
  bool _playing = false;
  bool _audioFailed = false;
  var _disposed = false;

  // Whether the sound has been asked for and not yet started.
  var _starting = false;

  final _taps = <Duration>[];

  /// True when the next bar must start from its "one", because the sound
  /// has just started or the bar has changed shape.
  bool _fresh = false;

  /// The tempo, in beats of [TimeSignature.beatUnit] per minute: in 6/8,
  /// 60 is a dotted quarter a second, three clicks. While it is being chosen
  /// on − and + or with TAP it may not be heard yet (see [soundingBpm]).
  int get bpm => _bpm;

  /// The tempo heard: [bpm], once the hand rests.
  @override
  int get soundingBpm => _heardBpm;
  @override
  TimeSignature get signature => _signature;

  /// The softer clicks inside each beat (only in bars counted in
  /// quarters).
  Subdivision get subdivision => _subdivision;

  /// True when the click falls on 2 and 4 only (see [backbeatApplies]).
  bool get backbeat => _backbeat;

  /// True when [backbeat] changes the sound: in 2/4 and 4/4.
  bool get backbeatApplies => _signature.hasBackbeat;

  /// True when [subdivision] changes the sound: not in the bars counted in
  /// eighths.
  bool get subdivisionApplies => _signature.denominator != 8;

  /// True when pulse [beat] of the bar is silent: 1 and 3 when the click
  /// falls on 2 and 4.
  bool isSilent(int beat) => _backbeat && backbeatApplies && beat.isEven;

  /// Pulses (segments of the ring, clicks) in a bar.
  int get beatsPerBar => _signature.beats;
  @override
  bool get isPlaying => _playing;

  /// The fastest tempo in the current time signature.
  int get maxTempo => maxBpmFor(_signature);

  /// Clicks per minute as heard: [soundingBpm], or three times it in 6/8.
  int get pulseBpm => _heardBpm * _signature.pulsesPerBeat;

  /// True when the last attempt to start sound failed on this device.
  bool get audioFailed => _audioFailed;

  /// Time from one click to the next, as the engine plays them: whole
  /// samples. Reckoned from the tempo alone, the light would drift from the
  /// sound by up to a quarter of a second an hour.
  Duration get pulseLength => barDuration(pulseBpm, 1);
  @override
  Duration get barLength => barDuration(pulseBpm, beatsPerBar);

  /// How far into the bar the metronome is, from 0 to just under 1, or null
  /// when stopped.
  @override
  double? get barPhase {
    if (!_playing || _starting) return null;
    // Before the sound comes in, nothing is lit.
    final at = _clock.position;
    if (at == null) return null;
    return at.inMicroseconds / barLength.inMicroseconds % 1;
  }

  /// The pulses until the click comes in, for the countdown in the middle of
  /// the dial; null when it does not wait.
  int? get beatsLeft {
    final left = waitLeft;
    if (left == null) return null;
    return math.max(
      1,
      (left.inMicroseconds / pulseLength.inMicroseconds).ceil(),
    );
  }

  /// How long until the click comes in, when it waits for the piano's next
  /// bar line, or null when it does not wait (or the wait is not known yet).
  Duration? get waitLeft {
    if (!_playing || _starting) return null;
    return _clock.waitLeft;
  }

  /// The pulse now sounding (the segment lit), 0 (the "one") to the last of
  /// the bar, or null when stopped.
  int? get beat {
    final phase = barPhase;
    return phase == null ? null : (phase * beatsPerBar).floor();
  }

  /// Time since the current pulse sounded, or null when stopped.
  Duration? get sinceBeat {
    final phase = barPhase;
    if (phase == null) return null;
    final inBeat = phase * beatsPerBar % 1;
    return pulseLength * inBeat;
  }

  @override
  Future<void> start() {
    if (_playing) return Future.value();
    _session++;
    // A tempo still being chosen is heard from the start.
    _adjusting?.cancel();
    _heardBpm = _bpm;
    _playing = true;
    _audioFailed = false;
    _fresh = true;
    _starting = true;
    _restartClock(Duration.zero);
    _notify();
    return _sync();
  }

  @override
  Future<void> stop() {
    if (!_playing) return Future.value();
    _session++;
    _playing = false;
    _clock.stop();
    _notify();
    // At once, not after a start under way: one waiting for the piano's
    // new loop (see ClickOutput.play with atMeeting) may wait for seconds.
    // The start then gives up, and the run queued here stops again after it.
    final silenced = _output.stop().catchError((Object error) {
      debugPrint('Metronome could not stop: $error');
    });
    return Future.wait([silenced, _sync()]);
  }

  Future<void> toggle() => _playing ? stop() : start();

  /// Sets the tempo, kept within [minBpm] and [maxTempo], and plays it at
  /// once (a tempo typed, a song, an action). While playing, the beat
  /// carries on from where it was.
  void setBpm(int bpm) {
    _adjusting?.cancel();
    final value = bpm.clamp(minBpm, maxTempo);
    if (value == _bpm && value == _heardBpm) return;
    _bpm = value;
    _hear();
  }

  /// Plays [bpm], if it is not what plays already: the beat carries on from
  /// where it was.
  void _hear() {
    _adjusting?.cancel();
    if (_heardBpm == _bpm) {
      _notify();
      return;
    }
    final phase = barPhase;
    _heardBpm = _bpm;
    if (phase != null && !_deferring) _restartClock(barLength * phase);
    _notify();
    _syncIfPlaying();
  }

  /// Shows [bpm] at once and plays it once the hand has rested for [rest]:
  /// holding + runs the number, and the click (and the harmony with it)
  /// moves to the tempo where the finger stops, instead of through every
  /// one on the way (RF-MET-08). Stopped, nothing is heard, so it is set at
  /// once.
  void _adjust(int bpm, Duration rest) {
    final value = bpm.clamp(minBpm, maxTempo);
    if (value == _bpm) return;
    _bpm = value;
    if (!_playing) return _hear();
    _notify();
    _adjusting?.cancel();
    _adjusting = Timer(rest, _hear);
  }

  /// Changes the time signature, keeping the number of the tempo (in 6/8
  /// it then counts dotted quarters) as far as the new bar allows. While
  /// playing, the bar starts again from its "one": the old position means
  /// nothing in the new bar.
  void setSignature(TimeSignature signature) {
    if (signature == _signature) return;
    _signature = signature;
    _adjusting?.cancel();
    _bpm = _heardBpm = _bpm.clamp(minBpm, maxTempo);
    if (_playing && !_deferring) {
      _fresh = true;
      _starting = true;
      _restartClock(Duration.zero);
    }
    _notify();
    _syncIfPlaying();
  }

  /// Sets what fills each beat. While playing, the bar carries on from where
  /// it was; [Subdivision.quarters] is the beat alone.
  void setSubdivision(Subdivision subdivision) {
    if (subdivision == _subdivision) return;
    _subdivision = subdivision;
    _notify();
    _syncIfPlaying();
  }

  /// Puts the click on 2 and 4 only, or back on every beat. It is kept when
  /// the time signature changes, and heard again in 2/4 and 4/4.
  void setBackbeat(bool backbeat) {
    if (backbeat == _backbeat) return;
    _backbeat = backbeat;
    _notify();
    _syncIfPlaying();
  }

  /// Moves the tempo up or down by [delta] BPM, heard once the hand rests.
  void step(int delta) => _adjust(_bpm + delta, adjustRest);

  /// Moves the tempo to the next multiple of [unit] above ([direction] > 0)
  /// or below it, so that holding + or − lands on round numbers.
  void nudge(int direction, int unit) =>
      _adjust(nudged(direction, unit), adjustRest);

  /// The tempo [nudge] goes to.
  int nudged(int direction, int unit) =>
      (direction > 0 ? (_bpm ~/ unit + 1) * unit : (_bpm - 1) ~/ unit * unit)
          .clamp(minBpm, maxTempo);

  /// The sound now comes out elsewhere (headphones put on, a Bluetooth
  /// speaker), sooner or later than before: the light follows it.
  void realign() {
    if (!_playing || _starting) return;
    _clock.realign(_outputLatency());
    _notify();
  }

  /// One tap of the TAP button: after two taps or more, sets the tempo to
  /// the average of the latest intervals. The taps are beats of the tempo,
  /// as a player taps them: dotted quarters in 6/8, not eighths.
  void tap(Duration now) {
    // An earlier time comes from another clock: the button was made again
    // (the phone turned round).
    if (_taps.isNotEmpty &&
        (now - _taps.last > _tapTimeout || now < _taps.last)) {
      _taps.clear();
    }
    _taps.add(now);
    if (_taps.length > _tapsKept + 1) _taps.removeAt(0);
    if (_taps.length < 2) return;
    final span = _taps.last - _taps.first;
    final interval = span.inMicroseconds / (_taps.length - 1);
    // Heard once the taps stop: a beat and a half with no tap.
    final rest = Duration(
      microseconds: math.max(tapRest.inMicroseconds, (interval * 1.5).round()),
    );
    _adjust((60000000 / interval).round(), rest);
  }

  void _restartClock(Duration at) => _clock.restartAt(at);

  /// True while [changeAtBarLine] makes its changes: they are heard
  /// together, on the bar line, not one by one at once.
  var _deferring = false;
  var _notifyWanted = false;

  /// True when the next bar comes in with the piano's new loop (see
  /// ClickOutput.play), the old one clicking on until then.
  var _atMeeting = false;

  /// Makes [changes] (the tempo, the time signature, the subdivision of a
  /// new song) and, while playing, lets them be heard on the bar line where
  /// the piano hands over to its new loop: the click goes on at its old
  /// tempo, like a band, and the two change together from that "one"
  /// (RF-ARM-15). Stopped, they are simply set.
  void changeAtBarLine(VoidCallback changes) {
    if (!_playing) return changes();
    _deferring = true;
    try {
      changes();
    } finally {
      _deferring = false;
    }
    if (_notifyWanted) {
      _notifyWanted = false;
      _notify();
    }
    if (!_changedWhileDeferring) return;
    _changedWhileDeferring = false;
    _adjusting?.cancel();
    _heardBpm = _bpm;
    _fresh = true;
    _atMeeting = true;
    _starting = true;
    _sync();
  }

  var _changedWhileDeferring = false;

  void _syncIfPlaying() {
    if (!_playing) return;
    if (_deferring) {
      _changedWhileDeferring = true;
      return;
    }
    // Still waiting for the piano's bar line: the changed click waits for
    // it too, instead of carrying on from one never heard.
    if (_clock.waitLeft != null) _fresh = true;
    _sync();
  }

  /// Brings the sound in line with [isPlaying] and [bpm], one call at a
  /// time; changes made meanwhile are applied right after, all at once, so
  /// holding + only rebuilds the bar as often as the engine can follow.
  Future<void> _sync() => _requests.run();

  /// Counts the starts and stops: a run of [_apply] knows, when the engine
  /// answers, whether the player has pressed one since.
  var _session = 0;

  Future<void> _apply() async {
    // The start or stop this run answers: what it ends with belongs to it,
    // not to one pressed since (a stop, or a stop and a start again).
    final session = _session;
    try {
      if (!_playing || _disposed) {
        await _output.stop();
        return;
      }
      // The first beat always sounds from its start; after a change of tempo
      // the bar carries on from where it was.
      final fresh = _fresh;
      final atMeeting = _atMeeting;
      _fresh = false;
      _atMeeting = false;
      final started = await _output.play(
        ClickSound.bar(
          bpm: pulseBpm,
          signature: _signature,
          subdivision: _subdivision,
          backbeat: _backbeat,
        ),
        fromTheTop: fresh,
        atMeeting: atMeeting,
      );
      // The sound starts now (or on the piano's next bar line): line the
      // screen up with it, as it is heard. A fresh start lights up once the
      // first click comes out; a bar carrying on shows its place as it was
      // that long ago.
      if (session != _session) return;
      _starting = false;
      _clock.heard(started, latency: _outputLatency(), fresh: fresh);
    } catch (error) {
      debugPrint('Metronome could not start: $error');
      // Overtaken: the stop silences it (the run that answers it is next),
      // and a start since makes its own sound and shows its own failure.
      if (session != _session) return;
      _playing = false;
      _audioFailed = true;
      _starting = false;
      _clock.stop();
      _notify();
      try {
        await _output.stop();
      } catch (_) {}
    }
  }

  void _notify() {
    if (_deferring) {
      _notifyWanted = true;
      return;
    }
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _adjusting?.cancel();
    _disposed = true;
    _playing = false;
    _sync();
    super.dispose();
  }
}
