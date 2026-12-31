// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Spanish Castilian (`es`).
class AppLocalizationsEs extends AppLocalizations {
  AppLocalizationsEs([String locale = 'es']) : super(locale);

  @override
  String get takeDiscard => 'Quitar';

  @override
  String get takeRecord => 'Grabar';

  @override
  String get takeStop => 'Detener';

  @override
  String get takeRecording => 'Grabación';

  @override
  String get takeTemporary => 'Temporal';

  @override
  String get takeSave => 'Guardar';

  @override
  String get takeShare => 'Compartir';

  @override
  String get takeDeleteQuestion => '¿Eliminar la grabación?';

  @override
  String get takeDelete => 'Eliminar';

  @override
  String get takeError =>
      'La operación de audio ha fallado. Inténtalo de nuevo.';

  @override
  String get takeMicDenied =>
      'REC necesita el micrófono. Permítelo en los ajustes del teléfono, en Aplicaciones › Low End › Permisos, y toca REC de nuevo.';

  @override
  String get takeMicDeniedWeb =>
      'REC necesita el micrófono. Permítelo para esta página en los ajustes del navegador y toca REC de nuevo.';

  @override
  String get takeShareUnavailable =>
      'Este navegador no puede compartir archivos de audio. Guarda el archivo y adjúntalo en WhatsApp.';

  @override
  String get takeSaved => 'Guardada';

  @override
  String get takeStarting => 'Activando el micrófono…';

  @override
  String takeFileName(int number, String date) {
    return 'Toma${number}_$date';
  }

  @override
  String get takeNameLabel => 'Nombre del archivo';

  @override
  String get appTitle => 'Low End';

  @override
  String get tunerTab => 'Afinador';

  @override
  String get metronomeTab => 'Metrónomo';

  @override
  String get harmonyTab => 'Armonía';

  @override
  String get metronomeStart => 'Iniciar el metrónomo';

  @override
  String get metronomeStop => 'Detener el metrónomo';

  @override
  String get metronomeHint => 'Toca para empezar';

  @override
  String get tempoScale => 'Escala del tempo';

  @override
  String get tempoScaleHint =>
      'Arrastra a la izquierda para aumentar el tempo y a la derecha para reducirlo';

  @override
  String bpmValue(String bpm) {
    return '$bpm BPM';
  }

  @override
  String get timeSignature => 'Compás';

  @override
  String get backgroundPlaying => 'Sonando en segundo plano';

  @override
  String get sectionPlaying => 'Sonando';

  @override
  String get slower => 'Más lento';

  @override
  String get faster => 'Más rápido';

  @override
  String get tapTempo => 'TAP, marcar el tempo';

  @override
  String get harmonyStop => 'Detener la armonía';

  @override
  String get subdivisionLabel => 'Subdivisión';

  @override
  String get progressionLabel => 'Progresión';

  @override
  String get progressionMinorTwoFiveOne => 'ii–V–i menor';

  @override
  String get progressionBlues => 'Blues de 12 compases';

  @override
  String get progressionCircleOfFifths => 'Ciclo de quintas';

  @override
  String get progressionMinorBlues => 'Blues menor';

  @override
  String progressionLike(String song) {
    return 'Como en $song';
  }

  @override
  String progressionRhythmLike(String song) {
    return 'La sección A de $song, dos acordes por compás';
  }

  @override
  String get progressionSectionPopRock => 'Pop y rock';

  @override
  String get progressionSectionBlues => 'Blues';

  @override
  String get progressionSectionJazz => 'Jazz';

  @override
  String get thanksTitle => 'Agradecimientos';

  @override
  String get thanksInstagram => 'Síguelos en Instagram';

  @override
  String get thanksText =>
      'Gracias a la Power Flower Orchestra de Fossano, que inspiró esta app y la puso a prueba.';

  @override
  String harmonyChordDiminished(String note) {
    return '$note disminuido';
  }

  @override
  String get referencePitch => 'Diapasón';

  @override
  String get lowerPitch => 'Bajar el La de referencia';

  @override
  String get higherPitch => 'Subir el La de referencia';

  @override
  String get pitchBaroque => 'Barroco';

  @override
  String get pitchVerdi => 'Verdi';

