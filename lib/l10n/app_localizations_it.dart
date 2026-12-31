// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Italian (`it`).
class AppLocalizationsIt extends AppLocalizations {
  AppLocalizationsIt([String locale = 'it']) : super(locale);

  @override
  String get takeDiscard => 'Rimuovi';

  @override
  String get takeRecord => 'Registra';

  @override
  String get takeStop => 'Stop';

  @override
  String get takeRecording => 'Registrazione';

  @override
  String get takeTemporary => 'Temporanea';

  @override
  String get takeSave => 'Salva';

  @override
  String get takeShare => 'Condividi';

  @override
  String get takeDeleteQuestion => 'Eliminare la registrazione?';

  @override
  String get takeDelete => 'Elimina';

  @override
  String get takeError => 'Operazione audio non riuscita. Riprova.';

  @override
  String get takeMicDenied =>
      'REC ha bisogno del microfono. Consentilo nelle impostazioni del telefono in App › Low End › Autorizzazioni, poi tocca di nuovo REC.';

  @override
  String get takeMicDeniedWeb =>
      'REC ha bisogno del microfono. Consentilo a questa pagina nelle impostazioni del browser, poi tocca di nuovo REC.';

  @override
  String get takeShareUnavailable =>
      'Questo browser non può condividere file audio. Usa Salva, poi allega il file su WhatsApp.';

  @override
  String get takeSaved => 'Salvata';

  @override
  String get takeStarting => 'Microfono in attivazione…';

  @override
  String takeFileName(int number, String date) {
    return 'Take${number}_$date';
  }

  @override
  String get takeNameLabel => 'Nome del file';

  @override
  String get appTitle => 'Low End';

  @override
  String get tunerTab => 'Accordatore';

  @override
  String get metronomeTab => 'Metronomo';

  @override
  String get harmonyTab => 'Armonia';

  @override
  String get metronomeStart => 'Avvia il metronomo';

  @override
  String get metronomeStop => 'Ferma il metronomo';

  @override
  String get metronomeHint => 'Tocca per avviare';

  @override
  String get tempoScale => 'Scala del tempo';

  @override
  String get tempoScaleHint =>
      'Trascina a sinistra per aumentare il tempo, a destra per diminuirlo';

  @override
  String bpmValue(String bpm) {
    return '$bpm BPM';
  }

  @override
  String get timeSignature => 'Misura';

  @override
  String get backgroundPlaying => 'In riproduzione in background';

  @override
  String get sectionPlaying => 'In riproduzione';

  @override
  String get slower => 'Più lento';

  @override
  String get faster => 'Più veloce';

  @override
  String get tapTempo => 'TAP, batti il tempo';

  @override
  String get harmonyStop => 'Ferma l\'armonia';

  @override
  String get subdivisionLabel => 'Suddivisione';

  @override
  String get progressionLabel => 'Progressione';

  @override
  String get progressionMinorTwoFiveOne => 'ii–V–i minore';

  @override
  String get progressionBlues => 'Blues di 12 battute';

  @override
  String get progressionCircleOfFifths => 'Ciclo delle quinte';

  @override
  String get progressionMinorBlues => 'Blues minore';

  @override
  String progressionLike(String song) {
    return 'Come $song';
  }

  @override
  String progressionRhythmLike(String song) {
    return 'La sezione A di $song, due accordi a battuta';
  }

  @override
  String get progressionSectionPopRock => 'Pop e rock';

  @override
  String get progressionSectionBlues => 'Blues';

  @override
  String get progressionSectionJazz => 'Jazz';

  @override
  String get thanksTitle => 'Ringraziamenti';

  @override
  String get thanksInstagram => 'Seguili su Instagram';

  @override
  String get thanksText =>
      'Grazie alla Power Flower Orchestra di Fossano, che ha ispirato e provato quest\'app.';

  @override
  String harmonyChordDiminished(String note) {
    return '$note diminuito';
  }

  @override
  String get referencePitch => 'Diapason';

  @override
  String get lowerPitch => 'Abbassa il La di riferimento';

  @override
  String get higherPitch => 'Alza il La di riferimento';

  @override
  String get pitchBaroque => 'Barocco';

  @override
  String get pitchVerdi => 'Verdi';

