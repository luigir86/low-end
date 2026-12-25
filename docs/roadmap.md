# Roadmap di Low End

L'unico elenco di lavoro del progetto, per Luigi e per tutti gli assistenti (Claude, ChatGPT, Codex). Dice **in che ordine** si lavora; **cosa** l'app deve fare sta in [specs/requisiti.md](specs/requisiti.md). Riordinato il 18 dicembre 2026 (Luigi): tolto quello che è già in produzione; la storia resta nella cronologia di git.

Regole:

- Al massimo **due lavori in corso** alla volta.
- Un'idea nuova va in **Idee**, non subito in lavorazione.
- Una PR che chiude o cambia un punto aggiorna questo file nella stessa PR.
- Un cambio che si vede o si sente si prova sul telefono (anteprima o APK di prova) prima di unirlo; per test, documenti e pulizie basta la CI verde.
- Un rilascio ogni due o tre settimane: almeno tre giorni nel test chiuso, poi produzione graduale (20%, 50%, 100%).

## In corso

1. **La prossima build, 1.8.9 (38)**, dopo la 1.8.7+36 in produzione dal 21/12; in bozza sul test interno dal 24/12 e candidata alla produzione al posto della 1.8.8+37 (mai promossa), con le note di rilascio scritte per chi viene dalla 1.8.7 e le schermate dello Store e del README rifatte con i colori nuovi. Dentro: **bronzo si tocca, avorio è attivo** in tutta l'app (RNF-UX-05, PR #353, thread "Provare il diapason in stile Material 3"), i pulsanti che si squadrano mentre sono premuti; nel Metronomo la **scala del tempo** da trascinare al posto della ghiera (RF-MET-09), i battiti fermi su tutta la corona, niente matita e TAP tra − e +; nell'Accordatore il diapason nella riga del La al posto della matita (RF-ACC-11), − e + che scorrono tenendo premuto, la scala dei cent disegnata come quella del tempo (RF-ACC-01); nell'Ascolto l'onda in avorio scuro, il pulsante del loop come interruttore (RF-PLY-12), REC che non si sposta e righe vuote mentre si registra; il leone delle feste che resta 0,4 s all'avvio. Poi (revisione pre-rilascio del 24/12, thread "Revisionare l'app prima del rilascio"): Flutter 3.50.4 (Dart 3.14.4 corregge un errore del compilatore WebAssembly della web app), il gesto Indietro predittivo spento anche su Android 16 (con targetSdk 36 lì è acceso se il manifest non lo spegne), una take scartata durante la registrazione che non consuma più un numero, i numeri romani della riga degli accordi a 4,67:1 invece di 4,47:1 (il testo smorzato di tutta l'app un poco più chiaro). Da provare sul telefono prima del rilascio:
   - il primo battito avorio al buio non abbaglia e si distingue dagli altri a un metro; la scala del tempo trascinata e lanciata, con il metronomo che suona;
   - diapason, − e + del La tenuti premuti; la scala dei cent con una nota;
   - Ascolto: il pulsante del loop in tutti i suoi passi, REC, Stop, Salva e Condividi dopo lo Stop, la X che chiede "Eliminare la registrazione?" (Elimina in terracotta) anche mentre si registra; la take tenuta dopo una scartata si chiama Take1;
   - i numeri romani e il testo smorzato un poco più chiari, in piena luce;
   - Impostazioni, gesto Indietro e di nuovo Impostazioni, più volte (su Android 16, se qualcuno lo ha).
   Dalla 1.8.9 (PR #355, thread "Semplificare registrazione e Annulla nel Player", 24/12): nell'Ascolto il pulsante del loop largo come tre pulsanti (A Segna inizio, B Segna fine, loop Loop attivo), bronzo finché il loop non parte, Salva e Condividi tra il campo e REC solo dopo lo Stop, e al posto di Annulla per 5 secondi una domanda "Eliminare la registrazione?" prima di buttare una ripresa non salvata, con Elimina in terracotta; il cappello di Natale sul leone fino al 29/12.
2. **Web app: prove sull'iPhone e sul PC dopo il rilascio** (docs/web.md): il primo suono dell'Armonia, WebAssembly predefinito su Safari (prova 10, con le prove 5, 7, 8 e 9), "Installa l'app" e "Condividi" dalle Impostazioni, l'MP3 del collega con il file originale, il passaggio A-B dopo aver ascoltato fino in fondo, lo schermo acceso, REC nel Player e l'accordatore che ascolta.

Fuori dal limite dei due lavori, perché non sono codice: la **Fondazione Fossano Musica** (colloqui di Luigi per un pilota con maestri e allievi) e **chi torna dopo il primo avvio** (circa tre settimane dopo la prossima build in produzione si confrontano prime aperture e utenti attivi dopo una settimana con i numeri del 15/12: 48 prime aperture, 4 utenti attivi; restano solo proposte l'esperimento sulle schermate dello Store e una richiesta di recensione dopo qualche giorno d'uso).

## Prossimi, in ordine

1. **Volumi bilanciati** (RNF-AUD-02, thread "Verificare il volume del metronomo", 25/12): click, stili, Suono continuo e La del violino allo stesso volume, pianoforte più stretto; va nella prossima build dopo la prova sul telefono con l'APK di prova (sull'altoparlante e in cuffia, con il metronomo insieme a ogni stile e nell'accordatore).
2. **Personalizzazione temporanea delle progressioni (1.9)** (nome scelto da Luigi il 18/12): il giro come dato è fatto (18/12, `HarmonyMusic` e `Giro`). Resta il passo visibile: toccando una casella della riga degli accordi si cambia il suo accordo (il giro diventa "Personale" e resta finché non se ne sceglie un altro, senza salvataggio). A ogni passo grande, una prova con un musicista che non conosce l'app.
3. **Salvare i brani dell'utente** ("I miei brani": scrivere un giro proprio, salvarlo e condividerlo), **non nella 1.9 ma più avanti** (deciso da Luigi il 7/12: complica molto l'app). Il piano resta in `proposte/brani-e-giri/` nei file del progetto.

