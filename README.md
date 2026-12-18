# Planning DVS 51.23 — Planning sale

Tornano visibili con la X anche i turni di origine delle variazioni ufficiali già registrate.
Restano invariati disponibilità, conteggi, note, variazioni non ufficiali e non eseguiti.
Nessun nuovo SQL rispetto alla 51.22. Backup Agent 2.5.0 invariato.

# Planning DVS 51.22 — Consuntivi
Prima della pubblicazione eseguire database/010_consuntivi_mese.sql in Supabase.
La conferma verifica il mese del Planning, con settimane complete e catene di variazioni anche fuori mese.
Nessuna reinstallazione del Backup Agent 2.5.0. Nessuna modifica alle approvazioni esistenti.

## Versioni precedenti

# Planning DVS 51.21 — Backup Agent 2.5.0

Dopo la pubblicazione scaricare il nuovo pacchetto da Backup e installarlo sul Mac autorizzato. Avviare un backup manuale.
Nessuna nuova migrazione rispetto alla 51.20 con SQL fino a 009 applicati.
DVS_Backup_Storico/ANNO/giorno mese: 10 giornate distinte; una seconda esecuzione sostituisce la stessa giornata.
Al decimo giorno salvato del nuovo anno rimane l'ultima copia valida dell'anno precedente.
Gli archivi storici mancanti vengono creati una volta. I JSON correnti comprendono tutte le annualità e le approvazioni dei consuntivi.
Il file backup-completo.json contiene le impronte di controllo. Modificare una copia degli Excel fuori dall'archivio.
Excel: 12 mesi, 15 sale e Remoto 1–4, grafica Rev5, note e storico variazioni. Blocchi sala conservati nel JSON.

## Storico

# Planning DVS 51.20

Remoto 4 nel Planning, dashboard, selettori e stampa. Prima della pubblicazione eseguire database/009_remoto_4.sql dopo 001–008. Backup Agent invariato: export Excel di Remoto 4 non verificato.

# Planning DVS 51.19

Resoconto dipendenti: intera riga verde per chi ha tutti i turni del mese confermati. Righe bianche anche in caso di conferma parziale. Selezione con bordo rosso. Nessun nuovo SQL.

# Planning DVS 51.18

Consuntivi ordinati con produzioni non RAI prima e RAI dopo; ordine alfabetico per produzione e programma nei due gruppi. Vale anche per il selettore. Conteggi e approvazioni invariati. Nessun nuovo SQL.

# Planning DVS 51.17

Nei Consuntivi le card Grafica, Color e Sound hanno colori più intensi. Edit e turni provvisori mantengono lo stile precedente. Nessun nuovo SQL; Backup Agent invariato.

# Planning DVS 51.16

Ripristinata la visibilità dei separatori settimanali nei Consuntivi: linee rosse da 2 px. Nessun nuovo SQL rispetto alla 51.15, Backup Agent invariato.

# Planning DVS 51.15 — Correzioni Consuntivi

Eseguire su Supabase `database/008_annulla_consuntivo.sql` dopo la 007 già applicata. Poi pubblicare i file e ricaricare l’app.

- Separatore settimanale sottile e contenuto confinato alle card.
- Orario nascosto solo nelle card: ore e contemporaneità ancora calcolate sugli orari.
- Righe ordinate con preferenza stabile per la sala fisica, senza aumentare il totale per i cambi sala. Quando una riga è già occupata da un turno sovrapposto viene usata una riga libera.
- Pulsante Annulla approvazione con conferma: elimina solo la conferma, non i turni. Controlla che l’approvazione non sia stata sostituita nel frattempo.
- Backup Agent invariato.

Verifica: sintassi JavaScript e test di continuità delle doppie postazioni con identificativi in ordine diverso; cambi sala con un solo turno giornaliero mantengono una sola riga. Ore e conteggi invariati. Resa finale Safari da verificare sul dispositivo.

## Documentazione delle funzioni introdotte nella 51.14

# Planning DVS 51.14

## Installazione
1. In Supabase SQL Editor eseguire `database/007_consuntivi.sql` (presuppone gli aggiornamenti 001–006 già applicati). È ripetibile, abilita RLS sulla nuova tabella e non elimina né modifica i turni esistenti.
2. Pubblicare il contenuto dello ZIP nel repository dell’app come di consueto e attendere GitHub Pages.
3. Ricaricare l’app. Nella sezione Consuntivi verificare un programma/mese e usare “Conferma consuntivo”.

