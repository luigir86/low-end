import 'dart:async';

import 'package:audio_session/audio_session.dart';
import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';

import 'track_output.dart';
import 'web_audio_engine.dart';

/// [TrackOutput] from the system's player: ExoPlayer on Android, the
/// browser's audio element in a web page. It reads the file a piece at a
/// time, so a track of any length plays at once and takes no memory.
///
/// The player is made at the first [open], never before (RNF-AVV-01).
class JustAudioTrackOutput implements TrackOutput {
  /// With [useClipLoop] the loop is a clip of the track repeated by the
  /// system player (gapless on Android). Without it the whole track plays
  /// and a timer jumps back at the end of the stretch: in a browser the clip
  /// would be checked only every 250 ms or so (just_audio_web).
  JustAudioTrackOutput({
    this.useClipLoop = !kIsWeb,
    this.freshPlayerPerTrack = kIsWeb,
    this.openTimeout = kIsWeb ? const Duration(seconds: 15) : null,
    this.reopenAtEnd = kIsWeb,
    Stream<void>? cuts,
  }) : _cuts = cuts ?? webTrackCuts;

  /// When the browser stops the track by itself (a call, another app's
  /// music) or refuses to play it: the Player must not look as if it played.
  final Stream<void> _cuts;
  StreamSubscription<void>? _cut;

  final bool useClipLoop;

  /// With [freshPlayerPerTrack] the browser's player is let go before
  /// another track is opened, and the next load makes a new one.
  /// just_audio_web keeps the player of the first track under the address
  /// of just_audio's list, which never changes: without this a second track
  /// would get the length and the sound of the first.
  final bool freshPlayerPerTrack;

  /// How long [open] waits for the player to tell the length of a track.
  /// A browser may never answer (Safari on the iPhone, for an MP3 it could
  /// not measure): after [openTimeout] the track is unreadable, and the
  /// Player says so instead of waiting for ever.
  final Duration? openTimeout;

  /// With [reopenAtEnd] a track that has played to its end is given to the
  /// player again, at its start. just_audio_web leaves the player
  /// "completed" at the end and makes it ready again only when the browser
  /// says it can play through, which Safari does not say again for a file
  /// it already holds: the player's position then stays still, so a passage
  /// A-B never turned at B, and the next end was never told.
  final bool reopenAtEnd;

  /// The track given to the player last, and how many have been: the end
  /// of one is not told once another is opening.
  TrackRef? _track;
  var _opens = 0;

  /// True once a track has been given to the player.
  var _hasTrack = false;

  AudioPlayer? _player;
  StreamSubscription<PlayerState>? _state;
  StreamSubscription<PlayerException>? _errors;
  StreamSubscription<AudioInterruptionEvent>? _interruptions;
  final _events = StreamController<TrackEvent>.broadcast();

  /// The track and the player change together: a late event of the one
  /// closed is ignored.
  var _generation = 0;
  var _speed = 1.0;

  /// How the track open was read (see [_lengthOf]): its clips must be read
  /// the same way, or the same point is somewhere else in the file.
  var _indexSeeking = true;

  /// The stretch that repeats, in the whole track.
  (Duration, Duration)? _loop;

  /// Where the clip begins in the whole track (the player counts from it).
  var _clipStart = Duration.zero;
  var _clipLooping = false;
  var _playing = false;
  Timer? _loopWatch;

  /// A jump back to A is on its way (see [_watchLoop]): the number of the
  /// jump, so that one left behind by a closed player or another track
  /// cannot hold the next ones.
  var _jumping = false;
  var _jumps = 0;

  /// How far before the end of the stretch the timer jumps back: the timer
  /// ticks every 16 ms, and the jump itself takes a moment. In the track's
  /// time at normal speed: slowed down the track goes less far in a tick,
  /// sped up further, so the lead is scaled by the speed.
  static const _loopLead = Duration(milliseconds: 15);

