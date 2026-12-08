import 'dart:convert';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../audio/pitch.dart';
import '../audio/temperament.dart';
import '../features/harmony/drone_controller.dart';
import '../features/metronome/metronome_controller.dart';
import '../features/metronome/subdivision.dart';
import '../features/metronome/time_signature.dart';
import '../features/player/player_setup.dart';
import '../features/tuner/tuner_tuning.dart';
import 'app_navigation.dart';

/// How note names are chosen: from the app language, or fixed. [german] is
/// C D E… H, where B is B♭.
enum NoteNaming { auto, solfege, letters, german }

/// How the twelve notes are laid round the harmony circle: by fifths, or in
/// semitones, as on the fingerboard.
enum CircleLayout { fifths, chromatic }

/// The player's preferences, kept on the phone between launches.
class AppSettings extends ChangeNotifier {
  /// Settings that are not saved anywhere; used in tests.
  AppSettings() : _prefs = null;

  AppSettings._(this._prefs) {
    final prefs = _prefs!;
    // Each value is checked for its type as well: one saved by another
    // build or edited by hand must fall back to the default, not stop the
    // app from opening.
    final language = _read<String>(prefs, _languageKey);
    _languageCode = supportedLanguages.contains(language) ? language : null;
    _naming =
        NoteNaming.values.asNameMap()[_read<String>(prefs, _namingKey)] ??
        NoteNaming.auto;
    final a4 = _read<num>(prefs, _a4Key)?.toDouble();
    _a4 = a4 != null && isReferencePitch(a4) ? a4 : 440;
    _circleLayout =
        CircleLayout.values.asNameMap()[_read<String>(
          prefs,
          _circleLayoutKey,
        )] ??
        CircleLayout.fifths;
    // Nothing saved (every install before this setting existed) means the
    // scientific numbering, whatever the note names are.
    _octaveNumbering =
        OctaveNumbering.values.asNameMap()[_read<String>(
          prefs,
          _octaveNumberingKey,
        )] ??
        OctaveNumbering.scientific;
    final instrument = TunerTuning.values
        .asNameMap()[_read<String>(prefs, _tuningKey)];
    _instrument = instrument == null || instrument.isChromatic
        ? TunerTuning.guitar
        : instrument;
    _chromatic = _read<bool>(prefs, _chromaticKey) ?? true;
    _keepScreenOn = _read<bool>(prefs, _keepScreenOnKey) ?? true;
    _seenGuide = _read<bool>(prefs, _seenGuideKey) ?? false;
    _gesturesLocked = _read<bool>(prefs, _gesturesLockedKey) ?? false;
    _seenSwipeHint = _read<bool>(prefs, _seenSwipeHintKey) ?? false;
    final tolerance = _read<num>(prefs, _inTuneKey)?.toDouble();
    _inTuneCents = inTuneChoices.contains(tolerance) ? tolerance! : 5;
    final label = _read<String>(prefs, _signatureKey);
    _signature = TimeSignature.all.firstWhere(
      (s) => s.label == label,
      orElse: () => TimeSignature.fourFour,
    );
    _subdivision =
        Subdivision.values.asNameMap()[_read<String>(prefs, _subdivisionKey)] ??
        Subdivision.quarters;
    _backbeat = _read<bool>(prefs, _backbeatKey) ?? false;
    _transposition =
        Transposition.values.asNameMap()[_read<String>(
          prefs,
          _transpositionKey,
        )] ??
        Transposition.c;
    final bpm = _read<num>(prefs, _bpmKey);
    _bpm = bpm != null && bpm.isFinite
        ? bpm.round().clamp(
            MetronomeController.minBpm,
            MetronomeController.maxBpmFor(_signature),
          )
        : MetronomeController.startBpm;
    _section =
        AppSection.values.asNameMap()[_read<String>(prefs, _sectionKey)] ??
        AppSection.drone;
    _drone = _readDrone(prefs);
    _readPlayer(prefs);
  }

