// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for French (`fr`).
class AppLocalizationsFr extends AppLocalizations {
  AppLocalizationsFr([String locale = 'fr']) : super(locale);

  @override
  String get takeDiscard => 'Retirer';

  @override
  String get takeRecord => 'Enregistrer';

  @override
  String get takeStop => 'Arrêter';

  @override
  String get takeRecording => 'Enregistrement';

  @override
  String get takeTemporary => 'Temporaire';

  @override
  String get takeSave => 'Sauvegarder';

  @override
  String get takeShare => 'Partager';

  @override
  String get takeDeleteQuestion => 'Supprimer l\'enregistrement ?';

  @override
  String get takeDelete => 'Supprimer';

  @override
  String get takeError => 'L’opération audio a échoué. Réessayez.';

  @override
  String get takeMicDenied =>
      'REC a besoin du micro. Autorisez-le dans les paramètres du téléphone, sous Applications › Low End › Autorisations, puis touchez à nouveau REC.';

  @override
  String get takeMicDeniedWeb =>
      'REC a besoin du micro. Autorisez-le pour cette page dans les paramètres du navigateur, puis touchez à nouveau REC.';

  @override
  String get takeShareUnavailable =>
      'Ce navigateur ne peut pas partager de fichiers audio. Sauvegardez le fichier puis joignez-le dans WhatsApp.';

  @override
  String get takeSaved => 'Sauvegardé';

  @override
  String get takeStarting => 'Activation du micro…';

  @override
  String takeFileName(int number, String date) {
    return 'Prise${number}_$date';
  }

  @override
  String get takeNameLabel => 'Nom du fichier';

  @override
  String get appTitle => 'Low End';

  @override
  String get tunerTab => 'Accordeur';

  @override
  String get metronomeTab => 'Métronome';

  @override
  String get harmonyTab => 'Harmonie';

  @override
  String get metronomeStart => 'Démarrer le métronome';

  @override
  String get metronomeStop => 'Arrêter le métronome';

  @override
  String get metronomeHint => 'Touchez pour lancer';

  @override
  String get tempoScale => 'Échelle du tempo';

  @override
  String get tempoScaleHint =>
      'Glissez vers la gauche pour augmenter le tempo, vers la droite pour le réduire';

  @override
  String bpmValue(String bpm) {
    return '$bpm BPM';
  }

  @override
  String get timeSignature => 'Mesure';

  @override
  String get backgroundPlaying => 'Lecture en arrière-plan';

  @override
  String get sectionPlaying => 'En marche';

  @override
  String get slower => 'Plus lent';

  @override
  String get faster => 'Plus rapide';

  @override
  String get tapTempo => 'TAP, taper le tempo';

  @override
  String get harmonyStop => 'Arrêter l’harmonie';

  @override
  String get subdivisionLabel => 'Subdivision';

  @override
  String get progressionLabel => 'Progression';

  @override
  String get progressionMinorTwoFiveOne => 'ii–V–i mineur';

  @override
  String get progressionBlues => 'Blues 12 mesures';

  @override
  String get progressionCircleOfFifths => 'Cycle des quintes';

  @override
  String get progressionMinorBlues => 'Blues mineur';

  @override
  String progressionLike(String song) {
    return 'Comme dans $song';
  }

  @override
  String progressionRhythmLike(String song) {
    return 'La partie A de $song, deux accords par mesure';
  }

  @override
  String get progressionSectionPopRock => 'Pop et rock';

  @override
  String get progressionSectionBlues => 'Blues';

  @override
  String get progressionSectionJazz => 'Jazz';

  @override
  String get thanksTitle => 'Remerciements';

  @override
  String get thanksInstagram => 'Suivez-les sur Instagram';

  @override
  String get thanksText =>
      'Merci au Power Flower Orchestra de Fossano, qui a inspiré cette app et l’a mise à l’épreuve.';

  @override
  String harmonyChordDiminished(String note) {
    return '$note diminué';
  }

  @override
  String get referencePitch => 'Diapason';

  @override
  String get lowerPitch => 'Baisser le La de référence';

  @override
  String get higherPitch => 'Monter le La de référence';

  @override
  String get pitchBaroque => 'Baroque';

  @override
  String get pitchVerdi => 'Verdi';

  @override
  String get pitchConcert => 'Diapason standard';

