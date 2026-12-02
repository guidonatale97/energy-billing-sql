-- Aging dello scaduto per cliente alla data di riferimento.
-- Il residuo di una fattura è l'importo meno gli incassi registrati fino a quella data,
-- quindi la query si può rilanciare su una data passata e ridà la fotografia di allora.
WITH residui AS (
    SELECT
        f.fattura_id,
        c.cliente_id,
        CAST(:data_rif AS DATE) - f.data_scadenza AS giorni_scaduto,
        f.importo - COALESCE(
            SUM(i.importo) FILTER (WHERE i.data_incasso <= CAST(:data_rif AS DATE)), 0
        ) AS residuo
    FROM fatture f
    JOIN contratti c ON c.contratto_id = f.contratto_id
    LEFT JOIN incassi i ON i.fattura_id = f.fattura_id
    WHERE f.data_scadenza < CAST(:data_rif AS DATE)
    GROUP BY f.fattura_id, c.cliente_id, f.data_scadenza, f.importo
)
SELECT
    cl.cliente_id,
    cl.ragione_sociale,
    COUNT(*)                                                                AS fatture_scadute,
    COALESCE(SUM(r.residuo) FILTER (WHERE r.giorni_scaduto <= 30), 0)             AS scaduto_1_30,
    COALESCE(SUM(r.residuo) FILTER (WHERE r.giorni_scaduto BETWEEN 31 AND 60), 0) AS scaduto_31_60,
    COALESCE(SUM(r.residuo) FILTER (WHERE r.giorni_scaduto BETWEEN 61 AND 90), 0) AS scaduto_61_90,
    COALESCE(SUM(r.residuo) FILTER (WHERE r.giorni_scaduto > 90), 0)              AS scaduto_oltre_90,
    SUM(r.residuo)                                                          AS totale_scaduto,
    MAX(r.giorni_scaduto)                                                   AS giorni_scaduto_max
FROM residui r
JOIN clienti cl ON cl.cliente_id = r.cliente_id
WHERE r.residuo > 0
GROUP BY cl.cliente_id, cl.ragione_sociale
ORDER BY totale_scaduto DESC, cl.cliente_id;