  @override
  String get pitchConcert => 'Diapasón estándar';

  @override
  String get pitchOrchestras => 'Orquestas';

  @override
  String referencePitchHint(String note) {
    return 'La frecuencia de $note, para el afinador y la armonía.';
  }

  @override
  String frequencyHz(String frequency) {
    return '$frequency Hz';
  }

  @override
  String stopSound(String name) {
    return 'Detener $name';
  }

  @override
  String playSound(String name) {
    return 'Tocar $name';
  }

  @override
  String get harmonyHint => 'Toca para empezar';

  @override
  String get playerHint => 'Toca para empezar';

  @override
  String get playerOpenHint => 'Toca para abrir';

  @override
  String get chordLabel => 'Acorde';

  @override
  String get noteAlone => 'Solo la nota';

  @override
  String get chordMajor => 'Mayor';

  @override
  String get chordMinor => 'Menor (−)';

  @override
  String get chordDominant => 'Séptima de dominante (7)';

  @override
  String get chordDominantFlat9 => 'Dominante ♭9 (7♭9)';

  @override
  String get chordMajor7 => 'Séptima mayor (Δ7)';

  @override
  String get chordMinor7 => 'Menor séptima (−7)';

  @override
  String get chordHalfDiminished => 'Semidisminuido (ø)';

  @override
  String get chordDiminished => 'Disminuido (°)';

  @override
  String get chordSus4 => 'Cuarta suspendida (sus4)';

  @override
  String harmonyChordHalfDiminished(String note) {
    return '$note semidisminuido';
  }

  @override
  String progressionInKey(String name, String key) {
    return '$name en $key';
  }

  @override
  String harmonyChordMajor(String note) {
    return '$note mayor';
  }

  @override
  String harmonyChordMinor(String note) {
    return '$note menor';
  }

  @override
  String harmonyChordSeventh(String note) {
    return '${note}7';
  }

  @override
  String chordSpokenSeventh(String note) {
    return '$note séptima';
  }

  @override
  String chordSpokenFlat9(String note) {
    return '$note séptima, novena bemol';
  }

  @override
  String chordSpokenMajor7(String note) {
    return '$note séptima mayor';
  }

  @override
  String chordSpokenMinor7(String note) {
    return '$note menor séptima';
  }

  @override
  String chordSpokenSus4(String note) {
    return '$note cuarta suspendida';
  }

  @override
  String get audioUnavailable =>
      'No se pudo iniciar el sonido en este dispositivo.';

  @override
  String get audioHeld =>
      'El navegador no le da sonido a Low End. Toca de nuevo; si no cambia nada, cierra la app y vuelve a abrirla.';

  @override
  String get audioDownloadFailed =>
      'No se pudieron descargar los sonidos. Comprueba la conexión y toca de nuevo.';

  @override
  String get soundsPreparing => 'Preparando los sonidos…';

  @override
  String get soundsDownloadingSlowly =>
      'Descargando los sonidos: la conexión es lenta. Espera un momento.';

  @override
  String get startListening => 'Escuchar';

  @override
  String get stopListening => 'Pausar';

  @override
  String get tunerWillPause => 'Escuchar pone en pausa lo que suena';

  @override
  String get tunerIdleHint => 'Afinador en pausa: toca Escuchar';

  @override
  String tuningForkLabel(String note, String hz) {
    return 'Tocar el $note, $hz Hz';
  }

  @override
  String get playAString => 'Toca una nota';

  @override
  String get micPermissionDenied =>
      'Low End necesita el micrófono para oír tu instrumento. Si dijiste que no, permítelo en los ajustes del teléfono, en Aplicaciones › Low End › Permisos.';

  @override
  String get micPermissionDeniedWeb =>
      'Low End necesita el micrófono para oír tu instrumento. Si dijiste que no, permítelo para esta página en los ajustes del navegador y toca Escuchar de nuevo.';

  @override
  String get micUnavailable =>
      'No se pudo iniciar el micrófono en este dispositivo.';

  @override
  String get micMissing =>
      'No se ha encontrado ningún micrófono. Conecta uno y vuelve a intentarlo.';

  @override
  String get micBusy =>
      'Otra aplicación u otra página está usando el micrófono. Ciérrala y vuelve a intentarlo.';

