// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Portuguese (`pt`).
class AppLocalizationsPt extends AppLocalizations {
  AppLocalizationsPt([String locale = 'pt']) : super(locale);

  @override
  String get takeDiscard => 'Remover';

  @override
  String get takeRecord => 'Gravar';

  @override
  String get takeStop => 'Parar';

  @override
  String get takeRecording => 'Gravação';

  @override
  String get takeTemporary => 'Temporária';

  @override
  String get takeSave => 'Salvar';

  @override
  String get takeShare => 'Compartilhar';

  @override
  String get takeDeleteQuestion => 'Excluir a gravação?';

  @override
  String get takeDelete => 'Excluir';

  @override
  String get takeError => 'A operação de áudio falhou. Tente de novo.';

  @override
  String get takeMicDenied =>
      'O REC precisa do microfone. Permita nas configurações do celular, em Apps › Low End › Permissões, e toque em REC de novo.';

  @override
  String get takeMicDeniedWeb =>
      'O REC precisa do microfone. Permita para esta página nas configurações do navegador e toque em REC de novo.';

  @override
  String get takeShareUnavailable =>
      'Este navegador não consegue compartilhar arquivos de áudio. Salve o arquivo e anexe-o no WhatsApp.';

  @override
  String get takeSaved => 'Salva';

  @override
  String get takeStarting => 'Ligando o microfone…';

  @override
  String takeFileName(int number, String date) {
    return 'Take${number}_$date';
  }

  @override
  String get takeNameLabel => 'Nome do arquivo';

  @override
  String get appTitle => 'Low End';

  @override
  String get tunerTab => 'Afinador';

  @override
  String get metronomeTab => 'Metrônomo';

  @override
  String get harmonyTab => 'Harmonia';

  @override
  String get metronomeStart => 'Iniciar o metrônomo';

  @override
  String get metronomeStop => 'Parar o metrônomo';

  @override
  String get metronomeHint => 'Toque para iniciar';

  @override
  String get tempoScale => 'Escala de andamento';

  @override
  String get tempoScaleHint =>
      'Arraste para a esquerda para acelerar o andamento e para a direita para desacelerar';

  @override
  String bpmValue(String bpm) {
    return '$bpm BPM';
  }

  @override
  String get timeSignature => 'Compasso';

  @override
  String get backgroundPlaying => 'Tocando em segundo plano';

  @override
  String get sectionPlaying => 'Tocando';

  @override
  String get slower => 'Mais lento';

  @override
  String get faster => 'Mais rápido';

  @override
  String get tapTempo => 'TAP, marcar o andamento';

  @override
  String get harmonyStop => 'Parar a harmonia';

  @override
  String get subdivisionLabel => 'Subdivisão';

  @override
  String get progressionLabel => 'Progressão';

  @override
  String get progressionMinorTwoFiveOne => 'ii–V–i menor';

  @override
  String get progressionBlues => 'Blues de 12 compassos';

  @override
  String get progressionCircleOfFifths => 'Ciclo das quintas';

  @override
  String get progressionMinorBlues => 'Blues menor';

  @override
  String progressionLike(String song) {
    return 'Como $song';
  }

  @override
  String progressionRhythmLike(String song) {
    return 'A seção A de $song, dois acordes por compasso';
  }

  @override
  String get progressionSectionPopRock => 'Pop e rock';

  @override
  String get progressionSectionBlues => 'Blues';

  @override
  String get progressionSectionJazz => 'Jazz';

  @override
  String get thanksTitle => 'Agradecimentos';

  @override
  String get thanksInstagram => 'Seguir no Instagram';

  @override
  String get thanksText =>
      'Obrigado à Power Flower Orchestra de Fossano, que inspirou este app e o colocou à prova.';

  @override
  String harmonyChordDiminished(String note) {
    return '$note diminuto';
  }

  @override
  String get referencePitch => 'Diapasão';

  @override
  String get lowerPitch => 'Abaixar o Lá de referência';

  @override
  String get higherPitch => 'Subir o Lá de referência';

  @override
  String get pitchBaroque => 'Barroco';

  @override
  String get pitchVerdi => 'Verdi';

