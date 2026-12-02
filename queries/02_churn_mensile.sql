-- Churn mensile dei punti di fornitura negli ultimi 12 mesi completi.
-- Un pod è attivo in un giorno se almeno un contratto lo copre. È cessato nel mese se era
-- attivo il primo giorno del mese e non lo è più il primo giorno del mese successivo:
-- così un cambio offerta (contratto chiuso e riaperto sullo stesso pod) non conta come uscita.
WITH mesi AS (
    SELECT
        CAST(g AS DATE)                      AS inizio_mese,
        CAST(g + INTERVAL '1 month' AS DATE) AS inizio_mese_successivo
    FROM generate_series(
        date_trunc('month', CAST(:data_rif AS DATE)) - INTERVAL '12 months',
        date_trunc('month', CAST(:data_rif AS DATE)) - INTERVAL '1 month',
        INTERVAL '1 month'
    ) AS g
),
attivi AS (
    SELECT DISTINCT m.inizio_mese, m.inizio_mese_successivo, c.pod
    FROM mesi m
    JOIN contratti c
      ON c.data_inizio <= m.inizio_mese
     AND (c.data_fine IS NULL OR c.data_fine >= m.inizio_mese)
),
esito AS (
    SELECT
        a.inizio_mese,
        a.pod,
        NOT EXISTS (
            SELECT 1
            FROM contratti c
            WHERE c.pod = a.pod
              AND c.data_inizio <= a.inizio_mese_successivo
              AND (c.data_fine IS NULL OR c.data_fine >= a.inizio_mese_successivo)
        ) AS cessato
    FROM attivi a
)
SELECT
    to_char(inizio_mese, 'YYYY-MM')                                  AS mese,
    COUNT(*)                                                         AS attivi_inizio_mese,
    COUNT(*) FILTER (WHERE cessato)                                  AS cessati,
    ROUND(100.0 * COUNT(*) FILTER (WHERE cessato) / COUNT(*), 2)     AS churn_pct
FROM esito
GROUP BY inizio_mese
ORDER BY inizio_mese;
