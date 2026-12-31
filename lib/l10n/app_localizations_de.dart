// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for German (`de`).
class AppLocalizationsDe extends AppLocalizations {
  AppLocalizationsDe([String locale = 'de']) : super(locale);

  @override
  String get takeDiscard => 'Entfernen';

  @override
  String get takeRecord => 'Aufnehmen';

  @override
  String get takeStop => 'Stopp';

  @override
  String get takeRecording => 'Aufnahme';

  @override
  String get takeTemporary => 'Vorläufig';

  @override
  String get takeSave => 'Speichern';

  @override
  String get takeShare => 'Teilen';

  @override
  String get takeDeleteQuestion => 'Aufnahme löschen?';

  @override
  String get takeDelete => 'Löschen';

  @override
  String get takeError =>
      'Audiovorgang fehlgeschlagen. Bitte erneut versuchen.';

  @override
  String get takeMicDenied =>
      'REC braucht das Mikrofon. Erlaube es in den Einstellungen des Telefons unter Apps › Low End › Berechtigungen und tippe dann erneut auf REC.';

  @override
  String get takeMicDeniedWeb =>
      'REC braucht das Mikrofon. Erlaube es dieser Seite in den Browsereinstellungen und tippe dann erneut auf REC.';

  @override
  String get takeShareUnavailable =>
      'Dieser Browser kann keine Audiodateien teilen. Speichere die Datei und hänge sie in WhatsApp an.';

  @override
  String get takeSaved => 'Gespeichert';

  @override
  String get takeStarting => 'Mikrofon wird gestartet…';

  @override
  String takeFileName(int number, String date) {
    return 'Aufnahme${number}_$date';
  }

  @override
  String get takeNameLabel => 'Dateiname';

  @override
  String get appTitle => 'Low End';

  @override
  String get tunerTab => 'Stimmgerät';

  @override
  String get metronomeTab => 'Metronom';

  @override
  String get harmonyTab => 'Harmonie';

  @override
  String get metronomeStart => 'Metronom starten';

  @override
  String get metronomeStop => 'Metronom stoppen';

  @override
  String get metronomeHint => 'Zum Start tippen';

  @override
  String get tempoScale => 'Temposkala';

  @override
  String get tempoScaleHint =>
      'Nach links ziehen, um das Tempo zu erhöhen, nach rechts, um es zu verringern';

  @override
  String bpmValue(String bpm) {
    return '$bpm BPM';
  }

  @override
  String get timeSignature => 'Taktart';

  @override
  String get backgroundPlaying => 'Spielt im Hintergrund';

  @override
  String get sectionPlaying => 'Spielt';

  @override
  String get slower => 'Langsamer';

  @override
  String get faster => 'Schneller';

  @override
  String get tapTempo => 'Tap-Tempo';

  @override
  String get harmonyStop => 'Harmonie stoppen';

  @override
  String get subdivisionLabel => 'Unterteilung';

  @override
  String get progressionLabel => 'Akkordfolge';

  @override
  String get progressionMinorTwoFiveOne => 'ii–V–i in Moll';

  @override
  String get progressionBlues => '12-taktiger Blues';

  @override
  String get progressionCircleOfFifths => 'Quintfallsequenz';

  @override
  String get progressionMinorBlues => 'Moll-Blues';

  @override
  String progressionLike(String song) {
    return 'Wie in $song';
  }

  @override
  String progressionRhythmLike(String song) {
    return 'Der A-Teil von $song, zwei Akkorde pro Takt';
  }

  @override
  String get progressionSectionPopRock => 'Pop und Rock';

  @override
  String get progressionSectionBlues => 'Blues';

  @override
  String get progressionSectionJazz => 'Jazz';

  @override
  String get thanksTitle => 'Danke';

  @override
  String get thanksInstagram => 'Auf Instagram folgen';

  @override
  String get thanksText =>
      'Danke an das Power Flower Orchestra aus Fossano, das diese App angeregt und auf die Probe gestellt hat.';