  @override
  String get pitchOrchestras => 'Orchestres';

  @override
  String referencePitchHint(String note) {
    return 'La fréquence du $note, pour l’accordeur et l’harmonie.';
  }

  @override
  String frequencyHz(String frequency) {
    return '$frequency Hz';
  }

  @override
  String stopSound(String name) {
    return 'Arrêter $name';
  }

  @override
  String playSound(String name) {
    return 'Jouer $name';
  }

  @override
  String get harmonyHint => 'Touchez pour lancer';

  @override
  String get playerHint => 'Touchez pour lancer';

  @override
  String get playerOpenHint => 'Touchez pour ouvrir';

  @override
  String get chordLabel => 'Accord';

  @override
  String get noteAlone => 'Note seule';

  @override
  String get chordMajor => 'Majeur';

  @override
  String get chordMinor => 'Mineur (−)';

  @override
  String get chordDominant => 'Septième de dominante (7)';

  @override
  String get chordDominantFlat9 => 'Dominante ♭9 (7♭9)';

  @override
  String get chordMajor7 => 'Septième majeure (Δ7)';

  @override
  String get chordMinor7 => 'Mineur septième (−7)';

  @override
  String get chordHalfDiminished => 'Demi-diminué (ø)';

  @override
  String get chordDiminished => 'Diminué (°)';

  @override
  String get chordSus4 => 'Quarte suspendue (sus4)';

  @override
  String harmonyChordHalfDiminished(String note) {
    return '$note demi-diminué';
  }

  @override
  String progressionInKey(String name, String key) {
    return '$name en $key';
  }

  @override
  String harmonyChordMajor(String note) {
    return '$note majeur';
  }

  @override
  String harmonyChordMinor(String note) {
    return '$note mineur';
  }

  @override
  String harmonyChordSeventh(String note) {
    return '${note}7';
  }

  @override
  String chordSpokenSeventh(String note) {
    return '$note septième';
  }

  @override
  String chordSpokenFlat9(String note) {
    return '$note septième, neuvième bémol';
  }

  @override
  String chordSpokenMajor7(String note) {
    return '$note septième majeure';
  }

  @override
  String chordSpokenMinor7(String note) {
    return '$note mineur septième';
  }

  @override
  String chordSpokenSus4(String note) {
    return '$note quarte suspendue';
  }

  @override
  String get audioUnavailable => 'Le son n’a pas pu démarrer sur cet appareil.';

  @override
  String get audioHeld =>
      'Le navigateur ne donne pas de son à Low End. Touchez à nouveau ; si rien ne change, fermez l’app et rouvrez-la.';

  @override
  String get audioDownloadFailed =>
      'Les sons n’ont pas pu être téléchargés. Vérifiez la connexion et touchez à nouveau.';

  @override
  String get soundsPreparing => 'Préparation des sons…';

  @override
  String get soundsDownloadingSlowly =>
      'Téléchargement des sons : la connexion est lente. Patientez.';

  @override
  String get startListening => 'Écouter';

  @override
  String get stopListening => 'Pause';

  @override
  String get tunerWillPause => 'Écouter met en pause ce qui joue';

  @override
  String get tunerIdleHint => 'Accordeur en pause : touchez Écouter';

  @override
  String tuningForkLabel(String note, String hz) {
    return 'Jouer le $note, $hz Hz';
  }

  @override
  String get playAString => 'Jouez une note';

  @override
  String get micPermissionDenied =>
      'Low End a besoin du micro pour entendre votre instrument. Si vous avez refusé, autorisez-le dans les paramètres du téléphone, sous Applications › Low End › Autorisations.';

  @override
  String get micPermissionDeniedWeb =>
      'Low End a besoin du micro pour entendre votre instrument. Si vous avez refusé, autorisez-le pour cette page dans les paramètres du navigateur, puis touchez à nouveau Écouter.';

  @override
  String get micUnavailable => 'Le micro n’a pas pu démarrer sur cet appareil.';

  @override
  String get micMissing =>
      'Aucun micro n’a été trouvé. Branchez-en un, puis réessayez.';

  @override
  String get micBusy =>
      'Le micro est utilisé par une autre application ou une autre page. Fermez-la, puis réessayez.';

  @override
  String get micRetry => 'Réessayer';

