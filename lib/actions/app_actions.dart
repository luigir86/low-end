import 'dart:convert';

import 'package:flutter/foundation.dart' show kIsWeb;

import '../app/about.dart' as about;
import '../app/app_navigation.dart';
import '../app/install_app.dart';
import '../app/settings.dart';
import '../audio/pitch.dart';
import '../audio/recorded_track.dart';
import '../features/harmony/giro_text.dart';
import '../features/harmony/harmony.dart';
import '../features/harmony/harmony_controller.dart';
import '../features/metronome/metronome_controller.dart';
import '../features/metronome/subdivision.dart';
import '../features/metronome/time_signature.dart';
import '../features/player/player_controller.dart';
import '../features/player/recording_controller.dart';
import '../features/player/take_name.dart';
import '../features/songs/example_song.dart';
import '../features/songs/song.dart';
import '../features/songs/song_book.dart';
import '../features/tuner/reference_tone.dart';
import '../features/tuner/tuner_controller.dart';
import '../features/tuner/tuner_reading.dart';
import '../features/tuner/tuner_tuning.dart';

/// One thing the app can do, described so a language model (or any other
/// program) can find it, call it and understand the answer.
///
/// [parameters] is a JSON Schema object, the format used for tools by MCP and
/// by the Claude, Gemini and OpenAI APIs.
class AppAction {
  const AppAction({
    required this.name,
    required this.description,
    this.parameters = const {},
    this.required = const [],
  });

  final String name;
  final String description;
  final Map<String, Map<String, Object?>> parameters;
  final List<String> required;

  Map<String, Object?> toJson() => {
    'name': name,
    'description': description,
    'input_schema': {
      'type': 'object',
      'properties': parameters,
      if (required.isNotEmpty) 'required': required,
      'additionalProperties': false,
    },
  };
}

/// An action was called with arguments it cannot use.
class ActionError implements Exception {
  ActionError(this.message);

  final String message;

  @override
  String toString() => message;
}

/// The app's action layer: everything a player can do on screen, available
/// as named actions with JSON arguments and a JSON answer.
///
/// The screens and the outside world (deep links today; Android App
/// Functions, Siri Shortcuts or an MCP server later) go through the same
/// controllers, so an assistant can do anything a finger can. Every answer
/// carries the full [state], so the caller always knows where things stand.
///
/// Rules every action follows: each sound (metronome, Harmony, tuner) is
/// started and stopped on its own, from its own section; the tabs and the
/// swipes only navigate, and locking the gestures does not affect actions. A
/// start action opens its section, since the sound is played from there; the
/// tuner is the exception that listens only while on screen, and listening
/// pauses the metronome and Harmony (`_pauseForTuner` in low_end_app.dart).
class AppActions {
  AppActions({
    required this.harmony,
    required this.metronome,
    required this.tuner,
    this.referenceTone,
    required this.player,
    this.recording,
    required this.navigation,
    required this.settings,
    this.openLink = about.openLink,
    this.shareApp,
    this.shareSong,
    this.install,
    this.showInstall,
  });

  final HarmonyController harmony;
  final MetronomeController metronome;
  final TunerController tuner;

  /// The tuner's tuning fork; null where there is none (some tests).
  final ReferenceTone? referenceTone;
  final PlayerController player;

  /// The Player's recording; null where there is none (some tests).
  final RecordingController? recording;
  final AppNavigation navigation;
  final AppSettings settings;

  /// The player's own songs.
  SongBook get songs => settings.songs;

  /// Opens a web address outside the app (the store page for rate_app); a
  /// test passes one that only writes the address down.
  final Future<void> Function(String url) openLink;

  /// Opens the share sheet with the message that recommends Low End, in the
  /// app's language (the "Share" button of the settings); null where there
  /// is none (some tests).
  final Future<void> Function()? shareApp;

  /// Opens the page that shares a song of the player's own; null where there
  /// is none (some tests).
  final Future<void> Function(Song song)? shareSong;

  /// Whether and how the web app can be installed from where it runs; null
  /// where there is nothing to install (some tests).
  final AppInstall? install;

  /// Opens "Install the app" as a window: the steps, or a button for the
  /// browser's own install window, which opens only from a touch.
  final Future<void> Function()? showInstall;

  static const _note = {
    'type': 'string',
    'description':
        'Note name in English (A, Bb, F#) or solfège (La, Sib, Fa#, Ré). The '
        'harmony always plays it in octave 3 (A3 = 220 Hz with A4 at 440), so '
        'an octave number, if given, is ignored.',
  };

