-- Classifica ogni contratto in base alla storia precedente del cliente:
--   nuovo        il cliente non ha contratti precedenti;
--   già cliente  alla firma aveva un'altra fornitura attiva, o cessata da non più di 30 giorni
--                (cambio offerta, seconda fornitura);
--   rientro      l'ultima fornitura precedente era cessata da più di 30 giorni.
-- Serve la fine più recente tra TUTTI i contratti precedenti, non solo quella del contratto
-- prima: con più forniture il contratto precedente può essere chiuso mentre uno più vecchio
-- è ancora attivo.
WITH storia AS (
    SELECT
        c.contratto_id,
        c.cliente_id,
        c.pod,
        c.data_inizio,
        MAX(COALESCE(c.data_fine, DATE 'infinity')) OVER (
            PARTITION BY c.cliente_id
            ORDER BY c.data_inizio, c.contratto_id
            ROWS BETWEEN UNBOUNDED PRECEDING AND 1 PRECEDING
        ) AS ultima_fine_precedente
    FROM contratti c
)
SELECT
    contratto_id,
    cliente_id,
    pod,
    data_inizio,
    CASE
        WHEN ultima_fine_precedente IS NULL              THEN 'nuovo'
        WHEN ultima_fine_precedente >= data_inizio - 30  THEN 'già cliente'
        ELSE 'rientro'
    END AS classificazione,
    CASE
        WHEN ultima_fine_precedente < data_inizio - 30 THEN data_inizio - ultima_fine_precedente
    END AS giorni_di_assenza
FROM storia
ORDER BY cliente_id, data_inizio, contratto_id;