  @override
  String get micDeniedShort => 'Micro non autorisé';

  @override
  String get micFailedShort => 'Micro indisponible';

  @override
  String get micWhy => 'Pourquoi ?';

  @override
  String get inTune => 'Juste';

  @override
  String get flat => 'Trop bas';

  @override
  String get sharp => 'Trop haut';

  @override
  String centsValue(String cents) {
    return '$cents cents';
  }

  @override
  String get settingsTitle => 'Paramètres';

  @override
  String get settingsGeneral => 'Général';

  @override
  String get languageLabel => 'Langue';

  @override
  String get languageSystem => 'Langue du système';

  @override
  String get languageSystemShort => 'Système';

  @override
  String get noteNamesLabel => 'Noms des notes';

  @override
  String get noteNamesAuto => 'Selon la langue';

  @override
  String get noteNamesAutoShort => 'Automatique';

  @override
  String get noteNamesSolfege => 'Do Ré Mi';

  @override
  String get noteNamesLetters => 'C D E';

  @override
  String get noteNamesGerman => 'C D E … H';

  @override
  String get circleLayoutLabel => 'Cercle de l’harmonie';

  @override
  String get circleLayoutFifths => 'Cercle des quintes';

  @override
  String get circleLayoutFifthsShort => 'Quintes';

  @override
  String get circleLayoutChromatic => 'Par demi-tons (Do, Do♯, Ré…)';

  @override
  String get circleLayoutChromaticShort => 'Demi-tons';

  @override
  String get aboutTooltip => 'À propos';

  @override
  String get aboutLegalese =>
      'Logiciel libre et open source, publié sous licence MIT.';

  @override
  String get aboutDescription =>
      'Métronome, harmonie, accordeur et lecteur de pistes pour musiciens. Une app créée par un contrebassiste amateur en pensant aux amis de l’orchestre, et utile à tous. Low End fonctionne hors ligne. L’accordeur analyse le son sur votre appareil. Dans Écoute, vous pouvez enregistrer, sauvegarder et partager votre audio.';

  @override
  String get aboutPiano =>
      'Sons du piano : Salamander Grand Piano d’Alexander Holm (domaine public).';

  @override
  String get aboutBass =>
      'Sons de la contrebasse : Meatbass de Karoryfer Lecolds, jouée par Drogomir Smolken (CC0, domaine public).';

  @override
  String get aboutViolin =>
      'Son du violon (le La de l\'accordeur) : Musical Instrument Samples, Electronic Music Studios de l\'University of Iowa (utilisation libre, sans restriction).';

  @override
  String styleButton(String style) {
    return 'Style : $style';
  }

  @override
  String get styleHeld => 'Accord à chaque mesure';

  @override
  String get styleBeat => 'Accord à chaque temps';

  @override
  String get styleArpeggio => 'Arpège';

  @override
  String get styleWalking => 'Walking bass';

  @override
  String styleTempo(String tempo, String signature) {
    return 'Suit le métronome : $tempo, $signature';
  }

  @override
  String get beatUnitQuarter => 'noire';

  @override
  String get beatUnitDottedQuarter => 'noire pointée';

  @override
  String get beatUnitEighth => 'croche';

  @override
  String get pausedInterrupted => 'En pause : le son a été interrompu';

  @override
  String get resume => 'Reprendre';

  @override
  String get openSettings => 'Ouvrir les paramètres';

  @override
  String get keepScreenOnTitle => 'Garder l’écran allumé';

  @override
  String get keepScreenOnSubtitle =>
      'Pendant la lecture ou l’écoute de l’accordeur';

  @override
  String get setTempo => 'Saisir le tempo';

  @override
  String get continuousToneTitle => 'Son tenu';

  @override
  String get continuousToneSubtitle =>
      'Un son continu au lieu du piano rejoué sans cesse.';

  @override
  String get octaveNumberingLabel => 'Numéros des octaves';

  @override
  String get octaveNumberingHint =>
      'Seul le numéro après le nom de la note change : la note est la même.';

  @override
  String get octaveScientific => 'Scientifique (par défaut)';

  @override
  String get octaveScientificShort => 'Scientifique';

  @override
  String get octaveItalian => 'Franco-belge';

  @override
  String octaveExamples(String a4, String e1) {
    return '$a4 = 440 Hz, la corde la plus grave de la basse est $e1';
  }

