// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get takeDiscard => 'Remove';

  @override
  String get takeRecord => 'Record';

  @override
  String get takeStop => 'Stop';

  @override
  String get takeRecording => 'Recording';

  @override
  String get takeTemporary => 'Temporary';

  @override
  String get takeSave => 'Save';

  @override
  String get takeShare => 'Share';

  @override
  String get takeDeleteQuestion => 'Delete the recording?';

  @override
  String get takeDelete => 'Delete';

  @override
  String get takeError => 'Audio operation failed. Try again.';

  @override
  String get takeMicDenied =>
      'REC needs the microphone. Allow it in the phone settings under Apps › Low End › Permissions, then tap REC again.';

  @override
  String get takeMicDeniedWeb =>
      'REC needs the microphone. Allow it for this page in the browser settings, then tap REC again.';

  @override
  String get takeShareUnavailable =>
      'This browser cannot share audio files. Save the file and attach it in WhatsApp.';

  @override
  String get takeSaved => 'Saved';

  @override
  String get takeStarting => 'Starting microphone…';

  @override
  String takeFileName(int number, String date) {
    return 'Take${number}_$date';
  }

  @override
  String get takeNameLabel => 'File name';

  @override
  String get appTitle => 'Low End';

  @override
  String get tunerTab => 'Tuner';

  @override
  String get metronomeTab => 'Metronome';

  @override
  String get harmonyTab => 'Harmony';

  @override
  String get metronomeStart => 'Start the metronome';

  @override
  String get metronomeStop => 'Stop the metronome';

  @override
  String get metronomeHint => 'Tap to start';

  @override
  String get tempoScale => 'Tempo scale';

  @override
  String get tempoScaleHint =>
      'Drag left to increase the tempo, right to decrease it';

  @override
  String bpmValue(String bpm) {
    return '$bpm BPM';
  }

  @override
  String get timeSignature => 'Time signature';

  @override
  String get backgroundPlaying => 'Playing in the background';

  @override
  String get sectionPlaying => 'Playing';

  @override
  String get slower => 'Slower';

  @override
  String get faster => 'Faster';

  @override
  String get tapTempo => 'Tap the tempo';

  @override
  String get harmonyStop => 'Stop the harmony';

  @override
  String get subdivisionLabel => 'Subdivision';

  @override
  String get progressionLabel => 'Progression';

  @override
  String get progressionMinorTwoFiveOne => 'ii–V–i minor';

  @override
  String get progressionBlues => '12-bar blues';

  @override
  String get progressionCircleOfFifths => 'Circle of fifths';

  @override
  String get progressionMinorBlues => 'Minor blues';

  @override
  String progressionLike(String song) {
    return 'Like $song';
  }

  @override
  String progressionRhythmLike(String song) {
    return 'The A section of $song, two chords a bar';
  }

  @override
  String get progressionSectionPopRock => 'Pop and rock';

  @override
  String get progressionSectionBlues => 'Blues';

  @override
  String get progressionSectionJazz => 'Jazz';

  @override
  String get thanksTitle => 'Thanks';

  @override
  String get thanksInstagram => 'Follow them on Instagram';

  @override
  String get thanksText =>
      'Thanks to the Power Flower Orchestra of Fossano, who inspired this app and put it to the test.';

  @override
  String harmonyChordDiminished(String note) {
    return '$note diminished';
  }

  @override
  String get referencePitch => 'Reference A';

  @override
  String get lowerPitch => 'Lower the reference A';

  @override
  String get higherPitch => 'Raise the reference A';

  @override
  String get pitchBaroque => 'Baroque';

  @override
  String get pitchVerdi => 'Verdi';

  @override
  String get pitchConcert => 'Standard pitch';

  @override
  String get pitchOrchestras => 'Orchestras';

  @override
  String referencePitchHint(String note) {
    return 'The frequency of $note, for the tuner and the harmony.';
  }

  @override
  String frequencyHz(String frequency) {
    return '$frequency Hz';
  }

  @override
  String stopSound(String name) {
    return 'Stop $name';
  }

  @override
  String playSound(String name) {
    return 'Play $name';
  }

  @override
  String get harmonyHint => 'Tap to start';

  @override
  String get playerHint => 'Tap to start';

  @override
  String get playerOpenHint => 'Tap to open';

  @override
  String get chordLabel => 'Chord';

  @override
  String get noteAlone => 'Note only';

  @override
  String get chordMajor => 'Major';

  @override
  String get chordMinor => 'Minor (−)';

  @override
  String get chordDominant => 'Dominant 7th (7)';

  @override
  String get chordDominantFlat9 => 'Dominant 7th ♭9 (7♭9)';

  @override
  String get chordMajor7 => 'Major 7th (Δ7)';

  @override
  String get chordMinor7 => 'Minor 7th (−7)';

  @override
  String get chordHalfDiminished => 'Half-diminished (ø)';

  @override
  String get chordDiminished => 'Diminished (°)';

  @override
  String get chordSus4 => 'Suspended 4th (sus4)';

  @override
  String harmonyChordHalfDiminished(String note) {
    return '$note half-diminished';
  }

  @override
  String progressionInKey(String name, String key) {
    return '$name in $key';
  }

  @override
  String harmonyChordMajor(String note) {
    return '$note major';
  }

  @override
  String harmonyChordMinor(String note) {
    return '$note minor';
  }

  @override
  String harmonyChordSeventh(String note) {
    return '${note}7';
  }

  @override
  String chordSpokenSeventh(String note) {
    return '$note 7th';
  }

  @override
  String chordSpokenFlat9(String note) {
    return '$note 7th flat 9';
  }

  @override
  String chordSpokenMajor7(String note) {
    return '$note major 7th';
  }

  @override
  String chordSpokenMinor7(String note) {
    return '$note minor 7th';
  }

  @override
  String chordSpokenSus4(String note) {
    return '$note suspended 4th';
  }

  @override
  String get audioUnavailable => 'Sound could not start on this device.';

  @override
  String get audioHeld =>
      'The browser is not giving Low End any sound. Tap again; if nothing changes, close the app and open it again.';

  @override
  String get audioDownloadFailed =>
      'The sounds could not be downloaded. Check your connection and tap again.';

  @override
  String get soundsPreparing => 'Getting the sounds ready…';

  @override
  String get soundsDownloadingSlowly =>
      'Downloading the sounds: the connection is slow. Please wait.';

  @override
  String get startListening => 'Listen';

  @override
  String get stopListening => 'Pause';

  @override
  String get tunerWillPause => 'Listening pauses what is playing';

  @override
  String get tunerIdleHint => 'Tuner paused: tap Listen';

  @override
  String tuningForkLabel(String note, String hz) {
    return 'Play the $note, $hz Hz';
  }

  @override
  String get playAString => 'Play a note';

  @override
  String get micPermissionDenied =>
      'Low End needs the microphone to hear your instrument. If you said no, allow it in the phone settings under Apps › Low End › Permissions.';

  @override
  String get micPermissionDeniedWeb =>
      'Low End needs the microphone to hear your instrument. If you said no, allow it for this page in the browser settings, then tap Listen again.';

  @override
  String get micUnavailable => 'The microphone could not start on this device.';

  @override
  String get micMissing =>
      'No microphone was found. Connect one, then try again.';

  @override
  String get micBusy =>
      'The microphone is held by another app or another page. Close it, then try again.';

  @override
  String get micRetry => 'Try again';

  @override
  String get micDeniedShort => 'Microphone not allowed';

  @override
  String get micFailedShort => 'Microphone unavailable';

  @override
  String get micWhy => 'Why?';

  @override
  String get inTune => 'In tune';

  @override
  String get flat => 'Flat';

  @override
  String get sharp => 'Sharp';

  @override
  String centsValue(String cents) {
    return '$cents cents';
  }

  @override
  String get settingsTitle => 'Settings';

  @override
  String get settingsGeneral => 'General';

  @override
  String get languageLabel => 'Language';

  @override
  String get languageSystem => 'System language';

  @override
  String get languageSystemShort => 'System';

  @override
  String get noteNamesLabel => 'Note names';

  @override
  String get noteNamesAuto => 'Follow the language';

  @override
  String get noteNamesAutoShort => 'Automatic';

  @override
  String get noteNamesSolfege => 'Do Re Mi';

  @override
  String get noteNamesLetters => 'C D E';

  @override
  String get noteNamesGerman => 'C D E … H';

  @override
  String get circleLayoutLabel => 'Harmony circle';

  @override
  String get circleLayoutFifths => 'Circle of fifths';

  @override
  String get circleLayoutFifthsShort => 'Fifths';

  @override
  String get circleLayoutChromatic => 'In semitones (C, C♯, D…)';

  @override
  String get circleLayoutChromaticShort => 'Semitones';

  @override
  String get aboutTooltip => 'About';

  @override
  String get aboutLegalese =>
      'Free and open-source software, released under the MIT License.';

  @override
  String get aboutDescription =>
      'Metronome, harmony, tuner and track player for musicians. Made by an amateur double bass player with his friends in the orchestra in mind, and useful to everyone. Low End works offline. The tuner analyzes the sound on your device. In the Player you can record, save and share your own audio.';

  @override
  String get aboutPiano =>
      'Piano sounds: Salamander Grand Piano by Alexander Holm (public domain).';

  @override
  String get aboutBass =>
      'Double bass sounds: Meatbass by Karoryfer Lecolds, played by Drogomir Smolken (CC0, public domain).';

  @override
  String get aboutViolin =>
      'Violin sound (the tuner\'s A): Musical Instrument Samples, University of Iowa Electronic Music Studios (free to use without restrictions).';

  @override
  String styleButton(String style) {
    return 'Style: $style';
  }

  @override
  String get styleHeld => 'Chord every bar';

  @override
  String get styleBeat => 'Chord on every beat';

  @override
  String get styleArpeggio => 'Arpeggio';

  @override
  String get styleWalking => 'Walking bass';

  @override
  String styleTempo(String tempo, String signature) {
    return 'Follows the metronome: $tempo, $signature';
  }

  @override
  String get beatUnitQuarter => 'quarter note';

  @override
  String get beatUnitDottedQuarter => 'dotted quarter note';

  @override
  String get beatUnitEighth => 'eighth note';

  @override
  String get pausedInterrupted => 'Paused: the sound was interrupted';

  @override
  String get resume => 'Resume';

  @override
  String get openSettings => 'Open settings';

  @override
  String get keepScreenOnTitle => 'Keep the screen on';

  @override
  String get keepScreenOnSubtitle => 'While it plays or the tuner listens';

  @override
  String get setTempo => 'Type the tempo';

  @override
  String get continuousToneTitle => 'Held tone';

  @override
  String get continuousToneSubtitle =>
      'A steady tone instead of the piano struck again and again.';

  @override
  String get octaveNumberingLabel => 'Octave numbers';

  @override
  String get octaveNumberingHint =>
      'Changes only the number after the note name: the note stays the same.';

  @override
  String get octaveScientific => 'Scientific (default)';

  @override
  String get octaveScientificShort => 'Scientific';

  @override
  String get octaveItalian => 'Italian';

  @override
  String octaveExamples(String a4, String e1) {
    return '$a4 = 440 Hz, the lowest string of the bass is $e1';
  }

  @override
  String get tuningChromatic => 'Chromatic';

  @override
  String get tuningInstrument => 'Instrument';

  @override
  String get tempoLabel => 'Tempo';

  @override
  String get voicingLabel => 'Mode';

  @override
  String get voicingChordHint => 'One note or chord, until you stop it';

  @override
  String get voicingProgressionHint =>
      'Chords in turn, in time with the metronome';

  @override
  String get tuningChromaticHint => 'Any note, no strings to choose';

  @override
  String get tuningGuitar => 'Guitar';

  @override
  String get tuningViolin => 'Violin';

  @override
  String get tuningViola => 'Viola';

  @override
  String get tuningCello => 'Cello';

  @override
  String get tuningUkulele => 'Ukulele';

  @override
  String get tuningBass => 'Bass';

  @override
  String tunerString(String number) {
    return 'String $number';
  }

  @override
  String tunerHeard(String note) {
    return 'Heard $note';
  }

  @override
  String get swipeHint =>
      'Swipe up or down over the circle or the tabs to switch sections.';

  @override
  String get gesturesLockedTitle => 'Lock gestures';

  @override
  String get gesturesLockedSubtitle =>
      'For rehearsals: no swiping between sections';

  @override
  String get inTuneZoneTitle => 'In tune within';

  @override
  String get inTuneZoneSubtitle =>
      'How far off a note can be, in cents (hundredths of a semitone), and still show as in tune';

  @override
  String get guideTitle => 'Gestures and tips';

  @override
  String get guideRing =>
      'Each section starts and stops when you tap the middle of its circle.';

  @override
  String get guideTempo =>
      'Drag the tempo scale under the circle, or hold − or +: the tempo keeps changing, faster the longer you hold.';

  @override
  String get guideSwipe => 'Swipe left and right to switch sections.';

  @override
  String get guideVolume =>
      'The volume is the phone’s: use its volume buttons.';

  @override
  String get guideDone => 'Got it';

  @override
  String get welcomeTitle => 'What would you like to do?';

  @override
  String get welcomeMetronome => 'Keep time, with beats and subdivisions';

  @override
  String get welcomeHarmony =>
      'Play along with a piano: chords and progressions';

  @override
  String get welcomePlayer =>
      'Learn a song: slow it down, loop a passage, record yourself';

  @override
  String get welcomeTuner => 'Tune your instrument';

  @override
  String writeAs(String note) {
    return 'Write as $note';
  }

  @override
  String get progressionBluesShort => 'Blues';

  @override
  String barOfBars(int bar, int count) {
    return 'Bar $bar of $count';
  }

  @override
  String get chordRowStart => 'Starts here';

  @override
  String get chordRowEarlier => 'Earlier bars';

  @override
  String get chordRowAll => 'Show all bars';

  @override
  String get chordRowOne => 'Show one line';

  @override
  String get chordRowLater => 'Later bars';

  @override
  String get chordRowThen => 'then';

  @override
  String keyLine(String progression, String key) {
    return '$progression in $key';
  }

  @override
  String keySheetTitle(String key) {
    return 'Key: $key';
  }

  @override
  String get degreeName1 => 'Tonic';

  @override
  String get degreeName2 => 'Supertonic';

  @override
  String get degreeName3 => 'Mediant';

  @override
  String get degreeName4 => 'Subdominant';

  @override
  String get degreeName5 => 'Dominant';

  @override
  String get degreeName6 => 'Submediant';

  @override
  String get degreeName7 => 'Leading tone';

  @override
  String get degreeName7Minor => 'Subtonic';

  @override
  String degreeRaised(String degree) {
    return '$degree, raised a semitone';
  }

  @override
  String degreeLowered(String degree) {
    return '$degree, lowered a semitone';
  }

  @override
  String get tonic => 'Tonic';

  @override
  String get legendTitle => 'Legend';

  @override
  String get legendButton => 'Legend and degrees';

  @override
  String get legendRoot => 'Sounding note (the root)';

  @override
  String get legendChord => 'Other notes of the sounding chord';

  @override
  String get legendDegrees => 'Notes of the key';

  @override
  String get legendTonic =>
      'The small bronze dot marks the tonic, the home note of the key.';

  @override
  String get legendOutOfKey => 'The other notes, faded';

  @override
  String get legendIntervals =>
      'In Chord mode, in the middle, each note of the chord has its role under it: 1 the root, 3 the third, 5 the fifth, ♭7 the minor seventh.';

  @override
  String get legendTab =>
      'Two notes can be written with a sharp or a flat: under them a second card peeks out of the circle. Touch it to bring it to the front and write the note the other way; it plays nothing.';

  @override
  String get legendBars =>
      'Under the circle, the chords of the progression four bars at a time, as on a lead sheet, each with its Roman numeral (in small letters if the chord is minor): the ivory one is the bar playing. Tap a bar to choose where the progression starts (while it plays, it moves there at the next bar line); that bar has an ivory outline. The middle of the circle starts and stops it; the arrows show the other bars.';

  @override
  String get songsTitle => 'Songs';

  @override
  String get songsHint =>
      'Choose a song. To change it, tap the pencil beside the progression.';

  @override
  String get songsExamples => 'Examples';

  @override
  String get songsMine => 'My songs';

  @override
  String get songsMineEmpty =>
      'The songs you save are here.\n\nTo start from an example, choose it and tap the pencil: the original stays as it is.';

  @override
  String get songNew => 'New song';

  @override
  String get songImport => 'Import';

  @override
  String get songImportPicture => 'From a picture with a QR code';

  @override
  String get songImportLink => 'From a link';

  @override
  String get songPasteNothing =>
      'No song to paste. Copy the message with the song’s link first.';

  @override
  String get songLinkTitle => 'Import from a link';

  @override
  String get songLinkField => 'Song link';

  @override
  String get songLinkNone => 'There is no song link here.';

  @override
  String get songLinkOpen => 'Open';

  @override
  String get songPictureNothing =>
      'No song found in this picture. Check that the whole QR code is in it.';

  @override
  String get songUnreadable =>
      'This song cannot be read. It may need a newer version of Low End.';

  @override
  String songAlreadyMine(String title) {
    return '“$title” is already among your songs';
  }

  @override
  String get songCloseFirst =>
      'Save or close the song you are editing, then open the new one';

  @override
  String get songEdit => 'Edit song';

  @override
  String get songFromThis => 'New song from this one';

  @override
  String get songReceived => 'Song received';

  @override
  String get songReceivedHint =>
      'It stays among your songs only if you save it';

  @override
  String get songName => 'Name';

  @override
  String get songArtistAdd => 'Add the artist';

  @override
  String get songArtistOpen => 'Artist';

  @override
  String get songArtist => 'Artist (optional)';

  @override
  String songNumbered(String number) {
    return 'Song $number';
  }

  @override
  String songCopyOf(String title) {
    return 'Copy of $title: the original stays as it is';
  }

  @override
  String get songBars => 'Bars';

  @override
  String songBarsCount(String count) {
    return '$count bars';
  }

  @override
  String get songMeter => 'Meter';

  @override
  String get songKey => 'Key';

  @override
  String get songKeyQuestion => 'What key is it in?';

  @override
  String get songKeyMajor => 'Major';

  @override
  String get songKeyMinor => 'Minor';

  @override
  String get songChordsStay => 'The chords you chose stay the same';

  @override
  String songBar(String bar) {
    return 'Bar $bar';
  }

  @override
  String songBarFirst(String bar) {
    return 'Bar $bar, first chord';
  }

  @override
  String songBarSecond(String bar) {
    return 'Bar $bar, second chord';
  }

  @override
  String get songBarDone => 'Done';

  @override
  String get songChordType => 'Type';

  @override
  String get songTwoChords => 'Two chords';

  @override
  String get songStyle => 'Style';

  @override
  String get songStop => 'Stop';

  @override
  String get songMore => 'More';

  @override
  String get songDuplicate => 'Duplicate';

  @override
  String songDeleteQuestion(String title) {
    return 'Delete “$title”?';
  }

  @override
  String get songLeaveQuestion => 'Leave without saving?';

  @override
  String get songLeave => 'Leave';

  @override
  String get songKeepEditing => 'Keep editing';

  @override
  String songSavedAs(String values) {
    return 'In the saved song: $values';
  }

  @override
  String get songPutBack => 'Restore';

  @override
  String get songRestoreChords => 'Restore the chords';

  @override
  String get songRestoreQuestion => 'Go back to the chords you started from?';

  @override
  String get songRestore => 'Restore';

  @override
  String get songOpen => 'The open song';

  @override
  String songShareOne(String title) {
    return 'Share $title';
  }

  @override
  String songMoreOne(String title) {
    return 'More actions for $title';
  }

  @override
  String get songShareTitle => 'Share the song';

  @override
  String get songQrHint =>
      'Point another phone’s camera at it to open the song';

  @override
  String songQrOf(String title) {
    return 'QR code of $title';
  }

  @override
  String get songSend => 'Send';

  @override
  String get songCopied => 'Song copied: paste it in a message';

  @override
  String songSaved(String title) {
    return '“$title” saved to your songs';
  }

  @override
  String songDeleted(String title) {
    return '“$title” deleted';
  }

  @override
  String get songTrackWaits =>
      'The track is open: save or close the song to hear it';

  @override
  String get tunerHeld => 'Holding the last note';

  @override
  String get aboutSoundsTitle => 'Sounds';

  @override
  String get aboutCodeTitle => 'Code and licenses';

  @override
  String get aboutSourceRow => 'Source code';

  @override
  String get aboutVersionLicences => 'Version and licenses';

  @override
  String get supportText =>
      'It’s free and ad-free: telling others about it is the easiest way to help.';

  @override
  String get rateButton => 'Rate';

  @override
  String get rateButtonHint => 'Opens Google Play';

  @override
  String get shareButton => 'Share';

  @override
  String shareAppMessage(String playUrl, String webUrl) {
    return 'I recommend Low End: metronome, harmony, tuner and track player, free and ad-free.\n\nAndroid: $playUrl\niPhone and iPad: $webUrl';
  }

  @override
  String get linkCopied => 'Link copied';

  @override
  String get subdivisionQuarters => 'Quarter notes';

  @override
  String get subdivisionEighths => 'Eighth notes';

  @override
  String get subdivisionSwungEighths => 'Swung eighth notes';

  @override
  String get subdivisionTriplets => 'Triplets';

  @override
  String get subdivisionSixteenths => 'Sixteenth notes';

  @override
  String get subdivisionSwungSixteenths => 'Swung sixteenth notes';

  @override
  String get backbeatTitle => 'Click on 2 and 4';

  @override
  String get backbeatSubtitle =>
      'Beats 1 and 3 stay silent, as on a jazz hi-hat. In 2/4 and 4/4.';

  @override
  String get backbeatShort => '2 & 4';

  @override
  String get transpositionTitle => 'Transposing instrument';

  @override
  String get transpositionSubtitle =>
      'For B♭, E♭ and F instruments, the chromatic tuner names the written note';

  @override
  String get transpositionConcert => 'Concert pitch';

  @override
  String transpositionKey(String key) {
    return 'in $key';
  }

  @override
  String get playerTab => 'Player';

  @override
  String get playerTrack => 'Track';

  @override
  String get playerChoose => 'Choose a track';

  @override
  String get playerPlay => 'Play';

  @override
  String get playerPause => 'Pause';

  @override
  String playerTimeOf(String position, String duration) {
    return '$position of $duration';
  }

  @override
  String get playerUnreadable => 'This file can’t be opened.';

  @override
  String get playerMissing => 'The file is no longer available.';

  @override
  String get playerSpeed => 'Speed';

  @override
  String get playerCaptureStart => 'Mark start';

  @override
  String get playerCaptureEnd => 'Mark end';

  @override
  String get playerLoopActive => 'Loop active';

  @override
  String get playerResumeLoop => 'Resume loop';

  @override
  String get playerNewPassage => 'Clear A and B';

  @override
  String get playerMarkStart => 'Mark the start here';

  @override
  String get playerMarkEnd => 'Mark the end here';

  @override
  String playerStartAt(String time) {
    return 'Start $time';
  }

  @override
  String playerEndAt(String time) {
    return 'End $time';
  }

  @override
  String get guidePlayerLoop =>
      'In the Player, tap Mark start and Mark end while listening. Drag A and B around the circle to move them; on the waveform below for fine adjustments.';

  @override
  String get installButton => 'Install the app';

  @override
  String get installHomeScreenSteps =>
      '1. Tap Share (on iOS 26 it is in the ••• menu).\n2. Choose Add to Home Screen (if you do not see it, scroll down or tap View More).\n3. Tap Add. Low End opens from its icon, full screen, like an app.';

  @override
  String get installDockSteps =>
      '1. In the menu bar, choose File › Add to Dock.\n2. Click Add. Low End opens from the Dock in its own window, like an app.';

  @override
  String get installBrowserMenuSteps =>
      '1. Open the browser menu ⋮.\n2. Choose Install, or Add to Home screen.\nLow End opens from its icon, like an app.';

  @override
  String get installSeparateNote =>
      'The installed app keeps its own settings: language and A start again from the defaults, and it asks for the microphone again.';

  @override
  String get progressionJazzBlues => 'Jazz blues';

  @override
  String get progressionMinorCircleOfFifths => 'Circle of fifths in minor';

  @override
  String get progressionPachelbel => 'Pachelbel’s Canon';

  @override
  String get progressionCanonNote => 'From the Baroque to today’s pop';

  @override
  String get progressionFifties => '’50s progression';

  @override
  String get progressionAndalusian => 'Andalusian cadence';

  @override
  String get progressionMixolydian => 'Mixolydian';

  @override
  String progressionNumeralsLike(String numerals, String song) {
    return '$numerals, like $song';
  }

  @override
  String progressionNumeralsLikeEnding(String numerals, String song) {
    return '$numerals, like the ending of $song';
  }

  @override
  String get songsSafariNote =>
      'Safari may delete these songs if you do not open Low End for 7 days. The installed app keeps them.';

  @override
  String get installSongsNote =>
      'Your songs do not follow by themselves. Copy them here, then in the installed app open Harmony, Songs, My songs, Import, From a link, and paste them.';

  @override
  String get installSongsCopy => 'Copy my songs';

  @override
  String get installSongsCopied => 'Copied';

  @override
  String songsFound(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count songs found',
      one: '1 song found',
    );
    return '$_temp0';
  }

  @override
  String songsAdded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count songs saved to yours',
      one: '1 song saved to yours',
      zero: 'These songs are already among yours',
    );
    return '$_temp0';
  }
}