  @override
  String get micRetry => 'Reintentar';

  @override
  String get micDeniedShort => 'Micrófono no permitido';

  @override
  String get micFailedShort => 'Micrófono no disponible';

  @override
  String get micWhy => '¿Por qué?';

  @override
  String get inTune => 'Afinado';

  @override
  String get flat => 'Grave';

  @override
  String get sharp => 'Agudo';

  @override
  String centsValue(String cents) {
    return '$cents cents';
  }

  @override
  String get settingsTitle => 'Ajustes';

  @override
  String get settingsGeneral => 'General';

  @override
  String get languageLabel => 'Idioma';

  @override
  String get languageSystem => 'Idioma del sistema';

  @override
  String get languageSystemShort => 'Sistema';

  @override
  String get noteNamesLabel => 'Nombres de las notas';

  @override
  String get noteNamesAuto => 'Según el idioma';

  @override
  String get noteNamesAutoShort => 'Automático';

  @override
  String get noteNamesSolfege => 'Do Re Mi';

  @override
  String get noteNamesLetters => 'C D E';

  @override
  String get noteNamesGerman => 'C D E … H';

  @override
  String get circleLayoutLabel => 'Círculo de la armonía';

  @override
  String get circleLayoutFifths => 'Círculo de quintas';

  @override
  String get circleLayoutFifthsShort => 'Quintas';

  @override
  String get circleLayoutChromatic => 'Por semitonos (Do, Do♯, Re…)';

  @override
  String get circleLayoutChromaticShort => 'Semitonos';

  @override
  String get aboutTooltip => 'Acerca de';

  @override
  String get aboutLegalese =>
      'Software libre y de código abierto, publicado con licencia MIT.';

  @override
  String get aboutDescription =>
      'Metrónomo, armonía, afinador y reproductor de pistas para músicos. Una app hecha por un contrabajista aficionado pensando en los amigos de la orquesta, y útil para todos. Low End funciona sin conexión. El afinador analiza el sonido en tu dispositivo. En Escucha puedes grabar, guardar y compartir tu propio audio.';

  @override
  String get aboutPiano =>
      'Sonidos del piano: Salamander Grand Piano de Alexander Holm (dominio público).';

  @override
  String get aboutBass =>
      'Sonidos del contrabajo: Meatbass de Karoryfer Lecolds, tocado por Drogomir Smolken (CC0, dominio público).';

  @override
  String get aboutViolin =>
      'Sonido del violín (el La del afinador): Musical Instrument Samples, Electronic Music Studios de la University of Iowa (uso libre, sin restricciones).';

  @override
  String styleButton(String style) {
    return 'Estilo: $style';
  }

  @override
  String get styleHeld => 'Acorde en cada compás';

  @override
  String get styleBeat => 'Acorde en cada tiempo';

  @override
  String get styleArpeggio => 'Arpegio';

  @override
  String get styleWalking => 'Walking bass';

  @override
  String styleTempo(String tempo, String signature) {
    return 'Sigue al metrónomo: $tempo, $signature';
  }

  @override
  String get beatUnitQuarter => 'negra';

  @override
  String get beatUnitDottedQuarter => 'negra con puntillo';

  @override
  String get beatUnitEighth => 'corchea';

  @override
  String get pausedInterrupted => 'En pausa: el sonido se interrumpió';

  @override
  String get resume => 'Reanudar';

  @override
  String get openSettings => 'Abrir ajustes';

  @override
  String get keepScreenOnTitle => 'Mantener la pantalla encendida';

  @override
  String get keepScreenOnSubtitle => 'Mientras suena o el afinador escucha';

  @override
  String get setTempo => 'Escribir el tempo';

  @override
  String get continuousToneTitle => 'Sonido continuo';

  @override
  String get continuousToneSubtitle =>
      'Un sonido fijo en lugar del piano tocado una y otra vez.';

  @override
  String get octaveNumberingLabel => 'Números de las octavas';

  @override
  String get octaveNumberingHint =>
      'Solo cambia el número tras el nombre de la nota: la nota es la misma.';

  @override
  String get octaveScientific => 'Científica (predeterminada)';

  @override
  String get octaveScientificShort => 'Científica';