  @override
  String harmonyChordDiminished(String note) {
    return '$note vermindert';
  }

  @override
  String get referencePitch => 'Kammerton A';

  @override
  String get lowerPitch => 'Kammerton A senken';

  @override
  String get higherPitch => 'Kammerton A erhöhen';

  @override
  String get pitchBaroque => 'Barock';

  @override
  String get pitchVerdi => 'Verdi';

  @override
  String get pitchConcert => 'Normalstimmton';

  @override
  String get pitchOrchestras => 'Orchester';

  @override
  String referencePitchHint(String note) {
    return 'Die Frequenz von $note, für das Stimmgerät und die Harmonie.';
  }

  @override
  String frequencyHz(String frequency) {
    return '$frequency Hz';
  }

  @override
  String stopSound(String name) {
    return '$name stoppen';
  }

  @override
  String playSound(String name) {
    return '$name spielen';
  }

  @override
  String get harmonyHint => 'Zum Start tippen';

  @override
  String get playerHint => 'Zum Start tippen';

  @override
  String get playerOpenHint => 'Zum Öffnen tippen';

  @override
  String get chordLabel => 'Akkord';

  @override
  String get noteAlone => 'Nur der Ton';

  @override
  String get chordMajor => 'Dur';

  @override
  String get chordMinor => 'Moll (−)';

  @override
  String get chordDominant => 'Dominantseptakkord (7)';

  @override
  String get chordDominantFlat9 => 'Dominante ♭9 (7♭9)';

  @override
  String get chordMajor7 => 'Großer Septakkord (Δ7)';

  @override
  String get chordMinor7 => 'Moll-Septakkord (−7)';

  @override
  String get chordHalfDiminished => 'Halbvermindert (ø)';

  @override
  String get chordDiminished => 'Vermindert (°)';

  @override
  String get chordSus4 => 'Quartvorhalt (sus4)';

  @override
  String harmonyChordHalfDiminished(String note) {
    return '$note halbvermindert';
  }

  @override
  String progressionInKey(String name, String key) {
    return '$name in $key';
  }

  @override
  String harmonyChordMajor(String note) {
    return '$note-Dur';
  }

  @override
  String harmonyChordMinor(String note) {
    return '$note-Moll';
  }

  @override
  String harmonyChordSeventh(String note) {
    return '${note}7';
  }

  @override
  String chordSpokenSeventh(String note) {
    return '$note-Septakkord';
  }

  @override
  String chordSpokenFlat9(String note) {
    return '$note-Septakkord mit kleiner None';
  }

  @override
  String chordSpokenMajor7(String note) {
    return '$note, großer Septakkord';
  }

  @override
  String chordSpokenMinor7(String note) {
    return '$note-Moll-Septakkord';
  }

  @override
  String chordSpokenSus4(String note) {
    return '$note mit Quartvorhalt';
  }

  @override
  String get audioUnavailable =>
      'Der Ton konnte auf diesem Gerät nicht starten.';

  @override
  String get audioHeld =>
      'Der Browser gibt Low End keinen Ton. Tippe erneut; wenn sich nichts ändert, schließe die App und öffne sie wieder.';

  @override
  String get audioDownloadFailed =>
      'Die Klänge konnten nicht geladen werden. Prüfe die Verbindung und tippe erneut.';

  @override
  String get soundsPreparing => 'Klänge werden vorbereitet…';

  @override
  String get soundsDownloadingSlowly =>
      'Die Klänge werden geladen: Die Verbindung ist langsam. Bitte warten.';

  @override
  String get startListening => 'Hören';

  @override
  String get stopListening => 'Pause';

  @override
  String get tunerWillPause => 'Beim Hören pausiert, was spielt';

  @override
  String get tunerIdleHint => 'Stimmgerät pausiert: Tippe auf Hören';