  @override
  String get pitchConcert => 'Diapason standard';

  @override
  String get pitchOrchestras => 'Orchestre';

  @override
  String referencePitchHint(String note) {
    return 'La frequenza di $note, per l\'accordatore e l\'armonia.';
  }

  @override
  String frequencyHz(String frequency) {
    return '$frequency Hz';
  }

  @override
  String stopSound(String name) {
    return 'Ferma $name';
  }

  @override
  String playSound(String name) {
    return 'Suona $name';
  }

  @override
  String get harmonyHint => 'Tocca per avviare';

  @override
  String get playerHint => 'Tocca per avviare';

  @override
  String get playerOpenHint => 'Tocca per aprire';

  @override
  String get chordLabel => 'Accordo';

  @override
  String get noteAlone => 'Solo la nota';

  @override
  String get chordMajor => 'Maggiore';

  @override
  String get chordMinor => 'Minore (−)';

  @override
  String get chordDominant => 'Settima di dominante (7)';

  @override
  String get chordDominantFlat9 => 'Dominante ♭9 (7♭9)';

  @override
  String get chordMajor7 => 'Settima maggiore (Δ7)';

  @override
  String get chordMinor7 => 'Minore settima (−7)';

  @override
  String get chordHalfDiminished => 'Semidiminuito (ø)';

  @override
  String get chordDiminished => 'Diminuito (°)';

  @override
  String get chordSus4 => 'Quarta sospesa (sus4)';

  @override
  String harmonyChordHalfDiminished(String note) {
    return '$note semidiminuito';
  }

  @override
  String progressionInKey(String name, String key) {
    return '$name in $key';
  }

  @override
  String harmonyChordMajor(String note) {
    return '$note maggiore';
  }

  @override
  String harmonyChordMinor(String note) {
    return '$note minore';
  }

  @override
  String harmonyChordSeventh(String note) {
    return '${note}7';
  }

  @override
  String chordSpokenSeventh(String note) {
    return '$note settima';
  }

  @override
  String chordSpokenFlat9(String note) {
    return '$note settima, nona bemolle';
  }

  @override
  String chordSpokenMajor7(String note) {
    return '$note settima maggiore';
  }

  @override
  String chordSpokenMinor7(String note) {
    return '$note minore settima';
  }

  @override
  String chordSpokenSus4(String note) {
    return '$note quarta sospesa';
  }

  @override
  String get audioUnavailable =>
      'Non è stato possibile avviare l\'audio su questo dispositivo.';

  @override
  String get audioHeld =>
      'Il browser non dà il suono a Low End. Tocca di nuovo; se non cambia nulla, chiudi l\'app e riaprila.';

  @override
  String get audioDownloadFailed =>
      'Download dei suoni non riuscito: controlla la connessione e tocca di nuovo.';

  @override
  String get soundsPreparing => 'Preparo i suoni…';

  @override
  String get soundsDownloadingSlowly =>
      'Sto scaricando i suoni: la connessione è lenta. Attendi.';

  @override
  String get startListening => 'Ascolta';

  @override
  String get stopListening => 'Pausa';

  @override
  String get tunerWillPause => 'Ascoltare mette in pausa ciò che suona';

  @override
  String get tunerIdleHint => 'Accordatore in pausa: tocca Ascolta';

  @override
  String tuningForkLabel(String note, String hz) {
    return 'Suona il $note, $hz Hz';
  }

  @override
  String get playAString => 'Suona una nota';

  @override
  String get micPermissionDenied =>
      'Low End ha bisogno del microfono per sentire il tuo strumento. Se hai risposto di no, consentilo nelle impostazioni del telefono in App › Low End › Autorizzazioni.';

  @override
  String get micPermissionDeniedWeb =>
      'Low End ha bisogno del microfono per sentire il tuo strumento. Se hai risposto di no, consentilo a questa pagina nelle impostazioni del browser, poi tocca di nuovo Ascolta.';

  @override
  String get micUnavailable =>
      'Non è stato possibile avviare il microfono su questo dispositivo.';

  @override
  String get micMissing =>
      'Non è stato trovato nessun microfono. Collegane uno, poi riprova.';

  @override
  String get micBusy =>
      'Il microfono è occupato da un’altra app o da un’altra pagina. Chiudila, poi riprova.';

