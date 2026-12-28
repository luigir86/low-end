import 'package:flutter/widgets.dart';

import '../actions/app_actions.dart';
import '../app/app_navigation.dart';
import '../app/install_app.dart';
import '../app/settings.dart';
import '../features/harmony/harmony_controller.dart';
import '../features/metronome/metronome_controller.dart';
import '../features/player/player_controller.dart';
import '../features/player/recording_controller.dart';
import '../features/songs/song_book.dart';
import '../features/songs/song_pictures.dart';
import '../features/tuner/reference_tone.dart';
import '../features/tuner/tuner_controller.dart';

/// Makes the app's sound sources, the tuner listening to the microphone and
/// its tuning fork,
/// the Player and its recording, the navigation, the action layer and the settings available to every
/// screen.
class AudioScope extends InheritedWidget {
  const AudioScope({
    super.key,
    required this.harmony,
    required this.metronome,
    required this.tuner,
    required this.referenceTone,
    required this.player,
    required this.recording,
    required this.navigation,
    required this.actions,
    required this.settings,
    required this.install,
    required this.songPictures,
    required super.child,
  });

  final HarmonyController harmony;
  final MetronomeController metronome;
  final TunerController tuner;

  /// The tuner's tuning fork: the reference A, for tuning by ear.
  final ReferenceTone referenceTone;
  final PlayerController player;

  /// The Player's recording (REC).
  final RecordingController recording;
  final AppNavigation navigation;
  final AppActions actions;
  final AppSettings settings;

  /// The player's own songs, and which song is on screen.
  SongBook get songs => settings.songs;

  /// "Install the app", in a browser tab of the web app.
  final AppInstall install;

  /// The songs' QR codes as pictures: sent, chosen, shared to the app.
  final SongPictures songPictures;

  static AudioScope of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AudioScope>();
    assert(scope != null, 'No AudioScope above this widget');
    return scope!;
  }

  @override
  bool updateShouldNotify(AudioScope oldWidget) =>
      harmony != oldWidget.harmony ||
      metronome != oldWidget.metronome ||
      tuner != oldWidget.tuner ||
      referenceTone != oldWidget.referenceTone ||
      player != oldWidget.player ||
      recording != oldWidget.recording ||
      navigation != oldWidget.navigation ||
      actions != oldWidget.actions ||
      settings != oldWidget.settings ||
      install != oldWidget.install ||
      songPictures != oldWidget.songPictures;
}