  @override
  String tuningForkLabel(String note, String hz) {
    return '$note spielen, $hz Hz';
  }

  @override
  String get playAString => 'Spiele einen Ton';

  @override
  String get micPermissionDenied =>
      'Low End braucht das Mikrofon, um dein Instrument zu hören. Falls du abgelehnt hast, erlaube es in den Einstellungen des Telefons unter Apps › Low End › Berechtigungen.';

  @override
  String get micPermissionDeniedWeb =>
      'Low End braucht das Mikrofon, um dein Instrument zu hören. Falls du abgelehnt hast, erlaube es dieser Seite in den Browsereinstellungen und tippe dann erneut auf Hören.';

  @override
  String get micUnavailable =>
      'Das Mikrofon konnte auf diesem Gerät nicht starten.';

  @override
  String get micMissing =>
      'Es wurde kein Mikrofon gefunden. Schließe eines an und versuche es erneut.';

  @override
  String get micBusy =>
      'Das Mikrofon wird von einer anderen App oder Seite benutzt. Schließe sie und versuche es erneut.';

  @override
  String get micRetry => 'Erneut versuchen';

  @override
  String get micDeniedShort => 'Mikrofon nicht erlaubt';

  @override
  String get micFailedShort => 'Mikrofon nicht verfügbar';

  @override
  String get micWhy => 'Warum?';

  @override
  String get inTune => 'Gestimmt';

  @override
  String get flat => 'Zu tief';

  @override
  String get sharp => 'Zu hoch';

  @override
  String centsValue(String cents) {
    return '$cents Cent';
  }

  @override
  String get settingsTitle => 'Einstellungen';

  @override
  String get settingsGeneral => 'Allgemein';

  @override
  String get languageLabel => 'Sprache';

  @override
  String get languageSystem => 'Systemsprache';

  @override
  String get languageSystemShort => 'System';

  @override
  String get noteNamesLabel => 'Notennamen';

  @override
  String get noteNamesAuto => 'Wie die Sprache';

  @override
  String get noteNamesAutoShort => 'Automatisch';

  @override
  String get noteNamesSolfege => 'Do Re Mi';

  @override
  String get noteNamesLetters => 'C D E';

  @override
  String get noteNamesGerman => 'C D E … H';

  @override
  String get circleLayoutLabel => 'Kreis';

  @override
  String get circleLayoutFifths => 'Quintenzirkel';

  @override
  String get circleLayoutFifthsShort => 'Quinten';

  @override
  String get circleLayoutChromatic => 'In Halbtönen (C, C♯, D…)';

  @override
  String get circleLayoutChromaticShort => 'Halbtöne';

  @override
  String get aboutTooltip => 'Info';

  @override
  String get aboutLegalese =>
      'Freie Open-Source-Software unter der MIT-Lizenz.';

  @override
  String get aboutDescription =>
      'Metronom, Harmonie, Stimmgerät und Player für Musiker. Gemacht von einem Hobby-Kontrabassisten für die Freunde aus dem Orchester und nützlich für alle. Low End funktioniert offline. Das Stimmgerät analysiert den Klang auf deinem Gerät. Im Player kannst du eigene Aufnahmen machen, speichern und teilen.';

  @override
  String get aboutPiano =>
      'Klavierklänge: Salamander Grand Piano von Alexander Holm (gemeinfrei).';

  @override
  String get aboutBass =>
      'Kontrabassklänge: Meatbass von Karoryfer Lecolds, gespielt von Drogomir Smolken (CC0, gemeinfrei).';

  @override
  String get aboutViolin =>
      'Geigenklang (das A des Stimmgeräts): Musical Instrument Samples, Electronic Music Studios der University of Iowa (frei nutzbar, ohne Einschränkungen).';

  @override
  String styleButton(String style) {
    return 'Stil: $style';
  }

  @override
  String get styleHeld => 'Akkord pro Takt';

  @override
  String get styleBeat => 'Akkord auf jedem Schlag';

