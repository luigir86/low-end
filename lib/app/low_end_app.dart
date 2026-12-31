import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart' show SystemNavigator;
import 'package:material_ui/material_ui.dart';

import '../actions/app_actions.dart';
import '../audio/audio_route.dart';
import '../audio/audio_scope.dart';
import '../audio/click_output.dart';
import '../audio/just_audio_track_output.dart';
import '../audio/mic_input.dart';
import '../audio/piano_output.dart';
import '../audio/pitch.dart';
import '../audio/soloud_engine.dart';
import '../audio/system_track_files.dart';
import '../audio/take_recorder.dart';
import '../audio/tone_output.dart';
import '../audio/track_files.dart';
import '../audio/track_output.dart';
import '../audio/violin_tone_output.dart';
import '../audio/web_audio_engine.dart';
import '../features/harmony/harmony_controller.dart';
import '../features/harmony/harmony_names.dart' show chordSymbol, giroName;
import '../features/metronome/metronome_controller.dart';
import '../features/player/player_controller.dart';
import '../features/player/recording_controller.dart';
import '../features/player/recording_controls.dart';
import '../features/player/take_name.dart';
import '../features/songs/receive_song.dart';
import '../features/songs/song.dart';
import '../features/songs/song_link.dart';
import '../features/songs/song_pictures.dart';
import '../features/songs/song_share_page.dart';
import '../features/tuner/reference_tone.dart';
import '../features/tuner/tuner_controller.dart';
import '../l10n/app_localizations.dart';
import 'app_navigation.dart';
import 'background_audio.dart';
import 'home_shell.dart';
import 'install_app.dart';
import 'install_button.dart';
import 'notice.dart';
import 'playback_rules.dart';
import 'screen_awake.dart';
import 'settings.dart';
import 'share_app.dart';
import 'theme.dart';

class LowEndApp extends StatefulWidget {
  /// How long after the first frame the harmony's piano is got ready, when
  /// the app opens on it: a touch before then plays all the same.
  @visibleForTesting
  static const prepareAfterLaunch = Duration(milliseconds: 1200);

  const LowEndApp({
    super.key,
    this.toneOutput,
    this.clickOutput,
    this.micInput,
    this.settings,
    this.backgroundAudio,
    this.pianoOutput,
    this.screenAwake,
    this.audioRoute,
    this.trackOutput,
    this.trackFiles,
    this.takeRecorder,
    this.receivedTracks,
    this.referenceToneOutput,
    this.install,
    this.songPictures,
  });

  /// Audio output for the harmony; defaults to the device's speakers.
  final ToneOutput? toneOutput;

  /// Audio output for the harmony's piano; defaults to the device's speakers.
  final PianoOutput? pianoOutput;

  /// Audio output for the tuner's tuning fork; defaults to the device's
  /// speakers, and a silent one when a test gives its own tone or click
  /// output.
  final ToneOutput? referenceToneOutput;

  /// Audio output for the metronome; defaults to the device's speakers.
  final ClickOutput? clickOutput;

  /// Audio input for the tuner; defaults to the device's microphone.
  final MicInput? micInput;

  /// Saved preferences (see [AppSettings.load]); unsaved defaults if null.
  final AppSettings? settings;

  /// Keeps the sound going in the background; the phone's foreground
  /// service by default.
  final BackgroundAudio? backgroundAudio;

  /// Keeps the screen on while something plays or the tuner listens; the
  /// phone's wake lock by default.
  final ScreenAwake? screenAwake;

  /// Where the sound comes out, and when the headphones are unplugged;
  /// Android's audio manager by default, nothing with test outputs.
  final AudioRoute? audioRoute;

  /// The Player's sound; the system's player by default, and a silent one
  /// when a test gives its own tone or click output.
  final TrackOutput? trackOutput;

  /// The Player's files (the file chooser); the system's by default, and
  /// finger-less ones when a test gives its own tone or click output.
  final TrackFiles? trackFiles;

  /// The Player's recorder; the microphone by default, and one that records
  /// nothing when a test gives its own tone or click output.
  final TakeRecorder? takeRecorder;