  @override
  String get pitchConcert => 'Diapasão padrão';

  @override
  String get pitchOrchestras => 'Orquestras';

  @override
  String referencePitchHint(String note) {
    return 'A frequência do $note, para o afinador e a harmonia.';
  }

  @override
  String frequencyHz(String frequency) {
    return '$frequency Hz';
  }

  @override
  String stopSound(String name) {
    return 'Parar $name';
  }

  @override
  String playSound(String name) {
    return 'Tocar $name';
  }

  @override
  String get harmonyHint => 'Toque para iniciar';

  @override
  String get playerHint => 'Toque para iniciar';

  @override
  String get playerOpenHint => 'Toque para abrir';

  @override
  String get chordLabel => 'Acorde';

  @override
  String get noteAlone => 'Só a nota';

  @override
  String get chordMajor => 'Maior';

  @override
  String get chordMinor => 'Menor (−)';

  @override
  String get chordDominant => 'Sétima da dominante (7)';

  @override
  String get chordDominantFlat9 => 'Dominante ♭9 (7♭9)';

  @override
  String get chordMajor7 => 'Sétima maior (Δ7)';

  @override
  String get chordMinor7 => 'Menor com sétima (−7)';

  @override
  String get chordHalfDiminished => 'Meio-diminuto (ø)';

  @override
  String get chordDiminished => 'Diminuto (°)';

  @override
  String get chordSus4 => 'Quarta suspensa (sus4)';

  @override
  String harmonyChordHalfDiminished(String note) {
    return '$note meio-diminuto';
  }

  @override
  String progressionInKey(String name, String key) {
    return '$name em $key';
  }

  @override
  String harmonyChordMajor(String note) {
    return '$note maior';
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
    return '$note com sétima';
  }

  @override
  String chordSpokenFlat9(String note) {
    return '$note com sétima e nona bemol';
  }

  @override
  String chordSpokenMajor7(String note) {
    return '$note com sétima maior';
  }

  @override
  String chordSpokenMinor7(String note) {
    return '$note menor com sétima';
  }

  @override
  String chordSpokenSus4(String note) {
    return '$note com quarta suspensa';
  }

  @override
  String get audioUnavailable =>
      'Não foi possível iniciar o som neste aparelho.';

  @override
  String get audioHeld =>
      'O navegador não está dando som ao Low End. Toque de novo; se nada mudar, feche o app e abra-o outra vez.';

  @override
  String get audioDownloadFailed =>
      'Não foi possível baixar os sons. Verifique a conexão e toque de novo.';

  @override
  String get soundsPreparing => 'Preparando os sons…';

  @override
  String get soundsDownloadingSlowly =>
      'Baixando os sons: a conexão está lenta. Aguarde um pouco.';

  @override
  String get startListening => 'Ouvir';

  @override
  String get stopListening => 'Pausar';

  @override
  String get tunerWillPause => 'Ouvir pausa o que está tocando';

  @override
  String get tunerIdleHint => 'Afinador em pausa: toque em Ouvir';

  @override
  String tuningForkLabel(String note, String hz) {
    return 'Tocar o $note, $hz Hz';
  }

  @override
  String get playAString => 'Toque uma nota';

  @override
  String get micPermissionDenied =>
      'O Low End precisa do microfone para ouvir seu instrumento. Se você negou, permita nas configurações do celular, em Apps › Low End › Permissões.';

  @override
  String get micPermissionDeniedWeb =>
      'O Low End precisa do microfone para ouvir seu instrumento. Se você negou, permita para esta página nas configurações do navegador e toque em Ouvir de novo.';

  @override
  String get micUnavailable =>
      'Não foi possível iniciar o microfone neste aparelho.';

  @override
  String get micMissing =>
      'Nenhum microfone foi encontrado. Conecte um e tente de novo.';

  @override
  String get micBusy =>
      'O microfone está sendo usado por outro app ou outra página. Feche e tente de novo.';

  @override
  String get micRetry => 'Tentar de novo';

  @override
  String get micDeniedShort => 'Microfone não permitido';

  @override
  String get micFailedShort => 'Microfone indisponível';