  @override
  String get styleArpeggio => 'Arpeggio';

  @override
  String get styleWalking => 'Walking Bass';

  @override
  String styleTempo(String tempo, String signature) {
    return 'Folgt dem Metronom: $tempo, $signature';
  }

  @override
  String get beatUnitQuarter => 'Viertelnote';

  @override
  String get beatUnitDottedQuarter => 'punktierte Viertelnote';

  @override
  String get beatUnitEighth => 'Achtelnote';

  @override
  String get pausedInterrupted => 'Pausiert: Der Ton wurde unterbrochen';

  @override
  String get resume => 'Fortsetzen';

  @override
  String get openSettings => 'Einstellungen öffnen';

  @override
  String get keepScreenOnTitle => 'Bildschirm anlassen';

  @override
  String get keepScreenOnSubtitle =>
      'Solange etwas spielt oder das Stimmgerät hört';

  @override
  String get setTempo => 'Tempo eingeben';

  @override
  String get continuousToneTitle => 'Gehaltener Ton';

  @override
  String get continuousToneSubtitle =>
      'Ein gleichmäßiger Ton statt des immer neu angeschlagenen Klaviers.';

  @override
  String get octaveNumberingLabel => 'Oktavzahlen';

  @override
  String get octaveNumberingHint =>
      'Nur die Zahl nach dem Notennamen ändert sich: Der Ton bleibt derselbe.';

  @override
  String get octaveScientific => 'Wissenschaftlich (Standard)';

  @override
  String get octaveScientificShort => 'Wissenschaftlich';

  @override
  String get octaveItalian => 'Italienisch';

  @override
  String octaveExamples(String a4, String e1) {
    return '$a4 = 440 Hz, die tiefste Saite des Basses ist $e1';
  }

  @override
  String get tuningChromatic => 'Chromatisch';

  @override
  String get tuningInstrument => 'Instrument';

  @override
  String get tempoLabel => 'Tempo';

  @override
  String get voicingLabel => 'Modus';

  @override
  String get voicingChordHint => 'Ein Ton oder Akkord, bis du ihn stoppst';

  @override
  String get voicingProgressionHint =>
      'Akkorde nacheinander, im Takt des Metronoms';

  @override
  String get tuningChromaticHint => 'Jeder Ton, ohne Saitenwahl';

  @override
  String get tuningGuitar => 'Gitarre';

  @override
  String get tuningViolin => 'Violine';

  @override
  String get tuningViola => 'Bratsche';

  @override
  String get tuningCello => 'Cello';

  @override
  String get tuningUkulele => 'Ukulele';

  @override
  String get tuningBass => 'Bass';

  @override
  String tunerString(String number) {
    return 'Saite $number';
  }

  @override
  String tunerHeard(String note) {
    return 'Gehört: $note';
  }

  @override
  String get swipeHint =>
      'Wische auf dem Kreis oder den Tabs nach oben oder unten, um den Bereich zu wechseln.';

  @override
  String get gesturesLockedTitle => 'Gesten sperren';

  @override
  String get gesturesLockedSubtitle =>
      'Für die Probe: kein Wischen zwischen den Bereichen';

  @override
  String get inTuneZoneTitle => 'Stimmtoleranz';

  @override
  String get inTuneZoneSubtitle =>
      'Wie weit ein Ton abweichen darf, in Cent (Hundertstel eines Halbtons), und noch als gestimmt gilt';

  @override
  String get guideTitle => 'Gesten und Tipps';

  @override
  String get guideRing =>
      'Jeder Bereich startet und stoppt, wenn du die Mitte seines Kreises antippst.';

  @override
  String get guideTempo =>
      'Zieh die Temposkala unter dem Kreis, oder halte − oder + gedrückt: Das Tempo ändert sich immer schneller.';

  @override
  String get guideSwipe =>
      'Wische nach links und rechts, um den Bereich zu wechseln.';

