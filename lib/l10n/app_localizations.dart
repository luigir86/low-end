import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:intl/intl.dart' as intl;

import 'app_localizations_de.dart';
import 'app_localizations_en.dart';
import 'app_localizations_es.dart';
import 'app_localizations_fr.dart';
import 'app_localizations_it.dart';
import 'app_localizations_pt.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        ...GlobalMaterialLocalizations.delegates,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('de'),
    Locale('es'),
    Locale('fr'),
    Locale('it'),
    Locale('pt'),
  ];

  /// No description provided for @takeDiscard.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get takeDiscard;

  /// No description provided for @takeRecord.
  ///
  /// In en, this message translates to:
  /// **'Record'**
  String get takeRecord;

  /// No description provided for @takeStop.
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get takeStop;

  /// No description provided for @takeRecording.
  ///
  /// In en, this message translates to:
  /// **'Recording'**
  String get takeRecording;

  /// No description provided for @takeTemporary.
  ///
  /// In en, this message translates to:
  /// **'Temporary'**
  String get takeTemporary;

  /// No description provided for @takeSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get takeSave;

  /// No description provided for @takeShare.
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get takeShare;

  /// No description provided for @takeDeleteQuestion.
  ///
  /// In en, this message translates to:
  /// **'Delete the recording?'**
  String get takeDeleteQuestion;

  /// No description provided for @takeDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get takeDelete;

  /// No description provided for @takeError.
  ///
  /// In en, this message translates to:
  /// **'Audio operation failed. Try again.'**
  String get takeError;

  /// No description provided for @takeMicDenied.
  ///
  /// In en, this message translates to:
  /// **'REC needs the microphone. Allow it in the phone settings under Apps › Low End › Permissions, then tap REC again.'**
  String get takeMicDenied;

  /// No description provided for @takeMicDeniedWeb.
  ///
  /// In en, this message translates to:
  /// **'REC needs the microphone. Allow it for this page in the browser settings, then tap REC again.'**
  String get takeMicDeniedWeb;

  /// No description provided for @takeShareUnavailable.
  ///
  /// In en, this message translates to:
  /// **'This browser cannot share audio files. Save the file and attach it in WhatsApp.'**
  String get takeShareUnavailable;

  /// No description provided for @takeSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved'**
  String get takeSaved;

  /// No description provided for @takeStarting.
  ///
  /// In en, this message translates to:
  /// **'Starting microphone…'**
  String get takeStarting;

  /// Default file name of a recording: number of the take that day, then the date (like 9_nov_2026). No spaces.
  ///
  /// In en, this message translates to:
  /// **'Take{number}_{date}'**
  String takeFileName(int number, String date);

  /// No description provided for @takeNameLabel.
  ///
  /// In en, this message translates to:
  /// **'File name'**
  String get takeNameLabel;

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'Low End'**
  String get appTitle;

  /// No description provided for @tunerTab.
  ///
  /// In en, this message translates to:
  /// **'Tuner'**
  String get tunerTab;

  /// No description provided for @metronomeTab.
  ///
  /// In en, this message translates to:
  /// **'Metronome'**
  String get metronomeTab;

  /// No description provided for @harmonyTab.
  ///
  /// In en, this message translates to:
  /// **'Harmony'**
  String get harmonyTab;

  /// No description provided for @metronomeStart.
  ///
  /// In en, this message translates to:
  /// **'Start the metronome'**
  String get metronomeStart;

  /// No description provided for @metronomeStop.
  ///
  /// In en, this message translates to:
  /// **'Stop the metronome'**
  String get metronomeStop;

  /// No description provided for @metronomeHint.
  ///
  /// In en, this message translates to:
  /// **'Tap to start'**
  String get metronomeHint;

  /// No description provided for @tempoScale.
  ///
  /// In en, this message translates to:
  /// **'Tempo scale'**
  String get tempoScale;

  /// No description provided for @tempoScaleHint.
  ///
  /// In en, this message translates to:
  /// **'Drag left to increase the tempo, right to decrease it'**
  String get tempoScaleHint;

  /// No description provided for @bpmValue.
  ///
  /// In en, this message translates to:
  /// **'{bpm} BPM'**
  String bpmValue(String bpm);

  /// No description provided for @timeSignature.
  ///
  /// In en, this message translates to:
  /// **'Time signature'**
  String get timeSignature;

  /// No description provided for @backgroundPlaying.
  ///
  /// In en, this message translates to:
  /// **'Playing in the background'**
  String get backgroundPlaying;

  /// Said by screen readers on the tab of a section that is sounding, where a dot shows it.
  ///
  /// In en, this message translates to:
  /// **'Playing'**
  String get sectionPlaying;

  /// No description provided for @slower.
  ///
  /// In en, this message translates to:
  /// **'Slower'**
  String get slower;

  /// No description provided for @faster.
  ///
  /// In en, this message translates to:
  /// **'Faster'**
  String get faster;

  /// No description provided for @tapTempo.
  ///
  /// In en, this message translates to:
  /// **'Tap the tempo'**
  String get tapTempo;

  /// No description provided for @harmonyStop.
  ///
  /// In en, this message translates to:
  /// **'Stop the harmony'**
  String get harmonyStop;

  /// No description provided for @subdivisionLabel.
  ///
  /// In en, this message translates to:
  /// **'Subdivision'**
  String get subdivisionLabel;

  /// No description provided for @progressionLabel.
  ///
  /// In en, this message translates to:
  /// **'Progression'**
  String get progressionLabel;

  /// No description provided for @progressionMinorTwoFiveOne.
  ///
  /// In en, this message translates to:
  /// **'ii–V–i minor'**
  String get progressionMinorTwoFiveOne;

  /// No description provided for @progressionBlues.
  ///
  /// In en, this message translates to:
  /// **'12-bar blues'**
  String get progressionBlues;

  /// No description provided for @progressionCircleOfFifths.
  ///
  /// In en, this message translates to:
  /// **'Circle of fifths'**
  String get progressionCircleOfFifths;

  /// No description provided for @progressionMinorBlues.
  ///
  /// In en, this message translates to:
  /// **'Minor blues'**
  String get progressionMinorBlues;

  /// A well-known song that uses the progression, under its name in the progression menu.
  ///
  /// In en, this message translates to:
  /// **'Like {song}'**
  String progressionLike(String song);

  /// The caption of Rhythm changes in the progression menu.
  ///
  /// In en, this message translates to:
  /// **'The A section of {song}, two chords a bar'**
  String progressionRhythmLike(String song);

  /// No description provided for @progressionSectionPopRock.
  ///
  /// In en, this message translates to:
  /// **'Pop and rock'**
  String get progressionSectionPopRock;

  /// No description provided for @progressionSectionBlues.
  ///
  /// In en, this message translates to:
  /// **'Blues'**
  String get progressionSectionBlues;

  /// No description provided for @progressionSectionJazz.
  ///
  /// In en, this message translates to:
  /// **'Jazz'**
  String get progressionSectionJazz;

  /// No description provided for @thanksTitle.
  ///
  /// In en, this message translates to:
  /// **'Thanks'**
  String get thanksTitle;

  /// No description provided for @thanksInstagram.
  ///
  /// In en, this message translates to:
  /// **'Follow them on Instagram'**
  String get thanksInstagram;

  /// No description provided for @thanksText.
  ///
  /// In en, this message translates to:
  /// **'Thanks to the Power Flower Orchestra of Fossano, who inspired this app and put it to the test.'**
  String get thanksText;

  /// No description provided for @harmonyChordDiminished.
  ///
  /// In en, this message translates to:
  /// **'{note} diminished'**
  String harmonyChordDiminished(String note);

  /// No description provided for @referencePitch.
  ///
  /// In en, this message translates to:
  /// **'Reference A'**
  String get referencePitch;

  /// No description provided for @lowerPitch.
  ///
  /// In en, this message translates to:
  /// **'Lower the reference A'**
  String get lowerPitch;

  /// No description provided for @higherPitch.
  ///
  /// In en, this message translates to:
  /// **'Raise the reference A'**
  String get higherPitch;

  /// No description provided for @pitchBaroque.
  ///
  /// In en, this message translates to:
  /// **'Baroque'**
  String get pitchBaroque;

  /// No description provided for @pitchVerdi.
  ///
  /// In en, this message translates to:
  /// **'Verdi'**
  String get pitchVerdi;

  /// No description provided for @pitchConcert.
  ///
  /// In en, this message translates to:
  /// **'Standard pitch'**
  String get pitchConcert;

  /// No description provided for @pitchOrchestras.
  ///
  /// In en, this message translates to:
  /// **'Orchestras'**
  String get pitchOrchestras;

  /// No description provided for @referencePitchHint.
  ///
  /// In en, this message translates to:
  /// **'The frequency of {note}, for the tuner and the harmony.'**
  String referencePitchHint(String note);

  /// No description provided for @frequencyHz.
  ///
  /// In en, this message translates to:
  /// **'{frequency} Hz'**
  String frequencyHz(String frequency);

  /// No description provided for @stopSound.
  ///
  /// In en, this message translates to:
  /// **'Stop {name}'**
  String stopSound(String name);

  /// No description provided for @playSound.
  ///
  /// In en, this message translates to:
  /// **'Play {name}'**
  String playSound(String name);

  /// No description provided for @harmonyHint.
  ///
  /// In en, this message translates to:
  /// **'Tap to start'**
  String get harmonyHint;

  /// Under the time in the middle of the Player's dial while the track is paused: touching the middle plays it. Same words as metronomeHint and harmonyHint.
  ///
  /// In en, this message translates to:
  /// **'Tap to start'**
  String get playerHint;

  /// In the middle of the empty Player's dial, under the folder: touching the middle opens the system's file chooser. Built like playerHint.
  ///
  /// In en, this message translates to:
  /// **'Tap to open'**
  String get playerOpenHint;

  /// No description provided for @chordLabel.
  ///
  /// In en, this message translates to:
  /// **'Chord'**
  String get chordLabel;

  /// No description provided for @noteAlone.
  ///
  /// In en, this message translates to:
  /// **'Note only'**
  String get noteAlone;

  /// No description provided for @chordMajor.
  ///
  /// In en, this message translates to:
  /// **'Major'**
  String get chordMajor;

  /// No description provided for @chordMinor.
  ///
  /// In en, this message translates to:
  /// **'Minor (−)'**
  String get chordMinor;

  /// No description provided for @chordDominant.
  ///
  /// In en, this message translates to:
  /// **'Dominant 7th (7)'**
  String get chordDominant;

  /// No description provided for @chordDominantFlat9.
  ///
  /// In en, this message translates to:
  /// **'Dominant 7th ♭9 (7♭9)'**
  String get chordDominantFlat9;

  /// No description provided for @chordMajor7.
  ///
  /// In en, this message translates to:
  /// **'Major 7th (Δ7)'**
  String get chordMajor7;

  /// No description provided for @chordMinor7.
  ///
  /// In en, this message translates to:
  /// **'Minor 7th (−7)'**
  String get chordMinor7;

  /// No description provided for @chordHalfDiminished.
  ///
  /// In en, this message translates to:
  /// **'Half-diminished (ø)'**
  String get chordHalfDiminished;

  /// No description provided for @chordDiminished.
  ///
  /// In en, this message translates to:
  /// **'Diminished (°)'**
  String get chordDiminished;

  /// No description provided for @chordSus4.
  ///
  /// In en, this message translates to:
  /// **'Suspended 4th (sus4)'**
  String get chordSus4;

  /// The half-diminished seventh chord (m7♭5) in the middle of the Harmony circle.
  ///
  /// In en, this message translates to:
  /// **'{note} half-diminished'**
  String harmonyChordHalfDiminished(String note);

  /// In the media notification while a progression plays: its name and the key it is in, such as ii–V–I in G. It does not change as the chords do.
  ///
  /// In en, this message translates to:
  /// **'{name} in {key}'**
  String progressionInKey(String name, String key);

  /// The chord in the middle of the Harmony circle, such as A major.
  ///
  /// In en, this message translates to:
  /// **'{note} major'**
  String harmonyChordMajor(String note);

  /// No description provided for @harmonyChordMinor.
  ///
  /// In en, this message translates to:
  /// **'{note} minor'**
  String harmonyChordMinor(String note);

  /// No description provided for @harmonyChordSeventh.
  ///
  /// In en, this message translates to:
  /// **'{note}7'**
  String harmonyChordSeventh(String note);

  /// G7, the dominant seventh, as a screen reader says it.
  ///
  /// In en, this message translates to:
  /// **'{note} 7th'**
  String chordSpokenSeventh(String note);

  /// G7♭9 as a screen reader says it.
  ///
  /// In en, this message translates to:
  /// **'{note} 7th flat 9'**
  String chordSpokenFlat9(String note);

  /// Cmaj7 as a screen reader says it.
  ///
  /// In en, this message translates to:
  /// **'{note} major 7th'**
  String chordSpokenMajor7(String note);

  /// Dm7 as a screen reader says it.
  ///
  /// In en, this message translates to:
  /// **'{note} minor 7th'**
  String chordSpokenMinor7(String note);

  /// Csus4 as a screen reader says it.
  ///
  /// In en, this message translates to:
  /// **'{note} suspended 4th'**
  String chordSpokenSus4(String note);

  /// No description provided for @audioUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Sound could not start on this device.'**
  String get audioUnavailable;

  /// Web app: the sound failed to start because the browser holds it, as during a phone call or after a while in the background.
  ///
  /// In en, this message translates to:
  /// **'The browser is not giving Low End any sound. Tap again; if nothing changes, close the app and open it again.'**
  String get audioHeld;

  /// Web app: the sound failed to start, almost always because a download failed.
  ///
  /// In en, this message translates to:
  /// **'The sounds could not be downloaded. Check your connection and tap again.'**
  String get audioDownloadFailed;

  /// In the middle of the Harmony circle, between the tap and the first chord heard.
  ///
  /// In en, this message translates to:
  /// **'Getting the sounds ready…'**
  String get soundsPreparing;

  /// Web app: the first chord has been on its way for more than 5 seconds.
  ///
  /// In en, this message translates to:
  /// **'Downloading the sounds: the connection is slow. Please wait.'**
  String get soundsDownloadingSlowly;

  /// No description provided for @startListening.
  ///
  /// In en, this message translates to:
  /// **'Listen'**
  String get startListening;

  /// No description provided for @stopListening.
  ///
  /// In en, this message translates to:
  /// **'Pause'**
  String get stopListening;

  /// No description provided for @tunerWillPause.
  ///
  /// In en, this message translates to:
  /// **'Listening pauses what is playing'**
  String get tunerWillPause;

  /// No description provided for @tunerIdleHint.
  ///
  /// In en, this message translates to:
  /// **'Tuner paused: tap Listen'**
  String get tunerIdleHint;

  /// The tuning fork at the end of the reference A row of the tuner, a toggle, for screen readers and its tooltip: it sounds the reference A, held, for tuning by ear. note is A in the note names chosen (A, La); hz the reference frequency, such as 440.
  ///
  /// In en, this message translates to:
  /// **'Play the {note}, {hz} Hz'**
  String tuningForkLabel(String note, String hz);

  /// No description provided for @playAString.
  ///
  /// In en, this message translates to:
  /// **'Play a note'**
  String get playAString;

  /// No description provided for @micPermissionDenied.
  ///
  /// In en, this message translates to:
  /// **'Low End needs the microphone to hear your instrument. If you said no, allow it in the phone settings under Apps › Low End › Permissions.'**
  String get micPermissionDenied;

  /// No description provided for @micPermissionDeniedWeb.
  ///
  /// In en, this message translates to:
  /// **'Low End needs the microphone to hear your instrument. If you said no, allow it for this page in the browser settings, then tap Listen again.'**
  String get micPermissionDeniedWeb;

  /// No description provided for @micUnavailable.
  ///
  /// In en, this message translates to:
  /// **'The microphone could not start on this device.'**
  String get micUnavailable;

  /// Why the tuner or REC cannot listen: the computer has no microphone.
  ///
  /// In en, this message translates to:
  /// **'No microphone was found. Connect one, then try again.'**
  String get micMissing;

  /// Why the tuner or REC cannot listen: another program holds the microphone.
  ///
  /// In en, this message translates to:
  /// **'The microphone is held by another app or another page. Close it, then try again.'**
  String get micBusy;

  /// The button that starts the tuner’s microphone again, under the reason it did not listen.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get micRetry;

  /// One line in the tuner's first row when the microphone is denied; the whole reason opens with micWhy.
  ///
  /// In en, this message translates to:
  /// **'Microphone not allowed'**
  String get micDeniedShort;

  /// One line in the tuner's first row when the microphone failed to start.
  ///
  /// In en, this message translates to:
  /// **'Microphone unavailable'**
  String get micFailedShort;

  /// Tooltip of the button beside micDeniedShort that opens the whole explanation.
  ///
  /// In en, this message translates to:
  /// **'Why?'**
  String get micWhy;

  /// No description provided for @inTune.
  ///
  /// In en, this message translates to:
  /// **'In tune'**
  String get inTune;

  /// No description provided for @flat.
  ///
  /// In en, this message translates to:
  /// **'Flat'**
  String get flat;

  /// No description provided for @sharp.
  ///
  /// In en, this message translates to:
  /// **'Sharp'**
  String get sharp;

  /// No description provided for @centsValue.
  ///
  /// In en, this message translates to:
  /// **'{cents} cents'**
  String centsValue(String cents);

  /// No description provided for @settingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settingsTitle;

  /// The first group of the settings page: what concerns the whole app.
  ///
  /// In en, this message translates to:
  /// **'General'**
  String get settingsGeneral;

  /// No description provided for @languageLabel.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get languageLabel;

  /// No description provided for @languageSystem.
  ///
  /// In en, this message translates to:
  /// **'System language'**
  String get languageSystem;

  /// The language field when it follows the phone's language: one short word, the menu keeps the whole name.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get languageSystemShort;

  /// No description provided for @noteNamesLabel.
  ///
  /// In en, this message translates to:
  /// **'Note names'**
  String get noteNamesLabel;

  /// No description provided for @noteNamesAuto.
  ///
  /// In en, this message translates to:
  /// **'Follow the language'**
  String get noteNamesAuto;

  /// The note names field when the names follow the language: one short word, the menu keeps the whole name.
  ///
  /// In en, this message translates to:
  /// **'Automatic'**
  String get noteNamesAutoShort;

  /// No description provided for @noteNamesSolfege.
  ///
  /// In en, this message translates to:
  /// **'Do Re Mi'**
  String get noteNamesSolfege;

  /// No description provided for @noteNamesLetters.
  ///
  /// In en, this message translates to:
  /// **'C D E'**
  String get noteNamesLetters;

  /// In the Note names field of the settings: the German letters, where B natural is H and B♭ is B, with German chord words (C-Dur, a-Moll). Keep the letters as they are.
  ///
  /// In en, this message translates to:
  /// **'C D E … H'**
  String get noteNamesGerman;

  /// No description provided for @circleLayoutLabel.
  ///
  /// In en, this message translates to:
  /// **'Harmony circle'**
  String get circleLayoutLabel;

  /// No description provided for @circleLayoutFifths.
  ///
  /// In en, this message translates to:
  /// **'Circle of fifths'**
  String get circleLayoutFifths;

  /// In the Harmony circle field of the settings: the circle of fifths, in one word.
  ///
  /// In en, this message translates to:
  /// **'Fifths'**
  String get circleLayoutFifthsShort;

  /// No description provided for @circleLayoutChromatic.
  ///
  /// In en, this message translates to:
  /// **'In semitones (C, C♯, D…)'**
  String get circleLayoutChromatic;

  /// In the Harmony circle field of the settings: the keys in semitones, in one word.
  ///
  /// In en, this message translates to:
  /// **'Semitones'**
  String get circleLayoutChromaticShort;

  /// No description provided for @aboutTooltip.
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get aboutTooltip;

  /// No description provided for @aboutLegalese.
  ///
  /// In en, this message translates to:
  /// **'Free and open-source software, released under the MIT License.'**
  String get aboutLegalese;

  /// No description provided for @aboutDescription.
  ///
  /// In en, this message translates to:
  /// **'Metronome, harmony, tuner and track player for musicians. Made by an amateur double bass player with his friends in the orchestra in mind, and useful to everyone. Low End works offline. The tuner analyzes the sound on your device. In the Player you can record, save and share your own audio.'**
  String get aboutDescription;

  /// No description provided for @aboutPiano.
  ///
  /// In en, this message translates to:
  /// **'Piano sounds: Salamander Grand Piano by Alexander Holm (public domain).'**
  String get aboutPiano;

  /// No description provided for @aboutBass.
  ///
  /// In en, this message translates to:
  /// **'Double bass sounds: Meatbass by Karoryfer Lecolds, played by Drogomir Smolken (CC0, public domain).'**
  String get aboutBass;

  /// Credit in the About dialog for the recorded violin A that the tuner's tuning fork plays.
  ///
  /// In en, this message translates to:
  /// **'Violin sound (the tuner\'s A): Musical Instrument Samples, University of Iowa Electronic Music Studios (free to use without restrictions).'**
  String get aboutViolin;

  /// The button of the Harmony row that shows the style playing and opens the menu of the styles.
  ///
  /// In en, this message translates to:
  /// **'Style: {style}'**
  String styleButton(String style);

  /// No description provided for @styleHeld.
  ///
  /// In en, this message translates to:
  /// **'Chord every bar'**
  String get styleHeld;

  /// No description provided for @styleBeat.
  ///
  /// In en, this message translates to:
  /// **'Chord on every beat'**
  String get styleBeat;

  /// No description provided for @styleArpeggio.
  ///
  /// In en, this message translates to:
  /// **'Arpeggio'**
  String get styleArpeggio;

  /// A jazz bass line, one note a beat, on a plucked double bass, with the piano comping above.
  ///
  /// In en, this message translates to:
  /// **'Walking bass'**
  String get styleWalking;

  /// The tempo is written like ♩ = 120.
  ///
  /// In en, this message translates to:
  /// **'Follows the metronome: {tempo}, {signature}'**
  String styleTempo(String tempo, String signature);

  /// No description provided for @beatUnitQuarter.
  ///
  /// In en, this message translates to:
  /// **'quarter note'**
  String get beatUnitQuarter;

  /// No description provided for @beatUnitDottedQuarter.
  ///
  /// In en, this message translates to:
  /// **'dotted quarter note'**
  String get beatUnitDottedQuarter;

  /// No description provided for @beatUnitEighth.
  ///
  /// In en, this message translates to:
  /// **'eighth note'**
  String get beatUnitEighth;

  /// Notice shown in the web app when the browser cut the sound (a call, Siri, an alarm, the locked screen on an iPhone); it has a Resume button.
  ///
  /// In en, this message translates to:
  /// **'Paused: the sound was interrupted'**
  String get pausedInterrupted;

  /// No description provided for @resume.
  ///
  /// In en, this message translates to:
  /// **'Resume'**
  String get resume;

  /// No description provided for @openSettings.
  ///
  /// In en, this message translates to:
  /// **'Open settings'**
  String get openSettings;

  /// No description provided for @keepScreenOnTitle.
  ///
  /// In en, this message translates to:
  /// **'Keep the screen on'**
  String get keepScreenOnTitle;

  /// No description provided for @keepScreenOnSubtitle.
  ///
  /// In en, this message translates to:
  /// **'While it plays or the tuner listens'**
  String get keepScreenOnSubtitle;

  /// No description provided for @setTempo.
  ///
  /// In en, this message translates to:
  /// **'Type the tempo'**
  String get setTempo;

  /// No description provided for @continuousToneTitle.
  ///
  /// In en, this message translates to:
  /// **'Held tone'**
  String get continuousToneTitle;

  /// No description provided for @continuousToneSubtitle.
  ///
  /// In en, this message translates to:
  /// **'A steady tone instead of the piano struck again and again.'**
  String get continuousToneSubtitle;

  /// No description provided for @octaveNumberingLabel.
  ///
  /// In en, this message translates to:
  /// **'Octave numbers'**
  String get octaveNumberingLabel;

  /// No description provided for @octaveNumberingHint.
  ///
  /// In en, this message translates to:
  /// **'Changes only the number after the note name: the note stays the same.'**
  String get octaveNumberingHint;

  /// No description provided for @octaveScientific.
  ///
  /// In en, this message translates to:
  /// **'Scientific (default)'**
  String get octaveScientific;

  /// In the Octave numbers field of the settings: the scientific numbering, in one word (the menu says it is the default).
  ///
  /// In en, this message translates to:
  /// **'Scientific'**
  String get octaveScientificShort;

  /// No description provided for @octaveItalian.
  ///
  /// In en, this message translates to:
  /// **'Italian'**
  String get octaveItalian;

  /// No description provided for @octaveExamples.
  ///
  /// In en, this message translates to:
  /// **'{a4} = 440 Hz, the lowest string of the bass is {e1}'**
  String octaveExamples(String a4, String e1);

  /// No description provided for @tuningChromatic.
  ///
  /// In en, this message translates to:
  /// **'Chromatic'**
  String get tuningChromatic;

  /// No description provided for @tuningInstrument.
  ///
  /// In en, this message translates to:
  /// **'Instrument'**
  String get tuningInstrument;

  /// Name of the Harmony field that shows and changes the tempo, the same as the metronome's.
  ///
  /// In en, this message translates to:
  /// **'Tempo'**
  String get tempoLabel;

  /// Name of the Harmony field that chooses between one chord and a progression.
  ///
  /// In en, this message translates to:
  /// **'Mode'**
  String get voicingLabel;

  /// No description provided for @voicingChordHint.
  ///
  /// In en, this message translates to:
  /// **'One note or chord, until you stop it'**
  String get voicingChordHint;

  /// No description provided for @voicingProgressionHint.
  ///
  /// In en, this message translates to:
  /// **'Chords in turn, in time with the metronome'**
  String get voicingProgressionHint;

  /// Under Chromatic in the tuner's instrument menu, where the other entries show their open strings.
  ///
  /// In en, this message translates to:
  /// **'Any note, no strings to choose'**
  String get tuningChromaticHint;

  /// No description provided for @tuningGuitar.
  ///
  /// In en, this message translates to:
  /// **'Guitar'**
  String get tuningGuitar;

  /// No description provided for @tuningViolin.
  ///
  /// In en, this message translates to:
  /// **'Violin'**
  String get tuningViolin;

  /// No description provided for @tuningViola.
  ///
  /// In en, this message translates to:
  /// **'Viola'**
  String get tuningViola;

  /// No description provided for @tuningCello.
  ///
  /// In en, this message translates to:
  /// **'Cello'**
  String get tuningCello;

  /// No description provided for @tuningUkulele.
  ///
  /// In en, this message translates to:
  /// **'Ukulele'**
  String get tuningUkulele;

  /// No description provided for @tuningBass.
  ///
  /// In en, this message translates to:
  /// **'Bass'**
  String get tuningBass;

  /// In the tuner's string mode: the number of the string being tuned, as a Roman numeral (I is the thinnest).
  ///
  /// In en, this message translates to:
  /// **'String {number}'**
  String tunerString(String number);

  /// In the tuner's string mode: the note actually heard, when it is not the string being tuned.
  ///
  /// In en, this message translates to:
  /// **'Heard {note}'**
  String tunerHeard(String note);

  /// No description provided for @swipeHint.
  ///
  /// In en, this message translates to:
  /// **'Swipe up or down over the circle or the tabs to switch sections.'**
  String get swipeHint;

  /// No description provided for @gesturesLockedTitle.
  ///
  /// In en, this message translates to:
  /// **'Lock gestures'**
  String get gesturesLockedTitle;

  /// No description provided for @gesturesLockedSubtitle.
  ///
  /// In en, this message translates to:
  /// **'For rehearsals: no swiping between sections'**
  String get gesturesLockedSubtitle;

  /// No description provided for @inTuneZoneTitle.
  ///
  /// In en, this message translates to:
  /// **'In tune within'**
  String get inTuneZoneTitle;

  /// No description provided for @inTuneZoneSubtitle.
  ///
  /// In en, this message translates to:
  /// **'How far off a note can be, in cents (hundredths of a semitone), and still show as in tune'**
  String get inTuneZoneSubtitle;

  /// No description provided for @guideTitle.
  ///
  /// In en, this message translates to:
  /// **'Gestures and tips'**
  String get guideTitle;

  /// No description provided for @guideRing.
  ///
  /// In en, this message translates to:
  /// **'Each section starts and stops when you tap the middle of its circle.'**
  String get guideRing;

  /// No description provided for @guideTempo.
  ///
  /// In en, this message translates to:
  /// **'Drag the tempo scale under the circle, or hold − or +: the tempo keeps changing, faster the longer you hold.'**
  String get guideTempo;

  /// No description provided for @guideSwipe.
  ///
  /// In en, this message translates to:
  /// **'Swipe left and right to switch sections.'**
  String get guideSwipe;

  /// No description provided for @guideVolume.
  ///
  /// In en, this message translates to:
  /// **'The volume is the phone’s: use its volume buttons.'**
  String get guideVolume;

  /// No description provided for @guideDone.
  ///
  /// In en, this message translates to:
  /// **'Got it'**
  String get guideDone;

  /// Title of the sheet shown at the very first launch: each choice opens a section.
  ///
  /// In en, this message translates to:
  /// **'What would you like to do?'**
  String get welcomeTitle;

  /// No description provided for @welcomeMetronome.
  ///
  /// In en, this message translates to:
  /// **'Keep time, with beats and subdivisions'**
  String get welcomeMetronome;

  /// No description provided for @welcomeHarmony.
  ///
  /// In en, this message translates to:
  /// **'Play along with a piano: chords and progressions'**
  String get welcomeHarmony;

  /// No description provided for @welcomePlayer.
  ///
  /// In en, this message translates to:
  /// **'Learn a song: slow it down, loop a passage, record yourself'**
  String get welcomePlayer;

  /// No description provided for @welcomeTuner.
  ///
  /// In en, this message translates to:
  /// **'Tune your instrument'**
  String get welcomeTuner;

  /// Screen-reader hint for holding a note on the Harmony circle: C♯ is then written as D♭.
  ///
  /// In en, this message translates to:
  /// **'Write as {note}'**
  String writeAs(String note);

  /// No description provided for @progressionBluesShort.
  ///
  /// In en, this message translates to:
  /// **'Blues'**
  String get progressionBluesShort;

  /// Read aloud for the bars of a progression in the middle of the Harmony circle: Bar 6 of 12.
  ///
  /// In en, this message translates to:
  /// **'Bar {bar} of {count}'**
  String barOfBars(int bar, int count);

  /// Read aloud on the bar of the Harmony chord row a stopped progression will start from.
  ///
  /// In en, this message translates to:
  /// **'Starts here'**
  String get chordRowStart;

  /// Tooltip of the left arrow of the Harmony chord row: shows the four bars before.
  ///
  /// In en, this message translates to:
  /// **'Earlier bars'**
  String get chordRowEarlier;

  /// Tooltip of the arrow over the Harmony chord row: opens every bar of the progression at once, over the bottom of the circle.
  ///
  /// In en, this message translates to:
  /// **'Show all bars'**
  String get chordRowAll;

  /// Tooltip of the arrow at the top of the open bars of the Harmony chord row: closes them back to one line.
  ///
  /// In en, this message translates to:
  /// **'Show one line'**
  String get chordRowOne;

  /// Tooltip of the right arrow of the Harmony chord row: shows the next four bars.
  ///
  /// In en, this message translates to:
  /// **'Later bars'**
  String get chordRowLater;

  /// The small word over the chord the next line of the Harmony chord row starts with, shown in the place of the right arrow while the last bar of a line plays: "then B♭7". Lowercase.
  ///
  /// In en, this message translates to:
  /// **'then'**
  String get chordRowThen;

  /// The progression and its key: ii–V–I in A major.
  ///
  /// In en, this message translates to:
  /// **'{progression} in {key}'**
  String keyLine(String progression, String key);

  /// No description provided for @keySheetTitle.
  ///
  /// In en, this message translates to:
  /// **'Key: {key}'**
  String keySheetTitle(String key);

  /// No description provided for @degreeName1.
  ///
  /// In en, this message translates to:
  /// **'Tonic'**
  String get degreeName1;

  /// No description provided for @degreeName2.
  ///
  /// In en, this message translates to:
  /// **'Supertonic'**
  String get degreeName2;

  /// No description provided for @degreeName3.
  ///
  /// In en, this message translates to:
  /// **'Mediant'**
  String get degreeName3;

  /// No description provided for @degreeName4.
  ///
  /// In en, this message translates to:
  /// **'Subdominant'**
  String get degreeName4;

  /// No description provided for @degreeName5.
  ///
  /// In en, this message translates to:
  /// **'Dominant'**
  String get degreeName5;

  /// No description provided for @degreeName6.
  ///
  /// In en, this message translates to:
  /// **'Submediant'**
  String get degreeName6;

  /// No description provided for @degreeName7.
  ///
  /// In en, this message translates to:
  /// **'Leading tone'**
  String get degreeName7;

  /// No description provided for @degreeName7Minor.
  ///
  /// In en, this message translates to:
  /// **'Subtonic'**
  String get degreeName7Minor;

  /// A degree of the key a semitone up, as ♯iv: Subdominant, raised a semitone.
  ///
  /// In en, this message translates to:
  /// **'{degree}, raised a semitone'**
  String degreeRaised(String degree);

  /// A degree of the key a semitone down, as ♭VII in a major key: Leading tone, lowered a semitone.
  ///
  /// In en, this message translates to:
  /// **'{degree}, lowered a semitone'**
  String degreeLowered(String degree);

  /// Said by screen readers on the key's tonic in the Harmony circle (marked by a small bronze dot).
  ///
  /// In en, this message translates to:
  /// **'Tonic'**
  String get tonic;

  /// No description provided for @legendTitle.
  ///
  /// In en, this message translates to:
  /// **'Legend'**
  String get legendTitle;

  /// No description provided for @legendButton.
  ///
  /// In en, this message translates to:
  /// **'Legend and degrees'**
  String get legendButton;

  /// No description provided for @legendRoot.
  ///
  /// In en, this message translates to:
  /// **'Sounding note (the root)'**
  String get legendRoot;

  /// No description provided for @legendChord.
  ///
  /// In en, this message translates to:
  /// **'Other notes of the sounding chord'**
  String get legendChord;

  /// No description provided for @legendDegrees.
  ///
  /// In en, this message translates to:
  /// **'Notes of the key'**
  String get legendDegrees;

  /// No description provided for @legendTonic.
  ///
  /// In en, this message translates to:
  /// **'The small bronze dot marks the tonic, the home note of the key.'**
  String get legendTonic;

  /// No description provided for @legendOutOfKey.
  ///
  /// In en, this message translates to:
  /// **'The other notes, faded'**
  String get legendOutOfKey;

  /// No description provided for @legendIntervals.
  ///
  /// In en, this message translates to:
  /// **'In Chord mode, in the middle, each note of the chord has its role under it: 1 the root, 3 the third, 5 the fifth, ♭7 the minor seventh.'**
  String get legendIntervals;

  /// In the Harmony legend: the second card that peeks out of the circle under C♯ and F♯ (or D♭ and G♭); touching it swaps how they are written.
  ///
  /// In en, this message translates to:
  /// **'Two notes can be written with a sharp or a flat: under them a second card peeks out of the circle. Touch it to bring it to the front and write the note the other way; it plays nothing.'**
  String get legendTab;

  /// No description provided for @legendBars.
  ///
  /// In en, this message translates to:
  /// **'Under the circle, the chords of the progression four bars at a time, as on a lead sheet, each with its Roman numeral (in small letters if the chord is minor): the ivory one is the bar playing. Tap a bar to choose where the progression starts (while it plays, it moves there at the next bar line); that bar has an ivory outline. The middle of the circle starts and stops it; the arrows show the other bars.'**
  String get legendBars;

  /// No description provided for @songsTitle.
  ///
  /// In en, this message translates to:
  /// **'Songs'**
  String get songsTitle;

  /// No description provided for @songsHint.
  ///
  /// In en, this message translates to:
  /// **'Choose a song. To change it, tap the pencil beside the progression.'**
  String get songsHint;

  /// The page of the song list with the example songs.
  ///
  /// In en, this message translates to:
  /// **'Examples'**
  String get songsExamples;

  /// The page of the song list with the player's own songs.
  ///
  /// In en, this message translates to:
  /// **'My songs'**
  String get songsMine;

  /// The page of the player's own songs while there is none.
  ///
  /// In en, this message translates to:
  /// **'The songs you save are here.\n\nTo start from an example, choose it and tap the pencil: the original stays as it is.'**
  String get songsMineEmpty;

  /// The button that starts a new song, and the title of its page.
  ///
  /// In en, this message translates to:
  /// **'New song'**
  String get songNew;

  /// The button that takes a song from the message copied from a chat.
  ///
  /// In en, this message translates to:
  /// **'Import'**
  String get songImport;

  /// Menu of the Import button, in the songs: choose a picture that has the QR code of a song.
  ///
  /// In en, this message translates to:
  /// **'From a picture with a QR code'**
  String get songImportPicture;

  /// Menu of the Import button, in the songs: the message or the link copied from a chat.
  ///
  /// In en, this message translates to:
  /// **'From a link'**
  String get songImportLink;

  /// Notice: the clipboard holds no song. It says what to copy.
  ///
  /// In en, this message translates to:
  /// **'No song to paste. Copy the message with the song’s link first.'**
  String get songPasteNothing;

  /// The title of the dialog where the link of a song is pasted.
  ///
  /// In en, this message translates to:
  /// **'Import from a link'**
  String get songLinkTitle;

  /// The field of that dialog.
  ///
  /// In en, this message translates to:
  /// **'Song link'**
  String get songLinkField;

  /// Under the field: what was pasted holds no song link.
  ///
  /// In en, this message translates to:
  /// **'There is no song link here.'**
  String get songLinkNone;

  /// The button of that dialog that opens the song found.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get songLinkOpen;

  /// Notice: the picture chosen has no QR code of a song that can be read.
  ///
  /// In en, this message translates to:
  /// **'No song found in this picture. Check that the whole QR code is in it.'**
  String get songPictureNothing;

  /// Notice: the link of a song cannot be read.
  ///
  /// In en, this message translates to:
  /// **'This song cannot be read. It may need a newer version of Low End.'**
  String get songUnreadable;

  /// Notice: the song received is already one of the player's own.
  ///
  /// In en, this message translates to:
  /// **'“{title}” is already among your songs'**
  String songAlreadyMine(String title);

  /// Notice: a song came in while another is being edited.
  ///
  /// In en, this message translates to:
  /// **'Save or close the song you are editing, then open the new one'**
  String get songCloseFirst;

  /// The pencil in Harmony, and the title of the page it opens.
  ///
  /// In en, this message translates to:
  /// **'Edit song'**
  String get songEdit;

  /// The pencil in Harmony, when what is on screen is not a song of the player's own: a new song starts from it.
  ///
  /// In en, this message translates to:
  /// **'New song from this one'**
  String get songFromThis;

  /// The title of the page of a song someone sent.
  ///
  /// In en, this message translates to:
  /// **'Song received'**
  String get songReceived;

  /// Under the name of a song someone sent.
  ///
  /// In en, this message translates to:
  /// **'It stays among your songs only if you save it'**
  String get songReceivedHint;

  /// The field with the title of a song.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get songName;

  /// What a screen reader says for the button songArtistOpen.
  ///
  /// In en, this message translates to:
  /// **'Add the artist'**
  String get songArtistAdd;

  /// Button at the end of the field with the name of a song: opens the field of the artist under it. One short word.
  ///
  /// In en, this message translates to:
  /// **'Artist'**
  String get songArtistOpen;

  /// Label of the field, on a song's page, for who made the song known.
  ///
  /// In en, this message translates to:
  /// **'Artist (optional)'**
  String get songArtist;

  /// The name a new song starts with: Song 1.
  ///
  /// In en, this message translates to:
  /// **'Song {number}'**
  String songNumbered(String number);

  /// Under the name of a copy: the song it starts from is not changed.
  ///
  /// In en, this message translates to:
  /// **'Copy of {title}: the original stays as it is'**
  String songCopyOf(String title);

  /// How many bars the song has (4, 8 or 12), over a very narrow field beside the time signature: one short word.
  ///
  /// In en, this message translates to:
  /// **'Bars'**
  String get songBars;

  /// How long a song is (4, 8 or 12 bars), before its key: "12 bars · F major".
  ///
  /// In en, this message translates to:
  /// **'{count} bars'**
  String songBarsCount(String count);

  /// The time signature of a song, in a narrow field: as short as can be.
  ///
  /// In en, this message translates to:
  /// **'Meter'**
  String get songMeter;

  /// The field and the sheet with the key of a song.
  ///
  /// In en, this message translates to:
  /// **'Key'**
  String get songKey;

  /// Over the keys, before a new song.
  ///
  /// In en, this message translates to:
  /// **'What key is it in?'**
  String get songKeyQuestion;

  /// A major key, beside a minor one.
  ///
  /// In en, this message translates to:
  /// **'Major'**
  String get songKeyMajor;

  /// A minor key, beside a major one.
  ///
  /// In en, this message translates to:
  /// **'Minor'**
  String get songKeyMinor;

  /// After changing between major and minor a song whose chords are written.
  ///
  /// In en, this message translates to:
  /// **'The chords you chose stay the same'**
  String get songChordsStay;

  /// The bar whose chord is being chosen.
  ///
  /// In en, this message translates to:
  /// **'Bar {bar}'**
  String songBar(String bar);

  /// The first of the two chords of a bar is being chosen.
  ///
  /// In en, this message translates to:
  /// **'Bar {bar}, first chord'**
  String songBarFirst(String bar);

  /// The second of the two chords of a bar is being chosen.
  ///
  /// In en, this message translates to:
  /// **'Bar {bar}, second chord'**
  String songBarSecond(String bar);

  /// Closes the chords of a bar.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get songBarDone;

  /// The field with the kind of a chord: major, minor, seventh.
  ///
  /// In en, this message translates to:
  /// **'Type'**
  String get songChordType;

  /// The switch that puts two chords in a bar.
  ///
  /// In en, this message translates to:
  /// **'Two chords'**
  String get songTwoChords;

  /// The field with the piano's style.
  ///
  /// In en, this message translates to:
  /// **'Style'**
  String get songStyle;

  /// The button that stops Harmony on the page of a song.
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get songStop;

  /// The menu with Duplicate and Delete.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get songMore;

  /// Goes on with a copy of the song.
  ///
  /// In en, this message translates to:
  /// **'Duplicate'**
  String get songDuplicate;

  /// Asked before a song is deleted.
  ///
  /// In en, this message translates to:
  /// **'Delete “{title}”?'**
  String songDeleteQuestion(String title);

  /// Asked when the page of a changed song is closed.
  ///
  /// In en, this message translates to:
  /// **'Leave without saving?'**
  String get songLeaveQuestion;

  /// Closes the page of a song without saving it.
  ///
  /// In en, this message translates to:
  /// **'Leave'**
  String get songLeave;

  /// Goes back to the page of a changed song.
  ///
  /// In en, this message translates to:
  /// **'Keep editing'**
  String get songKeepEditing;

  /// What the saved song has where Harmony now has something else: In the saved song: ♩ = 72.
  ///
  /// In en, this message translates to:
  /// **'In the saved song: {values}'**
  String songSavedAs(String values);

  /// Takes the values of the saved song again.
  ///
  /// In en, this message translates to:
  /// **'Restore'**
  String get songPutBack;

  /// Button under the bars of a song: its chords go back to how they were when the page was opened.
  ///
  /// In en, this message translates to:
  /// **'Restore the chords'**
  String get songRestoreChords;

  /// Asked before the chords changed on this page are lost.
  ///
  /// In en, this message translates to:
  /// **'Go back to the chords you started from?'**
  String get songRestoreQuestion;

  /// Button that confirms it.
  ///
  /// In en, this message translates to:
  /// **'Restore'**
  String get songRestore;

  /// The section of the progression menu with the chords of the song on screen.
  ///
  /// In en, this message translates to:
  /// **'The open song'**
  String get songOpen;

  /// The share button beside a song, for screen readers.
  ///
  /// In en, this message translates to:
  /// **'Share {title}'**
  String songShareOne(String title);

  /// The menu beside one of the player's songs in the list (Edit, Duplicate, Delete), for screen readers.
  ///
  /// In en, this message translates to:
  /// **'More actions for {title}'**
  String songMoreOne(String title);

  /// Title of the page with a song's QR code.
  ///
  /// In en, this message translates to:
  /// **'Share the song'**
  String get songShareTitle;

  /// Under the QR code of a song.
  ///
  /// In en, this message translates to:
  /// **'Point another phone’s camera at it to open the song'**
  String get songQrHint;

  /// What a screen reader says of the QR code.
  ///
  /// In en, this message translates to:
  /// **'QR code of {title}'**
  String songQrOf(String title);

  /// Button that opens the share sheet with the QR code as a picture, the chords and the link.
  ///
  /// In en, this message translates to:
  /// **'Send'**
  String get songSend;

  /// Notice: there is no share sheet here, so the message was copied.
  ///
  /// In en, this message translates to:
  /// **'Song copied: paste it in a message'**
  String get songCopied;

  /// A notice: the song has just been saved, under this title.
  ///
  /// In en, this message translates to:
  /// **'“{title}” saved to your songs'**
  String songSaved(String title);

  /// A notice.
  ///
  /// In en, this message translates to:
  /// **'“{title}” deleted'**
  String songDeleted(String title);

  /// A notice: a track opened from another app is in the Player, under the page of a song.
  ///
  /// In en, this message translates to:
  /// **'The track is open: save or close the song to hear it'**
  String get songTrackWaits;

  /// No description provided for @tunerHeld.
  ///
  /// In en, this message translates to:
  /// **'Holding the last note'**
  String get tunerHeld;

  /// No description provided for @aboutSoundsTitle.
  ///
  /// In en, this message translates to:
  /// **'Sounds'**
  String get aboutSoundsTitle;

  /// No description provided for @aboutCodeTitle.
  ///
  /// In en, this message translates to:
  /// **'Code and licenses'**
  String get aboutCodeTitle;

  /// No description provided for @aboutSourceRow.
  ///
  /// In en, this message translates to:
  /// **'Source code'**
  String get aboutSourceRow;

  /// Line of the settings' About section that opens the About box (version, licences).
  ///
  /// In en, this message translates to:
  /// **'Version and licenses'**
  String get aboutVersionLicences;

  /// One line over the Rate and Share buttons in the settings' Low End section. No donations are asked: the app is free, without ads.
  ///
  /// In en, this message translates to:
  /// **'It’s free and ad-free: telling others about it is the easiest way to help.'**
  String get supportText;

  /// Button (Android only) that opens Low End's page on Google Play, where stars and reviews are given. Never ask for a number of stars.
  ///
  /// In en, this message translates to:
  /// **'Rate'**
  String get rateButton;

  /// Said by screen readers after the Rate button: it leaves the app.
  ///
  /// In en, this message translates to:
  /// **'Opens Google Play'**
  String get rateButtonHint;

  /// Button that opens the phone's share sheet with a message recommending Low End.
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get shareButton;

  /// Message sent by the Share button: one sentence, then the Google Play link (Android first) and the web app link for iPhone and iPad.
  ///
  /// In en, this message translates to:
  /// **'I recommend Low End: metronome, harmony, tuner and track player, free and ad-free.\n\nAndroid: {playUrl}\niPhone and iPad: {webUrl}'**
  String shareAppMessage(String playUrl, String webUrl);

  /// Notice at the top when the browser cannot share and the message was copied instead.
  ///
  /// In en, this message translates to:
  /// **'Link copied'**
  String get linkCopied;

  /// No description provided for @subdivisionQuarters.
  ///
  /// In en, this message translates to:
  /// **'Quarter notes'**
  String get subdivisionQuarters;

  /// No description provided for @subdivisionEighths.
  ///
  /// In en, this message translates to:
  /// **'Eighth notes'**
  String get subdivisionEighths;

  /// No description provided for @subdivisionSwungEighths.
  ///
  /// In en, this message translates to:
  /// **'Swung eighth notes'**
  String get subdivisionSwungEighths;

  /// No description provided for @subdivisionTriplets.
  ///
  /// In en, this message translates to:
  /// **'Triplets'**
  String get subdivisionTriplets;

  /// No description provided for @subdivisionSixteenths.
  ///
  /// In en, this message translates to:
  /// **'Sixteenth notes'**
  String get subdivisionSixteenths;

  /// No description provided for @subdivisionSwungSixteenths.
  ///
  /// In en, this message translates to:
  /// **'Swung sixteenth notes'**
  String get subdivisionSwungSixteenths;

  /// No description provided for @backbeatTitle.
  ///
  /// In en, this message translates to:
  /// **'Click on 2 and 4'**
  String get backbeatTitle;

  /// No description provided for @backbeatSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Beats 1 and 3 stay silent, as on a jazz hi-hat. In 2/4 and 4/4.'**
  String get backbeatSubtitle;

  /// No description provided for @backbeatShort.
  ///
  /// In en, this message translates to:
  /// **'2 & 4'**
  String get backbeatShort;

  /// No description provided for @transpositionTitle.
  ///
  /// In en, this message translates to:
  /// **'Transposing instrument'**
  String get transpositionTitle;

  /// No description provided for @transpositionSubtitle.
  ///
  /// In en, this message translates to:
  /// **'For B♭, E♭ and F instruments, the chromatic tuner names the written note'**
  String get transpositionSubtitle;

  /// No description provided for @transpositionConcert.
  ///
  /// In en, this message translates to:
  /// **'Concert pitch'**
  String get transpositionConcert;

  /// The key of a transposing instrument, such as B♭: the tuner then names its written notes.
  ///
  /// In en, this message translates to:
  /// **'in {key}'**
  String transpositionKey(String key);

  /// Name of the tab where the person plays a track from their phone to study it. Short: it has to fit under an icon.
  ///
  /// In en, this message translates to:
  /// **'Player'**
  String get playerTab;

  /// No description provided for @playerTrack.
  ///
  /// In en, this message translates to:
  /// **'Track'**
  String get playerTrack;

  /// No description provided for @playerChoose.
  ///
  /// In en, this message translates to:
  /// **'Choose a track'**
  String get playerChoose;

  /// No description provided for @playerPlay.
  ///
  /// In en, this message translates to:
  /// **'Play'**
  String get playerPlay;

  /// No description provided for @playerPause.
  ///
  /// In en, this message translates to:
  /// **'Pause'**
  String get playerPause;

  /// The time of the listening point in a track, read by screen readers: 1:12 of 6:03.
  ///
  /// In en, this message translates to:
  /// **'{position} of {duration}'**
  String playerTimeOf(String position, String duration);

  /// No description provided for @playerUnreadable.
  ///
  /// In en, this message translates to:
  /// **'This file can’t be opened.'**
  String get playerUnreadable;

  /// No description provided for @playerMissing.
  ///
  /// In en, this message translates to:
  /// **'The file is no longer available.'**
  String get playerMissing;

  /// Label of the field that sets how fast the track plays (50% to 125%), the pitch unchanged. Short.
  ///
  /// In en, this message translates to:
  /// **'Speed'**
  String get playerSpeed;

  /// No description provided for @playerCaptureStart.
  ///
  /// In en, this message translates to:
  /// **'Mark start'**
  String get playerCaptureStart;

  /// No description provided for @playerCaptureEnd.
  ///
  /// In en, this message translates to:
  /// **'Mark end'**
  String get playerCaptureEnd;

  /// No description provided for @playerLoopActive.
  ///
  /// In en, this message translates to:
  /// **'Loop active'**
  String get playerLoopActive;

  /// No description provided for @playerResumeLoop.
  ///
  /// In en, this message translates to:
  /// **'Resume loop'**
  String get playerResumeLoop;

  /// No description provided for @playerNewPassage.
  ///
  /// In en, this message translates to:
  /// **'Clear A and B'**
  String get playerNewPassage;

  /// Screen reader action on the Player's circle: marks the start of the loop (point A) at the point being heard, as the Mark start button does.
  ///
  /// In en, this message translates to:
  /// **'Mark the start here'**
  String get playerMarkStart;

  /// Screen reader action on the Player's circle: marks the end of the loop (point B) at the point being heard and turns the loop on.
  ///
  /// In en, this message translates to:
  /// **'Mark the end here'**
  String get playerMarkEnd;

  /// Screen reader name of the time of the loop's start (point A), e.g. Start 1:12.34.
  ///
  /// In en, this message translates to:
  /// **'Start {time}'**
  String playerStartAt(String time);

  /// Screen reader name of the time of the loop's end (point B), e.g. End 1:31.00.
  ///
  /// In en, this message translates to:
  /// **'End {time}'**
  String playerEndAt(String time);

  /// A line of the first-launch guide. The name of the Player tab (Ascolto in Italian) must match playerTab.
  ///
  /// In en, this message translates to:
  /// **'In the Player, tap Mark start and Mark end while listening. Drag A and B around the circle to move them; on the waveform below for fine adjustments.'**
  String get guidePlayerLoop;

  /// Button and top-left icon, only in the web app open in a browser tab: puts Low End on the Home Screen, the desktop or the Dock.
  ///
  /// In en, this message translates to:
  /// **'Install the app'**
  String get installButton;

  /// Guide shown on iPhone and iPad, where no page can install itself. Use the exact names of Safari's menu items in this language.
  ///
  /// In en, this message translates to:
  /// **'1. Tap Share (on iOS 26 it is in the ••• menu).\n2. Choose Add to Home Screen (if you do not see it, scroll down or tap View More).\n3. Tap Add. Low End opens from its icon, full screen, like an app.'**
  String get installHomeScreenSteps;

  /// Guide shown in Safari on a Mac. Use the exact names of Safari's menu items in this language.
  ///
  /// In en, this message translates to:
  /// **'1. In the menu bar, choose File › Add to Dock.\n2. Click Add. Low End opens from the Dock in its own window, like an app.'**
  String get installDockSteps;

  /// Guide shown in Firefox on Android.
  ///
  /// In en, this message translates to:
  /// **'1. Open the browser menu ⋮.\n2. Choose Install, or Add to Home screen.\nLow End opens from its icon, like an app.'**
  String get installBrowserMenuSteps;

  /// Under the iPhone and Mac guides: Apple keeps the installed web app's data apart from Safari's.
  ///
  /// In en, this message translates to:
  /// **'The installed app keeps its own settings: language and A start again from the defaults, and it asks for the microphone again.'**
  String get installSeparateNote;

  /// The name of the 12-bar jazz blues with ii-V chords (as played at jam sessions) in the progression menu.
  ///
  /// In en, this message translates to:
  /// **'Jazz blues'**
  String get progressionJazzBlues;

  /// The name of the circle of fifths in a minor key (i-iv-bVII-bIII-bVI-ii-V) in the progression menu.
  ///
  /// In en, this message translates to:
  /// **'Circle of fifths in minor'**
  String get progressionMinorCircleOfFifths;

  /// The name of the progression of Pachelbel's Canon (I-V-vi-iii-IV-I-IV-V) in the progression menu.
  ///
  /// In en, this message translates to:
  /// **'Pachelbel’s Canon'**
  String get progressionPachelbel;

  /// The line under Pachelbel's Canon in the progression menu: it comes from the Baroque and much of pop uses it.
  ///
  /// In en, this message translates to:
  /// **'From the Baroque to today’s pop'**
  String get progressionCanonNote;

  /// The name of I-vi-IV-V in the progression menu; in Italian the giro di Do.
  ///
  /// In en, this message translates to:
  /// **'’50s progression'**
  String get progressionFifties;

  /// The name of i-bVII-bVI-V in the progression menu.
  ///
  /// In en, this message translates to:
  /// **'Andalusian cadence'**
  String get progressionAndalusian;

  /// The name of I-bVII-IV-I, in the Mixolydian mode, in the progression menu.
  ///
  /// In en, this message translates to:
  /// **'Mixolydian'**
  String get progressionMixolydian;

  /// The line under a progression with a common name in the menu: its Roman numerals and a well-known song.
  ///
  /// In en, this message translates to:
  /// **'{numerals}, like {song}'**
  String progressionNumeralsLike(String numerals, String song);

  /// As progressionNumeralsLike, when only the last part of the song has the progression.
  ///
  /// In en, this message translates to:
  /// **'{numerals}, like the ending of {song}'**
  String progressionNumeralsLikeEnding(String numerals, String song);

  /// Over the list of the player's own songs, in a tab of Safari: it deletes what a page keeps after 7 days without a visit.
  ///
  /// In en, this message translates to:
  /// **'Safari may delete these songs if you do not open Low End for 7 days. The installed app keeps them.'**
  String get songsSafariNote;

  /// In the guide that installs the web app on an iPhone or a Mac, when the player has songs of their own: names the menus as they are in the app.
  ///
  /// In en, this message translates to:
  /// **'Your songs do not follow by themselves. Copy them here, then in the installed app open Harmony, Songs, My songs, Import, From a link, and paste them.'**
  String get installSongsNote;

  /// The button under installSongsNote.
  ///
  /// In en, this message translates to:
  /// **'Copy my songs'**
  String get installSongsCopy;

  /// The same button, once the songs are copied.
  ///
  /// In en, this message translates to:
  /// **'Copied'**
  String get installSongsCopied;

  /// How many songs a pasted message holds.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 song found} other{{count} songs found}}'**
  String songsFound(int count);

  /// The notice once they are saved.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{These songs are already among yours} one{1 song saved to yours} other{{count} songs saved to yours}}'**
  String songsAdded(int count);
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) => <String>[
    'de',
    'en',
    'es',
    'fr',
    'it',
    'pt',
  ].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'de':
      return AppLocalizationsDe();
    case 'en':
      return AppLocalizationsEn();
    case 'es':
      return AppLocalizationsEs();
    case 'fr':
      return AppLocalizationsFr();
    case 'it':
      return AppLocalizationsIt();
    case 'pt':
      return AppLocalizationsPt();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