  @override
  String get micWhy => 'Por quê?';

  @override
  String get inTune => 'Afinado';

  @override
  String get flat => 'Abaixo';

  @override
  String get sharp => 'Acima';

  @override
  String centsValue(String cents) {
    return '$cents cents';
  }

  @override
  String get settingsTitle => 'Configurações';

  @override
  String get settingsGeneral => 'Geral';

  @override
  String get languageLabel => 'Idioma';

  @override
  String get languageSystem => 'Idioma do sistema';

  @override
  String get languageSystemShort => 'Sistema';

  @override
  String get noteNamesLabel => 'Nomes das notas';

  @override
  String get noteNamesAuto => 'Conforme o idioma';

  @override
  String get noteNamesAutoShort => 'Automático';

  @override
  String get noteNamesSolfege => 'Dó Ré Mi';

  @override
  String get noteNamesLetters => 'C D E';

  @override
  String get noteNamesGerman => 'C D E … H';

  @override
  String get circleLayoutLabel => 'Círculo da harmonia';

  @override
  String get circleLayoutFifths => 'Círculo das quintas';

  @override
  String get circleLayoutFifthsShort => 'Quintas';

  @override
  String get circleLayoutChromatic => 'Por semitons (Dó, Dó♯, Ré…)';

  @override
  String get circleLayoutChromaticShort => 'Semitons';

  @override
  String get aboutTooltip => 'Sobre';

  @override
  String get aboutLegalese =>
      'Software livre e de código aberto, publicado sob a licença MIT.';

  @override
  String get aboutDescription =>
      'Metrônomo, harmonia, afinador e player de faixas para músicos. Feito por um contrabaixista amador pensando nos amigos da orquestra, e útil para todos. O Low End funciona sem internet. O afinador analisa o som no seu aparelho. No Player você pode gravar, salvar e compartilhar seu próprio áudio.';

  @override
  String get aboutPiano =>
      'Sons de piano: Salamander Grand Piano, de Alexander Holm (domínio público).';

  @override
  String get aboutBass =>
      'Sons de contrabaixo: Meatbass, de Karoryfer Lecolds, tocado por Drogomir Smolken (CC0, domínio público).';

  @override
  String get aboutViolin =>
      'Som do violino (o Lá do afinador): Musical Instrument Samples, Electronic Music Studios da University of Iowa (uso livre, sem restrições).';

  @override
  String styleButton(String style) {
    return 'Estilo: $style';
  }

  @override
  String get styleHeld => 'Acorde a cada compasso';

  @override
  String get styleBeat => 'Acorde a cada tempo';

  @override
  String get styleArpeggio => 'Arpejo';

  @override
  String get styleWalking => 'Walking bass';

  @override
  String styleTempo(String tempo, String signature) {
    return 'Segue o metrônomo: $tempo, $signature';
  }

  @override
  String get beatUnitQuarter => 'semínima';

  @override
  String get beatUnitDottedQuarter => 'semínima pontuada';

  @override
  String get beatUnitEighth => 'colcheia';

  @override
  String get pausedInterrupted => 'Em pausa: o som foi interrompido';

  @override
  String get resume => 'Retomar';

  @override
  String get openSettings => 'Abrir configurações';

  @override
  String get keepScreenOnTitle => 'Manter a tela ligada';

  @override
  String get keepScreenOnSubtitle => 'Enquanto toca ou o afinador escuta';

  @override
  String get setTempo => 'Digitar o andamento';

  @override
  String get continuousToneTitle => 'Som contínuo';

  @override
  String get continuousToneSubtitle =>
      'Um som fixo em vez do piano tocado repetidas vezes.';

  @override
  String get octaveNumberingLabel => 'Números das oitavas';

  @override
  String get octaveNumberingHint =>
      'Só muda o número depois do nome da nota: a nota é a mesma.';

  @override
  String get octaveScientific => 'Científica (padrão)';

  @override
  String get octaveScientificShort => 'Científica';

  @override
  String get octaveItalian => 'Franco-belga';

  @override
  String octaveExamples(String a4, String e1) {
    return '$a4 = 440 Hz, a corda mais grave do contrabaixo é $e1';
  }

