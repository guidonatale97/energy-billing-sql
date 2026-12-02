-- Forniture attive alla data di riferimento, una sola riga per pod.
-- La tabella contratti ha più righe per lo stesso pod (cambi offerta, ricaricamenti):
-- tra quelle valide alla data si tiene la più recente per data di inizio e, a parità,
-- per data di caricamento.
WITH validi AS (
    SELECT
        c.*,
        ROW_NUMBER() OVER (
            PARTITION BY c.pod
            ORDER BY c.data_inizio DESC, c.caricato_il DESC, c.contratto_id DESC
        ) AS posizione
    FROM contratti c
    WHERE c.data_inizio <= CAST(:data_rif AS DATE)
      AND (c.data_fine IS NULL OR c.data_fine >= CAST(:data_rif AS DATE))
)
SELECT
    v.pod,
    v.contratto_id,
    v.cliente_id,
    cl.ragione_sociale,
    v.commodity,
    v.offerta,
    v.data_inizio
FROM validi v
JOIN clienti cl ON cl.cliente_id = v.cliente_id
WHERE v.posizione = 1
ORDER BY v.pod;
