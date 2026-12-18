# Roadmap di Low End

L'unico elenco di lavoro del progetto, per Luigi e per tutti gli assistenti (Claude, ChatGPT, Codex). Dice **in che ordine** si lavora; **cosa** l'app deve fare sta in [specs/requisiti.md](specs/requisiti.md). Riordinato il 18 dicembre 2026 (Luigi): tolto quello che è già in produzione; la storia resta nella cronologia di git.

Regole:

- Al massimo **due lavori in corso** alla volta.
- Un'idea nuova va in **Idee**, non subito in lavorazione.
- Una PR che chiude o cambia un punto aggiorna questo file nella stessa PR.
- Un cambio che si vede o si sente si prova sul telefono (anteprima o APK di prova) prima di unirlo; per test, documenti e pulizie basta la CI verde.
- Un rilascio ogni due o tre settimane: almeno tre giorni nel test chiuso, poi produzione graduale (20%, 50%, 100%).

## In corso

1. **La prossima build (+32)**, dopo la 1.8.2+31 in produzione dal 12/12. Dentro, tutto unito fra il 15 e il 18/12: la domanda "Cosa vuoi fare?" al primo avvio e le scorciatoie sull'icona (RF-GEN-06, RF-GEN-10) con il titolo su Play "Low End: Practice Companion"; flutter_soloud 5.6.0, material_ui 1.14.0 e record_web 2.2.1 (il microfono della web app); wakelock_plus e url_launcher sostituite da poche righe nostre (17 pacchetti in meno); "Suono continuo" che non resta più muto se toccato subito dopo l'avvio; nella web app nessun blocco dello schermo durante la preparazione del giro e il riverbero del pianoforte circa due volte più veloce; nell'Armonia una nuova tonalità o un nuovo giro chiesti durante un cambio di stile fanno calare il vecchio; riordini del codice senza nulla di visibile (il giro come dato in `HarmonyMusic`, un solo cambio in attesa, la barra delle schede divisa in pezzi). Da provare sul telefono prima del rilascio:
   - suoni come prima: metronomo, Armonia (anche partendo da una battuta della riga) e il La del violino;
   - l'app chiusa del tutto, riaperta su Suono continuo e toccata subito al centro;
   - un'installazione nuova: la domanda "Cosa vuoi fare?" e la scorciatoia dell'Armonia, che non deve mostrarla;
   - lo schermo resta acceso mentre suona e quando l'accordatore ascolta, si spegne da solo dopo lo stop; Recensisci, il link dell'orchestra e il codice sorgente si aprono;
   - schede, scorrimento fra le sezioni, gesto rapido in orizzontale, Blocca gesti, Impostazioni aperte dall'accordatore.
2. **Web app: prove sull'iPhone e sul PC dopo il rilascio** (docs/web.md): il primo suono dell'Armonia, WebAssembly predefinito su Safari (prova 10, con le prove 5, 7, 8 e 9), "Installa l'app" e "Condividi" dalle Impostazioni, l'MP3 del collega con il file originale, il passaggio A-B dopo aver ascoltato fino in fondo, lo schermo acceso, REC nel Player e l'accordatore che ascolta.

Fuori dal limite dei due lavori, perché non sono codice: la **Fondazione Fossano Musica** (colloqui di Luigi per un pilota con maestri e allievi) e **chi torna dopo il primo avvio** (circa tre settimane dopo la +32 si confrontano prime aperture e utenti attivi dopo una settimana con i numeri del 15/12: 48 prime aperture, 4 utenti attivi; restano solo proposte l'esperimento sulle schermate dello Store e una richiesta di recensione dopo qualche giorno d'uso).

## Prossimi, in ordine

1. **Far conoscere Low End, spendendo poco** (deciso il 26 novembre 2026):
   - Post onesti scritti da Luigi stesso, mai da un assistente a suo nome: r/musicians, r/Bass, r/piano, r/jazz, TalkBass, Musiker-Board; in Italia i maestri tramite la Fondazione Fossano Musica. Prima si leggono le regole di ogni comunità sull'autopromozione; si dice chi ha fatto l'app e che è stata scritta con l'aiuto di assistenti AI.
   - Ogni mese i dati per paese in Play Console (installazioni, disinstallazioni, voti): le nuove lingue si scelgono da lì, non a intuito.
   - Il credito Google Ads (circa 400 €) aspetta le prime recensioni; poi una prova piccola, in due o tre paesi, con un budget giornaliero basso, misurando costo per installazione e chi resta dopo una settimana.
2. **Le misure mai prese sul telefono**: dal tocco al suono su Android, luce del battito contro suono (30 minuti a 120 bpm), memoria, avvio a freddo. I numeri vanno in [specs/requisiti.md](specs/requisiti.md), insieme agli stati verificati.
3. **Brani e giri (1.9)**: il giro come dato è fatto (18/12, `HarmonyMusic` e `Giro`). Resta il passo visibile: toccando una casella della riga degli accordi si cambia il suo accordo (il giro diventa "Personale" e resta finché non se ne sceglie un altro, senza salvataggio). A ogni passo grande, una prova con un musicista che non conosce l'app.
4. **Salvare i brani dell'utente** ("I miei brani": scrivere un giro proprio, salvarlo e condividerlo), **non nella 1.9 ma più avanti** (deciso da Luigi il 7/12: complica molto l'app). Il piano resta in `proposte/brani-e-giri/` nei file del progetto.
5. **Revisione madrelingua di spagnolo, francese, tedesco e portoghese**: ferma dal 10/12 perché mancano madrelingua (due revisioni fatte da assistenti AI il 2 e il 3/12). Riparte se si trovano musicisti che parlano quelle lingue.

## Idee, non ora

- "LLM first" con Android App Functions: da rivalutare nel 2027 (deciso il 20 novembre 2026).
- Archi nell'Armonia (idea di Luigi del 6/12): il suono continuo, o un nuovo stile di accompagnamento "Archi", con contrabbasso, violoncelli e violino veri; demo del trio sul Re in `audio-demo/la-violino/archi/`. Da valutare dopo il violino del diapason.
- Nuovi suoni per l'Armonia, dopo la 1.9: chitarra (bossa, strumming, shuffle, swing alla Freddie Green), assolo di sax, progressioni metal con batteria. Si parte da una demo della chitarra bossa.
- App nativa per iPhone: 99 € l'anno di Apple e un Mac, oppure tramite la Fondazione.
- Ghiera del tempo nell'Armonia e cerchi della stessa misura in tutte le schede: scartate per ora (9 e 13 novembre), da ripensare più avanti.
- F-Droid: compila l'app dal codice, e un'app Flutter con il motore audio in C++ richiede una ricetta di build da mantenere; la sua politica sull'AI è ancora in discussione. Da rivalutare dopo la 1.9.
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