  static final catalog = <AppAction>[
    const AppAction(
      name: 'get_state',
      description:
          'Returns what the app is doing now, without changing anything: the '
          'section on screen (metronome, harmony, tuner, player); the tuner (status '
          'idle, starting, listening, permissionDenied or failed, the '
          'last note heard with its cents off, and whether its tuning fork '
          'sounds); the Harmony section, called '
          'harmony (playing, note, voicing, chord, progression, its chords in '
          'Roman numerals, whether its key is minor, the title of the song '
          'it is, style, held tone, '
          'current step of a progression and the bar it starts from); the '
          "player's own songs, as song_save takes them, and whether the page "
          'of a song is open; the metronome (playing, '
          'tempo, time signature, subdivision, click on 2 and 4); the '
          'Player (the track open with its name and length in seconds, '
          'playing, position in seconds, and the problem if the last file '
          'could not be opened: unreadable or missing; whether it is a '
          'recorded take and the name it is shared and saved with, and the '
          'recording: idle, starting, recording or finishing); and the '
          'settings (reference A, language, note and octave names, the '
          "tuner's instrument, in-tune zone and transposition, the circle, "
          'screen on, locked gestures); and install: how the web app can be '
          'installed from where it runs (none in the Android app, in the '
          'web app already installed and in browsers that cannot; browser, '
          'homeScreen, dock or browserMenu otherwise, see install_app). '
          '"playing" is true as soon as a start is asked, also while the '
          "sound waits for the other one's next bar line. Notes are always "
          'written with letters and octave (Bb4), whatever the note names '
          "setting. Loudness follows the phone's media volume.",
    ),
    const AppAction(
      name: 'open_section',
      description:
          'Shows a section of the app (also when the gestures are locked). '
          'Nothing is started or stopped, except by the tuner: leaving it '
          'turns the microphone off, and arriving at it starts listening '
          'only if neither the metronome, Harmony nor the Player is playing '
          'and it was not paused with tuner_stop (the sound is never stopped by '
          'arriving; use tuner_start for that).',
      parameters: {
        'section': {
          'type': 'string',
          'enum': ['metronome', 'harmony', 'player', 'tuner'],
        },
      },
      required: ['section'],
    ),
    const AppAction(
      name: 'tuner_start',
      description:
          'Opens the tuner and starts listening through the microphone: it '
          'recognises any note played. If the metronome or Harmony is '
          'playing, they are paused, as when the dial of the tuner is '
          'touched (no notice; nothing resumes by itself: start them '
          'again). The tuner stops by itself when '
          'another section or the settings page opens, or the app goes to '
          'the background. The answer says "listening", or why not '
          '(permissionDenied, failed); read the note with get_state.',
    ),
    const AppAction(
      name: 'tuner_stop',
      description:
          'Pauses the tuner and turns the microphone off. It stays paused, '
          'also when its section or the app comes back, until tuner_start or '
          'a touch on its dial. It does not start anything else.',
    ),
    const AppAction(
      name: 'tuner_tone_play',
      description:
          "Opens the tuner and sounds its tuning fork: the reference A (A4, at "
          'the frequency of set_reference_pitch, 440 Hz by default), held '
          'until stopped, for tuning by ear. It turns the microphone off (the '
          'tuner would hear its own A) and pauses the metronome, Harmony and '
          'the Player, with no notice. It stops with tuner_tone_stop, '
          'tuner_start, a touch on the middle of the dial, another sound '
          'starting, or the tuner leaving the screen. A new reference A while '
          'it sounds retunes it. Already sounding, nothing changes.',
    ),
    const AppAction(
      name: 'tuner_tone_stop',
      description:
          "Stops the tuner's tuning fork. If the tuner was listening when it "
          'started, it listens again; otherwise the microphone stays off until '
          'tuner_start or a touch on the middle of the dial.',
    ),
    const AppAction(
      name: 'harmony_play',
      description:
          'Opens the Harmony section (so the tuner, if listening, stops '
          'listening) and plays the piano to practise on: a note, a chord or '
          'a progression. Any setting given is applied first. If it is '
          'already playing, only the settings change. If the metronome is '
          "playing, the piano comes in on the metronome's next bar line, "
          'after a countdown shown on screen; "playing" is already true '
          'then.',
      parameters: _harmonyParameters,
    ),
    const AppAction(
      name: 'harmony_stop',
      description:
          'Stops the Harmony piano (also during the countdown before it '
          'comes in). Does not change section.',
    ),
    const AppAction(
      name: 'metronome_start',
      description:
          'Opens the metronome (so the tuner, if listening, stops listening) '
          'and starts it, at the tempo given or the current one; the time '
          'signature, subdivision and backbeat given are applied first. If '
          'it is already playing, only the settings change. If Harmony is '
          "playing, the click comes in on the piano's next bar line, after a "
          'countdown.',
      parameters: _metronomeParameters,
    ),
    const AppAction(
      name: 'metronome_stop',
      description:
          'Stops the metronome (also during the countdown before it comes '
          'in). Does not change section.',
    ),
    const AppAction(
      name: 'metronome_set',
      description:
          'Changes the time signature, the tempo, what sounds inside each '
          'beat or the click on 2 and 4, without starting, stopping or '
          'changing section. Give at least one. The settings are remembered '
          'for the next launch. The tempo is also the one Harmony plays at '
          '(shown in its Tempo field).',
      parameters: _metronomeParameters,
    ),
    const AppAction(
      name: 'harmony_set',
      description:
          'Changes the Harmony settings (give any of them) without starting, '
          'stopping or changing section.',
      parameters: _harmonyParameters,
    ),
    const AppAction(
      name: 'song_save',
      description:
          "Keeps a song among the player's own, in the place of the one with "
          'the same title if there is one; the title of an example gets a '
          'number after it. Nothing is played: play it with harmony_play and '
          'its title as song. To propose a song without saving it, give the '
          'person a link such as lowend://song?title=Ballad&key=G&'
          'chords=I-vi-IV.V-I&bpm=72&time_signature=4/4&style=arpeggio, with '
          'the same fields: it opens its page, where they decide.',
      parameters: {
        'title': {
          'type': 'string',
          'description': 'Its name, at most 40 characters.',
        },
        'artist': {
          'type': 'string',
          'description':
              'Who made it known, at most 40 characters; left out, it has '
              'none.',
        },
        'key': {
          'type': 'string',
          'description':
              'The key: a letter with b or # if needed, and m for a minor '
              'one: G, Bb, F#m.',
        },
        'chords': {
          'type': 'string',
          'description':
              'The chords as Roman numerals in that key, 4, 8 or 12 bars '
              'parted by |, each with one chord or two parted by a space: '
              '"I | vi | IV V | I". Small letters for minor chords, capitals '
              'for the others, with b or # before the numeral off the major '
              'scale (bVII, also in a minor key: i | bVI | bIII | bVII); '
              'after it 7 (V7 dominant, ii7 minor seventh), maj7, 7b9, m7b5 '
              '(ii only in small letters: iim7b5), dim (viidim) or sus4.',
        },
        'bpm': {
          'type': 'integer',
          'minimum': MetronomeController.minBpm,
          'maximum': MetronomeController.maxEighthBpm,
          'description':
              'The tempo, in the beats of the time signature; at most 250, '
              'more only in the bars counted in eighths.',
        },
        'time_signature': {
          'type': 'string',
          'enum': [
            '1/1',
            '2/4',
            '3/4',
            '4/4',
            '5/4',
            '6/8',
            '7/8',
            '9/8',
            '12/8',
          ],
          'description': '4/4 if not given.',
        },
        'style': {
          'type': 'string',
          'enum': ['held', 'beat', 'arpeggio', 'walking'],
          'description':
              'How the piano plays it, as in harmony_play; beat if not given.',
        },
      },
      required: ['title', 'key', 'chords', 'bpm'],
    ),
    const AppAction(
      name: 'song_delete',
      description:
          "Deletes one of the player's own songs. It cannot be undone: ask "
          'the person first.',
      parameters: {
        'title': {
          'type': 'string',
          'description': 'Its title, as in the state under songs.',
        },
      },
      required: ['title'],
    ),
    const AppAction(
      name: 'song_share',
      description:
          "Opens the page that shares one of the player's own songs: its QR "
          "code, which another phone's camera opens in Low End, and a button "
          "with which the person sends it through the phone's share sheet, as "
          'a picture with its chords and a link.',
      parameters: {
        'title': {
          'type': 'string',
          'description': 'Its title, as in the state under songs.',
        },
      },
      required: ['title'],
    ),
    const AppAction(
      name: 'player_open',
      description:
          "Opens the Player and the phone's file chooser, where the person "
          'picks an audio file (MP3, M4A, WAV, FLAC). Only the person can '
          'choose; the answer comes when the chooser closes. Over a take not '
          'saved the app asks before deleting it. In the web app '
          'the chooser needs a touch on the page, so this action fails '
          'there.',
    ),
    const AppAction(
      name: 'player_play',
      description:
          'Opens the Player and plays the open track from where it is. If '
          'the metronome or Harmony is playing they are paused, with no '
          'notice. Fails if no track is open. In the web '
          'app a link may not start the sound without a touch on the page.',
    ),
    const AppAction(
      name: 'player_pause',
      description: 'Pauses the Player; the position stays.',
    ),
    const AppAction(
      name: 'player_seek',
      description:
          'Moves the Player to a point of the track, in seconds, beyond the '
          'end meaning the end. With the loop on, a point outside it turns '
          'the loop off; its start and end stay marked. Fails if no track is '
          'open.',
      parameters: {
        'seconds': {
          'type': 'number',
          'minimum': 0,
          'description': 'Where to go, in seconds from the start of the track.',
        },
      },
      required: ['seconds'],
    ),
    AppAction(
      name: 'player_speed',
      description: "Sets the Player's speed without changing the pitch.",
      parameters: {
        'percent': {
          'type': 'integer',
          'minimum': PlayerController.minSpeed,
          'maximum': PlayerController.maxSpeed,
          'description': 'The speed in percent: 100 is the track as it is.',
        },
      },
      required: ['percent'],
    ),
    const AppAction(
      name: 'player_loop',
      description:
          'Repeats the track between start and end, at least 1 s apart. '
          'Without arguments, turns the loop back on between the points '
          'already marked. Fails if no track is open.',
      parameters: {
        'start': {
          'type': 'number',
          'minimum': 0,
          'description': 'Where the loop starts, in seconds.',
        },
        'end': {
          'type': 'number',
          'minimum': 0,
          'description': 'Where the loop ends and starts again, in seconds.',
        },
      },
    ),
    const AppAction(
      name: 'player_mark',
      description:
          'Marks the start or the end of the loop at the point being heard, '
          'like the Mark start and Mark end button under the dial while the '
          'track plays; a reaction time of 150 ms times the speed is taken '
          'off. A point marked past the other one clears the other. Once '
          'both are marked the loop turns on and plays from the start. '
          'Fails if no track is open.',
      parameters: {
        'edge': {
          'type': 'string',
          'enum': ['start', 'end'],
          'description': 'Which point to mark.',
        },
      },
      required: ['edge'],
    ),
    const AppAction(
      name: 'player_loop_nudge',
      description:
          'Moves the start or the end of the loop by some seconds, e.g. -0.01, '
          'like dragging its line on the waveform strip. '
          'Each point stops at its limit: the ends of the track, or 1 s from '
          'the other point. Fails if that point is not marked.',
      parameters: {
        'edge': {
          'type': 'string',
          'enum': ['start', 'end'],
          'description': 'Which point to move.',
        },
        'seconds': {
          'type': 'number',
          'minimum': -10,
          'maximum': 10,
          'description': 'How far, in seconds; negative moves it earlier.',
        },
      },
      required: ['edge', 'seconds'],
    ),
    const AppAction(
      name: 'player_loop_off',
      description: 'Turns the loop off; its start and end stay marked.',
    ),
    const AppAction(
      name: 'player_loop_clear',
      description:
          'Clears both passage marks so a new passage can be captured.',
    ),
    const AppAction(
      name: 'player_close',
      description:
          'Empties the Player, like the X beside the track name. A file is '
          'closed and no longer remembered (it stays on the phone). A take '
          'goes, and the track it was recorded over comes back with its '
          'speed and passage. A take not saved is deleted and cannot be '
          'brought back: in the app the X asks first, so ask the person '
          'before closing one.',
    ),
    const AppAction(
      name: 'player_record',
      description:
          'Opens the Player and records a take from the microphone, like '
          'REC; the track open pauses. Fails while a take that is not saved '
          'is open: close it first, if the person agrees to lose it. Android asks for the microphone the '
          'first time. Recording stops when the Player leaves the screen or '
          'the app goes to the background, and the take is kept.',
    ),
    const AppAction(
      name: 'player_record_stop',
      description:
          'Stops recording. The take opens in the Player from its start, '
          'over the track that was open; that track comes back, with its '
          'speed and passage, when the take is deleted. With discard the '
          'take is deleted, with no way back (in the app the X asks first). '
          'A kept take is named after its number that '
          'day and the date (Take1_9_nov_2026, in the app language). Saving '
          "or sharing a take is left to the person, through the phone's own "
          'windows, after a window where its name can be changed.',
      parameters: {
        'discard': {
          'type': 'boolean',
          'description': 'Throw the take away instead of keeping it.',
        },
      },
    ),
    const AppAction(
      name: 'player_take_rename',
      description:
          'Renames the take open in the Player: the name its file gets when '
          'the person shares or saves it. The extension (m4a, or wav in the '
          'web app) is kept. Characters a file name cannot hold become _.',
      parameters: {
        'name': {
          'type': 'string',
          'description':
              'The new name, without extension; at most 80 characters.',
        },
      },
      required: ['name'],
    ),
    AppAction(
      name: 'set_reference_pitch',
      description:
          'Sets the frequency of A4, shared by the tuner and the harmony, '
          'and saves it in the settings. Whole hertz only.',
      parameters: {
        'hz': {
          'type': 'number',
          'minimum': minReferencePitch,
          'maximum': maxReferencePitch,
          'description': 'Frequency of A4 in Hz, a whole number.',
        },
      },
      required: ['hz'],
    ),
    const AppAction(
      name: 'settings_set',
      description:
          'Changes and saves the app settings (give any of them): the '
          'language, how note names and octaves are written, the tuner '
          "(instrument, in-tune zone, the key of a transposing instrument), "
          'the Harmony circle, keeping the screen on and locking the swipes '
          'between sections. All the values are checked first: if one is '
          'wrong, none is applied.',
      parameters: {
        'transposition': {
          'type': 'string',
          'enum': ['c', 'bFlat', 'eFlat', 'f'],
          'description':
              'The chromatic tuner names the written note of an instrument '
              'in this key (B♭ clarinet or trumpet, E♭ alto sax, F horn); '
              '"c" names notes as they sound.',
        },
        'language': {
          'type': 'string',
          'enum': ['system', 'en', 'it', 'es', 'fr', 'de', 'pt'],
          'description': 'App language; "system" follows the phone.',
        },
        'note_names': {
          'type': 'string',
          'enum': ['auto', 'solfege', 'letters', 'german'],
          'description':
              '"solfege" is Do Re Mi (Do Ré Mi in French, Dó Ré Mi in '
              'Portuguese), "letters" is C D E, "german" is C D E… H (H is B '
              'natural, B is B♭), "auto" is Do Re Mi in Italian, Spanish, '
              'French and Portuguese, german in German and C D E otherwise. '
              'Chord words follow the note names: English with C D E '
              '("C major"), German with german ("C-Dur", "a-Moll"), the app '
              'language with Do Re Mi ("Do mayor", "Dó maior", Italian '
              'when the app is in English or German). The octave numbers are '
              'set apart, with octave_numbering. Notes given to actions are '
              'always English letters or Do Re Mi: B is B natural.',
        },
        'octave_numbering': {
          'type': 'string',
          'enum': ['scientific', 'italian'],
          'description':
              'How octaves are numbered on screen: scientific (A4 = 440 Hz, '
              'the low E of a bass is E1) or italian (La3 = 440 Hz, Mi0).',
        },
        'tuner_instrument': {
          'type': 'string',
          'enum': [
            'chromatic',
            'guitar',
            'bass',
            'ukulele',
            'violin',
            'viola',
            'cello',
          ],
          'description':
              'What the tuner tunes: any note (chromatic), or the open '
              'strings of an instrument, shown with their string number. '
              'Bass listens up to 700 Hz, the others up to 2800 Hz.',
        },
        'in_tune_cents': {
          'type': 'number',
          'enum': [2, 5, 10],
          'description':
              'How close a note must be, in cents either way, to count as '
              'in tune.',
        },
        'circle_layout': {
          'type': 'string',
          'enum': ['fifths', 'chromatic'],
          'description':
              'How the twelve notes are laid round the Harmony dial: by '
              'fifths, or in semitones as on the fingerboard.',
        },
        'keep_screen_on': {
          'type': 'boolean',
          'description':
              'Keeps the screen on while something plays or the tuner '
              'listens.',
        },
        'lock_gestures': {
          'type': 'boolean',
          'description':
              'Turns off swiping between sections (the tabs and the actions '
              'still work).',
        },
        'harmony_all_bars': {
          'type': 'boolean',
          'description':
              'Shows every bar of a progression or song longer than the '
              'chord row at once, in lines of four over the bottom of the '
              'Harmony circle, as the arrow over the row does; false shows '
              'one line. Portrait only; kept for every song.',
        },
      },
    ),
    const AppAction(
      name: 'rate_app',
      description:
          "Opens Low End's page on Google Play, where the person can give "
          'stars and write a review, as the "Rate" button in the settings '
          'does. Only the person rates: never suggest a '
          'number of stars. Android only; the web app is not on Google Play '
          'and answers with an error.',
    ),
    const AppAction(
      name: 'share_app',
      description:
          "Opens the phone's share sheet with a message that recommends Low "
          "End, in the app's language, as the 'Share' button in the settings "
          'does: one sentence, then the Google Play link for Android and the '
          'web app link for iPhone and iPad. The person chooses the app and '
          'the people it goes to, or closes the sheet; nothing is sent '
          'without them. Where the browser cannot share, the message is '
          'copied instead and a notice says so.',
    ),
    const AppAction(
      name: 'install_app',
      description:
          'Web app in a browser tab only: opens a window to put Low End on '
          'the Home Screen, the desktop or the Dock, as the install icon at '
          'the top left and the "Install the app" button in the settings '
          'do. In Chrome, Edge and Samsung Internet the window has a button '
          "that opens the browser's own install window (a browser opens it "
          'only from a touch, so the person presses it); on iPhone, iPad, '
          'Safari on a Mac and Firefox on Android it shows the steps. '
          'Answers with an error in the Android app, in the web app already '
          'installed, and in browsers that cannot install it.',
    ),
  ];