  @override
  String get guideVolume =>
      'Die Lautstärke regelst du mit den Lautstärketasten des Telefons.';

  @override
  String get guideDone => 'Verstanden';

  @override
  String get welcomeTitle => 'Was möchtest du tun?';

  @override
  String get welcomeMetronome =>
      'Im Takt bleiben, mit Schlägen und Unterteilungen';

  @override
  String get welcomeHarmony =>
      'Mit einem Klavier spielen: Akkorde und Akkordfolgen';

  @override
  String get welcomePlayer =>
      'Ein Stück üben: langsamer, eine Stelle in Schleife, dich aufnehmen';

  @override
  String get welcomeTuner => 'Dein Instrument stimmen';

  @override
  String writeAs(String note) {
    return 'Als $note schreiben';
  }

  @override
  String get progressionBluesShort => 'Blues';

  @override
  String barOfBars(int bar, int count) {
    return 'Takt $bar von $count';
  }

  @override
  String get chordRowStart => 'Hier geht es los';

  @override
  String get chordRowEarlier => 'Vorherige Takte';

  @override
  String get chordRowAll => 'Alle Takte zeigen';

  @override
  String get chordRowOne => 'Eine Zeile zeigen';

  @override
  String get chordRowLater => 'Nächste Takte';

  @override
  String get chordRowThen => 'dann';

  @override
  String keyLine(String progression, String key) {
    return '$progression in $key';
  }

  @override
  String keySheetTitle(String key) {
    return 'Tonart: $key';
  }

  @override
  String get degreeName1 => 'Tonika';

  @override
  String get degreeName2 => 'Supertonika';

  @override
  String get degreeName3 => 'Mediante';

  @override
  String get degreeName4 => 'Subdominante';

  @override
  String get degreeName5 => 'Dominante';

  @override
  String get degreeName6 => 'Submediante';

  @override
  String get degreeName7 => 'Leitton';

  @override
  String get degreeName7Minor => 'Subtonika';

  @override
  String degreeRaised(String degree) {
    return '$degree, einen Halbton höher';
  }

  @override
  String degreeLowered(String degree) {
    return '$degree, einen Halbton tiefer';
  }

  @override
  String get tonic => 'Tonika';

  @override
  String get legendTitle => 'Legende';

  @override
  String get legendButton => 'Legende und Stufen';

  @override
  String get legendRoot => 'Klingender Ton (der Grundton)';

  @override
  String get legendChord => 'Weitere Töne des klingenden Akkords';

  @override
  String get legendDegrees => 'Töne der Tonart';

  @override
  String get legendTonic =>
      'Der kleine bronzene Punkt zeigt die Tonika, den Grundton der Tonart.';

  @override
  String get legendOutOfKey => 'Die übrigen Töne, blass';

  @override
  String get legendIntervals =>
      'Im Modus Akkord steht in der Mitte unter jedem Ton des Akkords seine Rolle: 1 der Grundton, 3 die Terz, 5 die Quinte, ♭7 die kleine Septime.';

  @override
  String get legendTab =>
      'Zwei Töne lassen sich mit Kreuz oder mit b schreiben: unter ihnen schaut eine zweite Karte aus dem Kreis. Tippe sie an, um sie nach vorn zu holen und den Ton anders zu schreiben; sie spielt nichts.';

  @override
  String get legendBars =>
      'Unter dem Kreis stehen die Akkorde der Folge, vier Takte auf einmal wie auf einem Leadsheet, jeder mit seiner römischen Ziffer (in Kleinbuchstaben bei Mollakkorden): Der elfenbeinfarbene ist der klingende Takt. Tippe auf einen Takt, um zu wählen, wo die Folge beginnt (während sie spielt, springt sie am nächsten Taktstrich dorthin); dieser Takt hat einen elfenbeinfarbenen Rand. Die Mitte des Kreises startet und stoppt sie; die Pfeile zeigen die anderen.';

  @override
  String get songsTitle => 'Songs';