  @override
  String get micRetry => 'Riprova';

  @override
  String get micDeniedShort => 'Microfono non consentito';

  @override
  String get micFailedShort => 'Microfono non disponibile';

  @override
  String get micWhy => 'Perché?';

  @override
  String get inTune => 'Intonato';

  @override
  String get flat => 'Calante';

  @override
  String get sharp => 'Crescente';

  @override
  String centsValue(String cents) {
    return '$cents cent';
  }

  @override
  String get settingsTitle => 'Impostazioni';

  @override
  String get settingsGeneral => 'Generale';

  @override
  String get languageLabel => 'Lingua';

  @override
  String get languageSystem => 'Lingua del sistema';

  @override
  String get languageSystemShort => 'Sistema';

  @override
  String get noteNamesLabel => 'Nomi delle note';

  @override
  String get noteNamesAuto => 'Come la lingua';

  @override
  String get noteNamesAutoShort => 'Automatico';

  @override
  String get noteNamesSolfege => 'Do Re Mi';

  @override
  String get noteNamesLetters => 'C D E';

  @override
  String get noteNamesGerman => 'C D E … H';

  @override
  String get circleLayoutLabel => 'Cerchio dell\'armonia';

  @override
  String get circleLayoutFifths => 'Cerchio delle quinte';

  @override
  String get circleLayoutFifthsShort => 'Quinte';

  @override
  String get circleLayoutChromatic => 'In semitoni (Do, Do♯, Re…)';

  @override
  String get circleLayoutChromaticShort => 'Semitoni';

  @override
  String get aboutTooltip => 'Informazioni';

  @override
  String get aboutLegalese =>
      'Software libero e open source, distribuito con licenza MIT.';

  @override
  String get aboutDescription =>
      'Metronomo, armonia, accordatore e lettore di tracce per musicisti. Un\'app realizzata da un contrabbassista amatoriale pensando agli amici dell\'orchestra, ma utile a tutti. Low End funziona offline. L\'accordatore analizza il suono sul dispositivo. In Ascolto puoi registrare, salvare e condividere il tuo audio.';

  @override
  String get aboutPiano =>
      'Suoni del pianoforte: Salamander Grand Piano di Alexander Holm (pubblico dominio).';

  @override
  String get aboutBass =>
      'Suoni del contrabbasso: Meatbass di Karoryfer Lecolds, suonato da Drogomir Smolken (CC0, pubblico dominio).';

  @override
  String get aboutViolin =>
      'Suono del violino (il La dell\'accordatore): Musical Instrument Samples, Electronic Music Studios della University of Iowa (uso libero, senza restrizioni).';

  @override
  String styleButton(String style) {
    return 'Stile: $style';
  }

  @override
  String get styleHeld => 'Accordo a ogni battuta';

  @override
  String get styleBeat => 'Accordo a ogni tempo';

  @override
  String get styleArpeggio => 'Arpeggio';

  @override
  String get styleWalking => 'Walking bass';

  @override
  String styleTempo(String tempo, String signature) {
    return 'Segue il metronomo: $tempo, $signature';
  }

  @override
  String get beatUnitQuarter => 'semiminima';

  @override
  String get beatUnitDottedQuarter => 'semiminima puntata';

  @override
  String get beatUnitEighth => 'croma';

  @override
  String get pausedInterrupted => 'In pausa: il suono è stato interrotto';

  @override
  String get resume => 'Riprendi';

  @override
  String get openSettings => 'Apri impostazioni';

  @override
  String get keepScreenOnTitle => 'Tieni lo schermo acceso';

  @override
  String get keepScreenOnSubtitle => 'Mentre suona o l\'accordatore ascolta';

  @override
  String get setTempo => 'Scrivi il tempo';

  @override
  String get continuousToneTitle => 'Suono continuo';

  @override
  String get continuousToneSubtitle =>
      'Un suono fisso al posto del pianoforte ribattuto.';

  @override
  String get octaveNumberingLabel => 'Numeri delle ottave';

  @override
  String get octaveNumberingHint =>
      'Cambia solo il numero dopo il nome della nota: la nota è la stessa.';

  @override
  String get octaveScientific => 'Scientifica (predefinita)';

