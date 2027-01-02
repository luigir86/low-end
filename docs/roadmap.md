# Roadmap di Low End

L'unico elenco di lavoro del progetto, per Luigi e per tutti gli assistenti (Claude, ChatGPT, Codex). Dice **in che ordine** si lavora; **cosa** l'app deve fare sta in [specs/requisiti.md](specs/requisiti.md). Riordinato il 18 dicembre 2026 (Luigi): tolto quello che è già in produzione; la storia resta nella cronologia di git.

Regole:

- Al massimo **due lavori in corso** alla volta.
- Un'idea nuova va in **Idee**, non subito in lavorazione.
- Una PR che chiude o cambia un punto aggiorna questo file nella stessa PR.
- Un cambio che si vede o si sente si prova sul telefono (anteprima o APK di prova) prima di unirlo; per test, documenti e pulizie basta la CI verde.
- Un rilascio ogni due o tre settimane: almeno tre giorni nel test chiuso, poi produzione graduale (20%, 50%, 100%).

## In corso

1. **La prossima build, 1.9.4 (44)**, dopo la 1.8.10+39 in produzione dal 25/12; la 1.9.0 (40) in bozza sul test interno dal 28/12 mattina, la 1.9.1 (41) dal 28/12 sera con le PR #375-#378 (cassetto delle battute, onda veloce del Player, Turnaround tolto, − accanto a + in accordatore e metronomo), tutte approvate da Luigi, la 1.9.2 (42) dal 28/12 sera con il bordo del cassetto corretto (#380), la 1.9.3 (43) dal 29/12 con il menu ⋮ nell'elenco dei brani e *Importa › Da un link* con un campo (#381); la 1.9.4 (44) dal 1/1/2027 con la web app affidabile su Safari (#382, il cui codice comune arriva anche su Android) e flutter_soloud 5.6.2; note di rilascio scritte per chi viene dalla 1.8.10. Dentro tutto il ramo parallelo (PR #359-#373) portato su `main` il 28/12: i brani propri (RF-ARM-22, 23 e 24) con link e QR, i quattro giri nuovi, il nuovo anello del Player e le correzioni delle otto revisioni del 27/12. Luigi ha provato sul telefono l'APK della #369; il Player della #370 e i giri della #371 e #372 si provano con questa build. Controllo di librerie, sicurezza e licenze del 28/12: tutto aggiornato, aggiunte le licenze di qr e zxing2 (#373); ricontrollato il 29/12 e il 1/1/2027 (Flutter 3.50.4, Gradle 9.9.4, AGP 9.5.3, Kotlin 2.4.21, azioni e pacchetti all'ultima versione; unico aggiornamento flutter_soloud 5.6.2).
2. **Web app affidabile su Safari** (chiesto da Luigi il 31/12: per ora è l'unica strada per l'iPhone): corretti undici difetti trovati nel motore di Safari, ognuno con la sua prova (RF-WEB-02, 06 e 07, RF-BG-03); restano le prove 11, 12 e 13 di docs/web.md su un iPhone vero. Poi le **prove sull'iPhone e sul PC dopo il rilascio** (docs/web.md): il primo suono dell'Armonia, WebAssembly predefinito su Safari (prova 10, con le prove 5, 7, 8 e 9), "Installa l'app" e "Condividi" dalle Impostazioni, l'MP3 del collega con il file originale, il passaggio A-B dopo aver ascoltato fino in fondo, lo schermo acceso, REC nel Player e l'accordatore che ascolta.

Fuori dal limite dei due lavori, perché non sono codice: la **Fondazione Fossano Musica** (colloqui di Luigi per un pilota con maestri e allievi) e **chi torna dopo il primo avvio** (circa tre settimane dopo la prossima build in produzione si confrontano prime aperture e utenti attivi dopo una settimana con i numeri del 15/12: 48 prime aperture, 4 utenti attivi; restano solo proposte l'esperimento sulle schermate dello Store e una richiesta di recensione dopo qualche giorno d'uso).