  @override
  String get songsHint =>
      'Wähle einen Song. Zum Ändern tippe auf den Stift neben der Akkordfolge.';

  @override
  String get songsExamples => 'Beispiele';

  @override
  String get songsMine => 'Meine Songs';

  @override
  String get songsMineEmpty =>
      'Hier stehen die Songs, die du speicherst.\n\nUm von einem Beispiel auszugehen, wähle es und tippe auf den Stift: Das Original bleibt, wie es ist.';

  @override
  String get songNew => 'Neuer Song';

  @override
  String get songImport => 'Importieren';

  @override
  String get songImportPicture => 'Aus einem Bild mit QR-Code';

  @override
  String get songImportLink => 'Aus einem Link';

  @override
  String get songPasteNothing =>
      'Kein Song zum Einfügen. Kopiere zuerst die Nachricht mit dem Link zum Song.';

  @override
  String get songLinkTitle => 'Aus einem Link importieren';

  @override
  String get songLinkField => 'Link zum Song';

  @override
  String get songLinkNone => 'Hier ist kein Link zu einem Song.';

  @override
  String get songLinkOpen => 'Öffnen';

  @override
  String get songPictureNothing =>
      'Kein Song in diesem Bild. Prüfe, ob der QR-Code ganz zu sehen ist.';

  @override
  String get songUnreadable =>
      'Dieser Song lässt sich nicht lesen. Vielleicht braucht er eine neuere Version von Low End.';

  @override
  String songAlreadyMine(String title) {
    return '„$title“ ist schon bei deinen Songs';
  }

  @override
  String get songCloseFirst =>
      'Speichere oder schließe den Song, den du bearbeitest, dann öffne den neuen';

  @override
  String get songEdit => 'Song bearbeiten';

  @override
  String get songFromThis => 'Neuer Song aus diesem';

  @override
  String get songReceived => 'Song erhalten';

  @override
  String get songReceivedHint =>
      'Er bleibt nur bei deinen Songs, wenn du ihn speicherst';

  @override
  String get songName => 'Name';

  @override
  String get songArtistAdd => 'Interpret hinzufügen';

  @override
  String get songArtistOpen => 'Interpret';

  @override
  String get songArtist => 'Interpret (optional)';

  @override
  String songNumbered(String number) {
    return 'Song $number';
  }

  @override
  String songCopyOf(String title) {
    return 'Kopie von $title: Das Original bleibt, wie es ist';
  }

  @override
  String get songBars => 'Takte';

  @override
  String songBarsCount(String count) {
    return '$count Takte';
  }

  @override
  String get songMeter => 'Taktart';

  @override
  String get songKey => 'Tonart';

  @override
  String get songKeyQuestion => 'In welcher Tonart?';

  @override
  String get songKeyMajor => 'Dur';

  @override
  String get songKeyMinor => 'Moll';

  @override
  String get songChordsStay => 'Die gewählten Akkorde bleiben, wie sie sind';

  @override
  String songBar(String bar) {
    return 'Takt $bar';
  }

  @override
  String songBarFirst(String bar) {
    return 'Takt $bar, erster Akkord';
  }

  @override
  String songBarSecond(String bar) {
    return 'Takt $bar, zweiter Akkord';
  }

  @override
  String get songBarDone => 'Fertig';

  @override
  String get songChordType => 'Typ';

  @override
  String get songTwoChords => 'Zwei Akkorde';

  @override
  String get songStyle => 'Stil';

  @override
  String get songStop => 'Stopp';

  @override
  String get songMore => 'Mehr';

  @override
  String get songDuplicate => 'Duplizieren';

  @override
  String songDeleteQuestion(String title) {
    return '„$title“ löschen?';
  }

  @override
  String get songLeaveQuestion => 'Ohne Speichern verlassen?';

  @override
  String get songLeave => 'Verlassen';

  @override
  String get songKeepEditing => 'Weiter bearbeiten';