  @override
  String get octaveScientificShort => 'Scientifica';

  @override
  String get octaveItalian => 'Italiana';

  @override
  String octaveExamples(String a4, String e1) {
    return '$a4 = 440 Hz, la corda più grave del basso è $e1';
  }

  @override
  String get tuningChromatic => 'Cromatico';

  @override
  String get tuningInstrument => 'Strumento';

  @override
  String get tempoLabel => 'Tempo';

  @override
  String get voicingLabel => 'Modalità';

  @override
  String get voicingChordHint => 'Una nota o un accordo, finché lo fermi';

  @override
  String get voicingProgressionHint =>
      'Accordi in sequenza, a tempo col metronomo';

  @override
  String get tuningChromaticHint => 'Qualsiasi nota, senza scegliere la corda';

  @override
  String get tuningGuitar => 'Chitarra';

  @override
  String get tuningViolin => 'Violino';

  @override
  String get tuningViola => 'Viola';

  @override
  String get tuningCello => 'Violoncello';

  @override
  String get tuningUkulele => 'Ukulele';

  @override
  String get tuningBass => 'Basso';

  @override
  String tunerString(String number) {
    return 'Corda $number';
  }

  @override
  String tunerHeard(String note) {
    return 'Sento $note';
  }

  @override
  String get swipeHint =>
      'Scorri in alto o in basso sul cerchio o sulle schede per cambiare sezione.';

  @override
  String get gesturesLockedTitle => 'Blocca i gesti';

  @override
  String get gesturesLockedSubtitle =>
      'Per le prove: niente scorrimenti tra le sezioni';

  @override
  String get inTuneZoneTitle => 'Tolleranza di intonazione';

  @override
  String get inTuneZoneSubtitle =>
      'Quanto può scostarsi una nota (in cent, centesimi di semitono) e risultare ancora intonata';

  @override
  String get guideTitle => 'Gesti e consigli';

  @override
  String get guideRing =>
      'Ogni sezione parte e si ferma quando tocchi il centro del suo cerchio.';

  @override
  String get guideTempo =>
      'Trascina la scala del tempo sotto il cerchio, oppure tieni premuto − o +: il tempo scorre, sempre più veloce.';

  @override
  String get guideSwipe => 'Scorri a destra e a sinistra per cambiare sezione.';

  @override
  String get guideVolume =>
      'Il volume è quello del telefono: usa i suoi tasti.';

  @override
  String get guideDone => 'Ho capito';

  @override
  String get welcomeTitle => 'Cosa vuoi fare?';

  @override
  String get welcomeMetronome => 'Tenere il tempo, con battiti e suddivisioni';

  @override
  String get welcomeHarmony =>
      'Suonare con un pianoforte: accordi e progressioni';

  @override
  String get welcomePlayer =>
      'Studiare un brano: rallentarlo, ripetere un passaggio, registrarsi';

  @override
  String get welcomeTuner => 'Accordare lo strumento';

  @override
  String writeAs(String note) {
    return 'Scrivi come $note';
  }

  @override
  String get progressionBluesShort => 'Blues';

  @override
  String barOfBars(int bar, int count) {
    return 'Battuta $bar di $count';
  }

  @override
  String get chordRowStart => 'Si parte da qui';

  @override
  String get chordRowEarlier => 'Battute precedenti';

  @override
  String get chordRowAll => 'Mostra tutte le battute';

  @override
  String get chordRowOne => 'Mostra una riga';

  @override
  String get chordRowLater => 'Battute successive';

  @override
  String get chordRowThen => 'poi';

  @override
  String keyLine(String progression, String key) {
    return '$progression in $key';
  }

  @override
  String keySheetTitle(String key) {
    return 'Tonalità: $key';
  }

  @override
  String get degreeName1 => 'Tonica';

  @override
  String get degreeName2 => 'Sopratonica';

  @override
  String get degreeName3 => 'Mediante';

  @override
  String get degreeName4 => 'Sottodominante';

  @override
  String get degreeName5 => 'Dominante';

  @override
  String get degreeName6 => 'Sopradominante';

  @override
  String get degreeName7 => 'Sensibile';

  @override
  String get degreeName7Minor => 'Sottotonica';

  @override
  String degreeRaised(String degree) {
    return '$degree alzata di un semitono';
  }