Il sito e il database reali non sono stati modificati durante la preparazione del pacchetto.

## Consuntivi
Vista mensile per produzione e programma, con selettori mese, anno e programma. “Tutti i programmi” mostra sezioni successive, ognuna con griglia e totali propri. Stesse settimane del Planning: lunedì–domenica, assegnate al mese del giovedì. I giorni appartenenti ad altri mesi sono etichettati e conteggiati separatamente nell’annotazione sotto i totali.

Le righe non identificano sale fisiche: turni consecutivi condividono la stessa riga; turni sovrapposti occupano righe diverse. Il massimo delle sale contemporanee non aumenta se un programma cambia numero di sala. Ogni turno, compresi quelli non eseguiti fatturabili, contribuisce al conteggio contrattuale delle sale. DP identifica una sala con doppia postazione, non due sale; le ore rappresentano la durata del turno e non vengono raddoppiate.

Totali: turni, ore, settimane con almeno un turno, massimo sale contemporanee e numero di turni con doppia postazione. Non eseguiti e provvisori sono inclusi e riconoscibili. Nessun blocco sala nei conteggi.

Le variazioni seguono la logica ufficiale già utilizzata dallo Schema turni: una sola voce per catena, variazione ufficiale nella nuova data, non ufficiale nell’ultima collocazione ufficiale. Gli orari UFFICIAL… nelle note sono rispettati; eventuali orari ambigui sono segnalati e impediscono la conferma fino alla correzione.

Su iPhone la griglia mensile scorre orizzontalmente all’interno del riquadro; pagina e totali rimangono adattati allo schermo.

## Approvazione condivisa
Un’approvazione distinta per programma, produzione e mese, con nome del profilo selezionato e data/ora registrata dal server. È disponibile ai profili dell’app: non è introdotto un nuovo ruolo esclusivo “capo”, né un’autenticazione aggiuntiva.

Confermare richiede connessione, aggiornamento SQL 007 e dati salvati. Il server confronta i dati letti dall’app con quelli correnti prima di registrare la conferma: se nel frattempo sono cambiati, rifiuta l’approvazione e richiede una nuova verifica.

Le modifiche ai turni del periodo o ai turni/collegamenti della catena approvata invalidano la conferma nel database, anche se arrivano da una vecchia versione dell’app. Compare “Modificato dopo l’approvazione · Da riconfermare”, mantenendo nome e data dell’ultima approvazione. Anche una correzione successivamente annullata richiede riconferma. Per prudenza, cambiamenti dei dettagli di un turno incluso (anche sala, note o montatore) richiedono nuova verifica. Una modifica a un altro programma non invalida il consuntivo.

L’approvazione non blocca la modifica dei turni. La riconferma sostituisce la precedente conferma: non è uno storico completo delle approvazioni.

## Navigazione
Nuove icone vettoriali coerenti con il riferimento approvato. “Riepiloghi” rinominato “Resoconto dipendenti”, comprese intestazioni, navigazione iPhone e rimando nell’esportazione PDF. Funzioni del resoconto invariate.

## Backup Agent
Installer incluso invariato: versione 2.4.1. Non è richiesta una nuova installazione dell’agent per questa versione dell’app. Rimangono le sette copie, Excel anno corrente e successivo e JSON, con le regole già presenti. L’aggiornamento della grafica Excel resta separato.
La nuova tabella `consuntivo_approvals` è salvata su Supabase; non è inclusa nell’export JSON dell’agent 2.4.1. I consuntivi sono ricostruibili dai turni, le conferme richiedono un backup della nuova tabella per conservarle in un ripristino completo del database.

## Verifiche 51.14
Verificati su dati dimostrativi: conteggi, settimane di confine, turni consecutivi e contemporanei, indipendenza dalla sala fisica, non eseguiti, doppia postazione, provvisori e catene ufficiali/non ufficiali. Migrazione 007 provata su PostgreSQL locale tramite PGlite: esecuzione ripetuta, conferma, invalidazione persistente, rifiuto di dati obsoleti e lettura protetta da RLS. Vista desktop e viewport iPhone controllate in Chromium, senza errori JavaScript né overflow orizzontale della pagina. Su desktop largo il mese entra interamente; su iPhone scorre solo la griglia. La resa nativa Safari/iPhone va verificata sui dispositivi.