  AudioPlayer _create() {
    _endJump();
    final player = AudioPlayer(
      // Headphones pulled out are AudioRoute's business, and two pauses
      // racing leave the notification in the wrong state. A call or another
      // player is told by [_interruptions] below.
      handleInterruptions: false,
    );
    final generation = ++_generation;
    var ended = false;
    _state = player.playerStateStream.listen((state) {
      if (generation != _generation) return;
      // At its end just_audio stays "playing": stop and go back to the
      // start, once.
      if (state.processingState == ProcessingState.completed) {
        if (ended) return;
        ended = true;
        final loop = _loop;
        if (loop != null && !useClipLoop) {
          // A loop up to the very end of the track.
          ended = false;
          unawaited(player.seek(loop.$1));
          return;
        }
        unawaited(_finish(player));
      } else {
        ended = false;
      }
    });
    // While a track opens, [open] itself says what went wrong.
    _errors = player.errorStream.listen((error) {
      if (generation != _generation || !_playing) return;
      debugPrint('The track broke while it played: $error');
      _playing = false;
      _watchLoop();
      unawaited(player.pause());
      _events.add(TrackEvent.failed);
    });
    if (!kIsWeb) _listenForInterruptions(generation);
    _cut ??= _cuts.listen((_) {
      if (_playing) _events.add(TrackEvent.interrupted);
    });
    return player;
  }

  Future<void> _finish(AudioPlayer player) async {
    _playing = false;
    _watchLoop();
    final generation = _generation, opens = _opens;
    bool still() => generation == _generation && opens == _opens;
    await player.pause();
    final track = _track;
    if (reopenAtEnd && track != null) {
      try {
        await player.stop();
        if (!still()) return;
        await _load(player, track, Duration.zero, indexSeeking: true);
      } on Object catch (error) {
        // Another track opened meanwhile, or the file is gone: the next
        // open or play says so.
        debugPrint('The track could not be given again: $error');
      }
    } else {
      await player.seek(Duration.zero);
    }
    if (!still()) return;
    _events.add(TrackEvent.ended);
  }

  Future<void> _listenForInterruptions(int generation) async {
    final session = await AudioSession.instance;
    if (generation != _generation) return;
    _interruptions = session.interruptionEventStream.listen((event) {
      if (event.begin && event.type != AudioInterruptionType.duck) {
        _events.add(TrackEvent.interrupted);
      }
    });
  }

  @override
  Future<Duration> open(TrackRef track, {Duration at = Duration.zero}) async {
    final player = _player ??= _create();
    _opens++;
    final Duration? duration;
    _loop = null;
    _clipStart = Duration.zero;
    _playing = false;
    _watchLoop();
    try {
      if (_clipLooping) {
        _clipLooping = false;
        await player.setLoopMode(LoopMode.off);
      }
      if (freshPlayerPerTrack && _hasTrack) await player.stop();
      _hasTrack = true;
      _track = track;
      final loading = _lengthOf(player, track, at);
      final timeout = openTimeout;
      duration = timeout == null
          ? await loading
          : await loading.timeout(
              timeout,
              onTimeout: () {
                unawaited(player.stop());
                throw TrackOpenException(
                  TrackProblem.unreadable,
                  'the player did not tell the length',
                );
              },
            );
    } on PlayerInterruptedException {
      // Another open began before this one ended: the controller drops the
      // late answer.
      rethrow;
    } on TrackOpenException {
      rethrow;
    } on PlayerException catch (error) {
      throw TrackOpenException(_problemOf(error), error);
    } on Object catch (error) {
      throw TrackOpenException(TrackProblem.unreadable, error);
    }
    if (duration == null || duration <= Duration.zero) {
      throw TrackOpenException(TrackProblem.unreadable, 'no duration');
    }
    if (_speed != 1.0) await player.setSpeed(_speed);
    return duration;
  }

  /// The length of [track] once [player] has it, or null if not known.
  Future<Duration?> _lengthOf(
    AudioPlayer player,
    TrackRef track,
    Duration at,
  ) async {
    _indexSeeking = true;
    final length = await _load(player, track, at, indexSeeking: true);
    if (length != null) return length;
    // An MP3 with no Xing or VBRI frame and no length in its ID3 tag
    // (often one of constant bitrate): the index learns its length
    // only at the end of the file. Without the index, ExoPlayer
    // reckons it from the bitrate, exact for a constant one.
    _indexSeeking = false;
    return _load(player, track, at, indexSeeking: false);
  }

