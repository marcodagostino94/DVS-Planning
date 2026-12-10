# Planning DVS 51.13 — Backup Agent 2.4.1

## Novità 51.13
Le card Non eseguito hanno altezza naturale basata sul contenuto, senza estendersi per riempire la riga. La fascia CLIENTE viene mostrata quando presente. Gli altri turni mantengono il loro allineamento. Nessuna nuova SQL o modifica al Backup Agent.

## Storico variazioni
Le card mostrano tutti i passaggi della catena di variazioni, in ordine cronologico, con una riga VARIATO DAL giorno mese - MAIL (o NON UFFICIALE) per passaggio. Lo storico è ricostruito dai collegamenti esistenti: non richiede nuove SQL e non modifica i conteggi. Le note personali rimangono visibili. Le catene prive di collegamenti non possono essere ricostruite. Backup Agent 2.4.1 invariato.

## Modifiche precedenti
- Origini delle variazioni ufficiali collegate nascoste nel Planning; dati e collegamenti conservati.
- Destinazione ufficiale: nota visualizzata come VARIATO DAL giorno mese - MAIL.
- Variazioni non ufficiali: origine con X e comportamento precedente conservati.
- Origini storiche prive di collegamento: restano visibili perché non è possibile stabilirne lo stato ufficiale.
- Non eseguiti: solo produzione, programma, / e NON ESEGUITO. Orario, lavorazione, assegnazione e altre note restano nei dati.
- Conservati allineamento e riempimento delle card.
- Nessuna nuova SQL. Backup Agent 2.4.1 invariato.

## Disposizione compatta precedente
Nel Planning il turno NON ESEGUITO ha una sola diagonale / nello stesso stile della X; la nota rossa NON ESEGUITO resta visibile. I turni variati conservano la X.
La disposizione mantiene il numero massimo effettivo di turni presenti in una singola giornata della sala, senza righe riservate ai non eseguiti. Un solo turno conserva la disposizione normale e il riempimento precedente. Nei giorni con più turni, l’ordine segue l’orario; a parità d’orario i non eseguiti precedono gli altri, con criteri stabili. La diagonale e la nota non aggiungono posizioni vuote. Su iPhone resta il riempimento dell’intera altezza disponibile.
Aggiornamento dalla 51.9 aggiornata: pubblicare soltanto i file dell’app. Nessuna nuova SQL. Agent 2.4.1 invariato: non reinstallarlo se già presente. Questa modifica riguarda la visualizzazione del Planning, non l’esportazione Excel.

## Novità 51.9 — Riepiloghi
La riga del dipendente selezionato ha uno sfondo rosato e un bordo rosso persistente. I turni provvisori nel dettaglio hanno uno sfondo rosato e la dicitura rossa PROVVISORIO · Da verificare. Lo stato provvisorio resta distinto dalla conferma del turno: un provvisorio confermato rimane evidenziato finché non viene reso definitivo.
Conteggi, ore, conferme e selezione del mese invariati. Su iPhone resta la navigazione esistente dall’elenco al dettaglio con ritorno all’elenco.

## Aggiornamento dalla 51.8
Eseguire `database/006_non_eseguito_multiplo.sql` (richiede 005 già applicata), poi pubblicare i file della 51.9 aggiornata e attendere GitHub Pages. Backup Agent 2.4.1 identico: se già installato non reinstallarlo. Se provieni dalla 51.7, eseguire prima 005 e poi 006.

## Aggiornamento dalla 51.7
1. Chiudere le altre sessioni dell’app ed eseguire in Supabase SQL Editor SOLO `database/005_non_eseguito.sql`. Richiede 001–004 già applicati; non rieseguire quelli precedenti.
2. Pubblicare il contenuto della cartella con `index.html` alla radice. Attendere GitHub Pages, ricaricare e verificare Planning DVS 51.8.
3. Dalla sezione Backup scaricare e installare il nuovo Agent 2.4.1 sopra quello esistente sul Mac autorizzato, senza backup in corso. Eseguire un backup manuale di controllo.

