part of 'harmony_controller.dart';

/// How HarmonyController plays what it holds: the piano's loops and the
/// held tone, their bar timer, and keeping the sound in line with what the
/// player chose (see HarmonyController._sync). The controller itself takes
/// the player's changes and says what is heard and shown.
extension _Playback on HarmonyController {
  /// Gets every chord of the progression ready, so each change of chord
  /// sounds on time.
  void _prepareProgression() {
    if (!_music.showsKey || usesPiano) return;
    final chords = [
      for (var i = 0; i < _music.bars; i++) ...[
        _frequenciesOf(_chordAt(i)),
        if (_music.splits(_bar(i))) _frequenciesOf(_chordAt(i, 1)),
      ],
    ];
    _output
        .prepare([
          for (final f in chords) (f, HarmonyController._gainsFor(f.length)),
        ])
        .catchError((Object error) {
          debugPrint('Harmony could not prepare the progression: $error');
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
      _music.voicing == HarmonyVoicing.root ? PianoStyle.drone : _style.piano;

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
    if (usesPiano) {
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
        _heard.landIn(left);
      } else {
        // The next bar line, or the change of chord before it, a little
        // ahead of now: what is that close counts as passed (see
        // [_placeAt]).
        final length = bar.inMicroseconds;
        final ahead = (at + HarmonyController._early).inMicroseconds;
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
      final at = usesPiano ? _loopClock.position : null;
      if (at != null) {
        _placeAt(at + HarmonyController._early);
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
      if (!usesPiano) _sync();
      _scheduleBar();
    });
  }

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
    if (!changed || !_playing || !usesPiano || _disposed || _batching > 0) {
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

  /// The loop the piano plays for the settings now, as [PianoOutput.play]
  /// and [PianoOutput.prerender] are asked for it. The piano counts pulses,
  /// like the clicks: three a beat in 6/8.
  PianoLoop _pianoLoop() {
    final signature = _clock.signature;
    return (
      chords: _music.pianoChords,
      secondHalves: _music.pianoSecondHalves,
      style: _pianoStyle,
      bpm: _clock.soundingBpm * signature.pulsesPerBeat,
      signature: signature,
      a4: _a4,
      phase: _phase,
    );
  }

  Future<void> _play() async {
    if (!_playing || _disposed) return;
    // The start or stop this run answers: what it ends with belongs to it,
    // not to one pressed since (a stop, or a stop and a start again).
    final generation = _generation;
    try {
      if (usesPiano) {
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
          await _output.play(
            f,
            HarmonyController._gainsFor(f.length),
            HarmonyController._fullVolume,
          );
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
      debugPrint('Harmony could not start: $error');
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
    final (:handOver, :fromTheTop, :onTheBeat, :patient, :again, :fixedBar) =
        _next.take();
    _lastBpm = _clock.soundingBpm;
    _lastSignature = _clock.signature;
    final loop = _pianoLoop();
    // What the change asks for is what already plays (changed and changed
    // back, or set to what it was): the loop goes on, not mixed again.
    final wanted = pianoLoopKey(loop);
    if (wanted == _sounding && !(fromTheTop && !handOver) && !again) {
      if (handOver) {
        _piano!.cancelHandOver();
        _handOverDue = null;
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
        chords: loop.chords,
        secondHalves: loop.secondHalves,
        style: loop.style,
        bpm: loop.bpm,
        signature: loop.signature,
        a4: loop.a4,
        phase: loop.phase,
        volume: HarmonyController._fullVolume,
        fromTheTop: fromTheTop,
        onTheBeat: onTheBeat,
        patient: patient,
        handOver: handOver,
        landsOn: fixedBar || !_music.showsKey
            ? null
            : (bars) =>
                  ((_barAfter(bars) ?? loop.phase) - loop.phase) %
                  loop.chords.length,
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
        _toneHandedOver?.cancel();
        _toneHandedOver = Timer(started.delay, () {
          if (!_toneSounding && !_disposed) _output.stop();
        });
      } else {
        await _output.stop();
      }
    }
    _sounding = wanted;
    _given = (from: loop.phase, bars: loop.chords.length);
    // Scheduled: from now on the wait is the loop's own (see [waitLeft]).
    if (handOver) _handOverDue = null;
    if (!_playing || _disposed || generation != _generation) return;
    // Lined up with the sound as it is heard, as the metronome does.
    _loopClock.heard(started, latency: _outputLatency(), fresh: fromTheTop);
    _soundStarted = true;
    _slowTimer?.cancel();
    if (_music.showsKey) {
      // Waiting for a bar line, the first chord is still to come: the one
      // it comes in on.
      if (started.delay > Duration.zero) {
        _placeAt(started.position);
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
    _given = null;
    try {
      _toneSounding = false;
      // The piano first, before anything is awaited: it lets go of what
      // plays now, never of a loop a start pressed meanwhile brings in.
      final piano = _piano?.stop();
      await _output.stop();
      await piano;
    } catch (error) {
      debugPrint('Harmony could not stop: $error');
    }
  }
}
