-- Schema di esempio per la fatturazione di un fornitore di luce e gas.
-- Tutte le tabelle sono inventate: servono a far girare le query della cartella queries/.

CREATE TABLE clienti (
    cliente_id      INTEGER PRIMARY KEY,
    ragione_sociale TEXT NOT NULL,
    tipo            TEXT NOT NULL CHECK (tipo IN ('domestico', 'business')),
    provincia       CHAR(2)
);

-- Un punto di fornitura (pod) può avere più righe: cambi offerta, rientri, ricaricamenti.
CREATE TABLE contratti (
    contratto_id INTEGER PRIMARY KEY,
    cliente_id   INTEGER NOT NULL REFERENCES clienti,
    pod          TEXT NOT NULL,
    commodity    TEXT NOT NULL CHECK (commodity IN ('luce', 'gas')),
    offerta      TEXT NOT NULL,
    data_inizio  DATE NOT NULL,
    data_fine    DATE,                       -- NULL = fornitura ancora attiva
    caricato_il  TIMESTAMP NOT NULL,
    CHECK (data_fine IS NULL OR data_fine >= data_inizio)
);

CREATE TABLE fatture (
    fattura_id     INTEGER PRIMARY KEY,
    contratto_id   INTEGER NOT NULL REFERENCES contratti,
    numero         TEXT NOT NULL UNIQUE,
    data_emissione DATE NOT NULL,
    data_scadenza  DATE NOT NULL,
    importo        NUMERIC(12, 2) NOT NULL,
    importo_pagato NUMERIC(12, 2) NOT NULL DEFAULT 0   -- valore riportato in testata dal gestionale
);

CREATE TABLE incassi (
    incasso_id   INTEGER PRIMARY KEY,
    fattura_id   INTEGER NOT NULL REFERENCES fatture,
    data_incasso DATE NOT NULL,
    importo      NUMERIC(12, 2) NOT NULL,
    canale       TEXT NOT NULL CHECK (canale IN ('sdd', 'bonifico', 'carta', 'bollettino'))
);

CREATE TABLE piani_rateizzazione (
    piano_id       INTEGER PRIMARY KEY,
    cliente_id     INTEGER NOT NULL REFERENCES clienti,
    data_creazione DATE NOT NULL,
    importo_totale NUMERIC(12, 2) NOT NULL
);

CREATE TABLE rate (
    rata_id        INTEGER PRIMARY KEY,
    piano_id       INTEGER NOT NULL REFERENCES piani_rateizzazione,
    numero_rata    INTEGER NOT NULL,
    data_scadenza  DATE NOT NULL,
    importo        NUMERIC(12, 2) NOT NULL,
    data_pagamento DATE,                     -- NULL = rata non pagata
    UNIQUE (piano_id, numero_rata)
);

CREATE INDEX idx_contratti_pod ON contratti (pod, data_inizio);
CREATE INDEX idx_fatture_contratto ON fatture (contratto_id);
CREATE INDEX idx_incassi_fattura ON incassi (fattura_id);
