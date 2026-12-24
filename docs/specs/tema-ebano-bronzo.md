# Temi a quattro colori: Rosso e Ebony & Bronze

Decisione di Luigi dell'8 novembre 2026 (proposta "Simula tema colori"). L'accento proposto era l'ottone `#B8924E`; dopo il confronto delle anteprime Luigi ha scelto il bronzo originale dell'app `#D4A373`, più caldo (anteprime in `preview/ebony-brass/confronto_accenti.png` dei file di progetto). Sostituisce
la scelta del solo accento ([colore-accento](../archivio/colore-accento.md)) e le varianti
interne Wood&Brass / Anthracite ([varianti-tema](../archivio/varianti-tema.md)): il vecchio
codice Wood&Brass è stato tolto.

## Quattro colori

Un tema è un `BrandPalette` in `lib/app/brand.dart`, fatto di quattro colori:

| Ruolo | Rosso (7 novembre) | Ebony & Bronze (attivo) |
| --- | --- | --- |
| `brand`: fondo di icona e avvio | Rosso FFM `#A6282C` | Ebano caldo `#18140F` |
| `accent`: tutto quello che si tocca (pulsanti, onda del Player), titoli, riga delle schede | Rosso FFM `#A6282C` | Bronzo `#D4A373` |
| `dark`: fondo delle schermate | Antracite `#242424` | Ebano caldo `#18140F` |
| `light`: scheda aperta, quello che è attivo (in versione calda, vedi sotto), leone | Grigio chiaro `#ECECE9` | Avorio `#F1E8D5` |

Il leone usa il colore chiaro; in Ebony & Bronze l'avorio caldo `#EDDEC6` (`mark`). L'ebano è un po' più caldo di un nero neutro (`#18140F`, era `#141312` fino al 9 novembre 2026); icona e immagine dello store hanno dietro il leone un alone morbido dell'accento (`glow`, `glowMid`), anche nell'icona adattiva Android (`drawable/ic_launcher_tile.xml`). Il tema rosso conserva il suo leone avorio
`#FFF5E3` con il campo facoltativo `mark` (il quinto colore, solo dove serve).
Allo stesso modo il campo facoltativo `active` dà un colore proprio a quello che
è attivo: Ebony & Bronze usa l'avorio caldo `#EDDEC6` (avorio con il 15% di
bronzo); senza `active` è `light`. `activeSoft` è il secondo avorio, `#BFA782`;
senza, è `active` al 70% verso `dark`.

## Bronzo si tocca, avorio è attivo (23 dicembre 2026)

Scelto da Luigi dopo quattro prove a confronto ("Prova4"). Una regola sola per
tutta l'app:

- **Bronzo (`pressFill`): quello che si tocca.** Tutti i pulsanti che fanno una
  cosa (TAP, −, +, stile, brani, condividi, quelli
  delle Impostazioni), le maniglie A e B
  con il loop spento. Anche i piccoli accenti: titoli delle sezioni, icone
  d'invito nei cerchi, puntino della tonica, riga sopra le schede, la velocità
  del Player diversa da 100%.
- **Avorio (`activeFill`): quello che è attivo.** Il primo battito, la
  fondamentale e la battuta che suonano, la nota o la battuta scelta (bordo), la
  riga scelta dei menu, il passaggio A-B mentre gira, gli interruttori accesi. Il
  pallino di una sezione che suona invece è bronzo: sull'icona avorio della
  scheda aperta l'avorio si perdeva.
- **Secondo avorio (`secondary`): attivo accanto alla cosa principale.** Gli
  altri battiti, le altre note dell'accordo e l'onda del Player. È più scuro e caldo: l'avorio
  soltanto spento sembrava grigio.
- **Pulsante a due stati** (il diapason, il loop del Player): spento ha solo il bordo e l'icona bronzo, ed è tondo;
  acceso è avorio e squadrato. Lo stato si legge dal colore, dalla forma e dal
  lettore dello schermo ("acceso/spento"). Il loop resta col bordo bronzo,
  tondo, anche con A segnata e B da segnare: avorio solo quando il loop è
  acceso (Luigi, 24 dicembre, dopo aver provato un bordo avorio a metà strada).
- **REC** è come un pulsante a due stati spento: solo bordo bronzo, con il
  puntino terracotta. Mentre registra al suo posto c'è lo Stop, terracotta e
  squadrato (Luigi, dopo la prova sul telefono del 23 dicembre).
- **La scala del tempo** ha le tacche nei colori del testo e dei bordi e il
  segno fermo bronzo. Ha preso il posto della ghiera, provata in bronzo e in
  legno scuro sul telefono (Luigi, 23 dicembre).