  @override
  String get tuningChromatic => 'Cromático';

  @override
  String get tuningInstrument => 'Instrumento';

  @override
  String get tempoLabel => 'Andamento';

  @override
  String get voicingLabel => 'Modo';

  @override
  String get voicingChordHint => 'Uma nota ou um acorde, até você parar';

  @override
  String get voicingProgressionHint =>
      'Acordes um após o outro, no andamento do metrônomo';

  @override
  String get tuningChromaticHint => 'Qualquer nota, sem escolher a corda';

  @override
  String get tuningGuitar => 'Violão/guitarra';

  @override
  String get tuningViolin => 'Violino';

  @override
  String get tuningViola => 'Viola';

  @override
  String get tuningCello => 'Violoncelo';

  @override
  String get tuningUkulele => 'Ukulele';

  @override
  String get tuningBass => 'Baixo';

  @override
  String tunerString(String number) {
    return 'Corda $number';
  }

  @override
  String tunerHeard(String note) {
    return 'Soa $note';
  }

  @override
  String get swipeHint =>
      'Deslize para cima ou para baixo sobre o círculo ou as abas para mudar de seção.';

  @override
  String get gesturesLockedTitle => 'Bloquear os gestos';

  @override
  String get gesturesLockedSubtitle =>
      'Para os ensaios: sem deslizar entre as seções';

  @override
  String get inTuneZoneTitle => 'Margem de afinação';

  @override
  String get inTuneZoneSubtitle =>
      'Quanto uma nota pode se desviar, em cents (centésimos de semitom), e ainda aparecer afinada';

  @override
  String get guideTitle => 'Gestos e dicas';

  @override
  String get guideRing =>
      'Cada seção começa e para quando você toca no centro do seu círculo.';

  @override
  String get guideTempo =>
      'Arraste a escala do andamento sob o círculo ou segure − ou +: o andamento muda sem parar, cada vez mais rápido.';

  @override
  String get guideSwipe =>
      'Deslize para a esquerda e para a direita para mudar de seção.';

  @override
  String get guideVolume => 'O volume é o do celular: use os botões de volume.';

  @override
  String get guideDone => 'Entendi';

  @override
  String get welcomeTitle => 'O que você quer fazer?';

  @override
  String get welcomeMetronome => 'Manter o tempo, com pulsos e subdivisões';

  @override
  String get welcomeHarmony => 'Tocar com um piano: acordes e progressões';

  @override
  String get welcomePlayer =>
      'Estudar uma música: mais lenta, um trecho em loop, gravar-se';

  @override
  String get welcomeTuner => 'Afinar seu instrumento';

  @override
  String writeAs(String note) {
    return 'Escrever como $note';
  }

  @override
  String get progressionBluesShort => 'Blues';

  @override
  String barOfBars(int bar, int count) {
    return 'Compasso $bar de $count';
  }

  @override
  String get chordRowStart => 'Começa aqui';

  @override
  String get chordRowEarlier => 'Compassos anteriores';

  @override
  String get chordRowAll => 'Mostrar todos os compassos';

  @override
  String get chordRowOne => 'Mostrar uma linha';

  @override
  String get chordRowLater => 'Próximos compassos';

  @override
  String get chordRowThen => 'depois';

  @override
  String keyLine(String progression, String key) {
    return '$progression em $key';
  }

  @override
  String keySheetTitle(String key) {
    return 'Tonalidade: $key';
  }

  @override
  String get degreeName1 => 'Tônica';

  @override
  String get degreeName2 => 'Supertônica';

  @override
  String get degreeName3 => 'Mediante';

  @override
  String get degreeName4 => 'Subdominante';

  @override
  String get degreeName5 => 'Dominante';

  @override
  String get degreeName6 => 'Superdominante';

  @override
  String get degreeName7 => 'Sensível';

  @override
  String get degreeName7Minor => 'Subtônica';

  @override
  String degreeRaised(String degree) {
    return '$degree elevada meio tom';
  }

  @override
  String degreeLowered(String degree) {
    return '$degree abaixada meio tom';
  }

  @override
  String get tonic => 'Tônica';