  @override
  String degreeLowered(String degree) {
    return '$degree abbassata di un semitono';
  }

  @override
  String get tonic => 'Tonica';

  @override
  String get legendTitle => 'Legenda';

  @override
  String get legendButton => 'Legenda e gradi';

  @override
  String get legendRoot => 'Nota che suona (la fondamentale)';

  @override
  String get legendChord => 'Altre note dell\'accordo che suona';

  @override
  String get legendDegrees => 'Note della tonalità';

  @override
  String get legendTonic =>
      'Il puntino bronzo segna la tonica, la nota di casa della tonalità.';

  @override
  String get legendOutOfKey => 'Le altre note, sbiadite';

  @override
  String get legendIntervals =>
      'Nel modo Accordo, al centro, sotto ogni nota dell\'accordo c\'è il suo ruolo: 1 la fondamentale, 3 la terza, 5 la quinta, ♭7 la settima minore.';

  @override
  String get legendTab =>
      'Due note si scrivono con il diesis o con il bemolle: sotto di loro spunta dal cerchio una seconda carta. Toccala per portarla davanti e scrivere la nota nell\'altro modo; non fa suonare niente.';

  @override
  String get legendBars =>
      'Sotto il cerchio, gli accordi della progressione a quattro battute per volta, come su uno spartito, ognuno con il suo numero romano (in minuscolo se l\'accordo è minore): quello in avorio è la battuta che suona. Tocca una battuta per scegliere da dove parte la progressione (mentre suona, ci va alla stanghetta successiva): quella battuta ha il bordo avorio. Il centro del cerchio avvia e ferma; le frecce mostrano le altre battute.';

  @override
  String get songsTitle => 'Brani';

  @override
  String get songsHint =>
      'Scegli un brano. Per cambiarlo, tocca la matita accanto alla progressione.';

  @override
  String get songsExamples => 'Esempi';

  @override
  String get songsMine => 'I miei';

  @override
  String get songsMineEmpty =>
      'Qui trovi i brani che salvi.\n\nPer partire da un esempio, sceglilo e tocca la matita: l\'originale resta com\'è.';

  @override
  String get songNew => 'Nuovo brano';

  @override
  String get songImport => 'Importa';

  @override
  String get songImportPicture => 'Da un’immagine con il QR';

  @override
  String get songImportLink => 'Da un link';

  @override
  String get songPasteNothing =>
      'Nessun brano da incollare. Copia prima il messaggio con il link del brano.';

  @override
  String get songLinkTitle => 'Importa da un link';

  @override
  String get songLinkField => 'Link del brano';

  @override
  String get songLinkNone => 'Qui non c\'è il link di un brano.';

  @override
  String get songLinkOpen => 'Apri';

  @override
  String get songPictureNothing =>
      'Nessun brano in questa immagine. Controlla che il QR ci sia tutto.';

  @override
  String get songUnreadable =>
      'Questo brano non si può leggere. Forse serve una versione più recente di Low End.';

  @override
  String songAlreadyMine(String title) {
    return '«$title» è già tra i tuoi brani';
  }

  @override
  String get songCloseFirst =>
      'Salva o chiudi il brano che stai modificando, poi apri quello nuovo';

  @override
  String get songEdit => 'Modifica brano';

  @override
  String get songFromThis => 'Nuovo brano da questo';

  @override
  String get songReceived => 'Brano ricevuto';

  @override
  String get songReceivedHint => 'Resta tra i tuoi brani solo se lo salvi';

  @override
  String get songName => 'Nome';

  @override
  String get songArtistAdd => 'Aggiungi l\'artista';

  @override
  String get songArtistOpen => 'Artista';

  @override
  String get songArtist => 'Artista (facoltativo)';

  @override
  String songNumbered(String number) {
    return 'Brano $number';
  }

  @override
  String songCopyOf(String title) {
    return 'Copia di $title: l\'originale resta com\'è';
  }

  @override
  String get songBars => 'Battute';

  @override
  String songBarsCount(String count) {
    return '$count battute';
  }

  @override
  String get songMeter => 'Misura';

  @override
  String get songKey => 'Tonalità';

  @override
  String get songKeyQuestion => 'In che tonalità è?';