  /// The harmony as it was left, or null if nothing was kept (the first
  /// launch) or it cannot be read: each part falls back to its default.
  /// Kept as one JSON value since 1.4; the keys of before are read once,
  /// written in the new way and removed.
  static DroneSetup? _readDrone(SharedPreferences prefs) {
    if (_read<String>(prefs, _droneKey) case final text?) {
      try {
        return droneSetupFromJson(jsonDecode(text));
      } on FormatException {
        return null;
      }
    }
    final old = _readOldDrone(prefs);
    if (old != null) {
      final write = prefs.setString(
        _droneKey,
        jsonEncode(droneSetupToJson(old)),
      );
      write.then((saved) async {
        if (!saved) return;
        for (final key in _oldDroneKeys) {
          await prefs.remove(key);
        }
      }, onError: (Object error) => debugPrint('Not saved: $error'));
    }
    return old;
  }

  /// The harmony as kept by 1.3 and earlier, one key a choice.
  static DroneSetup? _readOldDrone(SharedPreferences prefs) {
    final note = _read<int>(prefs, 'harmony_note');
    if (note == null) return null;
    String? text(String key) => _read<String>(prefs, key);
    return droneSetupFromJson({
      'key': note,
      'voicing': text('harmony_voicing'),
      'chordVoicing': text('harmony_chord_voicing'),
      'chord': text('harmony_chord'),
      'progression': text('harmony_progression'),
      'style': text('harmony_style'),
      'continuous': _read<bool>(prefs, 'harmony_continuous'),
      'flats': [
        for (final f in _read<List<Object?>>(prefs, 'harmony_flats') ?? [])
          if (f is String) ?int.tryParse(f),
      ],
    });
  }

  static const _oldDroneKeys = [
    'harmony_note',
    'harmony_voicing',
    'harmony_chord_voicing',
    'harmony_chord',
    'harmony_progression',
    'harmony_style',
    'harmony_continuous',
    'harmony_flats',
  ];

  /// Reads the saved settings.
  static Future<AppSettings> load() async =>
      AppSettings._(await SharedPreferences.getInstance());

  static const supportedLanguages = ['en', 'it', 'es', 'fr', 'de', 'pt'];
  static const _languageKey = 'language';
  static const _namingKey = 'note_names';
  static const _a4Key = 'reference_pitch';
  static const _keepScreenOnKey = 'keep_screen_on';
  static const _seenGuideKey = 'seen_guide';
  static const _gesturesLockedKey = 'gestures_locked';
  static const _seenSwipeHintKey = 'seen_swipe_hint';
  static const _inTuneKey = 'in_tune_cents';
  static const _octaveNumberingKey = 'octave_numbering';
  static const _tuningKey = 'tuner_tuning';
  static const _chromaticKey = 'tuner_chromatic';

  /// The widths of the "in tune" zone the player can choose, in cents on
  /// each side of the note.
  static const inTuneChoices = [2.0, 5.0, 10.0];
  static const _circleLayoutKey = 'circle_layout';
  static const _bpmKey = 'metronome_bpm';
  static const _signatureKey = 'time_signature';
  static const _subdivisionKey = 'metronome_subdivision';
  static const _backbeatKey = 'metronome_backbeat';
  static const _transpositionKey = 'tuner_transposition';
  static const _sectionKey = 'section';
  static const _droneKey = 'harmony';
  static const _playerKey = 'player';

  final SharedPreferences? _prefs;
  String? _languageCode;
  NoteNaming _naming = NoteNaming.auto;
  double _a4 = 440;

  /// The value saved under [key] if it has type [T], otherwise null.
  static T? _read<T>(SharedPreferences prefs, String key) {
    final value = prefs.get(key);
    return value is T ? value : null;
  }