  @override
  String get tuningChromatic => 'Chromatique';

  @override
  String get tuningInstrument => 'Instrument';

  @override
  String get tempoLabel => 'Tempo';

  @override
  String get voicingLabel => 'Mode';

  @override
  String get voicingChordHint =>
      'Une note ou un accord, jusqu’à ce que vous l’arrêtiez';

  @override
  String get voicingProgressionHint =>
      'Des accords à la suite, en rythme avec le métronome';

  @override
  String get tuningChromaticHint =>
      'N’importe quelle note, sans choisir de corde';

  @override
  String get tuningGuitar => 'Guitare';

  @override
  String get tuningViolin => 'Violon';

  @override
  String get tuningViola => 'Alto';

  @override
  String get tuningCello => 'Violoncelle';

  @override
  String get tuningUkulele => 'Ukulélé';

  @override
  String get tuningBass => 'Basse';

  @override
  String tunerString(String number) {
    return 'Corde $number';
  }

  @override
  String tunerHeard(String note) {
    return 'Entendu : $note';
  }

  @override
  String get swipeHint =>
      'Glissez vers le haut ou le bas sur le cercle ou les onglets pour changer de section.';

  @override
  String get gesturesLockedTitle => 'Verrouiller les gestes';

  @override
  String get gesturesLockedSubtitle =>
      'Pour les répétitions : pas de glissement entre les sections';

  @override
  String get inTuneZoneTitle => 'Tolérance de justesse';

  @override
  String get inTuneZoneSubtitle =>
      'De combien une note peut s’écarter, en cents (centièmes de demi-ton), tout en restant juste';

  @override
  String get guideTitle => 'Gestes et astuces';

  @override
  String get guideRing =>
      'Chaque section démarre et s’arrête quand vous touchez le centre de son cercle.';

  @override
  String get guideTempo =>
      'Faites glisser l’échelle du tempo sous le cercle, ou maintenez − ou + : le tempo défile, de plus en plus vite.';

  @override
  String get guideSwipe =>
      'Glissez à gauche et à droite pour changer de section.';

  @override
  String get guideVolume =>
      'Le volume est celui du téléphone : utilisez ses touches.';

  @override
  String get guideDone => 'Compris';

  @override
  String get welcomeTitle => 'Que voulez-vous faire ?';

  @override
  String get welcomeMetronome => 'Garder le tempo, avec temps et subdivisions';

  @override
  String get welcomeHarmony => 'Jouer avec un piano : accords et progressions';

  @override
  String get welcomePlayer =>
      'Travailler un morceau : ralentir, boucler un passage, vous enregistrer';

  @override
  String get welcomeTuner => 'Accorder votre instrument';

  @override
  String writeAs(String note) {
    return 'Écrire $note';
  }

  @override
  String get progressionBluesShort => 'Blues';

  @override
  String barOfBars(int bar, int count) {
    return 'Mesure $bar sur $count';
  }

  @override
  String get chordRowStart => 'On commence ici';

  @override
  String get chordRowEarlier => 'Mesures précédentes';

  @override
  String get chordRowAll => 'Afficher toutes les mesures';

  @override
  String get chordRowOne => 'Afficher une ligne';

  @override
  String get chordRowLater => 'Mesures suivantes';

  @override
  String get chordRowThen => 'puis';

  @override
  String keyLine(String progression, String key) {
    return '$progression en $key';
  }

  @override
  String keySheetTitle(String key) {
    return 'Tonalité : $key';
  }

  @override
  String get degreeName1 => 'Tonique';

  @override
  String get degreeName2 => 'Sus-tonique';

  @override
  String get degreeName3 => 'Médiante';

  @override
  String get degreeName4 => 'Sous-dominante';

  @override
  String get degreeName5 => 'Dominante';

  @override
  String get degreeName6 => 'Sus-dominante';

  @override
  String get degreeName7 => 'Sensible';

  @override
  String get degreeName7Minor => 'Sous-tonique';

  @override
  String degreeRaised(String degree) {
    return '$degree haussée d’un demi-ton';
  }

  @override
  String degreeLowered(String degree) {
    return '$degree abaissée d’un demi-ton';
  }

  @override
  String get tonic => 'Tonique';

  @override
  String get legendTitle => 'Légende';