  @override
  String get songKeyMajor => 'Maggiore';

  @override
  String get songKeyMinor => 'Minore';

  @override
  String get songChordsStay => 'Gli accordi già scelti restano quelli';

  @override
  String songBar(String bar) {
    return 'Battuta $bar';
  }

  @override
  String songBarFirst(String bar) {
    return 'Battuta $bar, primo accordo';
  }

  @override
  String songBarSecond(String bar) {
    return 'Battuta $bar, secondo accordo';
  }

  @override
  String get songBarDone => 'Fatto';

  @override
  String get songChordType => 'Tipo';

  @override
  String get songTwoChords => 'Due accordi';

  @override
  String get songStyle => 'Stile';

  @override
  String get songStop => 'Ferma';

  @override
  String get songMore => 'Altro';

  @override
  String get songDuplicate => 'Duplica';

  @override
  String songDeleteQuestion(String title) {
    return 'Eliminare «$title»?';
  }

  @override
  String get songLeaveQuestion => 'Uscire senza salvare?';

  @override
  String get songLeave => 'Esci';

  @override
  String get songKeepEditing => 'Continua a modificare';

  @override
  String songSavedAs(String values) {
    return 'Nel brano salvato: $values';
  }

  @override
  String get songPutBack => 'Ripristina';

  @override
  String get songRestoreChords => 'Ripristina gli accordi';

  @override
  String get songRestoreQuestion => 'Tornare agli accordi di partenza?';

  @override
  String get songRestore => 'Ripristina';

  @override
  String get songOpen => 'Il brano aperto';

  @override
  String songShareOne(String title) {
    return 'Condividi $title';
  }

  @override
  String songMoreOne(String title) {
    return 'Altre azioni per $title';
  }

  @override
  String get songShareTitle => 'Condividi il brano';

  @override
  String get songQrHint =>
      'Inquadralo con la fotocamera di un altro telefono per aprire il brano';

  @override
  String songQrOf(String title) {
    return 'QR di $title';
  }

  @override
  String get songSend => 'Invia';

  @override
  String get songCopied => 'Brano copiato: incollalo in un messaggio';

  @override
  String songSaved(String title) {
    return '«$title» salvato tra i tuoi brani';
  }

  @override
  String songDeleted(String title) {
    return '«$title» eliminato';
  }

  @override
  String get songTrackWaits =>
      'La traccia è aperta: salva o chiudi il brano per ascoltarla';

  @override
  String get tunerHeld => 'Ultima nota';

  @override
  String get aboutSoundsTitle => 'Suoni';

  @override
  String get aboutCodeTitle => 'Codice e licenze';

  @override
  String get aboutSourceRow => 'Codice sorgente';

  @override
  String get aboutVersionLicences => 'Versione e licenze';

  @override
  String get supportText =>
      'È gratis e senza pubblicità: farlo conoscere è il modo più semplice per aiutarlo.';

  @override
  String get rateButton => 'Recensisci';

  @override
  String get rateButtonHint => 'Apre Google Play';

  @override
  String get shareButton => 'Condividi';

  @override
  String shareAppMessage(String playUrl, String webUrl) {
    return 'Ti consiglio Low End: metronomo, armonia, accordatore e lettore di tracce, gratis e senza pubblicità.\n\nAndroid: $playUrl\niPhone e iPad: $webUrl';
  }

  @override
  String get linkCopied => 'Link copiato';

  @override
  String get subdivisionQuarters => 'Semiminime';

  @override
  String get subdivisionEighths => 'Crome';

  @override
  String get subdivisionSwungEighths => 'Crome swing';

  @override
  String get subdivisionTriplets => 'Terzine';

  @override
  String get subdivisionSixteenths => 'Semicrome';

  @override
  String get subdivisionSwungSixteenths => 'Semicrome swing';

  @override
  String get backbeatTitle => 'Click su 2 e 4';

  @override
  String get backbeatSubtitle =>
      'I tempi 1 e 3 tacciono, come il charleston nel jazz. In 2/4 e 4/4.';

  @override
  String get backbeatShort => '2 e 4';

  @override
  String get transpositionTitle => 'Strumento traspositore';

  @override
  String get transpositionSubtitle =>
      'Per gli strumenti in Si♭, Mi♭ e Fa, l\'accordatore cromatico mostra la nota scritta';