## Idee, non ora

- Un blues jazz con due accordi per battuta (dopo Rhythm changes, 19/12).
- "LLM first" con Android App Functions: da rivalutare nel 2027 (deciso il 20 novembre 2026).
- Archi nell'Armonia (idea di Luigi del 6/12): il suono continuo, o un nuovo stile di accompagnamento "Archi", con contrabbasso, violoncelli e violino veri; demo del trio sul Re in `audio-demo/la-violino/archi/`. Da valutare dopo il violino del diapason.
- Nuovi suoni per l'Armonia, dopo la 1.9: chitarra (bossa, strumming, shuffle, swing alla Freddie Green), assolo di sax, progressioni metal con batteria. Si parte da una demo della chitarra bossa.
- App nativa per iPhone: 99 € l'anno di Apple e un Mac, oppure tramite la Fondazione.
- Ghiera del tempo nell'Armonia: scartata per ora (9 e 13 novembre), da ripensare più avanti. I cerchi uguali in tutte le schede sono stati ripresi il 20/12 in un altro modo (stesso centro di 85 dp, anelli divisi per sezione) nel thread "Allineare il cerchio del Player all'Armonia".
- F-Droid: compila l'app dal codice, e un'app Flutter con il motore audio in C++ richiede una ricetta di build da mantenere; la sua politica sull'AI è ancora in discussione. Da rivalutare dopo la 1.9.
- **Temperamenti storici** (Vallotti, Werckmeister III, Mesotonico, Pitagorico; idea di un utente di Reddit, studio dell'8 dicembre 2026): rimandati al 2027, o a prima se più utenti li chiedono, perché ora conta far conoscere l'app (deciso da Luigi l'8/12). Lo studio è pronto: un'impostazione sola sotto il Diapason (Temperamento e Nota di partenza), che vale per l'accordatore e per l'Armonia come il Diapason, con la scritta "Vallotti · Do" in alto a sinistra; dodici interventi elencati, rischi, le schermate dell'app vera e le demo dal motore dell'app (Stand by Me, il blues in Mi con il lupo). Restano da scegliere la scritta, quanti temperamenti, l'ordine delle note di partenza e se la partenza segue l'Armonia. Tutto in `proposte/temperamenti/` (con il prototipo, `prototipo-commit.patch.txt`) e `audio-demo/temperamenti/` nei file del progetto.
- **Importare i brani di iReal Pro** (idea di Luigi del 19/12, valutazione nel thread "Valutare l'importazione dei brani iReal"): aprire un link `irealb://` o una playlist e suonare il brano nell'Armonia come giro "Personale", senza salvarlo. Si appoggia alla 1.9; i due accordi per battuta che servono al jazz ci sono dal 19/12. Low End apre solo i link dell'utente e non include mai brani di iReal; "iReal" non va nel titolo dell'app né sullo Store. Primo passo, se si riprende: misurare su una playlist vera quanti brani entrano così come sono.
- Un'impostazione per scegliere il microfono, se la registrazione con cuffie Bluetooth dovesse ancora prendere quello sbagliato.

## No, deciso di non fare

- Partiture PDF, MusicXML, MIDI.
- Account, cloud, server, tracciamento.
- Donazioni.
- IzzyOnDroid: rifiuta le app scritte anche in parte con assistenti AI, come Low End (politica di inclusione, controllato il 26 novembre 2026).
- Altri negozi (Samsung Galaxy Store, Huawei AppGallery) e APK su GitHub: più lavoro a ogni rilascio per pochi utenti in più; restano Google Play e la web app per iPhone (deciso il 26 novembre 2026).
- Servizi di test a pagamento (12 tester per 14 giorni): l'app è già in produzione e i tester non sono musicisti.
- Punteggi e gamification.
- Tema chiaro: l'app è sempre scura.
- Ritmi del metronomo (clave, bossa).
- Un'impostazione di bilanciamento dei volumi.
- Timbri diversi per il tono continuo.
- Riscrivere da capo il motore audio: solo correzioni mirate, ognuna dimostrata prima da un test che fallisce.
