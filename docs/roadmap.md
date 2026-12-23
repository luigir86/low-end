# Roadmap di Low End

L'unico elenco di lavoro del progetto, per Luigi e per tutti gli assistenti (Claude, ChatGPT, Codex). Dice **in che ordine** si lavora; **cosa** l'app deve fare sta in [specs/requisiti.md](specs/requisiti.md). Riordinato il 18 dicembre 2026 (Luigi): tolto quello che è già in produzione; la storia resta nella cronologia di git.

Regole:

- Al massimo **due lavori in corso** alla volta.
- Un'idea nuova va in **Idee**, non subito in lavorazione.
- Una PR che chiude o cambia un punto aggiorna questo file nella stessa PR.
- Un cambio che si vede o si sente si prova sul telefono (anteprima o APK di prova) prima di unirlo; per test, documenti e pulizie basta la CI verde.
- Un rilascio ogni due o tre settimane: almeno tre giorni nel test chiuso, poi produzione graduale (20%, 50%, 100%).

## In corso

1. **La prossima build, 1.8.7 (36)**, dopo la 1.8.2+31 in produzione dal 12/12; in bozza sul test interno dal 21/12 e candidata alla produzione (prende il posto della 1.8.6+35, della 1.8.5+34, della 1.8.4+33 e della 1.8.3+32, mai promosse), con le note di rilascio scritte per chi viene dalla 1.8.2 e le schermate dello Store e del README rifatte con i cerchi uguali. Dentro, dalla 1.8.7: il gesto Indietro predittivo di nuovo spento (PR #351), perché aprendo le Impostazioni l'intera finestra spariva per un attimo. Dalla 1.8.6: lo stesso centro di 85 dp nei quattro cerchi (PR #348) e la transizione fra le pagine senza lo sfondo del telefono (PR #349). Dalla 1.8.5: le modifiche Material descritte sotto (PR #344, #345) e le correzioni di Rhythm changes (PR #346). Dalla 1.8.4: i due accordi per battuta (RF-ARM-21, PR #333-#341: la casella divisa nella riga degli accordi con il numero della battuta come badge, due battute per riga in quei giri, centro e cerchio che cambiano a metà battuta), il giro Rhythm changes e I Got Rhythm in 4/4 vero, flutter_soloud 5.6.1, le descrizioni dello Store con dieci progressioni e le schermate rifatte. Dalla 1.8.3, tutto unito fra il 15 e il 18/12: la domanda "Cosa vuoi fare?" al primo avvio e le scorciatoie sull'icona (RF-GEN-06, RF-GEN-10) con il titolo su Play "Low End: Practice Companion"; flutter_soloud 5.6.0, material_ui 1.14.0 e record_web 2.2.1 (il microfono della web app); wakelock_plus e url_launcher sostituite da poche righe nostre (17 pacchetti in meno); "Suono continuo" che non resta più muto se toccato subito dopo l'avvio; nella web app nessun blocco dello schermo durante la preparazione del giro e il riverbero del pianoforte circa due volte più veloce; nell'Armonia una nuova tonalità o un nuovo giro chiesti durante un cambio di stile fanno calare il vecchio; riordini del codice senza nulla di visibile (il giro come dato in `HarmonyMusic`, un solo cambio in attesa, la barra delle schede divisa in pezzi). Da provare sul telefono prima del rilascio:
   - suoni come prima: metronomo, Armonia (anche partendo da una battuta della riga) e il La del violino;
   - l'app chiusa del tutto, riaperta su Suono continuo e toccata subito al centro;
   - un'installazione nuova: la domanda "Cosa vuoi fare?" e la scorciatoia dell'Armonia, che non deve mostrarla;
   - lo schermo resta acceso mentre suona e quando l'accordatore ascolta, si spegne da solo dopo lo stop; Recensisci, il link dell'orchestra e il codice sorgente si aprono;
   - schede, scorrimento fra le sezioni, gesto rapido in orizzontale, Blocca gesti, Impostazioni aperte dall'accordatore.
   - i quattro cerchi: la scala del tempo del metronomo trascinata, le maniglie A e B del Player, il diapason dell'accordatore, le carte di Do♯ e Fa♯ nell'Armonia; Impostazioni, gesto Indietro e di nuovo Impostazioni, più volte, senza vedere lo sfondo del telefono.
   - Rhythm changes e I Got Rhythm con ogni stile, partendo anche da una battuta della riga; Suono continuo che cambia a metà battuta; la riga degli accordi con due battute per riga, in verticale e in orizzontale; il Player.
2. **Web app: prove sull'iPhone e sul PC dopo il rilascio** (docs/web.md): il primo suono dell'Armonia, WebAssembly predefinito su Safari (prova 10, con le prove 5, 7, 8 e 9), "Installa l'app" e "Condividi" dalle Impostazioni, l'MP3 del collega con il file originale, il passaggio A-B dopo aver ascoltato fino in fondo, lo schermo acceso, REC nel Player e l'accordatore che ascolta.

Nella 1.8.5 (verifica di Material 3 del 20/12, thread "Verificare la UI rispetto a Material moderno"): Impostazioni e Brani d'esempio a gruppi arrotondati come in Android 16, il titolo delle Impostazioni a 22 invece di 14, la spunta sugli interruttori accesi, l'ombra scura sotto l'icona della scheda aperta, come Threads (senza nomi, al posto della pillola provata prima), la riga scelta di menu e fogli con il raggio 12 e il gesto Indietro predittivo di Android; poi (PR dal thread "Ricontrollare la UI Material con la PR 344") il cerchio di attesa con le estremità tonde e il «Riprendi» degli avvisi in bronzo scuro invece che nello stesso ebano del testo. Poi (revisione del codice dopo la PR 345, 20/12) tre correzioni di Rhythm changes: il foglio della tonalità con due righe sul I (Do maj7 e Do7) che in debug dava errore di chiavi doppie, la riga degli accordi che dopo un cambio di tempo poteva mostrare per un attimo la seconda metà della prima battuta invece dell'ultima, e le caselle divise che in una finestra strettissima del browser potevano chiedere un carattere di misura negativa. Da provare sul telefono: Impostazioni e Brani d'esempio, interruttori, l'avviso «Suono interrotto» con «Riprendi», schede in verticale e in orizzontale, il gesto Indietro dalle Impostazioni e dai fogli (dalla 1.8.7 senza anteprima; non deve litigare con lo scorrimento fra le sezioni). Dopo la 1.8.5 (thread "Correggere lo sfondo visibile aprendo Impostazioni", 20/12): aprendo le Impostazioni subito dopo un gesto Indietro si vedeva per due fotogrammi lo sfondo del telefono e poi la pagina principale piccola in alto a sinistra che tornava grande (registrazione di Luigi). Ora la transizione fra le pagine anima le pagine vere invece delle loro fotografie, e sotto tutte le pagine c'è un fondo ebano; da riprovare: Impostazioni, gesto Indietro, di nuovo Impostazioni, più volte. Il 21/12, sulla 1.8.6, era ancora presente anche se meno: l'intera finestra spariva (sfondo, poi l'app piccola in alto a sinistra), cioè un problema di finestra Android e non di pagine Flutter; tolto il gesto Indietro predittivo (il flag del manifest della PR 344), il principale indiziato perché è arrivato insieme al difetto.

Per la build dopo la 1.8.7 (23/12, thread "Provare il diapason in stile Material 3"): **bronzo si tocca, avorio è attivo** in tutta l'app (RNF-UX-05), i pulsanti che si squadrano mentre sono premuti e il diapason nella riga del La al posto della matita (RF-ACC-11). Prima prova sul telefono il 23/12: la ghiera è passata da bronzo a legno scuro con tacche chiare, e diapason, loop e REC da spenti hanno solo il bordo. Seconda prova, lo stesso giorno: la ghiera era difficile da prendere, poco bella e non tutti la capivano; al suo posto c'è la **scala del tempo** da trascinare nella prima riga (RF-MET-09, idea di Luigi), i battiti prendono tutta la corona, la matita non c'è più e TAP sta tra − e +. − e + del La scorrono tenendo premuto. Nell'Ascolto REC non si sposta più: Stop prende il suo posto. Da riprovare prima di unirla: questi cambi; il primo battito avorio al buio non abbaglia e si distingue dagli altri a un metro; il pallino di una sezione che suona. Poi vanno rifatte le schermate dello Store e del README.

Fuori dal limite dei due lavori, perché non sono codice: la **Fondazione Fossano Musica** (colloqui di Luigi per un pilota con maestri e allievi) e **chi torna dopo il primo avvio** (circa tre settimane dopo la prossima build in produzione si confrontano prime aperture e utenti attivi dopo una settimana con i numeri del 15/12: 48 prime aperture, 4 utenti attivi; restano solo proposte l'esperimento sulle schermate dello Store e una richiesta di recensione dopo qualche giorno d'uso).

## Prossimi, in ordine

1. **Personalizzazione temporanea delle progressioni (1.9)** (nome scelto da Luigi il 18/12): il giro come dato è fatto (18/12, `HarmonyMusic` e `Giro`). Resta il passo visibile: toccando una casella della riga degli accordi si cambia il suo accordo (il giro diventa "Personale" e resta finché non se ne sceglie un altro, senza salvataggio). A ogni passo grande, una prova con un musicista che non conosce l'app.
2. **Salvare i brani dell'utente** ("I miei brani": scrivere un giro proprio, salvarlo e condividerlo), **non nella 1.9 ma più avanti** (deciso da Luigi il 7/12: complica molto l'app). Il piano resta in `proposte/brani-e-giri/` nei file del progetto.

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