  static const _metronomeParameters = {
    'time_signature': {
      'type': 'string',
      'enum': ['1/1', '2/4', '3/4', '4/4', '5/4', '6/8', '7/8', '9/8', '12/8'],
      'description':
          'The bar, with its beats grouped as counted (5/4 as 3+2, 7/8 as '
          '2+2+3). Applied before bpm, which is checked against it.',
    },
    'bpm': {
      'type': 'integer',
      'minimum': MetronomeController.minBpm,
      'maximum': MetronomeController.maxEighthBpm,
      'description':
          'Beats per minute of the note value the tempo counts in the '
          'current time signature: quarter notes in x/4, dotted quarters in '
          '6/8, 9/8 and 12/8, eighth notes in 7/8. At most '
          '${MetronomeController.maxBpm}, or '
          '${MetronomeController.maxEighthBpm} in 7/8.',
    },
    'subdivision': {
      'type': 'string',
      'enum': [
        'quarters',
        'eighths',
        'swing_eighths',
        'triplets',
        'sixteenths',
        'swing_sixteenths',
      ],
      'description':
          'What fills each beat, with softer clicks: quarters (the beat '
          'alone), eighths, swing_eighths, triplets, sixteenths or '
          'swing_sixteenths. The swung ones are written straight and played '
          'long-short, as MuseScore plays "Swing" (the second note at 60% of '
          'the pair). With the click on 2 and 4, only beats 2 and 4 are '
          'subdivided. Only heard in bars counted in quarter notes.',
    },
    'backbeat': {
      'type': 'boolean',
      'description':
          'Clicks on beats 2 and 4 only, beats 1 and 3 silent, as a jazz '
          'hi-hat. Only heard in 2/4 and 4/4.',
    },
  };