  @override
  String get legendTitle => 'Legenda';

  @override
  String get legendButton => 'Legenda e graus';

  @override
  String get legendRoot => 'Nota que soa (a fundamental)';

  @override
  String get legendChord => 'Outras notas do acorde que soa';

  @override
  String get legendDegrees => 'Notas da tonalidade';

  @override
  String get legendTonic =>
      'O pontinho bronze marca a tônica, a nota de casa da tonalidade.';

  @override
  String get legendOutOfKey => 'As demais notas, esmaecidas';

  @override
  String get legendIntervals =>
      'No modo Acorde, no centro, cada nota do acorde tem seu papel embaixo: 1 a fundamental, 3 a terça, 5 a quinta, ♭7 a sétima menor.';

  @override
  String get legendTab =>
      'Duas notas se escrevem com sustenido ou com bemol: embaixo delas aparece uma segunda carta saindo do círculo. Toque nela para trazê-la para a frente e escrever a nota do outro jeito; ela não toca nada.';

  @override
  String get legendBars =>
      'Abaixo do círculo, os acordes da progressão de quatro em quatro compassos, como numa partitura, cada um com seu número romano (em minúsculas se o acorde é menor): o de marfim é o compasso que soa. Toque em um compasso para escolher onde a progressão começa (enquanto toca, ela vai para lá na próxima barra de compasso): esse compasso tem a borda de marfim. O centro do círculo inicia e para; as setas mostram os outros.';

  @override
  String get songsTitle => 'Músicas';

  @override
  String get songsHint =>
      'Escolha uma música. Para mudá-la, toque no lápis ao lado da progressão.';

  @override
  String get songsExamples => 'Exemplos';

  @override
  String get songsMine => 'Minhas músicas';

  @override
  String get songsMineEmpty =>
      'Aqui ficam as músicas que você salva.\n\nPara partir de um exemplo, escolha-o e toque no lápis: o original fica como está.';

  @override
  String get songNew => 'Nova música';

  @override
  String get songImport => 'Importar';

  @override
  String get songImportPicture => 'De uma imagem com código QR';

  @override
  String get songImportLink => 'De um link';

  @override
  String get songPasteNothing =>
      'Nenhuma música para colar. Copie antes a mensagem com o link da música.';

  @override
  String get songLinkTitle => 'Importar de um link';

  @override
  String get songLinkField => 'Link da música';

  @override
  String get songLinkNone => 'Aqui não há link de música.';

  @override
  String get songLinkOpen => 'Abrir';

  @override
  String get songPictureNothing =>
      'Nenhuma música nesta imagem. Verifique se o código QR está inteiro.';

  @override
  String get songUnreadable =>
      'Não é possível ler esta música. Talvez ela precise de uma versão mais recente do Low End.';

  @override
  String songAlreadyMine(String title) {
    return '“$title” já está nas suas músicas';
  }

  @override
  String get songCloseFirst =>
      'Salve ou feche a música que está editando e depois abra a nova';

  @override
  String get songEdit => 'Editar música';

  @override
  String get songFromThis => 'Nova música a partir desta';

  @override
  String get songReceived => 'Música recebida';

  @override
  String get songReceivedHint => 'Só fica nas suas músicas se você salvar';

  @override
  String get songName => 'Nome';

  @override
  String get songArtistAdd => 'Adicionar o artista';

  @override
  String get songArtistOpen => 'Artista';

  @override
  String get songArtist => 'Artista (opcional)';

  @override
  String songNumbered(String number) {
    return 'Música $number';
  }

  @override
  String songCopyOf(String title) {
    return 'Cópia de $title: o original fica como está';
  }

  @override
  String get songBars => 'Compassos';

  @override
  String songBarsCount(String count) {
    return '$count compassos';
  }

  @override
  String get songMeter => 'Compasso';

  @override
  String get songKey => 'Tonalidade';

  @override
  String get songKeyQuestion => 'Em que tonalidade está?';

  @override
  String get songKeyMajor => 'Maior';

  @override
  String get songKeyMinor => 'Menor';

  @override
  String get songChordsStay => 'Os acordes já escolhidos não mudam';