## Prossimi, in ordine

1. **I brani propri** (RF-ARM-22, 23 e 24; deciso da Luigi il 26/12, al posto di "Personalizzazione temporanea delle progressioni" e di "Salvare i brani dell'utente", rimandata il 7/12): scrivere un brano da zero o da un esempio, salvarlo, condividerlo con un link. **Costruito sul ramo parallelo** (thread "Creare e modificare brani custom"), da provare sul telefono. Il 27/12 otto revisioni hanno guardato le quattro schede del ramo, e le loro correzioni ci sono tutte, con quelle pensate per la versione dopo (thread "Ordinare i risultati delle otto revisioni"): riprese mai perse, giro e luce a tempo, accordatore che si legge, centro dell'Armonia a grandezza piena, tonalità con il bemolle nei brani, disegno più leggero, lettore di schermo sulle quattro schede, microfono nella web app. Il 27/12 si sono aggiunti, chiesti da Luigi: l'artista, *Ripristina gli accordi*, la condivisione con un QR e *Importa* da un'immagine. Il 28/12 la pagina del brano ha tutto ciò che il brano è in due righe, con le battute da un menu, l'artista chiuso finché non serve, e il numero di battuta accanto a ogni riga. Il 28/12 quattro giri nuovi, scelti da Luigi a orecchio sulle demo (thread "Valutare brani e progressioni da aggiungere"): Canone di Pachelbel, misolidio, ciclo delle quinte minore e blues jazz, ognuno con il suo brano d'esempio (RF-ARM-05), poi una revisione di tutti i giri e i brani (thread "Revisionare progressioni e brani offerti"): accordi di Fly Me to the Moon, Canone ad accordi tenuti, nomi del menu. Sempre il 28/12 Luigi ha tolto il turnaround I–VI–ii–V, doppione del ii–V–I e confuso con Rhythm changes (thread "Chiarire Turnaround e Rhythm changes"): i giri sono tredici, e la schermata dello Store con il menu va rifatta. Il 29/12 l'elenco *I miei* ha un menu ⋮ accanto a ogni brano con *Modifica brano*, *Duplica* ed *Elimina* (Luigi non aveva trovato *Elimina* nella pagina del brano; variante A scelta sulla simulazione), e *Importa › Da un link* apre una finestra con un campo dove incollare il link e vedere il brano trovato prima di aprirlo; da provare sul telefono. **Si provano insieme, con un solo APK**. Dopo l'unione su `main`: provare dal vero il link con l'app dallo Store, dal browser e dall'iPhone, e una prova con un musicista che non conosce l'app.

## Idee, non ora