  /// Audio files opened or shared from another app ("Open with Low End");
  /// the system's by default, none when a test gives its own tone or click
  /// output.
  final Stream<TrackRef>? receivedTracks;

  /// "Install the app" (web app in a browser tab); the browser's by
  /// default, nothing to install in the Android app and the tests.
  final AppInstall? install;

  /// The songs' QR codes as pictures; the system's by default, and ones
  /// without a phone when a test gives its own tone or click output.
  final SongPictures? songPictures;

  @override
  State<LowEndApp> createState() => _LowEndAppState();
}

class _LowEndAppState extends State<LowEndApp> with WidgetsBindingObserver {
  late final _harmony = HarmonyController(
    widget.toneOutput ?? SoLoudToneOutput(),
    // Progressions change chord on the metronome's bars.
    clock: _metronome,
    // With a tone output given (as tests do) there is no piano, unless one
    // is given too: the real one needs the audio engine.
    piano:
        widget.pianoOutput ??
        (widget.toneOutput == null ? SoLoudPianoOutput() : null),
    outputLatency: () => _route.outputLatency,
  );
  late final _metronome = MetronomeController(
    widget.clickOutput ?? SoLoudClickOutput(),
    outputLatency: () => _route.outputLatency,
  );
  // The real route only with the real sound: tests give their own outputs.
  // A web page cannot know it.
  late final AudioRoute _route =
      widget.audioRoute ??
      (widget.toneOutput == null && widget.clickOutput == null
          ? (kIsWeb ? SpeakerAudioRoute() : AndroidAudioRoute())
          : FakeAudioRoute());
  StreamSubscription<void>? _unplugged;
  StreamSubscription<void>? _moved;
  StreamSubscription<void>? _interrupted;
  StreamSubscription<void>? _playerInterrupted;
  StreamSubscription<TrackRef>? _received;
  StreamSubscription<TrackProblem>? _troubles;
  StreamSubscription<Uint8List?>? _receivedPictures;
  late final _songPictures =
      widget.songPictures ??
      (_testOutputs ? FakeSongPictures() : SongPictures.system());
  late final _tuner = TunerController(widget.micInput ?? RecordMicInput());
  // The tuning fork plays a violin's open A through an output of its own,
  // so Harmony's note and chord stay as they are.
  late final _referenceTone = ReferenceTone(
    widget.referenceToneOutput ??
        (_testOutputs ? SilentToneOutput() : ViolinToneOutput()),
  );
  // The Player makes its system player at the first track, not before
  // (RNF-AVV-01); the tests never touch the real one.
  late final _player = PlayerController(
    widget.trackOutput ??
        (_testOutputs ? SilentTrackOutput() : JustAudioTrackOutput()),
    widget.trackFiles ?? (_testOutputs ? FakeTrackFiles() : systemTrackFiles()),
  );
  // The microphone is opened only when REC is touched.
  late final _recording = RecordingController(
    widget.takeRecorder ??
        (_testOutputs ? FakeTakeRecorder() : RecordTakeRecorder()),
    player: _player,
    navigation: _navigation,
    nameTake: (now) =>
        takeName(_notificationTexts(), _settings.nextTakeNumber(now), now),
  );
  bool get _testOutputs =>
      widget.toneOutput != null || widget.clickOutput != null;
  late final BackgroundAudio _background =
      widget.backgroundAudio ?? MediaNotificationAudio();
  late final ScreenAwake _screenAwake =
      widget.screenAwake ?? SystemScreenAwake();
  // The app opens on the section it was left on.
  late final _navigation = AppNavigation(section: _settings.section);

  /// With the screen off or the app in the background, the harmony and the
  /// metronome carry on, kept alive by a media notification.
  late final _notification = NowPlayingNotification(
    harmony: _harmony,
    metronome: _metronome,
    player: _player,
    background: _background,
    describe: () => _describePlaying(_notificationTexts()),
    playingTitle: () => _notificationTexts().backgroundPlaying,
    appTitle: () => _notificationTexts().appTitle,
  );
  late final _pauses = PauseRules(
    harmony: _harmony,
    metronome: _metronome,
    player: _player,
    notification: _notification,
  );