  @override
  String songBar(String bar) {
    return 'Compasso $bar';
  }

  @override
  String songBarFirst(String bar) {
    return 'Compasso $bar, primeiro acorde';
  }

  @override
  String songBarSecond(String bar) {
    return 'Compasso $bar, segundo acorde';
  }

  @override
  String get songBarDone => 'Pronto';

  @override
  String get songChordType => 'Tipo';

  @override
  String get songTwoChords => 'Dois acordes';

  @override
  String get songStyle => 'Estilo';

  @override
  String get songStop => 'Parar';

  @override
  String get songMore => 'Mais';

  @override
  String get songDuplicate => 'Duplicar';

  @override
  String songDeleteQuestion(String title) {
    return 'Excluir “$title”?';
  }

  @override
  String get songLeaveQuestion => 'Sair sem salvar?';

  @override
  String get songLeave => 'Sair';

  @override
  String get songKeepEditing => 'Continuar editando';

  @override
  String songSavedAs(String values) {
    return 'Na música salva: $values';
  }

  @override
  String get songPutBack => 'Restaurar';

  @override
  String get songRestoreChords => 'Restaurar os acordes';

  @override
  String get songRestoreQuestion => 'Voltar aos acordes do início?';

  @override
  String get songRestore => 'Restaurar';

  @override
  String get songOpen => 'A música aberta';

  @override
  String songShareOne(String title) {
    return 'Compartilhar $title';
  }

  @override
  String songMoreOne(String title) {
    return 'Mais ações para $title';
  }

  @override
  String get songShareTitle => 'Compartilhar a música';

  @override
  String get songQrHint =>
      'Aponte a câmera de outro celular para abrir a música';

  @override
  String songQrOf(String title) {
    return 'Código QR de $title';
  }

  @override
  String get songSend => 'Enviar';

  @override
  String get songCopied => 'Música copiada: cole em uma mensagem';

  @override
  String songSaved(String title) {
    return '“$title” salva nas suas músicas';
  }

  @override
  String songDeleted(String title) {
    return '“$title” excluída';
  }

  @override
  String get songTrackWaits =>
      'A faixa está aberta: salve ou feche a música para ouvi-la';

  @override
  String get tunerHeld => 'Mantendo a última nota';

  @override
  String get aboutSoundsTitle => 'Sons';

  @override
  String get aboutCodeTitle => 'Código e licenças';

  @override
  String get aboutSourceRow => 'Código-fonte';

  @override
  String get aboutVersionLicences => 'Versão e licenças';

  @override
  String get supportText =>
      'É grátis e sem anúncios: indicar para outras pessoas é o jeito mais fácil de ajudar.';

  @override
  String get rateButton => 'Avaliar';

  @override
  String get rateButtonHint => 'Abre o Google Play';

  @override
  String get shareButton => 'Compartilhar';

  @override
  String shareAppMessage(String playUrl, String webUrl) {
    return 'Recomendo o Low End: metrônomo, harmonia, afinador e player de faixas, grátis e sem anúncios.\n\nAndroid: $playUrl\niPhone e iPad: $webUrl';
  }

  @override
  String get linkCopied => 'Link copiado';

  @override
  String get subdivisionQuarters => 'Semínimas';

  @override
  String get subdivisionEighths => 'Colcheias';

  @override
  String get subdivisionSwungEighths => 'Colcheias com swing';

  @override
  String get subdivisionTriplets => 'Tercinas';

  @override
  String get subdivisionSixteenths => 'Semicolcheias';

  @override
  String get subdivisionSwungSixteenths => 'Semicolcheias com swing';

  @override
  String get backbeatTitle => 'Metrônomo no 2 e no 4';

  @override
  String get backbeatSubtitle =>
      'Os tempos 1 e 3 ficam em silêncio, como o chimbal no jazz. Em 2/4 e 4/4.';

  @override
  String get backbeatShort => '2 e 4';

  @override
  String get transpositionTitle => 'Instrumento transpositor';

  @override
  String get transpositionSubtitle =>
      'Para instrumentos em Si♭, Mi♭ e Fá, o afinador cromático mostra a nota escrita';

