# Roadmap di Low End

L'unico elenco di lavoro del progetto, per Luigi e per tutti gli assistenti (Claude, ChatGPT, Codex). Dice **in che ordine** si lavora; **cosa** l'app deve fare sta in [specs/requisiti.md](specs/requisiti.md). Aggiornato il 20 novembre 2026, dopo il bilancio del progetto e le decisioni di Luigi; il 26 novembre 2026 aggiunto il piano per far conoscere l'app.

Regole:

- Al massimo **due lavori in corso** alla volta.
- Un'idea nuova va in **Idee**, non subito in lavorazione.
- Una PR che chiude o cambia un punto aggiorna questo file nella stessa PR.
- Un cambio che si vede o si sente si prova sul telefono (anteprima o APK di prova) prima di unirlo; per test, documenti e pulizie basta la CI verde.
- Un rilascio ogni due o tre settimane: almeno tre giorni nel test chiuso, poi produzione graduale (20%, 50%, 100%).

## In corso

1. **Consolidare** (fino a circa il 5 dicembre 2026)
   - 1.7.2 in produzione dal 28/11, 1.7.3 dal 29/11: il diapason nell'accordatore (RF-ACC-11) e la sezione Low End con Recensisci e Condividi nelle Impostazioni (RF-IMP-06, RF-IMP-07), provati nel test interno; scheda Play con il diapason e la nuova schermata dell'accordatore. Riga 16 delle prove sul telefono da riprovare.
   - 1.7.7+25 in produzione (Luigi, entro il 7/12), con tutto quello che è venuto dopo la 1.7.3 (portoghese, le due revisioni dei testi, la luce del diapason, le librerie aggiornate, le feste e il cappellino).
   - 1.7.8+26 preparata il 7/12 per il test interno: il La del violino nel diapason, i colori e i gradi semplici dell'Armonia (variante V), il 95% nel Player, la correzione del menu degli accordi, flutter_soloud 5.5.2. Luigi la prova sul telefono (anche la web app per il violino) e la promuove lui.
   - Una sessione di prove sul telefono con una lista fissa, partendo dal Player, e le misure mai prese: dal tocco al suono su Android, luce del battito contro suono (30 minuti a 120 bpm), memoria, avvio a freddo. I numeri vanno in [specs/requisiti.md](specs/requisiti.md), insieme agli stati verificati.
   - Menu degli accordi dell'Armonia (difetto trovato il 28/11, presente anche nella 1.6.6): con "Solo la nota" che suona, scegliere un accordo faceva ripartire la nota da capo e l'accordo entrava in ritardo rispetto al conto alla rovescia. Corretto il 7/12 (un solo cambio, con un test, PR #274), nella 1.7.8+26: da provare sul telefono.
   - Documenti in ordine: questo elenco, [AGENTS.md](../AGENTS.md), il [modello di PR](../.github/pull_request_template.md) e l'[archivio](archivio/README.md) dei documenti superati sul tema.
2. **Feste sul leone** (RF-GEN-08): cappellino di Natale deciso il 1/12 (nella 1.7.4+22 dal 20/12 al 6/1, nel test chiuso dal 1/12); il 2/12 Luigi ha esteso l'idea a Capodanno, Carnevale, San Valentino, Pasqua e Halloween (senza pesce d'aprile) e ristretto Natale al 24-26/12; tutto nella 1.7.5+23, bozza nel test chiuso dal 2/12 al posto della +22 (le note di rilascio non ne parlano: è una sorpresa). Solo dentro l'app, mai sull'icona della Home. Deve essere su Play prima del 20 dicembre: arriva in produzione con la 1.7.7+25; prova sul telefono spostando la data.
3. **Armonia: colori e gradi più semplici** (variante V, decisa da Luigi il 7/12, RF-ARM-06): solo le note del giro accese, bordo avorio sulle note che suonano, tonalità appena accennata, numero sotto il nome, intervalli in modo Accordo. Nella 1.7.8+26, da provare sul telefono. Restano fuori, per scelta: gli intervalli anche in Progressione (chiesti da alcuni, scartati perché due numeri nella stessa casella confondono).
4. **Il La del violino nel diapason** (deciso da Luigi il 6/12, RF-ACC-11): al posto del tono sintetico, il La sulla corda vuota di un violino vero (University of Iowa, uso libero), intonazione raddrizzata, arcate lunghe, sala in stereo; scelto a orecchio fra molte prove (demo in `audio-demo/la-violino/`, la 28). Unito il 7/12 (PR #271), nella 1.7.8+26: da provare sul telefono e nella web app. Dall'8/12 la CI lo fa suonare da sola, sull'emulatore Android e nella web app (WebKit e Chrome): un file del violino che non si legge o non suona fa fallire la PR; il timbro resta da giudicare a orecchio.
5. **Fondazione Fossano Musica** (Luigi): colloqui per un pilota con maestri e allievi. Non serve codice.
6. **Web app: WebAssembly predefinito su Safari** (deciso da Luigi il 20/11, dopo la prova `?motore=wasm` su un iPhone; fatto l'8/12): Safari dalla 26.2 prende la versione WebAssembly da solo, un Safari più vecchio resta in JavaScript anche senza rete, `?motore=js` torna indietro. Da provare su un iPhone appena possibile (docs/web.md, prova 10), insieme alle prove 5, 7, 8 e 9 e a "Condividi" dalle Impostazioni.
7. **Web app: MP3 che non si apriva su iPhone** (trovato il 9/12 con l'MP3 di un collega di Luigi): a un MP3 senza l'intestazione che dice la durata (Xing/Info) Safari non dava mai la durata, e il Player aspettava per sempre senza dire niente. Ora la web app aggiunge l'intestazione nella copia che dà a Safari (il file non cambia) e dopo 15 secondi senza risposta dice "Questo file non si può aprire". Provato sull'iPhone con la copia pulita; da riprovare con il file originale dopo il rilascio della web app.

## Prossimi, in ordine

1. **Far conoscere Low End, spendendo poco** (deciso il 26 novembre 2026), con una versione 1.7.x senza le righe 16 e 17 delle prove sul telefono:
   - Post onesti scritti da Luigi stesso, mai da un assistente a suo nome: r/musicians, r/Bass, r/piano, r/jazz, TalkBass, Musiker-Board; in Italia i maestri tramite la Fondazione Fossano Musica. Prima si leggono le regole di ogni comunità sull'autopromozione; si dice chi ha fatto l'app e che è stata scritta con l'aiuto di assistenti AI.
   - Ogni mese i dati per paese in Play Console (installazioni, disinstallazioni, voti): le nuove lingue si scelgono da lì, non a intuito.
   - Il credito Google Ads (circa 400 €) aspetta la versione corretta e le prime recensioni; poi una prova piccola, in due o tre paesi, con un budget giornaliero basso, misurando costo per installazione e chi resta dopo una settimana.
2. **Revisione madrelingua di spagnolo, francese, tedesco e portoghese**, prima della 1.8: un foglio con le frasi in inglese, spagnolo, francese, tedesco e portoghese e le schermate, per tester madrelingua (anche a pagamento) o, meglio, musicisti. Il tedesco (testi dell'app, nomi delle note C D E … H con B = Si♭, "C-Dur" e "a-Moll", scheda Play de-DE e schermate) è stato aggiunto il 26 novembre 2026 su richiesta di Luigi e parte con la prossima release raggruppata, dopo questa revisione. Il portoghese (una sola lingua, scritta come in Brasile, che vale anche per il Portogallo; note Dó Ré Mi Fá Sol Lá Si, "Dó maior"; scheda Play pt-BR e schermate) è stato aggiunto il 2 dicembre 2026 su richiesta di Luigi, perché in Play Console arrivano installazioni dal Brasile: va nello stesso foglio di revisione e parte con la stessa release. Il 2 dicembre 2026 una prima revisione delle quattro lingue (de, fr, es, pt) fatta da assistenti AI nel ruolo di musicisti madrelingua, più due giri di controllo, ha corretto 40 testi e uniformato i termini: in ogni lingua due sole parole per il cerchio e la ghiera, la registrazione chiamata come nell'app anche nelle schede Play; le schede restano Ascolto, Écoute, Escucha (deciso da Luigi). Tedesco e portoghese sono nella 1.7.5+23 (test chiuso dal 2/12). Il 3 dicembre 2026 una seconda revisione di tutte e sei le lingue e delle schede Play (correttezza, omogeneità, lunghezza, chiarezza), con ogni testo misurato sullo schermo a 320, 360 e 412 dp e in orizzontale, ha corretto circa 170 testi; Luigi ha scelto anche "Traccia" (it), "Piste" (fr) e "Titel" (de) per il file del Player, che prima si chiamava come i brani d'esempio dell'Armonia, "Diapason" al posto di "La di riferimento", "Turnaround" al posto di "Anatole" (il francese tiene "L'Anatole") e l'inglese americano. Ora a 360 dp nessun testo è tagliato; a 320 dp si tagliano ancora alcuni nomi di accordi e progressioni in tutte le lingue, che chiedono un campo più largo. Resta da fare la revisione con musicisti madrelingua veri.
3. **Armonia: il giro al centro come uno spartito** (deciso da Luigi il 27/11, RF-ARM-18): radice ferma, nome del giro, numeri romani di tutto il giro al posto dei pallini. Il 6/12 Luigi ha scelto i numeri minuscoli per gli accordi minori (i–i–i–i, iv–iv–i–i nel blues minore; maiuscoli i maggiori e di dominante), nella 1.7.7+25. Prova sul telefono (anche testo grande), poi esce con il prossimo rilascio raggruppato.
4. **Brani e giri (1.8)**, finito il consolidamento: i test più severi del cuore dell'Armonia sono fatti (8/12, deciso da Luigi: il motore finto dei test ora spegne le voci di una registrazione buttata, come SoLoud; degli errori messi apposta in `BarLoopPlayer` e in `DroneController` ne passavano 19 su 34, ora 3: due innocui, perché SoLoud spegne comunque quelle voci, e uno che lascia una domanda aperta (cambiare ciò che non si sente, il giro in Accordo o l'accordo in Solo la nota, fa ripartire lo stesso suono da capo; si raggiunge solo con le azioni per gli assistenti); elenchi e risultati in `handoff-armonia-loop/verifica-2026-12-08/` nei file del progetto), poi P0, il giro come dato, da solo e con i test; poi l'anello delle battute (che toglie dal centro la griglia dei numeri romani). A ogni passo grande, una prova con un musicista che non conosce l'app.
5. **Salvare i brani dell'utente** ("I miei brani": l'editor per scrivere un giro proprio, salvarlo e condividerlo), **non nella 1.8 ma più avanti**: Luigi ha deciso il 7 dicembre 2026 di non farlo a breve, perché complica molto l'app (editor, salvataggio su Android e nella web app, file da condividere e da aprire). Il piano resta in `proposte/brani-e-giri/` nei file del progetto; il giro come dato (P0) della 1.8 gli prepara la strada.

## Idee, non ora

- "LLM first" con Android App Functions: da rivalutare nel 2027 (deciso il 20 novembre 2026).
- Archi nell'Armonia (idea di Luigi del 6/12): il suono continuo, o un nuovo stile di accompagnamento "Archi", con contrabbasso, violoncelli e violino veri; demo del trio sul Re in `audio-demo/la-violino/archi/`. Da valutare dopo il violino del diapason.
- Nuovi suoni per l'Armonia, dopo la 1.8: chitarra (bossa, strumming, shuffle, swing alla Freddie Green), assolo di sax, progressioni metal con batteria. Si parte da una demo della chitarra bossa.
- App nativa per iPhone: 99 € l'anno di Apple e un Mac, oppure tramite la Fondazione.
- Ghiera del tempo nell'Armonia e cerchi della stessa misura in tutte le schede: scartate per ora (9 e 13 novembre), da ripensare più avanti.
- F-Droid: compila l'app dal codice, e un'app Flutter con il motore audio in C++ richiede una ricetta di build da mantenere; la sua politica sull'AI è ancora in discussione. Da rivalutare dopo la 1.8.
- **Temperamenti storici** (Vallotti, Werckmeister III, Mesotonico, Pitagorico; idea di un utente di Reddit, studio dell'8 dicembre 2026): rimandati al 2027, o a prima se più utenti li chiedono, perché ora conta far conoscere l'app (deciso da Luigi l'8/12). Lo studio è pronto: un'impostazione sola sotto il Diapason (Temperamento e Nota di partenza), che vale per l'accordatore e per l'Armonia come il Diapason, con la scritta "Vallotti · Do" in alto a sinistra; dodici interventi elencati, rischi, le schermate dell'app vera e le demo dal motore dell'app (Stand by Me, il blues in Mi con il lupo). Restano da scegliere la scritta, quanti temperamenti, l'ordine delle note di partenza e se la partenza segue l'Armonia. Tutto in `proposte/temperamenti/` (con il prototipo, `prototipo-commit.patch.txt`) e `audio-demo/temperamenti/` nei file del progetto.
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