  @override
  String get octaveItalian => 'Franco-belga';

  @override
  String octaveExamples(String a4, String e1) {
    return '$a4 = 440 Hz, la cuerda más grave del bajo es $e1';
  }

  @override
  String get tuningChromatic => 'Cromático';

  @override
  String get tuningInstrument => 'Instrumento';

  @override
  String get tempoLabel => 'Tempo';

  @override
  String get voicingLabel => 'Modo';

  @override
  String get voicingChordHint => 'Una nota o un acorde, hasta que lo detengas';

  @override
  String get voicingProgressionHint =>
      'Acordes uno tras otro, a tempo con el metrónomo';

  @override
  String get tuningChromaticHint => 'Cualquier nota, sin elegir cuerda';

  @override
  String get tuningGuitar => 'Guitarra';

  @override
  String get tuningViolin => 'Violín';

  @override
  String get tuningViola => 'Viola';

  @override
  String get tuningCello => 'Violonchelo';

  @override
  String get tuningUkulele => 'Ukelele';

  @override
  String get tuningBass => 'Bajo';

  @override
  String tunerString(String number) {
    return 'Cuerda $number';
  }

  @override
  String tunerHeard(String note) {
    return 'Suena $note';
  }

  @override
  String get swipeHint =>
      'Desliza arriba o abajo sobre el círculo o las pestañas para cambiar de sección.';

  @override
  String get gesturesLockedTitle => 'Bloquear los gestos';

  @override
  String get gesturesLockedSubtitle =>
      'Para los ensayos: sin deslizar entre secciones';

  @override
  String get inTuneZoneTitle => 'Margen de afinación';

  @override
  String get inTuneZoneSubtitle =>
      'Cuánto puede desviarse una nota, en cents (centésimas de semitono), y seguir considerándose afinada';

  @override
  String get guideTitle => 'Gestos y consejos';

  @override
  String get guideRing =>
      'Cada sección empieza y se detiene al tocar el centro de su círculo.';

  @override
  String get guideTempo =>
      'Arrastra la escala del tempo bajo el círculo, o mantén pulsado − o +: el tempo cambia, cada vez más rápido.';

  @override
  String get guideSwipe =>
      'Desliza a izquierda y derecha para cambiar de sección.';

  @override
  String get guideVolume => 'El volumen es el del teléfono: usa sus botones.';

  @override
  String get guideDone => 'Entendido';

  @override
  String get welcomeTitle => '¿Qué quieres hacer?';

  @override
  String get welcomeMetronome => 'Llevar el tempo, con pulsos y subdivisiones';

  @override
  String get welcomeHarmony => 'Tocar con un piano: acordes y progresiones';

  @override
  String get welcomePlayer =>
      'Estudiar una canción: más lenta, un pasaje en bucle, grabarte';

  @override
  String get welcomeTuner => 'Afinar tu instrumento';

  @override
  String writeAs(String note) {
    return 'Escribir como $note';
  }

  @override
  String get progressionBluesShort => 'Blues';

  @override
  String barOfBars(int bar, int count) {
    return 'Compás $bar de $count';
  }

  @override
  String get chordRowStart => 'Se empieza aquí';

  @override
  String get chordRowEarlier => 'Compases anteriores';

  @override
  String get chordRowAll => 'Mostrar todos los compases';

  @override
  String get chordRowOne => 'Mostrar una línea';

  @override
  String get chordRowLater => 'Compases siguientes';

  @override
  String get chordRowThen => 'luego';

  @override
  String keyLine(String progression, String key) {
    return '$progression en $key';
  }

  @override
  String keySheetTitle(String key) {
    return 'Tonalidad: $key';
  }

  @override
  String get degreeName1 => 'Tónica';

  @override
  String get degreeName2 => 'Supertónica';

  @override
  String get degreeName3 => 'Mediante';

  @override
  String get degreeName4 => 'Subdominante';

  @override
  String get degreeName5 => 'Dominante';

  @override
  String get degreeName6 => 'Superdominante';

  @override
  String get degreeName7 => 'Sensible';

  @override
  String get degreeName7Minor => 'Subtónica';

  @override
  String degreeRaised(String degree) {
    return '$degree elevada medio tono';
  }

