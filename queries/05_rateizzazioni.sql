-- Stato dei piani di rateizzazione alla data di riferimento.
-- Stato: concluso (tutte le rate pagate), decaduto (almeno due rate scadute e non pagate),
-- in ritardo (una rata scaduta e non pagata), regolare (negli altri casi).
WITH rate_alla_data AS (
    SELECT
        r.piano_id,
        r.importo,
        r.data_scadenza,
        (r.data_pagamento IS NOT NULL AND r.data_pagamento <= CAST(:data_rif AS DATE)) AS pagata
    FROM rate r
),
riepilogo AS (
    SELECT
        piano_id,
        COUNT(*)                                                                       AS rate_totali,
        COUNT(*) FILTER (WHERE pagata)                                                 AS rate_pagate,
        COUNT(*) FILTER (WHERE NOT pagata AND data_scadenza < CAST(:data_rif AS DATE)) AS rate_scadute,
        COALESCE(SUM(importo) FILTER (WHERE NOT pagata), 0)                            AS importo_residuo,
        MIN(data_scadenza) FILTER (
            WHERE NOT pagata AND data_scadenza >= CAST(:data_rif AS DATE)
        )                                                                              AS prossima_scadenza
    FROM rate_alla_data
    GROUP BY piano_id
)
SELECT
    p.piano_id,
    p.cliente_id,
    cl.ragione_sociale,
    p.importo_totale,
    s.rate_totali,
    s.rate_pagate,
    s.rate_scadute,
    s.importo_residuo,
    s.prossima_scadenza,
    CASE
        WHEN s.rate_pagate = s.rate_totali THEN 'concluso'
        WHEN s.rate_scadute >= 2           THEN 'decaduto'
        WHEN s.rate_scadute = 1            THEN 'in ritardo'
        ELSE 'regolare'
    END AS stato
FROM piani_rateizzazione p
JOIN riepilogo s ON s.piano_id = p.piano_id
JOIN clienti cl ON cl.cliente_id = p.cliente_id
WHERE p.data_creazione <= CAST(:data_rif AS DATE)
ORDER BY p.piano_id;