  @override
  String get legendButton => 'Légende et degrés';

  @override
  String get legendRoot => 'Note qui sonne (la fondamentale)';

  @override
  String get legendChord => 'Autres notes de l’accord qui sonne';

  @override
  String get legendDegrees => 'Notes de la tonalité';

  @override
  String get legendTonic =>
      'Le petit point bronze marque la tonique, la note de base de la tonalité.';

  @override
  String get legendOutOfKey => 'Les autres notes, estompées';

  @override
  String get legendIntervals =>
      'En mode Accord, au centre, chaque note de l’accord a son rôle en dessous : 1 la fondamentale, 3 la tierce, 5 la quinte, ♭7 la septième mineure.';

  @override
  String get legendTab =>
      'Deux notes s’écrivent avec un dièse ou un bémol : sous elles, une seconde carte dépasse du cercle. Touchez-la pour la mettre devant et écrire la note autrement ; elle ne joue rien.';

  @override
  String get legendBars =>
      'Sous le cercle, les accords de la progression quatre mesures à la fois, comme sur une grille, chacun avec son chiffre romain (en minuscules si l\'accord est mineur) : celui en ivoire est la mesure qui sonne. Touchez une mesure pour choisir où la progression commence (pendant qu\'elle joue, elle y va à la barre de mesure suivante) : cette mesure a un contour ivoire. Le centre du cercle la lance et l\'arrête ; les flèches montrent les autres.';

  @override
  String get songsTitle => 'Morceaux';

  @override
  String get songsHint =>
      'Choisissez un morceau. Pour le modifier, touchez le crayon à côté de la progression.';

  @override
  String get songsExamples => 'Exemples';

  @override
  String get songsMine => 'Mes morceaux';

  @override
  String get songsMineEmpty =>
      'Vous trouvez ici les morceaux que vous sauvegardez.\n\nPour partir d’un exemple, choisissez-le et touchez le crayon : l’original reste tel quel.';

  @override
  String get songNew => 'Nouveau morceau';

  @override
  String get songImport => 'Importer';

  @override
  String get songImportPicture => 'D’une image avec un code QR';

  @override
  String get songImportLink => 'Depuis un lien';

  @override
  String get songPasteNothing =>
      'Aucun morceau à coller. Copiez d’abord le message avec le lien du morceau.';

  @override
  String get songLinkTitle => 'Importer depuis un lien';

  @override
  String get songLinkField => 'Lien du morceau';

  @override
  String get songLinkNone => 'Il n’y a pas de lien de morceau ici.';

  @override
  String get songLinkOpen => 'Ouvrir';

  @override
  String get songPictureNothing =>
      'Aucun morceau dans cette image. Vérifiez que le code QR est entier.';

  @override
  String get songUnreadable =>
      'Ce morceau est illisible. Il faut peut-être une version plus récente de Low End.';

  @override
  String songAlreadyMine(String title) {
    return '« $title » est déjà dans vos morceaux';
  }

  @override
  String get songCloseFirst =>
      'Sauvegardez ou fermez le morceau en cours, puis ouvrez le nouveau';

  @override
  String get songEdit => 'Modifier le morceau';

  @override
  String get songFromThis => 'Nouveau morceau à partir de celui-ci';

  @override
  String get songReceived => 'Morceau reçu';

  @override
  String get songReceivedHint =>
      'Il ne reste dans vos morceaux que si vous le sauvegardez';

  @override
  String get songName => 'Nom';

  @override
  String get songArtistAdd => 'Ajouter l’artiste';

  @override
  String get songArtistOpen => 'Artiste';

  @override
  String get songArtist => 'Artiste (facultatif)';

  @override
  String songNumbered(String number) {
    return 'Morceau $number';
  }

  @override
  String songCopyOf(String title) {
    return 'Copie de $title : l’original reste tel quel';
  }

  @override
  String get songBars => 'Mesures';

  @override
  String songBarsCount(String count) {
    return '$count mesures';
  }

  @override
  String get songMeter => 'Mesure';

  @override
  String get songKey => 'Tonalité';

  @override
  String get songKeyQuestion => 'Dans quelle tonalité ?';

  @override
  String get songKeyMajor => 'Majeur';

  @override
  String get songKeyMinor => 'Mineur';

  @override
  String get songChordsStay => 'Les accords déjà choisis ne changent pas';