  /// Gives [track] to [player]; its length, or null if the player does not
  /// know it. With [indexSeeking] an MP3 of variable bitrate seeks to the
  /// right place: without an index, seeking is off by up to 1% of the
  /// length (3.6 s in 6 minutes).
  static Future<Duration?> _load(
    AudioPlayer player,
    TrackRef track,
    Duration at, {
    required bool indexSeeking,
    (Duration, Duration)? clip,
  }) {
    final whole = ProgressiveAudioSource(
      Uri.parse(track.uri),
      options: ProgressiveAudioSourceOptions(
        androidExtractorOptions: AndroidExtractorOptions(
          mp3Flags: indexSeeking
              ? AndroidExtractorOptions.flagMp3EnableIndexSeeking
              : 0,
        ),
      ),
    );
    return player.setAudioSource(
      clip == null
          ? whole
          : ClippingAudioSource(child: whole, start: clip.$1, end: clip.$2),
      initialPosition: at,
    );
  }

  /// 2005 and 2006 are Android's file not found and no permission, 2 the
  /// browser's network error for a blob that is gone: the file is missing.
  /// The rest is a file the system cannot play.
  static TrackProblem _problemOf(PlayerException error) => switch (error.code) {
    2005 || 2006 || 2 => TrackProblem.missing,
    _ => TrackProblem.unreadable,
  };

  @override
  Future<void> play() async {
    // The future of play() ends only when the playing stops: awaiting it
    // would hold the controller.
    final player = _player;
    _playing = true;
    _watchLoop();
    // What stops it is told by the events above and by [_cuts].
    unawaited(
      player?.play().catchError((Object error) {
        debugPrint('The track did not play: $error');
      }),
    );
  }

  @override
  Future<void> pause() async {
    _playing = false;
    _watchLoop();
    await _player?.pause();
  }

  @override
  Duration get position {
    final player = _player;
    return player == null ? Duration.zero : _clipStart + player.position;
  }

  @override
  Future<void> seek(Duration position) async {
    final inside = position - _clipStart;
    await _player?.seek(inside.isNegative ? Duration.zero : inside);
  }

  @override
  Future<void> setLoop(
    Duration? start,
    Duration? end, {
    required Duration at,
  }) async {
    final loop = start != null && end != null ? (start, end) : null;
    _loop = loop;
    final player = _player;
    if (player == null) return;
    final track = _track;
    if (useClipLoop && track != null) {
      // The clip is a source of its own, and the player counts from its
      // start. It is given at the point to play from: given at its start and
      // moved afterwards, while it plays, a moment of the start was heard.
      final from = loop?.$1 ?? Duration.zero;
      final inside = at - from;
      await player.setLoopMode(loop == null ? LoopMode.off : LoopMode.one);
      _clipStart = from;
      _clipLooping = loop != null;
      await _load(
        player,
        track,
        inside.isNegative ? Duration.zero : inside,
        indexSeeking: _indexSeeking,
        clip: loop,
      );
    } else {
      _watchLoop();
      // Already there (a track just opened at its passage): nothing to move.
      if ((position - at).abs() > _loopLead) await seek(at);
    }
  }

  /// Forgets a jump on its way: its player is let go.
  void _endJump() {
    _jumps++;
    _jumping = false;
  }

  /// Without clips, a timer ticks while a loop plays and jumps back to its
  /// start at its end.
  void _watchLoop() {
    final loop = _loop;
    final watching = !useClipLoop && loop != null && _playing;
    if (!watching) {
      _loopWatch?.cancel();
      _loopWatch = null;
      return;
    }
    _loopWatch ??= Timer.periodic(const Duration(milliseconds: 16), (_) {
      final stretch = _loop;
      final player = _player;
      if (stretch == null || player == null) return;
      // One jump at a time: until it lands, the next ticks still read the
      // old position and would ask for it again.
      if (_jumping) return;
      if (player.position >= stretch.$2 - _loopLead * _speed) {
        _jumping = true;
        final jump = ++_jumps;
        unawaited(
          player
              .seek(stretch.$1)
              // A seek that never lands frees the next ones all the same.
              .timeout(const Duration(milliseconds: 500), onTimeout: () {})
              .whenComplete(() {
                if (jump == _jumps) _jumping = false;
              }),
        );
      }
    });
  }

  @override
  Future<void> setSpeed(double speed) async {
    _speed = speed;
    await _player?.setSpeed(speed);
  }

  @override
  Stream<TrackEvent> get events => _events.stream;

  @override
  Future<void> close() async {
    _generation++;
    _endJump();
    _loop = null;
    _loopWatch?.cancel();
    _loopWatch = null;
    await _state?.cancel();
    await _errors?.cancel();
    await _interruptions?.cancel();
    await _cut?.cancel();
    final player = _player;
    _player = null;
    await player?.dispose();
    await _events.close();
  }
}