- Un blues jazz con due accordi per battuta (dopo Rhythm changes, 19/12).
- "LLM first" con Android App Functions: da rivalutare nel 2027 (deciso il 20 novembre 2026).
- Archi nell'Armonia (idea di Luigi del 6/12): il suono continuo, o un nuovo stile di accompagnamento "Archi", con contrabbasso, violoncelli e violino veri; demo del trio sul Re in `audio-demo/la-violino/archi/`. Da valutare dopo il violino del diapason.
- Nuovi suoni per l'Armonia, dopo la 1.9: chitarra (bossa, strumming, shuffle, swing alla Freddie Green), assolo di sax, progressioni metal con batteria. Si parte da una demo della chitarra bossa.
- App nativa per iPhone: 99 € l'anno di Apple e un Mac, oppure tramite la Fondazione.
- Ghiera del tempo nell'Armonia: scartata per ora (9 e 13 novembre), da ripensare più avanti. I cerchi uguali in tutte le schede sono stati ripresi il 20/12 in un altro modo (stesso centro di 85 dp, anelli divisi per sezione) nel thread "Allineare il cerchio del Player all'Armonia".
- F-Droid: compila l'app dal codice, e un'app Flutter con il motore audio in C++ richiede una ricetta di build da mantenere; la sua politica sull'AI è ancora in discussione. Da rivalutare dopo la 1.9.
- **Temperamenti storici** (Vallotti, Werckmeister III, Mesotonico, Pitagorico; idea di un utente di Reddit, studio dell'8 dicembre 2026): rimandati al 2027, o a prima se più utenti li chiedono, perché ora conta far conoscere l'app (deciso da Luigi l'8/12). Lo studio è pronto: un'impostazione sola sotto il Diapason (Temperamento e Nota di partenza), che vale per l'accordatore e per l'Armonia come il Diapason, con la scritta "Vallotti · Do" in alto a sinistra; dodici interventi elencati, rischi, le schermate dell'app vera e le demo dal motore dell'app (Stand by Me, il blues in Mi con il lupo). Restano da scegliere la scritta, quanti temperamenti, l'ordine delle note di partenza e se la partenza segue l'Armonia. Tutto in `proposte/temperamenti/` (con il prototipo, `prototipo-commit.patch.txt`) e `audio-demo/temperamenti/` nei file del progetto.
- **Importare i brani di iReal Pro** (idea di Luigi del 19/12, valutazione nel thread "Valutare l'importazione dei brani iReal"): aprire un link `irealb://` o una playlist e aprire il brano nella pagina di RF-ARM-23, da salvare o no. Si appoggia ai brani propri, che però arrivano a 12 battute: i brani veri di iReal ne hanno quasi sempre 32; i due accordi per battuta che servono al jazz ci sono dal 19/12. Low End apre solo i link dell'utente e non include mai brani di iReal; "iReal" non va nel titolo dell'app né sullo Store. Primo passo, se si riprende: misurare su una playlist vera quanti brani entrano così come sono.
- Brani propri di **16 battute** o più (26/12): la prima richiesta probabile; i dati lo permettono già, manca un modo chiaro di mostrarli.
- Dalle otto revisioni del 27/12, consigliate non ora: un menu ⋮ per ogni brano, le corde a vuoto al centro dell'accordatore (prima un'anteprima), le battute già suonate di un altro colore. Più avanti anche i test su un telefono vero della lettura delle onde di MP3 e M4A (Robolectric non decodifica l'audio).
- Un'impostazione per scegliere il microfono, se la registrazione con cuffie Bluetooth dovesse ancora prendere quello sbagliato.

## No, deciso di non fare

- Un lettore di QR con la fotocamera dentro l'app: la fotocamera del telefono lo fa già, e Low End chiederebbe un permesso in più (27 dicembre 2026).
- Partiture PDF, MusicXML, MIDI.
- Account, cloud, server, tracciamento.
- Donazioni.
- IzzyOnDroid: rifiuta le app scritte anche in parte con assistenti AI, come Low End (politica di inclusione, controllato il 26 novembre 2026).
- Altri negozi (Samsung Galaxy Store, Huawei AppGallery) e APK su GitHub: più lavoro a ogni rilascio per pochi utenti in più; restano Google Play e la web app per iPhone (deciso il 26 novembre 2026).
- Servizi di test a pagamento (12 tester per 14 giorni): l'app è già in produzione e i tester non sono musicisti.
- Punteggi e gamification.
- Tema chiaro: l'app è sempre scura.
- Ritmi del metronomo (clave, bossa).
- Il vamp dorico (i7–IV7, Oye Como Va) e All Blues tra i giri: il primo non convince Luigi; All Blues vive della figura fissa del basso e del ♯9, che l'app non ha (28 dicembre 2026). I giri di 16 e 32 battute del Real Book, per ora: il giro che caratterizza un brano serve più della forma intera.
- Un'impostazione di bilanciamento dei volumi.
- Backup o file di esportazione dei brani propri: chi vuole una copia se la manda con *Condividi* (deciso il 26 dicembre 2026).
- Timbri diversi per il tono continuo.
- Riscrivere da capo il motore audio: solo correzioni mirate, ognuna dimostrata prima da un test che fallisce.