  @override
  String songBar(String bar) {
    return 'Mesure $bar';
  }

  @override
  String songBarFirst(String bar) {
    return 'Mesure $bar, premier accord';
  }

  @override
  String songBarSecond(String bar) {
    return 'Mesure $bar, second accord';
  }

  @override
  String get songBarDone => 'Terminé';

  @override
  String get songChordType => 'Type';

  @override
  String get songTwoChords => 'Deux accords';

  @override
  String get songStyle => 'Style';

  @override
  String get songStop => 'Arrêter';

  @override
  String get songMore => 'Plus';

  @override
  String get songDuplicate => 'Dupliquer';

  @override
  String songDeleteQuestion(String title) {
    return 'Supprimer « $title » ?';
  }

  @override
  String get songLeaveQuestion => 'Quitter sans sauvegarder ?';

  @override
  String get songLeave => 'Quitter';

  @override
  String get songKeepEditing => 'Continuer à modifier';

  @override
  String songSavedAs(String values) {
    return 'Dans le morceau sauvegardé : $values';
  }

  @override
  String get songPutBack => 'Rétablir';

  @override
  String get songRestoreChords => 'Rétablir les accords';

  @override
  String get songRestoreQuestion => 'Revenir aux accords de départ ?';

  @override
  String get songRestore => 'Rétablir';

  @override
  String get songOpen => 'Le morceau ouvert';

  @override
  String songShareOne(String title) {
    return 'Partager $title';
  }

  @override
  String songMoreOne(String title) {
    return 'Plus d\'actions pour $title';
  }

  @override
  String get songShareTitle => 'Partager le morceau';

  @override
  String get songQrHint =>
      'Visez-le avec l’appareil photo d’un autre téléphone pour ouvrir le morceau';

  @override
  String songQrOf(String title) {
    return 'Code QR de $title';
  }

  @override
  String get songSend => 'Envoyer';

  @override
  String get songCopied => 'Morceau copié : collez-le dans un message';

  @override
  String songSaved(String title) {
    return '« $title » sauvegardé dans vos morceaux';
  }

  @override
  String songDeleted(String title) {
    return '« $title » supprimé';
  }

  @override
  String get songTrackWaits =>
      'La piste est ouverte : sauvegardez ou fermez le morceau pour l’écouter';

  @override
  String get tunerHeld => 'Dernière note gardée';

  @override
  String get aboutSoundsTitle => 'Sons';

  @override
  String get aboutCodeTitle => 'Code et licences';

  @override
  String get aboutSourceRow => 'Code source';

  @override
  String get aboutVersionLicences => 'Version et licences';

  @override
  String get supportText =>
      'Elle est gratuite et sans publicité : la faire connaître est la façon la plus simple de l’aider.';

  @override
  String get rateButton => 'Noter';

  @override
  String get rateButtonHint => 'Ouvre Google Play';

  @override
  String get shareButton => 'Partager';

  @override
  String shareAppMessage(String playUrl, String webUrl) {
    return 'Je te recommande Low End : métronome, harmonie, accordeur et lecteur de pistes, gratuit et sans publicité.\n\nAndroid : $playUrl\niPhone et iPad : $webUrl';
  }

  @override
  String get linkCopied => 'Lien copié';

  @override
  String get subdivisionQuarters => 'Noires';

  @override
  String get subdivisionEighths => 'Croches';

  @override
  String get subdivisionSwungEighths => 'Croches swing';

  @override
  String get subdivisionTriplets => 'Triolets';

  @override
  String get subdivisionSixteenths => 'Doubles croches';

  @override
  String get subdivisionSwungSixteenths => 'Doubles croches swing';

  @override
  String get backbeatTitle => 'Clic sur 2 et 4';

  @override
  String get backbeatSubtitle =>
      'Les temps 1 et 3 se taisent, comme la charleston dans le jazz. En 2/4 et 4/4.';

  @override
  String get backbeatShort => '2 et 4';

  @override
  String get transpositionTitle => 'Instrument transpositeur';

  @override
  String get transpositionSubtitle =>
      'Pour les instruments en Si♭, Mi♭ et Fa, l’accordeur chromatique indique la note écrite';

  @override
  String get transpositionConcert => 'Son réel';

  @override
  String transpositionKey(String key) {
    return 'en $key';
  }