  @override
  String degreeLowered(String degree) {
    return '$degree rebajada medio tono';
  }

  @override
  String get tonic => 'Tónica';

  @override
  String get legendTitle => 'Leyenda';

  @override
  String get legendButton => 'Leyenda y grados';

  @override
  String get legendRoot => 'Nota que suena (la fundamental)';

  @override
  String get legendChord => 'Otras notas del acorde que suena';

  @override
  String get legendDegrees => 'Notas de la tonalidad';

  @override
  String get legendTonic =>
      'El puntito bronce marca la tónica, la nota de casa de la tonalidad.';

  @override
  String get legendOutOfKey => 'Las demás notas, atenuadas';

  @override
  String get legendIntervals =>
      'En el modo Acorde, en el centro, bajo cada nota del acorde está su papel: 1 la fundamental, 3 la tercera, 5 la quinta, ♭7 la séptima menor.';

  @override
  String get legendTab =>
      'Dos notas se escriben con sostenido o con bemol: bajo ellas asoma del círculo una segunda carta. Tócala para ponerla delante y escribir la nota de la otra forma; no hace sonar nada.';

  @override
  String get legendBars =>
      'Bajo el círculo, los acordes de la progresión de cuatro en cuatro compases, como en una partitura, cada uno con su número romano (en minúsculas si el acorde es menor): el de marfil es el compás que suena. Toca un compás para elegir dónde empieza la progresión (si está sonando, va allí en la siguiente barra de compás): ese compás tiene el borde de marfil. El centro del círculo la inicia y la detiene; las flechas muestran los demás.';

  @override
  String get songsTitle => 'Temas';

  @override
  String get songsHint =>
      'Elige un tema. Para cambiarlo, toca el lápiz junto a la progresión.';

  @override
  String get songsExamples => 'Ejemplos';

  @override
  String get songsMine => 'Mis temas';

  @override
  String get songsMineEmpty =>
      'Aquí están los temas que guardas.\n\nPara partir de un ejemplo, elígelo y toca el lápiz: el original no cambia.';

  @override
  String get songNew => 'Nuevo tema';

  @override
  String get songImport => 'Importar';

  @override
  String get songImportPicture => 'De una imagen con código QR';

  @override
  String get songImportLink => 'Desde un enlace';

  @override
  String get songPasteNothing =>
      'No hay ningún tema que pegar. Copia antes el mensaje con el enlace del tema.';

  @override
  String get songLinkTitle => 'Importar desde un enlace';

  @override
  String get songLinkField => 'Enlace del tema';

  @override
  String get songLinkNone => 'Aquí no hay ningún enlace de un tema.';

  @override
  String get songLinkOpen => 'Abrir';

  @override
  String get songPictureNothing =>
      'No hay ningún tema en esta imagen. Comprueba que el código QR esté entero.';

  @override
  String get songUnreadable =>
      'Este tema no se puede leer. Quizá haga falta una versión más reciente de Low End.';

  @override
  String songAlreadyMine(String title) {
    return '«$title» ya está entre tus temas';
  }

  @override
  String get songCloseFirst =>
      'Guarda o cierra el tema que estás editando y luego abre el nuevo';

  @override
  String get songEdit => 'Editar tema';

  @override
  String get songFromThis => 'Nuevo tema a partir de este';

  @override
  String get songReceived => 'Tema recibido';

  @override
  String get songReceivedHint => 'Se queda entre tus temas solo si lo guardas';

  @override
  String get songName => 'Nombre';

  @override
  String get songArtistAdd => 'Añadir el artista';

  @override
  String get songArtistOpen => 'Artista';

  @override
  String get songArtist => 'Artista (opcional)';

  @override
  String songNumbered(String number) {
    return 'Tema $number';
  }

  @override
  String songCopyOf(String title) {
    return 'Copia de $title: el original no cambia';
  }

  @override
  String get songBars => 'Compases';

  @override
  String songBarsCount(String count) {
    return '$count compases';
  }

  @override
  String get songMeter => 'Compás';

  @override
  String get songKey => 'Tonalidad';

  @override
  String get songKeyQuestion => '¿En qué tonalidad está?';

  @override
  String get songKeyMajor => 'Mayor';