  @override
  String songSavedAs(String values) {
    return 'Im gespeicherten Song: $values';
  }

  @override
  String get songPutBack => 'Zurücksetzen';

  @override
  String get songRestoreChords => 'Akkorde zurücksetzen';

  @override
  String get songRestoreQuestion => 'Zurück zu den Akkorden vom Anfang?';

  @override
  String get songRestore => 'Zurücksetzen';

  @override
  String get songOpen => 'Der offene Song';

  @override
  String songShareOne(String title) {
    return '$title teilen';
  }

  @override
  String songMoreOne(String title) {
    return 'Weitere Aktionen für $title';
  }

  @override
  String get songShareTitle => 'Song teilen';

  @override
  String get songQrHint =>
      'Richte die Kamera eines anderen Handys darauf, um den Song zu öffnen';

  @override
  String songQrOf(String title) {
    return 'QR-Code von $title';
  }

  @override
  String get songSend => 'Senden';

  @override
  String get songCopied => 'Song kopiert: füge ihn in eine Nachricht ein';

  @override
  String songSaved(String title) {
    return '„$title“ bei deinen Songs gespeichert';
  }

  @override
  String songDeleted(String title) {
    return '„$title“ gelöscht';
  }

  @override
  String get songTrackWaits =>
      'Der Titel ist geöffnet: Speichere oder schließe den Song, um ihn zu hören';

  @override
  String get tunerHeld => 'Letzter Ton gehalten';

  @override
  String get aboutSoundsTitle => 'Klänge';

  @override
  String get aboutCodeTitle => 'Code und Lizenzen';

  @override
  String get aboutSourceRow => 'Quellcode';

  @override
  String get aboutVersionLicences => 'Version und Lizenzen';

  @override
  String get supportText =>
      'Kostenlos und ohne Werbung: Weitersagen ist die einfachste Art zu helfen.';

  @override
  String get rateButton => 'Bewerten';

  @override
  String get rateButtonHint => 'Öffnet Google Play';

  @override
  String get shareButton => 'Teilen';

  @override
  String shareAppMessage(String playUrl, String webUrl) {
    return 'Ich empfehle dir Low End: Metronom, Harmonie, Stimmgerät und Player, kostenlos und ohne Werbung.\n\nAndroid: $playUrl\niPhone und iPad: $webUrl';
  }

  @override
  String get linkCopied => 'Link kopiert';

  @override
  String get subdivisionQuarters => 'Viertel';

  @override
  String get subdivisionEighths => 'Achtel';

  @override
  String get subdivisionSwungEighths => 'Swing-Achtel';

  @override
  String get subdivisionTriplets => 'Triolen';

  @override
  String get subdivisionSixteenths => 'Sechzehntel';

  @override
  String get subdivisionSwungSixteenths => 'Swing-Sechzehntel';

  @override
  String get backbeatTitle => 'Klick auf 2 und 4';

  @override
  String get backbeatSubtitle =>
      'Schläge 1 und 3 bleiben stumm, wie die Hi-Hat im Jazz. In 2/4 und 4/4.';

  @override
  String get backbeatShort => '2 & 4';

  @override
  String get transpositionTitle => 'Transponierendes Instrument';

  @override
  String get transpositionSubtitle =>
      'Für Instrumente in B, E♭ und F zeigt das chromatische Stimmgerät den notierten Ton';

  @override
  String get transpositionConcert => 'Klingend';

  @override
  String transpositionKey(String key) {
    return 'in $key';
  }

  @override
  String get playerTab => 'Player';

  @override
  String get playerTrack => 'Titel';

  @override
  String get playerChoose => 'Einen Titel wählen';

  @override
  String get playerPlay => 'Abspielen';

  @override
  String get playerPause => 'Pause';

  @override
  String playerTimeOf(String position, String duration) {
    return '$position von $duration';
  }

  @override
  String get playerUnreadable => 'Diese Datei lässt sich nicht öffnen.';