  /// Saves in the background: the setting already applies, and a failed
  /// write only means it is forgotten at the next launch.
  void _save(Future<bool>? write) {
    write?.catchError((Object error) {
      debugPrint('Settings could not be saved: $error');
      return false;
    });
  }

  /// One of [supportedLanguages], or null to follow the phone.
  String? get languageCode => _languageCode;
  NoteNaming get naming => _naming;

  /// Frequency of A4 in Hz, shared by the tuner and the drone.
  double get a4 => _a4;

  /// The locale to show the app in, or null to follow the phone.
  Locale? get locale => _languageCode == null ? null : Locale(_languageCode!);

  /// The note names to use when the app shows [appLocale].
  /// Do Re Mi takes the words of the app's language when it has a solfège of
  /// its own (Do mayor, Do majeur, Dó maior), Italian ones otherwise; by
  /// itself, the app uses Do Re Mi where musicians read it (Italian, Spanish,
  /// French, Portuguese) and the German letters, with H, in German.
  NoteNames noteNames(Locale appLocale) => switch (_naming) {
    NoteNaming.solfege => NoteNames.solfegeFor(appLocale.languageCode),
    NoteNaming.letters => NoteNames.letters,
    NoteNaming.german => NoteNames.german,
    NoteNaming.auto =>
      appLocale.languageCode == 'de'
          ? NoteNames.german
          : solfegeLanguages.contains(appLocale.languageCode)
          ? NoteNames.solfegeFor(appLocale.languageCode)
          : NoteNames.letters,
  };

  /// The languages whose musicians read Do Re Mi.
  static const solfegeLanguages = ['it', 'es', 'fr', 'pt'];

  void setLanguage(String? code) {
    assert(code == null || supportedLanguages.contains(code));
    _languageCode = code;
    _save(
      code == null
          ? _prefs?.remove(_languageKey)
          : _prefs?.setString(_languageKey, code),
    );
    notifyListeners();
  }

  void setNaming(NoteNaming naming) {
    _naming = naming;
    _save(_prefs?.setString(_namingKey, naming.name));
    notifyListeners();
  }

  var _octaveNumbering = OctaveNumbering.scientific;

  /// How octave numbers are written, apart from the note names: scientific
  /// (A4 = 440 Hz, the low E of a bass is E1) or Italian (La3, Mi0).
  OctaveNumbering get octaveNumbering => _octaveNumbering;

  void setOctaveNumbering(OctaveNumbering numbering) {
    if (numbering == _octaveNumbering) return;
    _octaveNumbering = numbering;
    _save(_prefs?.setString(_octaveNumberingKey, numbering.name));
    notifyListeners();
  }

  var _instrument = TunerTuning.guitar;
  var _chromatic = true;

  /// What the tuner compares notes with: any note, or the open strings of
  /// the chosen instrument.
  TunerTuning get tuning => _chromatic ? TunerTuning.chromatic : _instrument;

  /// The instrument chosen last, kept while the tuner is chromatic.
  TunerTuning get tunerInstrument => _instrument;

  bool get tunerChromatic => _chromatic;

  void setTunerChromatic(bool chromatic) {
    if (chromatic == _chromatic) return;
    _chromatic = chromatic;
    _save(_prefs?.setBool(_chromaticKey, chromatic));
    notifyListeners();
  }

  /// Chooses an instrument and tunes to its strings.
  void setTunerInstrument(TunerTuning instrument) {
    assert(!instrument.isChromatic);
    if (instrument == _instrument && !_chromatic) return;
    _instrument = instrument;
    _chromatic = false;
    _save(_prefs?.setString(_tuningKey, instrument.name));
    _save(_prefs?.setBool(_chromaticKey, false));
    notifyListeners();
  }

  var _transposition = Transposition.c;

  /// The key of the instrument the tuner names notes for: concert pitch, or
  /// the written notes of a B♭, E♭ or F instrument. Only the chromatic tuner
  /// uses it: the strings of the instruments in the menu sound as written.
  Transposition get transposition => _transposition;