  @override
  String get songKeyMinor => 'Menor';

  @override
  String get songChordsStay => 'Los acordes ya elegidos no cambian';

  @override
  String songBar(String bar) {
    return 'Compás $bar';
  }

  @override
  String songBarFirst(String bar) {
    return 'Compás $bar, primer acorde';
  }

  @override
  String songBarSecond(String bar) {
    return 'Compás $bar, segundo acorde';
  }

  @override
  String get songBarDone => 'Listo';

  @override
  String get songChordType => 'Tipo';

  @override
  String get songTwoChords => 'Dos acordes';

  @override
  String get songStyle => 'Estilo';

  @override
  String get songStop => 'Parar';

  @override
  String get songMore => 'Más';

  @override
  String get songDuplicate => 'Duplicar';

  @override
  String songDeleteQuestion(String title) {
    return '¿Eliminar «$title»?';
  }

  @override
  String get songLeaveQuestion => '¿Salir sin guardar?';

  @override
  String get songLeave => 'Salir';

  @override
  String get songKeepEditing => 'Seguir editando';

  @override
  String songSavedAs(String values) {
    return 'En el tema guardado: $values';
  }

  @override
  String get songPutBack => 'Restaurar';

  @override
  String get songRestoreChords => 'Restaurar los acordes';

  @override
  String get songRestoreQuestion => '¿Volver a los acordes del principio?';

  @override
  String get songRestore => 'Restaurar';

  @override
  String get songOpen => 'El tema abierto';

  @override
  String songShareOne(String title) {
    return 'Compartir $title';
  }

  @override
  String songMoreOne(String title) {
    return 'Más acciones para $title';
  }

  @override
  String get songShareTitle => 'Compartir el tema';

  @override
  String get songQrHint =>
      'Enfócalo con la cámara de otro teléfono para abrir el tema';

  @override
  String songQrOf(String title) {
    return 'Código QR de $title';
  }

  @override
  String get songSend => 'Enviar';

  @override
  String get songCopied => 'Tema copiado: pégalo en un mensaje';

  @override
  String songSaved(String title) {
    return '«$title» guardado entre tus temas';
  }

  @override
  String songDeleted(String title) {
    return '«$title» eliminado';
  }

  @override
  String get songTrackWaits =>
      'La pista está abierta: guarda o cierra el tema para escucharla';

  @override
  String get tunerHeld => 'Manteniendo la última nota';

  @override
  String get aboutSoundsTitle => 'Sonidos';

  @override
  String get aboutCodeTitle => 'Código y licencias';

  @override
  String get aboutSourceRow => 'Código fuente';

  @override
  String get aboutVersionLicences => 'Versión y licencias';

  @override
  String get supportText =>
      'Es gratis y sin publicidad: darla a conocer es la forma más sencilla de ayudar.';

  @override
  String get rateButton => 'Valorar';

  @override
  String get rateButtonHint => 'Abre Google Play';

  @override
  String get shareButton => 'Compartir';

  @override
  String shareAppMessage(String playUrl, String webUrl) {
    return 'Te recomiendo Low End: metrónomo, armonía, afinador y reproductor de pistas, gratis y sin publicidad.\n\nAndroid: $playUrl\niPhone y iPad: $webUrl';
  }

  @override
  String get linkCopied => 'Enlace copiado';

  @override
  String get subdivisionQuarters => 'Negras';

  @override
  String get subdivisionEighths => 'Corcheas';

  @override
  String get subdivisionSwungEighths => 'Corcheas swing';

  @override
  String get subdivisionTriplets => 'Tresillos';

  @override
  String get subdivisionSixteenths => 'Semicorcheas';

  @override
  String get subdivisionSwungSixteenths => 'Semicorcheas swing';

  @override
  String get backbeatTitle => 'Clic en 2 y 4';

  @override
  String get backbeatSubtitle =>
      'Los tiempos 1 y 3 quedan en silencio, como el hi-hat en el jazz. En 2/4 y 4/4.';

  @override
  String get backbeatShort => '2 y 4';

  @override
  String get transpositionTitle => 'Instrumento transpositor';

  @override
  String get transpositionSubtitle =>
      'Para instrumentos en Si♭, Mi♭ y Fa, el afinador cromático indica la nota escrita';