`LowEndBrand.palette` è l'unico punto di scelta; nessuna impostazione per chi usa
l'app. `LowEndTheme.forPalette` ricava tutto il resto in `lib/app/theme.dart`:
superfici, bordi, tasti spenti e testo attenuato sono miscele di `dark` e
`light` (grigi caldi con l'ebano, neutri con l'antracite); il disco dei
quadranti è `dark` stesso (era scurito dell'11% fino al 9 novembre 2026); il fondo prima di Flutter (`startup`, anche la barra del
browser della web app) è `dark` stesso (era scurito del 33%). Testo sui riempimenti: l'inchiostro chiaro o scuro più leggibile, quindi
ebano sul bronzo. Le schede stanno sul fondo (ebano), sotto una sola riga sottile
dell'accento che sfuma verso il fondo per 12 dp (`NavigationEdge`, finisce
prima delle icone); niente riga sotto le schede né fascia dell'accento in alto,
dove il fondo arriva fino alla barra di stato (9 novembre 2026). Solo icone: quella aperta è avorio con l'icona piena, le altre grigio caldo
(più di 4,5:1); il pallino di una sezione che suona è bronzo con un anello di ebano, per staccarsi dall'icona aperta, che è avorio (Luigi, 24 dicembre 2026, dopo averlo provato avorio sul telefono).
Sotto l'icona aperta c'è la sua ombra, una copia grigio-calda scura (ebano
con il 22% dell'avorio) spostata di 3 dp in basso a destra, come Threads segna
la scheda aperta (scelta da Luigi il 20 dicembre 2026 al posto della pillola
di Material 3, provata lo stesso giorno; un'ombra bronzo confondeva), senza
nomi sotto le icone. Vale per la barra in basso e per il rail in orizzontale.

Calore (9 novembre 2026): con il campo facoltativo `tint` i grigi si mescolano
da `dark` verso un colore proprio invece che verso `light`; Ebony & Bronze usa
la sabbia `#E3C9A6` (avorio con il 40% di bronzo), così bordi, riempimenti
scuri, testo attenuato e strobo a riposo sembrano legno e sabbia, non grigio.
Il testo è un bianco avorio `#F2E9DA`, l'errore e il REC sono terracotta
`#E8735F`, la forma d'onda del Player è bronzo (avorio fino al 23 dicembre). Lo strobo a
riposo resta molto meno saturo dei verdetti.

Restano uguali in ogni tema: i colori del verdetto dell'accordatore (salvia
`#A9BC8B`, miele `#DEC27A`, terracotta `#E8735F` come il REC), il testo avorio, Edwin,
forme, misure e disposizione.

## Forme morbide (10 dicembre 2026)

Tutta l'app ha la stessa morbidezza, senza spigoli vivi:

- **Cerchi**: ogni settore (battiti del metronomo, note di Armonia, blocchi dello strobo dell'accordatore) ha gli angoli arrotondati. Il raggio è il 10% dello spessore dell'anello, al massimo 6 dp e al massimo un quinto del lato più corto del settore; gli angoli verso il centro sono il 70% di quelli esterni, perché il bordo interno si legga come un cerchio. Lo spazio tra i settori è 0,06 rad (prima 0,05). `DialGeometry.roundedSegment` in `lib/widgets/dial.dart`.
- **Pulsanti**: a pillola, alti come prima; mentre sono premuti si squadrano, come in Material 3 Expressive, con le forme di Material (`StyleVariant.material3Expressive`, misura media: raggio 12 dp premuto, 16 dp per un pulsante a due stati acceso). Deciso da Luigi il 23 dicembre 2026; il 10 dicembre era stato scartato.
- **Campi a tendina**: raggio 12 dp (la forma media di Material 3), `LowEndShape.fieldRadius`.
- **Riga scelta** dei menu e dei fogli (tempo, misura): la stessa fascia avorio con la spunta, raggio 12 dp come i campi (era 4; 20 dicembre 2026).
- **Interruttori**: acceso, il cursore porta una spunta avorio, come nelle impostazioni di Android (20 dicembre 2026).
- **Cerchio di attesa**: estremità tonde, come lo disegna Material oggi (20 dicembre 2026).
- **Avvisi**: avorio con il testo in ebano; l'azione («Riprendi») in bronzo scurito fino a leggersi sull'avorio (`inversePrimary`, 20 dicembre 2026).
- Niente animazioni a molla e niente pulsanti più alti: di Material 3 Expressive c'è solo il cambio di forma.

## Contrasti (Ebony & Bronze)

Il primo battito e la fondamentale si staccano dagli altri di circa 1,75:1 (con
bronzo e sabbia era 1,08:1), oltre che per la larghezza e il grassetto.

Testo ebano sul bronzo 7,5:1; avorio su ebano 15:1; bronzo sul disco 8,3:1; schede
non scelte sull'ebano circa 6:1; verdetti sull'ebano tra 6,6:1 e 11:1.
`test/theme_test.dart` controlla entrambi i temi.

## Sezioni a gruppi

Nelle Impostazioni e nei Brani d'esempio, come nelle impostazioni di Android
16 (scelto da Luigi il 20 dicembre 2026): il titolo della sezione è in bronzo;
ogni riga sta su un blocco di `surfaceContainerHighest`, staccato di 2 dp dal
successivo, con gli angoli di 16 dp alle due estremità del gruppo e di 4 dp fra
una riga e l'altra; i blocchi rientrano di 12 dp dai bordi e le righe hanno
12 dp di margine dentro il blocco (`SectionGroup(grouped: true)`,
`lib/widgets/section_group.dart`). Prima c'era il titolo avorio sopra un filo
bronzo che sfumava nell'ebano (27/11), che resta disponibile per una lista
semplice.

Il titolo della pagina delle Impostazioni è a 22 (`titleLarge`), in grassetto:
fino al 20/12 usciva a 14, perché il suo stile partiva da
`Typography.material2021().black`, che porta i colori ma non le misure.

## Icona e avvio

`flutter test tool/make_icons_test.dart` rigenera icone Android/PWA/store,
fondi XML Android, fondo e `theme-color` della pagina web e `background_color`
/ `theme_color` del manifest dal tema scelto. Il disegno del leone è quello
approvato, cambia solo il colore. Con il tema rosso il generatore ricrea
esattamente i file del 7 novembre. CI esegue il generatore prima di test e build.

## Tornare al rosso

In `lib/app/brand.dart` impostare `static const palette = red;`, eseguire
`flutter test tool/make_icons_test.dart` e
`flutter test test_screenshots/store_screenshots_test.dart --update-goldens`,
poi ricompilare.