La SQL aggiunge lo stato `is_not_executed` e aggiorna i controlli di disponibilità. I turni esistenti rimangono invariati. Pubblicare i file su GitHub non esegue la SQL. Le vecchie app non conoscono il nuovo stato: aggiornarle prima di utilizzare NON ESEGUITO.

## NON ESEGUITO / Ripristina turno
Nel menu scegliere «Non eseguito», sotto «Rendi provvisorio», anche selezionando più turni. Se sono tutti non eseguiti, compare «Ripristina turno» o «Ripristina turni». Una selezione mista viene resa interamente non eseguita; i turni già tali restano non eseguiti. La modifica multipla è atomica: se un turno fallisce, nessuno viene modificato. Il turno conserva produzione, programma, orario, stato e dati fatturabili; compare la diagonale / e la dicitura rossa NON ESEGUITO, senza cancellare le note. Il montatore viene rimosso; la sala resta libera e il turno non concorre alla presenza operativa. Resta incluso in Schema turni RAI e nei conteggi dei Variabili.

La dicitura è generata dallo stato nel database: scriverla o cancellarla nelle note non cambia lo stato. Non viene creato un altro turno. Se è la destinazione di una variazione, il collegamento rimane; le regole ufficiale/non ufficiale dello Schema turni restano valide.

Sul turno marcato il comando diventa Ripristina turno. Il ripristino viene respinto se la sala è occupata; quando riesce, il turno torna attivo senza montatore, da assegnare se necessario. Per modificare o annullare una variazione la cui destinazione è NON ESEGUITA, ripristinare prima la destinazione. Le origini già con X da variazione usano i comandi Variazione esistenti. I turni confermati devono essere sbloccati prima.

Lo spostamento tra sale mantiene lo stato e gli eventuali collegamenti. Una copia crea un turno attivo normale; il taglia/sposta conserva lo stato. Il cambio di stato usa una transazione e non il comando Annulla generico.

## Backup aggiornato
L’Agent 2.4.1 distingue `X NON ESEGUITO` da `X SPOSTATO` nell’Excel, con riempimento rosso e montatore vuoto. Il JSON conserva il nuovo campo. Restano le sette copie complete, l’anno corrente e quello successivo, ciascuno con dodici fogli mensili. Configurazione e copie precedenti restano conservate. Questa versione dell’Agent è effettivamente aggiornata rispetto alla 2.4.0.

## Visualizzazione
Conservate le card iPhone a tutta altezza della 51.7. Nessuna modifica di stile alle altre schermate, a Mac o a iPad.

## Nuovo Excel
Il file viene costruito dal programma: il vecchio template vuoto non viene più letto.
Ogni Excel contiene 12 fogli, Gennaio–Dicembre. Le settimane lunedì–domenica appartengono al mese del giovedì, come nell’app. Possono quindi essere visibili giorni dell’anno precedente o successivo. Novembre 2026 comprende 2–29 novembre; 30 novembre apre Dicembre. Il programma legge tutti i turni necessari anche ai bordi dell’anno.

Un turno occupa due celle verticali: dettagli e montatore. Per spostarlo selezionare entrambe e usare Taglia/Incolla in una coppia di celle vuote. I contenuti sono modificabili e non protetti. Le modifiche Excel non aggiornano l’app e saranno assenti dai nuovi backup, che leggono di nuovo il database. Note e collegamenti dentro Excel sono informativi, senza automazioni di variazione.

Contenuti: produzione in grassetto; programma in stampatello e grassetto; orario compatto (minuti quando necessari); lavorazione in grassetto, EDIT nero e GRAFICA/COLOR/SOUND rossi; VARIABILE e DOPPIA POSTAZIONE rossi; note complete. Montatore sotto in N. COGNOME, stampatello e grassetto. Se assente, cella vuota; CLIENTE quando previsto.

