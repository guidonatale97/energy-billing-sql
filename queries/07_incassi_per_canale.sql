-- Incassi per mese e canale nell'anno della data di riferimento: importo, peso del canale
-- sul mese, progressivo dell'anno per canale e ritardo medio rispetto alla scadenza.
WITH base AS (
    SELECT
        date_trunc('month', i.data_incasso) AS mese,
        i.canale,
        i.importo,
        i.data_incasso - f.data_scadenza    AS giorni_ritardo
    FROM incassi i
    JOIN fatture f ON f.fattura_id = i.fattura_id
    WHERE i.data_incasso >= date_trunc('year', CAST(:data_rif AS DATE))
      AND i.data_incasso <= CAST(:data_rif AS DATE)
),
per_canale AS (
    SELECT
        mese,
        canale,
        COUNT(*)                      AS numero_incassi,
        SUM(importo)                  AS incassato,
        ROUND(AVG(giorni_ritardo), 1) AS ritardo_medio_giorni
    FROM base
    GROUP BY mese, canale
)
SELECT
    to_char(mese, 'YYYY-MM')                                                AS mese,
    canale,
    numero_incassi,
    incassato,
    ROUND(100.0 * incassato / SUM(incassato) OVER (PARTITION BY mese), 2)   AS quota_sul_mese_pct,
    SUM(incassato) OVER (PARTITION BY canale ORDER BY mese)                 AS progressivo_anno,
    ritardo_medio_giorni
FROM per_canale
ORDER BY mese, canale;