  /// Shows the notice that the sound paused for the tuner.
  final _notices = GlobalKey<NoticeHostState>();
  late final _settings = widget.settings ?? AppSettings();
  late final _install = widget.install ?? AppInstall();

  /// For the windows that actions open (install_app).
  final _navigatorKey = GlobalKey<NavigatorState>();
  late final _actions = AppActions(
    harmony: _harmony,
    metronome: _metronome,
    tuner: _tuner,
    referenceTone: _referenceTone,
    player: _player,
    recording: _recording,
    navigation: _navigation,
    settings: _settings,
    shareApp: () async {
      final l10n = _notificationTexts();
      if (await shareLowEnd(l10n)) _notices.currentState?.show(l10n.linkCopied);
    },
    shareSong: (song) async {
      if (_navigatorKey.currentContext case final context?) {
        // The answer does not wait for the page to close.
        unawaited(shareSong(context, song));
      }
    },
    install: _install,
    showInstall: () async {
      final context = _navigatorKey.currentState?.overlay?.context;
      if (context == null) return;
      // The answer does not wait for the window to close.
      unawaited(installLowEndFrom(context, _install, guideFirst: true));
    },
  );

  // The reference A last given to the harmony: the settings also change for
  // the language and the note names, which must not retune it.
  late double _harmonyA4 = _settings.a4;

