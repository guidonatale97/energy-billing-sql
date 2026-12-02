-- Dati di prova scritti a mano: pochi record, risultati attesi calcolabili a mente.
-- Data di riferimento usata nei test: 2026-06-30.

INSERT INTO clienti VALUES
    (1, 'Rossi Mario', 'domestico', 'CE'),
    (2, 'Bianchi Srl', 'business',  'NA'),
    (3, 'Verdi Anna',  'domestico', 'RM'),
    (4, 'Neri Luca',   'domestico', 'MI');

INSERT INTO contratti VALUES
    (1, 1, 'IT001E0001', 'luce', 'Fissa 12',       '2025-01-01', '2025-12-31', '2025-01-01 09:00'),
    (2, 1, 'IT001E0001', 'luce', 'Variabile',      '2026-01-01', NULL,         '2026-01-01 09:00'),  -- cambio offerta
    (3, 1, 'IT001E0001', 'luce', 'Variabile Plus', '2026-01-01', NULL,         '2026-01-05 09:00'),  -- ricaricamento
    (4, 2, 'IT001E0002', 'luce', 'Business',       '2025-03-01', '2026-03-15', '2025-03-01 09:00'),  -- cessato a marzo 2026
    (5, 2, 'IT001G0003', 'gas',  'Gas Business',   '2025-03-01', NULL,         '2025-03-01 09:00'),
    (6, 3, 'IT001E0004', 'luce', 'Fissa 12',       '2024-01-01', '2024-12-31', '2024-01-01 09:00'),
    (7, 3, 'IT001E0004', 'luce', 'Variabile',      '2026-02-01', NULL,         '2026-02-01 09:00'),  -- rientro dopo 397 giorni
    (8, 4, 'IT001E0005', 'luce', 'Fissa 12',       '2026-07-01', NULL,         '2026-06-20 09:00');  -- parte dopo la data di riferimento

INSERT INTO fatture VALUES
    (1, 3, 'F001', '2026-03-01', '2026-03-20', 100.00, 100.00),
    (2, 3, 'F002', '2026-05-01', '2026-05-20',  80.00,  30.00),  -- pagata in parte: residuo 50, scaduta da 41 giorni
    (3, 5, 'F003', '2026-02-01', '2026-02-20', 500.00,   0.00),  -- scaduta da 130 giorni
    (4, 5, 'F004', '2026-06-01', '2026-06-20', 200.00,  50.00),  -- testata dice 50 ma non ci sono incassi
    (5, 7, 'F005', '2026-04-01', '2026-04-20',  60.00,  60.00),  -- incasso registrato due volte
    (6, 7, 'F006', '2026-05-01', '2026-05-20',  70.00,  70.00),  -- incassato 75 su 70
    (7, 4, 'F007', '2026-03-01', '2026-03-20', 300.00, 300.00),  -- pagata dopo la data di riferimento
    (8, 3, 'F008', '2026-06-15', '2026-07-05',  90.00,   0.00),  -- non ancora scaduta
    (9, 5, 'F009', '2026-03-01', '2026-03-20', 150.00, 150.00);

INSERT INTO incassi VALUES
    (1, 1, '2026-03-18', 100.00, 'sdd'),
    (2, 2, '2026-06-01',  30.00, 'bonifico'),
    (3, 5, '2026-04-25',  60.00, 'carta'),
    (4, 5, '2026-04-25',  60.00, 'carta'),
    (5, 6, '2026-05-22',  75.00, 'bollettino'),
    (6, 7, '2026-07-05', 300.00, 'bonifico'),
    (7, 9, '2026-03-30', 150.00, 'bonifico');

INSERT INTO piani_rateizzazione VALUES
    (1, 2, '2026-01-10', 300.00),
    (2, 1, '2026-03-01', 400.00),
    (3, 3, '2026-05-01', 200.00),
    (4, 4, '2026-06-01', 150.00),
    (5, 4, '2026-07-10',  50.00);  -- creato dopo la data di riferimento

INSERT INTO rate VALUES
    (1,  1, 1, '2026-02-10', 100.00, '2026-02-09'),
    (2,  1, 2, '2026-03-10', 100.00, '2026-03-12'),
    (3,  1, 3, '2026-04-10', 100.00, '2026-04-10'),
    (4,  2, 1, '2026-04-01', 100.00, '2026-04-01'),
    (5,  2, 2, '2026-05-01', 100.00, '2026-07-02'),  -- pagata dopo la data di riferimento
    (6,  2, 3, '2026-06-01', 100.00, NULL),
    (7,  2, 4, '2026-07-01', 100.00, NULL),
    (8,  3, 1, '2026-06-15', 100.00, NULL),
    (9,  3, 2, '2026-07-15', 100.00, NULL),
    (10, 4, 1, '2026-06-20',  50.00, '2026-06-19'),
    (11, 4, 2, '2026-07-20',  50.00, NULL),
    (12, 4, 3, '2026-08-20',  50.00, NULL),
    (13, 5, 1, '2026-08-10',  50.00, NULL);