  static const _harmonyParameters = {
    'note': _note,
    'voicing': {
      'type': 'string',
      'enum': ['root', 'chord', 'progression'],
      'description':
          'The note alone, the chord built on it, or a progression in its '
          'key (one chord per bar, at the metronome tempo). On screen the '
          'note alone is the first entry of the chord menu.',
    },
    'chord': {
      'type': 'string',
      'enum': [
        'major',
        'minor',
        'dominant',
        'dominantFlat9',
        'major7',
        'minor7',
        'halfDiminished',
        'diminished',
        'sus4',
      ],
      'description':
          'The chord played when voicing is "chord": major, minor, dominant '
          '(7), dominantFlat9 (7b9), major7 (maj7), minor7 (m7), halfDiminished '
          '(m7b5), diminished '
          '(dim) or sus4.',
    },
    'progression': {
      'type': 'string',
      'enum': [
        'oneSixFourFive',
        'oneFiveSixFour',
        'pachelbel',
        'mixolydian',
        'andalusian',
        'blues',
        'minorBlues',
        'jazzBlues',
        'twoFiveOne',
        'minorTwoFiveOne',
        'oneSixTwoFive',
        'rhythmChanges',
        'circleOfFifths',
        'minorCircleOfFifths',
      ],
      'description':
          'The progression played when voicing is "progression", one chord a '
          'bar (two in some bars of Rhythm changes and the jazz blues), each '
          '4, 8 or 12 bars long, from the easiest: pop and rock '
          '(I-vi-IV-V, I-V-vi-IV, Pachelbel\'s Canon as D A Bm F#m G D G A, '
          'Mixolydian I-bVII-IV-I as F Eb Bb F, or the Andalusian cadence, '
          'minor), blues (12-bar blues, minor blues, the jazz blues of a '
          'jam session as F7 | Bb7 | F7 | Cm7 F7 | Bb7 | Bdim | F7 | D7 | '
          'Gm7 | C7 | F7 D7 | Gm7 C7) and jazz (ii-V-I as '
          'Dm7 G7 Cmaj7 A7, minor ii-V-i as Dm7b5 G7b9 Cm7 Cm7, I-VI-ii-V as '
          'Cmaj7 A7 Dm7 G7, the turnaround of I Got Rhythm, Rhythm changes as '
          'the 8-bar A section of I Got Rhythm with two chords a bar, Cmaj7 '
          'A7 | Dm7 G7 | Cmaj7 A7 | Dm7 G7 | Cmaj7 C7 | Fmaj7 F#dim | Cmaj7 '
          'A7 | Dm7 G7, the second chord halfway through the bar in 4/4, '
          'circle of fifths in 8 bars as in Autumn Leaves, and the one in minor '
          'as Am7 Dm7 G7 Cmaj7 Fmaj7 Bm7b5 E7b9 Am7; the major ii-V-I '
          'and the major circle end on a VI7 that turns the loop around, the minor '
          'ii-V-i rests on the i for two bars). I-vi-IV-V, the "giro di Do", is the one '
          'chosen first. Numerals are written as musicians write them: small '
          'letters for minor chords (i, ii, iv, vi), capitals for major and '
          'dominant ones.',
    },
    'start_bar': {
      'type': 'integer',
      'minimum': 1,
      'maximum': 12,
      'description':
          'The bar the progression starts from, 1 for the first, at most its '
          'length (4, 8 or 12): it plays from there to the end and round '
          'again, as touching that bar in the row of chords under the '
          'circle does (a blues from its second line: 5). While it plays, it '
          'goes there on the next bar line. A new progression or song starts '
          'from bar 1 again; given with one, it is applied after it.',
    },
    'style': {
      'type': 'string',
      'enum': ['held', 'beat', 'arpeggio', 'walking', 'tone'],
      'description':
          'The style, as in the style menu of Harmony. How the piano plays '
          'the note, chord or progression: struck once a bar (held), on '
          'every beat, as an arpeggio, one note a beat, or as a walking '
          'bass: a jazz line on a plucked double bass, one note a beat, with '
          'the piano comping lightly above (the piano follows the tempo and '
          'time signature of the metronome); or tone, a steady tone instead '
          'of the piano, as held_tone true.',
    },
    'held_tone': {
      'type': 'boolean',
      'description':
          'true for a steady tone instead of the piano struck again and '
          'again, as style tone; false for the piano, in the style last '
          'chosen. Given with a style, the two must agree.',
    },
    'flat': {
      'type': 'boolean',
      'description':
          'Writes the note, if it is C# or F#, as Db or Gb (true) or back '
          '(false), on the dial and in the chord names. The sound is the '
          'same.',
    },
    'song': {
      'type': 'string',
      'description':
          'A song by its title, a preset: sets its key, its progression, its '
          'tempo and time signature (the metronome goes to them) and its '
          'style on the piano (the held tone gives way to it), as touching '
          'it in the list of songs does. One of the examples: Stand by Me, '
          "With or Without You, Canon in D, Hey Jude, Hit the "
          'Road Jack, Sweet Home Chicago, Mr. P.C., '
          "Billie's Bounce, Tune Up, Blue Bossa, I Got Rhythm, Autumn Leaves "
          'or Fly Me to the Moon '
          '(all in 4/4; I Got Rhythm plays Rhythm changes, two chords a bar; '
          "walking for Mr. P.C., Billie's Bounce, Tune Up, I Got Rhythm, "
          'Autumn Leaves and Fly Me to the Moon, arpeggio for Blue Bossa, held '
          'for With or Without You and Canon in D, beat for the others). '
          "Or one of the player's own, listed in the state "
          'under songs (see song_save). A note, progression, style or held '
          'tone given too is applied after it.',
    },
  };