I colori derivano dal color_key di ogni turno, con le stesse corrispondenze dell’app. Le sfumature web sono rese come riempimenti Excel uniformi; Grafica/Color/Sound sono più saturi. I provvisori sono senza riempimento. I turni originali con X sono riconoscibili dallo sfondo rosso e dalla dicitura X SPOSTATO, anche se provvisori. Le destinazioni attive conservano il proprio colore.

Nomi sale grandi e uniti verticalmente. Riga separatrice con il nome della sala che segue ripetuto lungo il mese. Linea verticale spessa tra domenica e lunedì. Intestazioni e colonna sale bloccate. Ogni sala ha tante coppie di righe quanti sono i turni nel suo giorno più pieno del mese, senza accorpare o eliminare turni.

Sale 1–10, Sale 1A–5A, Remoto 1–3: corrispondenza diretta con i codici dell’app. Nessun abbinamento per somiglianza dei nomi o ordine delle righe. La fonte è la tabella shifts, insieme alla rubrica staff; la vecchia vista planning_export non decide più cosa appare nell’Excel. Una sala sconosciuta provoca un errore esplicito, senza pubblicare un backup incompleto.

I blocchi sala sono esclusi dagli Excel, ma restano nel JSON. Lo Schema turni ufficiale non è rappresentato: l’Excel è il Planning operativo, comprese le origini con X e le destinazioni delle variazioni ufficiali e non ufficiali.

## Regole di conservazione invariate
Ogni copia contiene Planning_ANNO.xlsx, Planning_ANNO_SUCCESSIVO.xlsx e il JSON dei dati, con controllo integrità. Sono mantenute le ultime sette copie complete nella cartella dell’anno in corso, indipendentemente dal giorno della settimana. Al cambio anno viene aperta la nuova cartella annuale; quella precedente non viene svuotata. Un errore nella generazione del secondo Excel non pubblica una copia parziale e non elimina copie precedenti.

Il JSON conserva i dati applicativi e i collegamenti delle variazioni. Orario automatico, autorizzazione del Mac, semaforo 24 ore e notifiche di stato restano quelli esistenti.

## Verifiche svolte
Sintassi JavaScript e Python; test delle esclusioni operative, mantenimento nello Schema turni, catene non ufficiali, rendering X/nota e serializzazione dello stato. Migrazioni 001–005 eseguite su PostgreSQL locale tramite PGlite con schema di prova: sovrapposizioni attive, rilascio sala, ripristino respinto senza modifiche parziali, snapshot obsoleto, collegamenti mantenuti, spostamento tra sale, annullamento variazione e ripetibilità della 005. Nessuna scrittura sul database reale.

Excel generati e verificati per 2026 e 2027: dodici fogli, NON ESEGUITO distinto da SPOSTATO, note conservate, montatore vuoto e riempimento rosso. Installer verificato per struttura e checksum, runtime/Payload invariato; installazione macOS e resa grafica sui dispositivi da verificare nel test dell’utente. Il browser locale non è disponibile per una verifica visiva.

Verifica 51.9: sintassi JavaScript, rendering dei Riepiloghi e confronto delle funzioni di conteggio; Installer identico alla 51.8. Aggiunta SQL 006 per operazioni multiple atomiche. Resa sui dispositivi da verificare nel test dell’utente.

Verifica azione multipla 51.9 aggiornata: SQL 006 provata su PostgreSQL locale con selezioni miste, ripristino multiplo, conflitti tra i turni ripristinati e turni esterni, rollback completo su errore o dati obsoleti. Nessuna scrittura sul database reale.

Verifica 51.13: sintassi JavaScript e casi di allineamento con input in ordine diverso, posizioni mancanti, più turni alla stessa ora, blocchi sala e sale senza non eseguiti. Verificati SVG diagonale/X e conservazione nota; SQL e installer identici alla 51.9. Verifica visiva sui dispositivi da effettuare nel test dell’utente: browser locale non disponibile.
