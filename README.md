# energy-billing-sql

Raccolta di **query PostgreSQL per la fatturazione e il credito** di un fornitore di luce e gas: forniture attive senza duplicati, churn mensile, aging dello scaduto, quadratura degli incassi, rateizzazioni, classificazione dei clienti. Ogni query ha i suoi test, con risultati attesi calcolati a mano.

> Schema e dati sono inventati: `generate_data.py` li crea con seed fisso.

## Il problema

Le richieste al reparto dati di una utility si somigliano: quanti punti di fornitura sono attivi oggi, quanti ne sono usciti nel mese, chi non paga e da quanto, se gli incassi quadrano con le fatture. Scritte di fretta, queste query sbagliano quasi sempre negli stessi punti:

- lo stesso pod compare più volte (cambi offerta, ricaricamenti) e viene contato due volte;
- un cambio offerta finisce tra le cessazioni e gonfia il churn;
- lo scaduto calcolato sullo stato di oggi non ridà i numeri della chiusura del mese scorso;
- un `LEFT JOIN` sugli incassi moltiplica le righe e i totali non tornano.

Qui ogni query affronta uno di questi casi e un test lo verifica su dati piccoli e leggibili.

## Le query (`queries/`)

| File | Cosa restituisce | Tecnica |
|---|---|---|
| `01_forniture_attive.sql` | Forniture attive alla data, una riga per pod | `ROW_NUMBER()` per scegliere il contratto valido più recente |
| `02_churn_mensile.sql` | Attivi a inizio mese, cessati e churn % sugli ultimi 12 mesi completi | `generate_series`, `NOT EXISTS`, `FILTER` |
| `03_aging_insoluti.sql` | Scaduto per cliente nelle fasce 1-30, 31-60, 61-90, oltre 90 giorni | aggregati condizionali, residuo ricostruito alla data |
| `04_controllo_saldi.sql` | Fatture che non quadrano con gli incassi e motivo | CTE, `HAVING` per i duplicati |
| `05_rateizzazioni.sql` | Stato di ogni piano: concluso, regolare, in ritardo, decaduto | aggregati con `FILTER`, `CASE` |
| `06_classificazione_clienti.sql` | Ogni contratto come nuovo, già cliente o rientro | finestra `ROWS BETWEEN UNBOUNDED PRECEDING AND 1 PRECEDING` |
| `07_incassi_per_canale.sql` | Incassi per mese e canale, quota sul mese, progressivo, ritardo medio | `SUM() OVER` per quota e progressivo |

Tutte le query ricevono la data di riferimento nel parametro `:data_rif`.

## Struttura

| File | Ruolo |
|---|---|
| `schema.sql` | Tabelle: clienti, contratti, fatture, incassi, piani di rateizzazione, rate |
| `queries/` | Le sette query |
| `generate_data.py` | Crea le tabelle e le riempie con 300 clienti finti, anomalie comprese |
| `run_queries.py` | Esegue tutte le query e salva `output/report.xlsx`, un foglio per query |
| `tests/fixture.sql` | Dati di prova scritti a mano, con un commento per ogni caso particolare |
| `tests/test_queries.py` | Test con pytest: 13 controlli sui risultati attesi |
| `docker-compose.yml` | PostgreSQL 16 in locale per provare il progetto |

## Come eseguirlo

Servono Python 3.11 e Docker (oppure un PostgreSQL già installato).

```bash
docker compose up -d
cp .env.example .env
pip install -r requirements.txt
python generate_data.py
python run_queries.py --data 2026-06-30
pytest
```

I test caricano schema e dati di prova in uno schema temporaneo e lo eliminano alla fine: non toccano le tabelle create da `generate_data.py`.

Per lanciare una query da `psql` basta passare la data come variabile:

```bash
psql -v data_rif="'2026-06-30'" -f queries/03_aging_insoluti.sql
```

## Scelte tecniche

- **Data di riferimento come parametro**: aging e rateizzazioni ricostruiscono la situazione a quella data usando solo incassi e pagamenti registrati fino ad allora. La stessa query serve per oggi e per rifare una chiusura passata.
- **Churn sul pod e non sul contratto**: un pod è cessato se era attivo il primo del mese e non lo è il primo del mese dopo. Un cambio offerta chiude un contratto e ne apre un altro sullo stesso pod, quindi non conta.
- **Aggregare prima di unire**: gli incassi vengono sommati per fattura in una CTE e solo dopo confrontati con la testata, così una fattura con tre incassi non pesa tre volte.
- **Test su dati scritti a mano**: otto contratti e nove fatture, ognuno con un motivo per esserci (il ricaricamento, l'incasso doppio, il pagamento arrivato dopo la data). Il risultato atteso si controlla a mente.
- **PostgreSQL vero nei test**: le query usano `FILTER`, `generate_series` e `DATE 'infinity'`. Provarle su SQLite avrebbe richiesto di riscriverle.

## Possibili miglioramenti

- Viste materializzate per aging e churn, aggiornate a fine giornata.
- Churn anche per commodity, offerta e provincia.
- Esecuzione dei test a ogni push con GitHub Actions e PostgreSQL come servizio.
- Tabella calendario al posto di `generate_series`, per gestire i giorni lavorativi nelle scadenze.