  @override
  String get transpositionConcert => 'Suono reale';

  @override
  String transpositionKey(String key) {
    return 'in $key';
  }

  @override
  String get playerTab => 'Ascolto';

  @override
  String get playerTrack => 'Traccia';

  @override
  String get playerChoose => 'Scegli una traccia';

  @override
  String get playerPlay => 'Riproduci';

  @override
  String get playerPause => 'Pausa';

  @override
  String playerTimeOf(String position, String duration) {
    return '$position di $duration';
  }

  @override
  String get playerUnreadable => 'Questo file non si può aprire.';

  @override
  String get playerMissing => 'Il file non è più disponibile.';

  @override
  String get playerSpeed => 'Velocità';

  @override
  String get playerCaptureStart => 'Segna inizio';

  @override
  String get playerCaptureEnd => 'Segna fine';

  @override
  String get playerLoopActive => 'Loop attivo';

  @override
  String get playerResumeLoop => 'Riattiva loop';

  @override
  String get playerNewPassage => 'Cancella A e B';

  @override
  String get playerMarkStart => 'Segna l\'inizio qui';

  @override
  String get playerMarkEnd => 'Segna la fine qui';

  @override
  String playerStartAt(String time) {
    return 'Inizio $time';
  }

  @override
  String playerEndAt(String time) {
    return 'Fine $time';
  }

  @override
  String get guidePlayerLoop =>
      'In Ascolto tocca Segna inizio e Segna fine mentre ascolti. Trascina A e B lungo il cerchio per spostarli; sulla forma d\'onda sotto per rifinire.';

  @override
  String get installButton => 'Installa l\'app';

  @override
  String get installHomeScreenSteps =>
      '1. Tocca Condividi (su iOS 26 è nel menu •••).\n2. Scegli Aggiungi alla schermata Home (se non la vedi, scorri o tocca Mostra altro).\n3. Tocca Aggiungi. Low End si apre dalla sua icona, a schermo intero, come un\'app.';

  @override
  String get installDockSteps =>
      '1. Nella barra dei menu scegli File › Aggiungi al Dock.\n2. Fai clic su Aggiungi. Low End si apre dal Dock in una finestra sua, come un\'app.';

  @override
  String get installBrowserMenuSteps =>
      '1. Apri il menu ⋮ del browser.\n2. Scegli Installa, oppure Aggiungi a schermata Home.\nLow End si apre dalla sua icona, come un\'app.';

  @override
  String get installSeparateNote =>
      'L\'app installata ha impostazioni sue: lingua e La ripartono da quelle iniziali, e chiede di nuovo il microfono.';

  @override
  String get progressionJazzBlues => 'Blues jazz';

  @override
  String get progressionMinorCircleOfFifths => 'Ciclo delle quinte minore';

  @override
  String get progressionPachelbel => 'Canone di Pachelbel';

  @override
  String get progressionCanonNote => 'Dal barocco al pop di oggi';

  @override
  String get progressionFifties => 'Giro di Do';

  @override
  String get progressionAndalusian => 'Cadenza andalusa';

  @override
  String get progressionMixolydian => 'Misolidio';

  @override
  String progressionNumeralsLike(String numerals, String song) {
    return '$numerals, come $song';
  }

  @override
  String progressionNumeralsLikeEnding(String numerals, String song) {
    return '$numerals, come il finale di $song';
  }

  @override
  String get songsSafariNote =>
      'Safari può cancellare questi brani se non apri Low End per 7 giorni. L\'app installata li conserva.';

  @override
  String get installSongsNote =>
      'I tuoi brani non passano da soli. Copiali qui, poi nell\'app installata apri Armonia, Brani, I miei, Importa, Da un link, e incollali.';

  @override
  String get installSongsCopy => 'Copia i miei brani';

  @override
  String get installSongsCopied => 'Copiati';

  @override
  String songsFound(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count brani trovati',
      one: '1 brano trovato',
    );
    return '$_temp0';
  }

  @override
  String songsAdded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count brani salvati tra i tuoi',
      one: '1 brano salvato tra i tuoi',
      zero: 'Questi brani sono già tra i tuoi',
    );
    return '$_temp0';
  }
}