  void setTransposition(Transposition transposition) {
    if (transposition == _transposition) return;
    _transposition = transposition;
    _save(_prefs?.setString(_transpositionKey, transposition.name));
    notifyListeners();
  }

  // PROTOTYPE: the temperament and the note it starts from.
  Temperament get temperament => previewTemperament;
  int get temperamentStart => previewStart;
  void setTemperament(Temperament t) {
    previewTemperament = t;
    notifyListeners();
  }

  void setTemperamentStart(int pc) {
    previewStart = pc;
    notifyListeners();
  }

  void setReferencePitch(double hz) {
    assert(isReferencePitch(hz));
    _a4 = hz;
    _save(_prefs?.setDouble(_a4Key, hz));
    notifyListeners();
  }

  CircleLayout _circleLayout = CircleLayout.fifths;
  bool _keepScreenOn = true;

  // Unsaved settings (tests) have nothing to teach: the guide is for the
  // first launch of the real app.
  bool _seenGuide = true;

  /// Whether the guide to the gestures has been shown once already.
  bool get seenGuide => _seenGuide;

  void markGuideSeen() {
    if (_seenGuide) return;
    _seenGuide = true;
    _save(_prefs?.setBool(_seenGuideKey, true));
  }

  // Unsaved settings (tests) have nothing to teach here either.
  bool _seenSwipeHint = true;

  /// Whether the hint to swipe between sections, shown the first time the
  /// phone is turned sideways, has been shown.
  bool get seenSwipeHint => _seenSwipeHint;

  void markSwipeHintSeen() {
    if (_seenSwipeHint) return;
    _seenSwipeHint = true;
    _save(_prefs?.setBool(_seenSwipeHintKey, true));
  }

  var _gesturesLocked = false;

  /// Whether the swipes between sections are turned off, for a rehearsal:
  /// only taps are left, so nothing changes by accident with a bow in the
  /// hand.
  bool get gesturesLocked => _gesturesLocked;

  void setGesturesLocked(bool value) {
    if (value == _gesturesLocked) return;
    _gesturesLocked = value;
    _save(_prefs?.setBool(_gesturesLockedKey, value));
    notifyListeners();
  }

  var _inTuneCents = 5.0;

  /// How many cents either side of a note still count as in tune.
  double get inTuneCents => _inTuneCents;

  void setInTuneCents(double cents) {
    assert(inTuneChoices.contains(cents));
    if (cents == _inTuneCents) return;
    _inTuneCents = cents;
    _save(_prefs?.setDouble(_inTuneKey, cents));
    notifyListeners();
  }

  /// Whether the screen stays on while something plays or the tuner
  /// listens.
  bool get keepScreenOn => _keepScreenOn;

  /// The order of the notes on the harmony circle.
  CircleLayout get circleLayout => _circleLayout;

  void setCircleLayout(CircleLayout layout) {
    if (layout == _circleLayout) return;
    _circleLayout = layout;
    _save(_prefs?.setString(_circleLayoutKey, layout.name));
    notifyListeners();
  }

  void setKeepScreenOn(bool value) {
    if (value == _keepScreenOn) return;
    _keepScreenOn = value;
    _save(_prefs?.setBool(_keepScreenOnKey, value));
    notifyListeners();
  }

  var _bpm = MetronomeController.startBpm;
  var _signature = TimeSignature.fourFour;
  var _subdivision = Subdivision.quarters;
  var _backbeat = false;

  /// The tempo, time signature, subdivision and click on 2 and 4 the
  /// metronome had last time.
  int get metronomeBpm => _bpm;
  TimeSignature get metronomeSignature => _signature;
  Subdivision get metronomeSubdivision => _subdivision;
  bool get metronomeBackbeat => _backbeat;