  /// Actions that change the saved settings. A `lowend://` link is open to
  /// any web page, so it may not use them: only a caller that talks to the
  /// app directly (an assistant through the action layer, the screens) may.
  static const settingsActions = {'set_reference_pitch', 'settings_set'};

  /// Actions that start the microphone (the tuner listening, a recording),
  /// that discard, close or rename a track or a take, or that change the
  /// player's own songs (a link that carries a song opens its page instead,
  /// see song_link.dart). A web page could use
  /// them through a link with no one looking, so they too are refused from
  /// a link; the screens and an assistant calling the action layer directly
  /// may.
  static const noLinkActions = {
    'tuner_start',
    'player_record',
    'player_record_stop',
    'player_close',
    'player_take_rename',
    'song_save',
    'song_delete',
  };

  /// Actions that would change the song being written on its page: refused
  /// while it is open, since the page would only put it back.
  static const _songActions = {
    'harmony_play',
    'harmony_set',
    'metronome_start',
    'metronome_set',
    'song_save',
    'song_delete',
  };

  /// The names the Harmony actions had when the section was called the
  /// drone in the code: links and assistants that still use them get the
  /// same actions.
  static const formerNames = {
    'drone_play': 'harmony_play',
    'drone_stop': 'harmony_stop',
    'drone_set': 'harmony_set',
  };

  /// Runs the action [name] and returns `{ok: true, state: …}`, or
  /// `{ok: false, error: …}` when the name or the arguments are wrong.
  ///
  /// [fromLink] is true for an action that arrives as a `lowend://` link.
  Future<Map<String, Object?>> call(
    String name, [
    Map<String, Object?> args = const {},
    bool fromLink = false,
  ]) async {
    name = formerNames[name] ?? name;
    try {
      final action = catalog.where((a) => a.name == name).firstOrNull;
      if (action == null) throw ActionError('Unknown action "$name".');
      if (fromLink && settingsActions.contains(name)) {
        throw ActionError(
          '"$name" changes the saved settings, so it cannot be run from a '
          'link: change them in the app\'s Settings, or call the action '
          'directly instead of through a lowend:// link.',
        );
      }
      if (fromLink && noLinkActions.contains(name)) {
        throw ActionError(
          '"$name" uses the microphone, or changes what is in the Player or '
          "among the player's songs, so it cannot be run from a link: use "
          'the app, or call the action directly instead of through a '
          'lowend:// link.',
        );
      }
      for (final key in args.keys) {
        if (!action.parameters.containsKey(key)) {
          throw ActionError('"$name" has no parameter "$key".');
        }
      }
      for (final key in action.required) {
        if (args[key] == null) throw ActionError('"$name" needs "$key".');
      }
      if (songs.editing && args.isNotEmpty && _songActions.contains(name)) {
        throw ActionError(
          'The person is writing a song on its page: what it sets can only '
          'be changed there until they save or close it.',
        );
      }
      await _run(name, args);
      return {'ok': true, 'state': state()};
    } on ActionError catch (error) {
      return {'ok': false, 'error': error.message};
    }
  }

  ReferenceTone _requireReferenceTone() {
    final tone = referenceTone;
    if (tone == null) {
      throw ActionError('The tuning fork is not available here.');
    }
    return tone;
  }

  RecordingController _requireRecording() {
    final rec = recording;
    if (rec == null) throw ActionError('Recording is not available here.');
    return rec;
  }

