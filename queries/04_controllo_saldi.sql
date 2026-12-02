-- Controllo di quadratura tra testata fattura e incassi.
-- Segnala tre casi: lo stesso incasso registrato due volte, incassi superiori all'importo
-- della fattura, importo pagato in testata diverso dalla somma degli incassi.
WITH totali AS (
    SELECT
        f.fattura_id,
        f.numero,
        f.importo,
        f.importo_pagato,
        COALESCE(SUM(i.importo), 0) AS totale_incassi
    FROM fatture f
    LEFT JOIN incassi i ON i.fattura_id = f.fattura_id
    GROUP BY f.fattura_id
),
doppi AS (
    SELECT fattura_id
    FROM incassi
    GROUP BY fattura_id, data_incasso, importo, canale
    HAVING COUNT(*) > 1
)
SELECT
    t.numero,
    t.importo,
    t.importo_pagato,
    t.totale_incassi,
    CASE
        WHEN t.fattura_id IN (SELECT fattura_id FROM doppi) THEN 'incasso duplicato'
        WHEN t.totale_incassi > t.importo                   THEN 'incassi superiori alla fattura'
        ELSE 'pagato in testata diverso dagli incassi'
    END AS anomalia
FROM totali t
WHERE t.fattura_id IN (SELECT fattura_id FROM doppi)
   OR t.totale_incassi > t.importo
   OR t.importo_pagato <> t.totale_incassi
ORDER BY t.numero;