  @override
  String get playerTab => 'Écoute';

  @override
  String get playerTrack => 'Piste';

  @override
  String get playerChoose => 'Choisir une piste';

  @override
  String get playerPlay => 'Lire';

  @override
  String get playerPause => 'Pause';

  @override
  String playerTimeOf(String position, String duration) {
    return '$position sur $duration';
  }

  @override
  String get playerUnreadable => 'Ce fichier ne peut pas être ouvert.';

  @override
  String get playerMissing => 'Le fichier n’est plus disponible.';

  @override
  String get playerSpeed => 'Vitesse';

  @override
  String get playerCaptureStart => 'Fixer le début';

  @override
  String get playerCaptureEnd => 'Fixer la fin';

  @override
  String get playerLoopActive => 'Boucle active';

  @override
  String get playerResumeLoop => 'Réactiver';

  @override
  String get playerNewPassage => 'Effacer A et B';

  @override
  String get playerMarkStart => 'Fixer le début ici';

  @override
  String get playerMarkEnd => 'Fixer la fin ici';

  @override
  String playerStartAt(String time) {
    return 'Début $time';
  }

  @override
  String playerEndAt(String time) {
    return 'Fin $time';
  }

  @override
  String get guidePlayerLoop =>
      'Dans Écoute, touchez Fixer le début puis Fixer la fin en écoutant. Faites glisser A et B le long du cercle pour les déplacer ; sur la forme d’onde en dessous pour affiner.';

  @override
  String get installButton => 'Installer l\'app';

  @override
  String get installHomeScreenSteps =>
      '1. Touchez Partager (sur iOS 26, dans le menu •••).\n2. Choisissez Sur l\'écran d\'accueil (si vous ne le voyez pas, faites défiler ou touchez Afficher plus).\n3. Touchez Ajouter. Low End s\'ouvre depuis son icône, en plein écran, comme une app.';

  @override
  String get installDockSteps =>
      '1. Dans la barre des menus, choisissez Fichier › Ajouter au Dock.\n2. Cliquez sur Ajouter. Low End s\'ouvre depuis le Dock dans sa propre fenêtre, comme une app.';

  @override
  String get installBrowserMenuSteps =>
      '1. Ouvrez le menu ⋮ du navigateur.\n2. Choisissez Installer, ou Ajouter à l\'écran d\'accueil.\nLow End s\'ouvre depuis son icône, comme une app.';

  @override
  String get installSeparateNote =>
      'L\'app installée garde ses propres réglages : la langue et le La reviennent aux valeurs de départ, et elle redemande le micro.';

  @override
  String get progressionJazzBlues => 'Blues jazz';

  @override
  String get progressionMinorCircleOfFifths => 'Cycle des quintes mineur';

  @override
  String get progressionPachelbel => 'Canon de Pachelbel';

  @override
  String get progressionCanonNote => 'Du baroque à la pop d’aujourd’hui';

  @override
  String get progressionFifties => 'Progression années 50';

  @override
  String get progressionAndalusian => 'Cadence andalouse';

  @override
  String get progressionMixolydian => 'Mixolydien';

  @override
  String progressionNumeralsLike(String numerals, String song) {
    return '$numerals, comme dans $song';
  }

  @override
  String progressionNumeralsLikeEnding(String numerals, String song) {
    return '$numerals, comme à la fin de $song';
  }

  @override
  String get songsSafariNote =>
      'Safari peut effacer ces morceaux si vous n\'ouvrez pas Low End pendant 7 jours. L\'app installée les conserve.';

  @override
  String get installSongsNote =>
      'Vos morceaux ne suivent pas tout seuls. Copiez-les ici puis, dans l\'app installée, ouvrez Harmonie, Morceaux, Mes morceaux, Importer, Depuis un lien, et collez-les.';

  @override
  String get installSongsCopy => 'Copier mes morceaux';

  @override
  String get installSongsCopied => 'Copiés';

  @override
  String songsFound(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count morceaux trouvés',
      one: '1 morceau trouvé',
    );
    return '$_temp0';
  }

  @override
  String songsAdded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count morceaux ajoutés aux vôtres',
      one: '1 morceau ajouté aux vôtres',
      zero: 'Ces morceaux sont déjà parmi les vôtres',
    );
    return '$_temp0';
  }
}