  Future<void> _run(String name, Map<String, Object?> args) async {
    switch (name) {
      case 'get_state':
        break;
      case 'open_section':
        navigation.open(
          // Harmony's former name, in links made before it was renamed.
          args['section'] == 'drone'
              ? AppSection.harmony
              : _enum(AppSection.values, args['section']),
        );
      case 'tuner_start':
        navigation.open(AppSection.tuner);
        // Opening the tab starts the tuner only when nothing plays and it was
        // not paused; asking for it here also clears that pause, and the app
        // then pauses whatever plays (see low_end_app.dart). Waiting for the
        // start means the answer says "listening" (or why not).
        await tuner.start();
      case 'tuner_stop':
        // Like the Pause button: the tuner stays paused when its tab or the
        // app comes back.
        await tuner.pause();
      case 'tuner_tone_play':
        final tone = _requireReferenceTone();
        // The fork sounds from the tuner, and stops when it leaves.
        navigation.open(AppSection.tuner);
        await tone.start();
      case 'tuner_tone_stop':
        await _requireReferenceTone().stop();
      case 'player_open':
        if (kIsWeb) {
          throw ActionError(
            'In the web app the file chooser opens only from a touch on the '
            'page: ask the person to touch the Player.',
          );
        }
        navigation.open(AppSection.player);
        await player.pick();
      case 'player_play':
        if (player.track == null) {
          throw ActionError(
            'No track is open: use player_open, or ask the person to choose '
            'one in the Player.',
          );
        }
        navigation.open(AppSection.player);
        await player.start();
      case 'player_pause':
        await player.stop();
      case 'player_seek':
        final seconds = _number(args['seconds'], 'seconds');
        if (seconds < 0) throw ActionError('"seconds" must be 0 or more.');
        if (player.status != PlayerStatus.ready) {
          throw ActionError('No track is open and ready to play.');
        }
        await player.seek(Duration(milliseconds: (seconds * 1000).round()));
      case 'player_speed':
        final percent = _number(args['percent'], 'percent');
        if (percent != percent.roundToDouble() ||
            percent < PlayerController.minSpeed ||
            percent > PlayerController.maxSpeed) {
          throw ActionError(
            '"percent" must be a whole number from '
            '${PlayerController.minSpeed} to ${PlayerController.maxSpeed}.',
          );
        }
        _requireTrack();
        player.setSpeed(percent.round());
      case 'player_loop':
        _requireTrack();
        final start = args['start'], end = args['end'];
        if ((start == null) != (end == null)) {
          throw ActionError('Give both "start" and "end", or neither.');
        }
        if (start == null) {
          if (!player.hasLoop) {
            throw ActionError(
              'No loop is marked: give "start" and "end", or use '
              'player_mark.',
            );
          }
          await player.setLooping(true);
        } else {
          final a = _number(start, 'start'), b = _number(end, 'end');
          if (a < 0 || b < 0) throw ActionError('Times must be 0 or more.');
          if ((b - a).abs() < PlayerController.minLoop.inMilliseconds / 1000) {
            throw ActionError('The loop must be at least 1 s long.');
          }
          await player.setLoop(
            Duration(milliseconds: (a * 1000).round()),
            Duration(milliseconds: (b * 1000).round()),
          );
        }
      case 'player_mark':
        _requireTrack();
        await player.mark(_enum(LoopEdge.values, args['edge']));
      case 'player_loop_nudge':
        _requireTrack();
        final edge = _enum(LoopEdge.values, args['edge']);
        final seconds = _number(args['seconds'], 'seconds');
        if (seconds < -10 || seconds > 10) {
          throw ActionError('"seconds" must be from -10 to 10.');
        }
        if ((edge == LoopEdge.start ? player.loopStart : player.loopEnd) ==
            null) {
          throw ActionError('That point of the loop is not marked.');
        }
        player.nudge(edge, Duration(milliseconds: (seconds * 1000).round()));
      case 'player_loop_off':
        await player.setLooping(false);
      case 'player_loop_clear':
        await player.clearPassage();
      case 'player_close':
        if (recording?.active ?? false) {
          throw ActionError('A take is recording: stop it first.');
        }
        if (player.track == null) throw ActionError('The Player is empty.');
        await player.close();
      case 'player_record':
        final rec = _requireRecording();
        if (rec.active) throw ActionError('A take is already recording.');
        if (player.hasUnsavedTake) {
          throw ActionError(
            'A take that is not saved is open, and a new one would delete it: '
            'ask the person, then close it with player_close.',
          );
        }
        navigation.open(AppSection.player);
        await rec.start();
        if (!rec.active) {
          throw ActionError(
            'The recording could not start: the microphone is not allowed or '
            'is busy.',
          );
        }
      case 'player_record_stop':
        final rec = _requireRecording();
        if (!rec.active) throw ActionError('Nothing is recording.');
        final discard = args['discard'];
        if (discard != null && discard is! bool) {
          throw ActionError('"discard" must be true or false.');
        }
        await rec.finish(discard: discard == true);
      case 'player_take_rename':
        if (player.track is! RecordedTrack) {
          throw ActionError('No take is open in the Player.');
        }
        final name = args['name'];
        final clean = name is String ? cleanTakeName(name) : '';
        if (clean.isEmpty) {
          throw ActionError('"name" must be a text with letters or digits.');
        }
        player.renameTake(clean);
      case 'harmony_play':
        final change = _harmonyChange(args);
        // Each sound plays from its own section; on the tuner it would
        // pause again at once.
        navigation.open(AppSection.harmony);
        change();
        if (!harmony.isPlaying) await harmony.start();
      case 'metronome_start':
        final change = _metronomeChange(args);
        navigation.open(AppSection.metronome);
        change();
        await metronome.start();
      case 'metronome_stop':
        await metronome.stop();
      case 'metronome_set':
        if (args.values.every((v) => v == null)) {
          throw ActionError(
            '"metronome_set" needs "time_signature", "bpm", "subdivision" '
            'or "backbeat".',
          );
        }
        _metronomeChange(args)();
      case 'harmony_stop':
        await harmony.stop();
      case 'harmony_set':
        _harmonyChange(args)();
      case 'set_reference_pitch':
        final hz = _number(args['hz'], 'hz');
        if (!isReferencePitch(hz)) {
          throw ActionError('"hz" must be a whole number from 415 to 445.');
        }
        settings.setReferencePitch(hz);
      case 'rate_app':
        if (kIsWeb) {
          throw ActionError(
            'The web app is not on Google Play, so it cannot be rated there.',
          );
        }
        await openLink(about.playStoreUrl);
      case 'install_app':
        final show = showInstall;
        if (show == null || install?.offered != true) {
          throw ActionError(
            'Nothing to install here: this is the Android app, the web app '
            'already installed, or a browser that cannot install it.',
          );
        }
        await show();
      case 'song_save':
        try {
          final song = Song.fromFields(args);
          songs.save(song, replacing: songs.named(song.title)?.title);
        } on FormatException catch (error) {
          throw ActionError(error.message);
        }
      case 'song_delete':
        songs.delete(_ownSong(args['title']).title);
      case 'song_share':
        final song = _ownSong(args['title']);
        final share = shareSong;
        if (share == null) throw ActionError('Sharing is not available here.');
        await share(song);
      case 'share_app':
        final share = shareApp;
        if (share == null) throw ActionError('Sharing is not available here.');
        await share();
      case 'settings_set':
        // Everything is checked before anything changes, so a call refused
        // for one argument leaves the others as they were.
        final language = args['language'];
        final code = switch (language) {
          null || 'system' => null,
          'en' || 'it' || 'es' || 'fr' || 'de' || 'pt' => language as String,
          _ => throw ActionError(
            '"language" must be system, en, it, es, fr, de or pt.',
          ),
        };
        final naming = args['note_names'] == null
            ? null
            : _enum(NoteNaming.values, args['note_names']);
        final transposition = args['transposition'] == null
            ? null
            : _enum(Transposition.values, args['transposition']);
        final numbering = args['octave_numbering'] == null
            ? null
            : _enum(OctaveNumbering.values, args['octave_numbering']);
        final instrument = args['tuner_instrument'] == null
            ? null
            : _enum(TunerTuning.values, args['tuner_instrument']);
        final inTune = switch (args['in_tune_cents']) {
          null => null,
          final num c when AppSettings.inTuneChoices.contains(c.toDouble()) =>
            c.toDouble(),
          _ => throw ActionError('"in_tune_cents" must be 2, 5 or 10.'),
        };
        final layout = args['circle_layout'] == null
            ? null
            : _enum(CircleLayout.values, args['circle_layout']);
        final screenOn = _bool(args, 'keep_screen_on');
        final locked = _bool(args, 'lock_gestures');
        final allBars = _bool(args, 'harmony_all_bars');
        if (language != null) settings.setLanguage(code);
        if (naming != null) settings.setNaming(naming);
        if (transposition != null) settings.setTransposition(transposition);
        if (numbering != null) settings.setOctaveNumbering(numbering);
        if (instrument == TunerTuning.chromatic) {
          settings.setTunerChromatic(true);
        } else if (instrument != null) {
          settings.setTunerInstrument(instrument);
        }
        if (inTune != null) settings.setInTuneCents(inTune);
        if (layout != null) settings.setCircleLayout(layout);
        if (screenOn != null) settings.setKeepScreenOn(screenOn);
        if (locked != null) settings.setGesturesLocked(locked);
        if (allBars != null) settings.setAllBars(allBars);
    }
  }