  @override
  String get transpositionConcert => 'Som real';

  @override
  String transpositionKey(String key) {
    return 'em $key';
  }

  @override
  String get playerTab => 'Player';

  @override
  String get playerTrack => 'Faixa';

  @override
  String get playerChoose => 'Escolha uma faixa';

  @override
  String get playerPlay => 'Tocar';

  @override
  String get playerPause => 'Pausar';

  @override
  String playerTimeOf(String position, String duration) {
    return '$position de $duration';
  }

  @override
  String get playerUnreadable => 'Não é possível abrir este arquivo.';

  @override
  String get playerMissing => 'O arquivo não está mais disponível.';

  @override
  String get playerSpeed => 'Veloc.';

  @override
  String get playerCaptureStart => 'Marcar início';

  @override
  String get playerCaptureEnd => 'Marcar fim';

  @override
  String get playerLoopActive => 'Loop ativo';

  @override
  String get playerResumeLoop => 'Retomar loop';

  @override
  String get playerNewPassage => 'Apagar A e B';

  @override
  String get playerMarkStart => 'Marcar o início aqui';

  @override
  String get playerMarkEnd => 'Marcar o fim aqui';

  @override
  String playerStartAt(String time) {
    return 'Início $time';
  }

  @override
  String playerEndAt(String time) {
    return 'Fim $time';
  }

  @override
  String get guidePlayerLoop =>
      'No Player, toque em Marcar início e Marcar fim enquanto ouve. Arraste A e B pelo círculo para movê-los; na forma de onda abaixo para ajustes finos.';

  @override
  String get installButton => 'Instalar o app';

  @override
  String get installHomeScreenSteps =>
      '1. Toque em Compartilhar (no iOS 26 fica no menu •••).\n2. Escolha Adicionar à Tela de Início (se não aparecer, role ou toque em Ver Mais).\n3. Toque em Adicionar. O Low End abre pelo ícone, em tela cheia, como um app.';

  @override
  String get installDockSteps =>
      '1. Na barra de menus, escolha Arquivo › Adicionar ao Dock.\n2. Clique em Adicionar. O Low End abre pelo Dock em uma janela própria, como um app.';

  @override
  String get installBrowserMenuSteps =>
      '1. Abra o menu ⋮ do navegador.\n2. Escolha Instalar, ou Adicionar à tela inicial.\nO Low End abre pelo ícone, como um app.';

  @override
  String get installSeparateNote =>
      'O app instalado tem configurações próprias: o idioma e o Lá voltam ao padrão, e ele pede o microfone de novo.';

  @override
  String get progressionJazzBlues => 'Blues de jazz';

  @override
  String get progressionMinorCircleOfFifths => 'Ciclo das quintas menor';

  @override
  String get progressionPachelbel => 'Cânone de Pachelbel';

  @override
  String get progressionCanonNote => 'Do barroco ao pop de hoje';

  @override
  String get progressionFifties => 'Progressão dos anos 50';

  @override
  String get progressionAndalusian => 'Cadência andaluza';

  @override
  String get progressionMixolydian => 'Mixolídio';

  @override
  String progressionNumeralsLike(String numerals, String song) {
    return '$numerals, como $song';
  }

  @override
  String progressionNumeralsLikeEnding(String numerals, String song) {
    return '$numerals, como o final de $song';
  }

  @override
  String get songsSafariNote =>
      'O Safari pode apagar estas músicas se você não abrir o Low End por 7 dias. O app instalado as mantém.';

  @override
  String get installSongsNote =>
      'Suas músicas não vão sozinhas. Copie-as aqui e depois, no app instalado, abra Harmonia, Músicas, Minhas músicas, Importar, De um link, e cole-as.';

  @override
  String get installSongsCopy => 'Copiar minhas músicas';

  @override
  String get installSongsCopied => 'Copiadas';

  @override
  String songsFound(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count músicas encontradas',
      one: '1 música encontrada',
    );
    return '$_temp0';
  }

  @override
  String songsAdded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count músicas salvas nas suas',
      one: '1 música salva nas suas',
      zero: 'Estas músicas já estão entre as suas',
    );
    return '$_temp0';
  }
}