  @override
  void initState() {
    super.initState();
    // The harmony plays at the reference A chosen in the settings.
    _harmony.setReferencePitch(_harmonyA4);
    _referenceTone.setReferencePitch(_harmonyA4);
    // The metronome comes back as it was left: time signature first, since
    // the fastest tempo depends on it.
    _metronome.setSignature(_settings.metronomeSignature);
    _metronome.setBpm(_settings.metronomeBpm);
    _metronome.setSubdivision(_settings.metronomeSubdivision);
    _metronome.setBackbeat(_settings.metronomeBackbeat);
    _metronome.addListener(_rememberMetronome);
    // The harmony comes back as it was left; the first time it opens on the
    // piano playing a progression, the mode most played and the most
    // inviting: the giro di Do in A (A F#m D E7, as in Stand by Me), a chord
    // on every beat, with the chord menu on the chord (set before it plays,
    // so nothing starts yet).
    final kept = _settings.harmony;
    if (kept != null) {
      _harmony.restore(kept);
    } else if (_harmony.hasPiano) {
      _harmony
        ..setVoicing(HarmonyVoicing.chord)
        ..setVoicing(HarmonyVoicing.progression);
    }
    _harmony.addListener(_rememberHarmony);
    // The Player's track, speed and passage come back too; nothing is asked
    // of the system until the tab is reached.
    final track = _settings.player;
    if (track != null) _player.restore(track);
    _player.addListener(_rememberPlayer);
    _hidden;
    _tuner.highestHz = _settings.tuning.highestHz;
    _settings.addListener(_onSettingsChanged);
    _navigation.addListener(_onNavigationChanged);
    _navigation.sliding.addListener(_preparePiano);
    _harmony.addListener(_onPlayingChanged);
    _metronome.addListener(_onPlayingChanged);
    _player.addListener(_onPlayerChanged);
    // A file chosen, or come from another app, over a take not saved.
    _player.askTakeLoss = () async {
      final context = _navigatorKey.currentContext;
      return context != null && await askDelete(context);
    };
    _troubles = _player.troubles.listen(_onTrackTrouble);
    _recording.addListener(_keepScreenOn);
    // Coming to the tuner starts it only when nothing plays.
    _tuner.autoStartAllowed = () =>
        !_harmony.isPlaying &&
        !_metronome.isPlaying &&
        !_player.isPlaying &&
        !_referenceTone.isPlaying;
    _tuner.addListener(_onTunerChanged);
    _referenceTone.addListener(_onReferenceToneChanged);
    _commands = _background.commands.listen(_notification.command);
    // Headphones pulled out: the sound stops before it reaches the speaker.
    // The sound comes out elsewhere: the lights keep to it.
    _moved = _route.moved.listen((_) {
      _metronome.realign();
      _harmony.realign();
    });
    _unplugged = _route.unplugged.listen(
      (_) => _pauseFor(PauseReason.unplugged),
    );
    // A call came (on Android), or the iPhone's browser cut the sound (a
    // call, the locked screen): the app must not look as if it played on,
    // unheard.
    _interrupted = _route.interrupted.listen(
      (_) => _pauseFor(PauseReason.interrupted),
    );
    // A call, or another player, took the Player's sound.
    _playerInterrupted = _player.interruptions.listen(
      (_) => _pauseFor(PauseReason.interrupted),
    );
    // A track a teacher sent on WhatsApp, tapped there: it opens in the
    // Player, ready to study.
    _received =
        (widget.receivedTracks ??
                (_testOutputs
                    ? const Stream<TrackRef>.empty()
                    : receivedTracks()))
            .listen(_openReceived, onError: _receiveFailed);
    // The QR code of a song, shared from a chat.
    _receivedPictures = _songPictures.received.listen(_openSongPicture);
    // If the app opens on the tuner (where it was left, or a link), start
    // listening once the first frame is up, so the microphone never delays
    // it. Opening on the harmony, its piano is got ready a moment later
    // (RNF-AVV-01): reading the recordings holds the screen's thread, and
    // the first frames, the slide hint among them, must not wait for it.
    // In a browser only the recordings are read: the sound engine waits
    // for a touch (see SoLoudPianoOutput.prepare).
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_navigation.tunerVisible) _tuner.resume();
      if (_navigation.section == AppSection.player) _player.activate();
      _prepareAtLaunch = Timer(LowEndApp.prepareAfterLaunch, _preparePiano);
      if (_startsEngineAhead) {
        _engineAhead = Timer(_engineAheadAfter, _startEngineWhenStill);
      }
    });
    // Registered before MaterialApp's own observer, so action links are
    // handled here instead of being treated as pages to open.
    WidgetsBinding.instance.addObserver(this);
    final initial = WidgetsBinding.instance.platformDispatcher.defaultRouteName;
    if (initial != '/') {
      final link = Uri.parse(initial);
      // An action the app is opened with (a launcher shortcut, an
      // assistant), or a song someone sent, already says what the player
      // came for, Harmony too: the first launch asks nothing over it (see
      // HomeShell).
      if (AppActions.parseLink(link) != null || isSongLink(link)) {
        _settings.markGuideSeen();
      }
      _runLink(link);
    }
  }

  /// Opens a file from another app in the Player, on screen. A recording
  /// under way stops first and is kept, as when leaving the Player.
  Future<void> _openReceived(TrackRef track) async {
    if (_recording.active) await _recording.finish();
    _navigation.open(AppSection.player);
    // The page of a song covers the Player, and is not closed for it: what
    // is written there would be lost.
    if (_settings.songs.editing) {
      _notices.currentState?.show(_notificationTexts().songTrackWaits);
    }
    // Over a take not saved, only after a yes.
    await _player.openChosen(track);
  }

  /// Opens the song in a picture shared from another app, as soon as there is
  /// a screen to open it on.
  void _openSongPicture(Uint8List? picture) {
    final navigator = _navigatorKey.currentState;
    if (navigator == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _openSongPicture(picture);
      });
      return;
    }
    unawaited(receiveSongPicture(navigator, picture));
  }

  /// A file that did not open, or broke while it played, with a track still
  /// there: its rows keep their place, so the problem is said at the top.
  void _onTrackTrouble(TrackProblem problem) {
    final l10n = _notificationTexts();
    _notices.currentState?.show(switch (problem) {
      TrackProblem.unreadable => l10n.playerUnreadable,
      TrackProblem.missing => l10n.playerMissing,
    });
  }

  /// A file from another app that could not be taken: the Player, where
  /// it was going, says so at the top rather than nothing happening.
  void _receiveFailed(Object error) {
    _navigation.open(AppSection.player);
    _notices.currentState?.show(_notificationTexts().playerUnreadable);
  }

  void _rememberMetronome() => _settings.rememberMetronome(
    bpm: _metronome.bpm,
    signature: _metronome.signature,
    subdivision: _metronome.subdivision,
    backbeat: _metronome.backbeat,
  );

  void _rememberHarmony() => _settings.rememberHarmony(_harmony.setup);

  void _rememberPlayer() {
    // While a new track opens the old one is gone and the new one not yet
    // there: nothing is written until it is known which stays.
    if (_player.status == PlayerStatus.opening) return;
    if (_player.track != _rememberedTrack) return _writePlayer();
    // The same track: A or B under the finger moves tens of times a second,
    // and is written once it rests.
    _playerWrite?.cancel();
    _playerWrite = Timer(PlayerController.settleAfter, _writePlayer);
  }

  /// The track last kept for the next launch, and the write that waits.
  TrackRef? _rememberedTrack;
  Timer? _playerWrite;

  void _writePlayer() {
    _playerWrite?.cancel();
    _playerWrite = null;
    _rememberedTrack = _player.track;
    _settings.rememberPlayer(_player.setup);
  }

  /// Out of sight, the app may be closed at any time: nothing waits.
  late final _hidden = AppLifecycleListener(
    onHide: () {
      if (_playerWrite != null) _writePlayer();
    },
    // Another tab of the web app may have changed the songs.
    onShow: () => unawaited(_settings.songs.refresh()),
  );

  void _onSettingsChanged() {
    _keepScreenOn();
    // The notification names the notes in the player's way.
    _notification.refresh();
    // The tuner listens as high as the instrument chosen plays.
    _tuner.highestHz = _settings.tuning.highestHz;
    if (_settings.a4 == _harmonyA4) return;
    _harmonyA4 = _settings.a4;
    _harmony.setReferencePitch(_harmonyA4);
    // The tuning fork, sounding, glides to the new A.
    _referenceTone.setReferencePitch(_harmonyA4);
  }

  /// The tuner listens whenever it is on screen, and only then; coming back
  /// it listens again, unless the player paused it.
  ///
  /// Coming to the Tuner tab, it listens only when nothing plays: a swipe too
  /// far must not stop the click or the harmony. Then the player starts it
  /// with a touch (see [_onTunerChanged]). Leaving the tab, nothing starts by
  /// itself: the click must not come back unasked, out of time with the band.
  void _onNavigationChanged() {
    if (_navigation.tunerVisible) {
      _tuner.resume();
    } else {
      _tuner.stop();
      // The tuning fork belongs to the tuner, and goes with it.
      _stopTone();
    }
    if (_navigation.section == AppSection.player) {
      _player.activate();
    }
    _settings.rememberSection(_navigation.section);
    _preparePiano();
    _keepScreenOn();
  }

  /// In a browser the audio engine may sound only after a touch, but it can
  /// start before one, held silent: it does, a moment after the first
  /// frame, so that the first touch only wakes it (web/flutter_bootstrap.js)
  /// and the first sound need not wait for the engine to start (in Safari
  /// that was more than half a second). With the real sound only, and not
  /// on the very first opening, which soon reloads itself.
  bool get _startsEngineAhead =>
      kIsWeb &&
      widget.toneOutput == null &&
      widget.clickOutput == null &&
      webPageIsolated();

  Timer? _engineAhead;

  Timer? _prepareAtLaunch;

  /// Long enough for the first frame's own work to be done.
  static const _engineAheadAfter = Duration(milliseconds: 300);

  /// Starts the engine once the sections stop sliding: starting it takes
  /// the page's thread a moment, which would show in the slide.
  void _startEngineWhenStill() {
    if (!mounted) return;
    if (_navigation.sliding.value) {
      void still() {
        if (_navigation.sliding.value) return;
        _navigation.sliding.removeListener(still);
        _startEngineWhenStill();
      }

      _navigation.sliding.addListener(still);
      return;
    }
    prepareSoLoud().catchError((Object error) {
      debugPrint('The audio engine could not start: $error');
    });
  }

  /// Coming to the harmony, the piano's notes are read before the touch;
  /// once the sections have stopped sliding, since in a browser reading
  /// them holds the screen up for a few seconds.
  void _preparePiano() {
    if (_navigation.section == AppSection.harmony &&
        !_navigation.sliding.value) {
      _harmony.preparePiano();
    }
  }

  /// Whenever the tuner starts listening, whatever sounds is paused, or the
  /// microphone would hear it instead of the instrument. No notice: the
  /// player has just touched the tuner, and the dial shows what stopped.
  /// Only as it starts, not at every reading: a sound started while it
  /// listens (from the notification, the headphones) pauses the tuner
  /// instead (see [_onPlayingChanged]).
  var _tunerWasListening = false;

  void _onTunerChanged() {
    _keepScreenOn();
    final listening = _tuner.isListening;
    if (listening && !_tunerWasListening) {
      // Listening again: the tuning fork stops, or the tuner would hear it.
      _stopTone();
      _showPaused(_pauses.tunerChanged(listening: true));
    }
    _tunerWasListening = listening;
  }

  /// A sound started while the tuner listens: the tuner gives way, as the
  /// Player does, and its dial says Listen again. Not the player's own pause:
  /// coming back to the tuner with nothing playing, it listens.
  void _pauseTunerFor() {
    if (_tuner.isListening) _tuner.stop();
  }

  /// The tuning fork plays alone, as the Player does: starting it turns the
  /// microphone off (the tuner would hear its own A) and pauses whatever
  /// plays, with no notice (the touch is the reason).
  var _toneWasPlaying = false;

  /// The tuner listened when the tuning fork started: it listens again when
  /// the fork is stopped, as one goes from the A to the string and back.
  /// Forgotten when the fork stops for something else (see [_stopTone]).
  var _listenAfterTone = false;
  Timer? _listenAgain;

  /// Long enough for the fork to be silent: the tuner would hear it end.
  static const _toneDiesAway = Duration(milliseconds: 300);

  /// Stops the tuning fork because of something else (another sound, the
  /// tuner leaving, a call): the tuner does not listen again by itself.
  void _stopTone() {
    _listenAfterTone = false;
    _listenAgain?.cancel();
    _referenceTone.stop();
  }

  void _onReferenceToneChanged() {
    final playing = _referenceTone.isPlaying;
    if (playing && !_toneWasPlaying) {
      _listenAgain?.cancel();
      _listenAfterTone = _tuner.isListening;
      _tuner.stop();
      _pauses.pauseFor(PauseReason.tuner);
    } else if (!playing && _toneWasPlaying && _listenAfterTone) {
      _listenAfterTone = false;
      _listenAgain = Timer(_toneDiesAway, () {
        if (_navigation.tunerVisible) _tuner.resume();
      });
    }
    _toneWasPlaying = playing;
    _onPlayingChanged();
  }

  /// A call or the headphones pulled out stop the tuning fork too.
  void _pauseFor(PauseReason why) {
    _stopTone();
    _showPaused(_pauses.pauseFor(why));
  }

  /// A notice that says why the sound paused, with a button to play it
  /// again (see [PauseRules]), only when the reason is not plain to see.
  /// The tuner touched, the Player started or the headphones pulled out
  /// come from the player's own gesture: a notice would only cover the
  /// controls. A call, or the iPhone's browser cutting the sound, does not:
  /// back in the app, the notice says why it is silent.
  void _showPaused(Paused? paused) {
    if (paused == null || paused.why != PauseReason.interrupted) return;
    final l10n = _notificationTexts();
    _notices.currentState?.show(
      l10n.pausedInterrupted,
      actionLabel: l10n.resume,
      onAction: () => _pauses.resume(paused),
    );
  }

  /// The screen stays on while anything plays or the tuner listens. While a
  /// take records it does whatever the settings say: with the screen off the
  /// recording would stop.
  void _keepScreenOn() => _screenAwake.keepOn(
    _recording.active ||
        _settings.keepScreenOn &&
            (_harmony.isPlaying ||
                _metronome.isPlaying ||
                _player.isPlaying ||
                _referenceTone.isPlaying ||
                _tuner.isListening),
  );

  StreamSubscription<MediaCommand>? _commands;

  /// The Player started: it plays alone, so the metronome and Harmony
  /// pause, with no notice (RF-PLY-04).
  var _playerWasPlaying = false;

  void _onPlayerChanged() {
    final playing = _player.isPlaying;
    if (playing && !_playerWasPlaying) {
      _stopTone();
      _pauseTunerFor();
      _showPaused(_pauses.pauseFor(PauseReason.player));
    }
    _playerWasPlaying = playing;
    _onPlayingChanged();
  }

  var _soundWasPlaying = false;

  void _onPlayingChanged() {
    // The metronome or Harmony started: the Player gives way, with no
    // notice (they are what the person just asked for). Only when one of
    // them starts, not while the Player's own start is pausing them.
    final sound = _harmony.isPlaying || _metronome.isPlaying;
    if (sound && !_soundWasPlaying) {
      if (_player.isPlaying) _player.stop();
      _stopTone();
      _pauseTunerFor();
    }
    _soundWasPlaying = sound;
    final tone = _referenceTone.isPlaying;
    _route.playing = sound || tone || _player.isPlaying;
    _keepScreenOn();
    // In a web page the engine sleeps a while after the last sound.
    setWebAudioIdle(!sound && !tone);
    _notification.update();
  }

  /// "Metronome 120 BPM · 4/4" and "Harmony A major", one per line: what is
  /// playing, for the notification.
  String _describePlaying(AppLocalizations l10n) {
    // The Player plays alone: the track, and then who plays it.
    if (_player.isPlaying) {
      return '${_player.title ?? l10n.playerTab}\n'
          '${_player.artist ?? l10n.playerTab}';
    }
    final parts = <String>[];
    if (_metronome.isPlaying) {
      parts.add(
        '${l10n.metronomeTab} ${l10n.bpmValue('${_metronome.soundingBpm}')} · '
        '${_metronome.signature.label}',
      );
    }
    if (_harmony.isPlaying) {
      final names = _settings.noteNames(_locale());
      final root = spell(_harmony.rootPitchClass, _harmony.rootLetter, names);
      final chord = _harmony.currentChord;
      // A progression is named by its key, not by the chord of the moment:
      // the notification would otherwise change at every bar.
      final what = _harmony.music.voicing == HarmonyVoicing.progression
          ? l10n.progressionInKey(
              _settings.songs.playing(_harmony.music)?.title ??
                  giroName(l10n, _harmony.music.giro),
              spell(
                _harmony.music.note.pitchClass,
                _harmony.music.keyLetter,
                names,
              ),
            )
          : chord == null
          ? root
          : chordSymbol(chord, root, names);
      parts.add('${l10n.harmonyTab} $what');
    }
    return parts.join('\n');
  }

  Locale _locale() =>
      _settings.locale ?? WidgetsBinding.instance.platformDispatcher.locale;

  AppLocalizations _notificationTexts() {
    final locale = _locale();
    return AppLocalizations.delegate.isSupported(locale)
        ? lookupAppLocalizations(locale)
        : lookupAppLocalizations(const Locale('en'));
  }

  @override
  Future<bool> didPushRouteInformation(RouteInformation info) async =>
      _runLink(info.uri);

  /// Handles every link the app is opened with: runs an action link such as
  /// `lowend://action/harmony_play?note=A`, sent by an assistant, a shortcut or
  /// an automation app. In the web app the link is the page's address, such
  /// as `…/low-end/#/action/harmony_play?note=A`; it is then put back to the
  /// plain address, so that reloading the page does not run it again (a
  /// song's page puts its own there while it is open, see openSongEditor).
  bool _runLink(Uri uri) {
    if (kIsWeb && uri.path != '/') {
      SystemNavigator.routeInformationUpdated(
        uri: Uri(path: '/'),
        replace: true,
      );
    }
    try {
      if (songFromUri(uri) case final song?) {
        _openSong(song);
        return true;
      }
    } on FormatException catch (error) {
      debugPrint('Song link not read: $error');
      _openSong(null);
      return true;
    }
    final link = AppActions.parseLink(uri);
    if (link == null) {
      // The app has a single page, so there is nothing else to open.
      debugPrint('Ignored link: $uri');
      return true;
    }
    final (name, args) = link;
    _actions.call(name, args, true).then((result) {
      if (result['ok'] != true) debugPrint('Action link failed: $result');
    });
    return true;
  }

  /// Opens the page of a [song] someone sent (see [receiveSong]), as soon as
  /// there is a screen to open it on; with null says that it cannot be read.
  void _openSong(Song? song) {
    final navigator = _navigatorKey.currentState;
    if (navigator == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _openSong(song);
      });
      return;
    }
    if (song == null) {
      _notices.currentState?.show(_notificationTexts().songUnreadable);
    } else {
      receiveSong(navigator, song);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    // The settings may come from main() and outlive this state.
    _settings.removeListener(_onSettingsChanged);
    _navigation.removeListener(_onNavigationChanged);
    _navigation.sliding.removeListener(_preparePiano);
    _engineAhead?.cancel();
    _prepareAtLaunch?.cancel();
    _listenAgain?.cancel();
    _harmony.removeListener(_onPlayingChanged);
    _harmony.removeListener(_rememberHarmony);
    _metronome.removeListener(_onPlayingChanged);
    _metronome.removeListener(_rememberMetronome);
    _player.removeListener(_onPlayerChanged);
    _player.removeListener(_rememberPlayer);
    _hidden.dispose();
    if (_playerWrite != null) _writePlayer();
    _recording.removeListener(_keepScreenOn);
    _tuner.removeListener(_onTunerChanged);
    _referenceTone.removeListener(_onReferenceToneChanged);
    _commands?.cancel();
    _received?.cancel();
    _receivedPictures?.cancel();
    _troubles?.cancel();
    _unplugged?.cancel();
    _moved?.cancel();
    _interrupted?.cancel();
    _playerInterrupted?.cancel();
    if (widget.audioRoute == null) _route.dispose();
    _background.show(MediaState.off, title: '');
    _screenAwake.keepOn(false);
    _harmony.dispose();
    _metronome.dispose();
    _tuner.dispose();
    _referenceTone.dispose();
    _recording.dispose();
    _player.dispose();
    _navigation.dispose();
    if (widget.settings == null) _settings.dispose();
    if (widget.install == null) _install.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AudioScope(
      harmony: _harmony,
      metronome: _metronome,
      tuner: _tuner,
      referenceTone: _referenceTone,
      player: _player,
      recording: _recording,
      navigation: _navigation,
      actions: _actions,
      settings: _settings,
      install: _install,
      songPictures: _songPictures,
      child: ListenableBuilder(
        listenable: _settings,
        builder: (context, _) => _app(),
      ),
    );
  }

  Widget _app() => MaterialApp(
    navigatorKey: _navigatorKey,
    // Notices go at the top, over every page (see NoticeHost). The ground
    // under every page: Android's page fade (PredictiveBack, FadeForwards)
    // shows the old and the new page half transparent for a moment, and
    // where nothing was painted the phone showed its wallpaper.
    builder: (context, child) => ColoredBox(
      color: Theme.of(context).colorScheme.surface,
      child: NoticeHost(key: _notices, child: child!),
    ),
    // Null follows the phone's language.
    locale: _settings.locale,
    onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    // Always dark, whatever the phone is set to (docs/style.md).
    theme: LowEndTheme.dark,
    // Always start on the main screen: a launch link is an action, not a
    // page (see _runLink).
    onGenerateRoute: (_) =>
        MaterialPageRoute<void>(builder: (_) => const HomeShell()),
    onGenerateInitialRoutes: (_) => [
      MaterialPageRoute<void>(builder: (_) => const HomeShell()),
    ],
  );
}