  /// Checks the metronome arguments and returns the change they ask for,
  /// to be made only once all of them are known to be good.
  void Function() _metronomeChange(Map<String, Object?> args) {
    final signature = switch (args['time_signature']) {
      null => null,
      final Object label =>
        TimeSignature.all.where((s) => s.label == label).firstOrNull ??
            (throw ActionError(
              '"time_signature" must be one of '
              '${TimeSignature.all.map((s) => s.label).join(', ')}.',
            )),
    };
    final bpm = _bpm(args, signature ?? metronome.signature);
    final subdivision = switch (args['subdivision']) {
      null => null,
      final Object name =>
        Subdivision.values.where((s) => s.id == name).firstOrNull ??
            (throw ActionError(
              '"$name" must be one of '
              '${Subdivision.values.map((s) => s.id).join(', ')}.',
            )),
    };
    final backbeat = switch (args['backbeat']) {
      null => null,
      final bool b => b,
      _ => throw ActionError('"backbeat" must be true or false.'),
    };
    return () {
      if (signature != null) metronome.setSignature(signature);
      if (bpm != null) metronome.setBpm(bpm);
      if (subdivision != null) metronome.setSubdivision(subdivision);
      if (backbeat != null) metronome.setBackbeat(backbeat);
    };
  }

  /// Checks the harmony arguments and returns the change they ask for, to be
  /// made only once all of them are known to be good.
  void Function() _harmonyChange(Map<String, Object?> args) {
    int? pitchClass;
    if (args['note'] case final Object note) {
      pitchClass =
          parseNote('$note')?.pitchClass ??
          (throw ActionError('Unknown note "$note".'));
    }
    final voicing = args['voicing'] == null
        ? null
        : _enum(HarmonyVoicing.values, args['voicing']);
    final progression = args['progression'] == null
        ? null
        : _enum(Progression.values, args['progression']);
    final chord = args['chord'] == null
        ? null
        : _enum(ChordQuality.values, args['chord']);
    // The held tone is the fifth style of the menu.
    final styleArg = args['style'];
    final tone = styleArg == 'tone';
    final style = styleArg == null || tone
        ? null
        : _enum(HarmonyStyle.values, styleArg);
    final heldToneArg = _bool(args, 'held_tone');
    if (heldToneArg != null && styleArg != null && heldToneArg != tone) {
      throw ActionError(
        '"held_tone" $heldToneArg does not go with "style" "$styleArg".',
      );
    }
    final heldTone = heldToneArg ?? (styleArg == null ? null : tone);
    final flat = _bool(args, 'flat');
    final title = args['song'];
    final example = exampleSongs.where((s) => s.title == title).firstOrNull;
    final own = example != null || title == null ? null : _ownSong(title);
    int? startBar;
    if (args['start_bar'] case final Object v) {
      final bar = _number(v, 'start_bar');
      final length =
          (progression?.giro ??
                  example?.progression.giro ??
                  own?.giro ??
                  harmony.music.giro)
              .length;
      if (bar != bar.roundToDouble() || bar < 1 || bar > length) {
        throw ActionError(
          '"start_bar" must be a whole number from 1 to $length.',
        );
      }
      startBar = bar.toInt() - 1;
    }
    // Every change of one call is one change of the sound (RF-ARM-15).
    return () => harmony.applyAll(() {
      if (example != null) {
        applySong(
          example,
          harmony: harmony,
          metronome: metronome,
          songs: songs,
          settings: settings,
        );
      }
      if (own != null) {
        applyOwnSong(
          own,
          harmony: harmony,
          metronome: metronome,
          songs: songs,
          settings: settings,
        );
      }
      if (pitchClass != null) harmony.setPitchClass(pitchClass);
      if (voicing != null) harmony.setVoicing(voicing);
      if (chord != null) harmony.setChord(chord);
      if (progression != null) {
        songs.leave();
        settings.setAllBars(false);
        harmony.setProgression(progression);
      }
      if (startBar != null) harmony.setStartBar(startBar);
      if (style != null) harmony.setStyle(style);
      if (heldTone != null) harmony.setContinuous(heldTone);
      final key = harmony.music.note.pitchClass;
      if (flat != null) harmony.setSpelling(key, flat: flat);
    });
  }

  /// The player's own song called [title].
  Song _ownSong(Object? title) =>
      songs.named('$title') ??
      (throw ActionError(
        'No song is called "$title". The examples are '
        '${exampleSongs.map((s) => s.title).join(', ')}; the player\'s own: '
        '${songs.songs.isEmpty ? 'none' : songs.songs.map((s) => s.title).join(', ')}.',
      ));

  /// The boolean argument [key], or null when not given.
  static bool? _bool(Map<String, Object?> args, String key) =>
      switch (args[key]) {
        null => null,
        final bool b => b,
        _ => throw ActionError('"$key" must be true or false.'),
      };