  @override
  String get transpositionConcert => 'Sonido real';

  @override
  String transpositionKey(String key) {
    return 'en $key';
  }

  @override
  String get playerTab => 'Escucha';

  @override
  String get playerTrack => 'Pista';

  @override
  String get playerChoose => 'Elige una pista';

  @override
  String get playerPlay => 'Reproducir';

  @override
  String get playerPause => 'Pausar';

  @override
  String playerTimeOf(String position, String duration) {
    return '$position de $duration';
  }

  @override
  String get playerUnreadable => 'No se puede abrir este archivo.';

  @override
  String get playerMissing => 'El archivo ya no está disponible.';

  @override
  String get playerSpeed => 'Velocidad';

  @override
  String get playerCaptureStart => 'Marcar inicio';

  @override
  String get playerCaptureEnd => 'Marcar fin';

  @override
  String get playerLoopActive => 'Bucle activo';

  @override
  String get playerResumeLoop => 'Reactivar bucle';

  @override
  String get playerNewPassage => 'Borrar A y B';

  @override
  String get playerMarkStart => 'Marcar el inicio aquí';

  @override
  String get playerMarkEnd => 'Marcar el final aquí';

  @override
  String playerStartAt(String time) {
    return 'Inicio $time';
  }

  @override
  String playerEndAt(String time) {
    return 'Final $time';
  }

  @override
  String get guidePlayerLoop =>
      'En Escucha, toca Marcar inicio y Marcar fin mientras escuchas. Arrastra A y B por el círculo para moverlos; en la forma de onda de abajo, para ajustarlos con precisión.';

  @override
  String get installButton => 'Instalar la app';

  @override
  String get installHomeScreenSteps =>
      '1. Toca Compartir (en iOS 26 está en el menú •••).\n2. Elige Añadir a pantalla de inicio (si no lo ves, desplázate o toca Ver más).\n3. Toca Añadir. Low End se abre desde su icono, a pantalla completa, como una app.';

  @override
  String get installDockSteps =>
      '1. En la barra de menús, elige Archivo › Añadir al Dock.\n2. Haz clic en Añadir. Low End se abre desde el Dock en su propia ventana, como una app.';

  @override
  String get installBrowserMenuSteps =>
      '1. Abre el menú ⋮ del navegador.\n2. Elige Instalar, o Añadir a pantalla de inicio.\nLow End se abre desde su icono, como una app.';

  @override
  String get installSeparateNote =>
      'La app instalada guarda sus propios ajustes: el idioma y el La vuelven a los valores iniciales, y pide otra vez el micrófono.';

  @override
  String get progressionJazzBlues => 'Blues de jazz';

  @override
  String get progressionMinorCircleOfFifths => 'Ciclo de quintas menor';

  @override
  String get progressionPachelbel => 'Canon de Pachelbel';

  @override
  String get progressionCanonNote => 'Del barroco al pop de hoy';

  @override
  String get progressionFifties => 'Progresión de los años 50';

  @override
  String get progressionAndalusian => 'Cadencia andaluza';

  @override
  String get progressionMixolydian => 'Mixolidio';

  @override
  String progressionNumeralsLike(String numerals, String song) {
    return '$numerals, como en $song';
  }

  @override
  String progressionNumeralsLikeEnding(String numerals, String song) {
    return '$numerals, como el final de $song';
  }

  @override
  String get songsSafariNote =>
      'Safari puede borrar estos temas si no abres Low End durante 7 días. La app instalada los conserva.';

  @override
  String get installSongsNote =>
      'Tus temas no pasan solos. Cópialos aquí y luego, en la app instalada, abre Armonía, Temas, Mis temas, Importar, Desde un enlace, y pégalos.';

  @override
  String get installSongsCopy => 'Copiar mis temas';

  @override
  String get installSongsCopied => 'Copiados';

  @override
  String songsFound(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count temas encontrados',
      one: '1 tema encontrado',
    );
    return '$_temp0';
  }

  @override
  String songsAdded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count temas guardados entre los tuyos',
      one: '1 tema guardado entre los tuyos',
      zero: 'Estos temas ya están entre los tuyos',
    );
    return '$_temp0';
  }
}