  @override
  String get playerMissing => 'Die Datei ist nicht mehr verfügbar.';

  @override
  String get playerSpeed => 'Geschw.';

  @override
  String get playerCaptureStart => 'Start setzen';

  @override
  String get playerCaptureEnd => 'Ende setzen';

  @override
  String get playerLoopActive => 'Schleife aktiv';

  @override
  String get playerResumeLoop => 'Schleife an';

  @override
  String get playerNewPassage => 'A und B löschen';

  @override
  String get playerMarkStart => 'Start hier setzen';

  @override
  String get playerMarkEnd => 'Ende hier setzen';

  @override
  String playerStartAt(String time) {
    return 'Start $time';
  }

  @override
  String playerEndAt(String time) {
    return 'Ende $time';
  }

  @override
  String get guidePlayerLoop =>
      'Tippe im Player beim Abspielen auf „Start setzen“ und „Ende setzen“. Ziehe A und B am Kreis entlang, um sie zu verschieben; auf der Wellenform darunter zum Feinjustieren.';

  @override
  String get installButton => 'App installieren';

  @override
  String get installHomeScreenSteps =>
      '1. Tippe auf Teilen (unter iOS 26 im Menü •••).\n2. Wähle Zum Home-Bildschirm (falls du es nicht siehst, scrolle oder tippe auf Mehr anzeigen).\n3. Tippe auf Hinzufügen. Low End öffnet sich über sein Symbol im Vollbild, wie eine App.';

  @override
  String get installDockSteps =>
      '1. Wähle in der Menüleiste Ablage › Zum Dock hinzufügen.\n2. Klicke auf Hinzufügen. Low End öffnet sich aus dem Dock in einem eigenen Fenster, wie eine App.';

  @override
  String get installBrowserMenuSteps =>
      '1. Öffne das Browsermenü ⋮.\n2. Wähle Installieren oder Zum Startbildschirm hinzufügen.\nLow End öffnet sich über sein Symbol, wie eine App.';

  @override
  String get installSeparateNote =>
      'Die installierte App hat eigene Einstellungen: Sprache und Kammerton beginnen wieder bei den Grundwerten, und sie fragt erneut nach dem Mikrofon.';

  @override
  String get progressionJazzBlues => 'Jazz-Blues';

  @override
  String get progressionMinorCircleOfFifths => 'Quintfallsequenz in Moll';

  @override
  String get progressionPachelbel => 'Pachelbel-Kanon';

  @override
  String get progressionCanonNote => 'Vom Barock bis zum Pop von heute';

  @override
  String get progressionFifties => '50er-Jahre-Folge';

  @override
  String get progressionAndalusian => 'Andalusische Kadenz';

  @override
  String get progressionMixolydian => 'Mixolydisch';

  @override
  String progressionNumeralsLike(String numerals, String song) {
    return '$numerals, wie in $song';
  }

  @override
  String progressionNumeralsLikeEnding(String numerals, String song) {
    return '$numerals, wie am Ende von $song';
  }

  @override
  String get songsSafariNote =>
      'Safari kann diese Songs löschen, wenn du Low End 7 Tage lang nicht öffnest. Die installierte App behält sie.';

  @override
  String get installSongsNote =>
      'Deine Songs kommen nicht von selbst mit. Kopiere sie hier, öffne dann in der installierten App Harmonie, Songs, Meine Songs, Importieren, Aus einem Link, und füge sie ein.';

  @override
  String get installSongsCopy => 'Meine Songs kopieren';

  @override
  String get installSongsCopied => 'Kopiert';

  @override
  String songsFound(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Songs gefunden',
      one: '1 Song gefunden',
    );
    return '$_temp0';
  }

  @override
  String songsAdded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Songs bei deinen gespeichert',
      one: '1 Song bei deinen gespeichert',
      zero: 'Diese Songs hast du schon',
    );
    return '$_temp0';
  }
}