  /// Everything an assistant needs to know about the app right now.
  Map<String, Object?> state() {
    final hz = tuner.frequency;
    final reading = hz == null
        ? null
        : TunerReading.of(
            hz,
            a4: settings.a4,
            tolerance: settings.inTuneCents,
            tuning: settings.tuning,
          );
    // As on screen: a transposing instrument reads its own notes only in the
    // chromatic tuner; the strings of the instruments sound as written.
    final transposition = settings.tuning.isChromatic
        ? settings.transposition
        : Transposition.c;
    return {
      'section': navigation.section.name,
      'install': install?.way.name ?? InstallWay.none.name,
      'settings': {
        'reference_pitch_hz': settings.a4,
        'language': settings.languageCode ?? 'system',
        'note_names': settings.naming.name,
        'transposition': settings.transposition.name,
        'octave_numbering': settings.octaveNumbering.name,
        'tuner_instrument': settings.tuning.name,
        'in_tune_cents': settings.inTuneCents,
        'circle_layout': settings.circleLayout.name,
        'keep_screen_on': settings.keepScreenOn,
        'lock_gestures': settings.gesturesLocked,
        'harmony_all_bars': settings.allBars,
      },
      'tuner': {
        'status': tuner.status.name,
        // The tuning fork: the reference A sounding.
        'tone_playing': referenceTone?.isPlaying ?? false,
        'reading': reading == null
            ? null
            : {
                'target': noteId(reading.target),
                'played': noteId(reading.played),
                // What a transposing instrument reads, in the chromatic
                // tuner (see settings.transposition).
                'written': noteId(transposition.written(reading.target)),
                'frequency_hz': _round(reading.frequency),
                'cents': _round(reading.cents),
                'in_tune': reading.inTune,
              },
      },
      'harmony': {
        'playing': harmony.isPlaying,
        'note': noteId(harmony.music.note),
        'frequency_hz': _round(harmony.frequency),
        'voicing': harmony.music.voicing.name,
        'chord': harmony.music.chord.name,
        // Null for chords the player wrote.
        'progression': harmony.music.progression?.name,
        'chords': giroToText(harmony.music.giro),
        'minor_key': harmony.music.giro.minor,
        'song': songs.playing(harmony.music)?.title,
        'style': harmony.continuous ? 'tone' : harmony.style.name,
        'held_tone': harmony.continuous,
        'flat': harmony.music.spelledFlat(harmony.music.note.pitchClass),
        'progression_step': harmony.music.voicing == HarmonyVoicing.progression
            ? harmony.step
            : null,
        // In a bar of two chords, which one plays: 1 or 2 (RF-ARM-21).
        'progression_half':
            harmony.music.voicing == HarmonyVoicing.progression &&
                harmony.music.splits(harmony.step)
            ? harmony.half + 1
            : null,
        'start_bar': harmony.music.startBar + 1,
        'audio_failed': harmony.audioFailed,
      },
      'songs': [for (final song in songs.songs) song.toFields()],
      'song_page_open': songs.editing,
      'player': {
        'track': player.track == null
            ? null
            : {
                'name': player.track!.name,
                'duration_s': player.status == PlayerStatus.ready
                    ? _round(player.duration.inMilliseconds / 1000)
                    : null,
              },
        'playing': player.isPlaying,
        'position_s': _round(player.position.inMilliseconds / 1000),
        'speed_percent': player.speed,
        'loop': player.loopStart == null && player.loopEnd == null
            ? null
            : {
                'start_s': player.loopStart == null
                    ? null
                    : _round(player.loopStart!.inMilliseconds / 1000),
                'end_s': player.loopEnd == null
                    ? null
                    : _round(player.loopEnd!.inMilliseconds / 1000),
                'on': player.looping,
              },
        'problem': player.problem?.name,
        'take': player.track is RecordedTrack,
        'take_name': switch (player.track) {
          final RecordedTrack take => take.exportName,
          _ => null,
        },
        'recording': recording?.status.name ?? 'idle',
      },
      'metronome': {
        'playing': metronome.isPlaying,
        'bpm': metronome.bpm,
        'time_signature': metronome.signature.label,
        'subdivision': metronome.subdivision.id,
        'backbeat': metronome.backbeat,
      },
    };
  }

  /// Turns `lowend://action/harmony_play?note=A` (or just its path,
  /// `/harmony_play?note=A`, as Flutter hands deep links over) into an
  /// action name and its arguments, or null when it isn't an action link.
  static (String, Map<String, Object?>)? parseLink(Uri uri) {
    final segments = uri.pathSegments.where((s) => s.isNotEmpty).toList();
    if (segments.isEmpty) return null;
    final name = formerNames[segments.last] ?? segments.last;
    final action = catalog.where((a) => a.name == name).firstOrNull;
    if (action == null) return null;
    return (
      name,
      {
        for (final MapEntry(:key, :value) in uri.queryParameters.entries)
          key: switch (action.parameters[key]?['type']) {
            'integer' || 'number' => num.tryParse(value) ?? value,
            'boolean' => switch (value) {
              'true' || '1' || 'yes' => true,
              'false' || '0' || 'no' => false,
              _ => value,
            },
            _ => value,
          },
      },
    );
  }

  /// The loop and the speed need a track that is ready.
  void _requireTrack() {
    if (player.status != PlayerStatus.ready) {
      throw ActionError('No track is open and ready to play.');
    }
  }

  static double _round(double v) => (v * 10).round() / 10;

  static T _enum<T extends Enum>(List<T> values, Object? name) =>
      values.where((v) => v.name == name).firstOrNull ??
      (throw ActionError(
        '"$name" must be one of ${values.map((v) => v.name).join(', ')}.',
      ));

  /// The `bpm` argument, checked against [signature], or null when not
  /// given.
  int? _bpm(Map<String, Object?> args, TimeSignature signature) {
    final v = args['bpm'];
    if (v == null) return null;
    final bpm = _number(v, 'bpm');
    final max = MetronomeController.maxBpmFor(signature);
    if (bpm != bpm.roundToDouble() ||
        bpm < MetronomeController.minBpm ||
        bpm > max) {
      throw ActionError(
        '"bpm" must be a whole number from ${MetronomeController.minBpm} '
        'to $max in ${signature.label}.',
      );
    }
    return bpm.round();
  }

  static double _number(Object? v, String key) =>
      v is num ? v.toDouble() : (throw ActionError('"$key" must be a number.'));
}

const _sharpNames = [
  'C', 'C#', 'D', 'Eb', 'E', 'F', 'F#', 'G', 'Ab', 'A', 'Bb', 'B', //
];

/// A note as plain ASCII, such as "Bb1", easy for programs to read.
String noteId(Note n) => '${_sharpNames[n.pitchClass]}${n.octave}';

const _letters = {'c': 0, 'd': 2, 'e': 4, 'f': 5, 'g': 7, 'a': 9, 'b': 11};
const _solfege = {
  'do': 0,
  'dó': 0,
  're': 2,
  'ré': 2,
  'mi': 4,
  'fa': 5,
  'fá': 5,
  'sol': 7,
  'la': 9,
  'lá': 9,
  'si': 11,
};

/// Reads a note name in English or solfège (Italian, Spanish, French or
/// Portuguese), with an optional sharp or flat and octave: "A", "Bb2", "F♯",
/// "La", "Sib1", "do#", "Fá♯". The octave is null when not given.
({int pitchClass, int? octave})? parseNote(String text) {
  final match = RegExp(
    r'^\s*(dó|do|ré|re|mi|fá|fa|sol|lá|la|si|[a-g])\s*(#|♯|b|♭)?\s*(-?\d)?\s*$',
    caseSensitive: false,
  ).firstMatch(text);
  if (match == null) return null;
  final name = match[1]!.toLowerCase();
  var pitchClass = _solfege[name] ?? _letters[name]!;
  pitchClass += switch (match[2]) {
    '#' || '♯' => 1,
    'b' || '♭' => -1,
    _ => 0,
  };
  final octave = match[3] == null ? null : int.parse(match[3]!);
  return (pitchClass: pitchClass % 12, octave: octave);
}

/// The action catalog as JSON, published in `docs/llm-actions.json` for
/// assistants and the people who connect them.
String exportActions() =>
    '${const JsonEncoder.withIndent('  ').convert([for (final a in AppActions.catalog) a.toJson()])}\n';