  /// Keeps the metronome's tempo, time signature, subdivision and
  /// click on 2 and 4 for the next launch. Nothing on screen listens to
  /// them, so nobody is told.
  void rememberMetronome({
    required int bpm,
    required TimeSignature signature,
    Subdivision subdivision = Subdivision.quarters,
    bool backbeat = false,
  }) {
    if (subdivision != _subdivision) {
      _subdivision = subdivision;
      _save(_prefs?.setString(_subdivisionKey, subdivision.name));
    }
    if (backbeat != _backbeat) {
      _backbeat = backbeat;
      _save(_prefs?.setBool(_backbeatKey, backbeat));
    }
    if (bpm != _bpm) {
      _bpm = bpm;
      _save(_prefs?.setInt(_bpmKey, bpm));
    }
    if (signature != _signature) {
      _signature = signature;
      _save(_prefs?.setString(_signatureKey, signature.label));
    }
  }

  var _section = AppSection.drone;

  /// The section on screen when the app was left: it opens there again, so
  /// that whoever plays along with the harmony need not pass the metronome.
  /// The first time it is Harmony, the section that shows the app best.
  AppSection get section => _section;

  /// Keeps [section] for the next launch; nothing listens to it.
  void rememberSection(AppSection section) {
    if (section == _section) return;
    _section = section;
    _save(_prefs?.setString(_sectionKey, section.name));
  }

  DroneSetup? _drone;
  String? _droneJson;

  /// The harmony as it was left, or null the first time.
  DroneSetup? get drone => _drone;

  /// Keeps the harmony's choices for the next launch, as the metronome's
  /// are; nothing listens to them.
  void rememberDrone(DroneSetup setup) {
    _drone = setup;
    // Nothing to write when only what plays changed, not the choice.
    final json = jsonEncode(droneSetupToJson(setup));
    if (json == _droneJson) return;
    _droneJson = json;
    _save(_prefs?.setString(_droneKey, json));
  }

  PlayerSetup? _player;
  String? _playerJson;

  /// The Player's track, speed and passage as they were left, or null with
  /// none (or in a web page, where a file does not outlive the page).
  PlayerSetup? get player => _player;

  void _readPlayer(SharedPreferences prefs) {
    if (kIsWeb) return;
    final text = _read<String>(prefs, _playerKey);
    if (text == null) return;
    try {
      _player = PlayerSetup.fromJson(jsonDecode(text));
    } on FormatException {
      _player = null;
    }
    // Unreadable: it is cleared by the next write.
    _playerJson = _player == null ? null : text;
  }

  /// Keeps what the Player holds for the next launch, or clears it when
  /// there is no track; written only when it changed, and never in a web
  /// page. Nothing listens to it.
  void rememberPlayer(PlayerSetup? setup) {
    if (kIsWeb) return;
    _player = setup;
    final json = setup == null ? null : jsonEncode(setup.toJson());
    if (json == _playerJson) return;
    _playerJson = json;
    _save(
      json == null
          ? _prefs?.remove(_playerKey)
          : _prefs?.setString(_playerKey, json),
    );
  }

  static const _takesKey = 'takes_today';
  String? _takeDay;
  var _takeCount = 0;

  /// The number of the next take recorded on [day], from 1 each day: it
  /// names the take (Take1_9_nov_2026). Kept between launches, so two takes
  /// of the same day never get the same name.
  int nextTakeNumber(DateTime day) {
    final today = '${day.year}-${day.month}-${day.day}';
    if (_takeDay == null) {
      final saved = _prefs == null ? null : _read<String>(_prefs, _takesKey);
      final parts = saved?.split('|');
      if (parts != null && parts.length == 2) {
        _takeDay = parts[0];
        _takeCount = int.tryParse(parts[1]) ?? 0;
      }
    }
    if (_takeDay != today) {
      _takeDay = today;
      _takeCount = 0;
    }
    _takeCount++;
    _save(_prefs?.setString(_takesKey, '$today|$_takeCount'));
    return _takeCount;
  }
}
