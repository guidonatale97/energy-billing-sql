"""Crea le tabelle di schema.sql nel database indicato da DATABASE_URL e le riempie di dati finti.

Attenzione: le tabelle esistenti vengono eliminate e ricreate. Il seed è fisso, quindi i dati
sono sempre gli stessi. Tra i dati ci sono anomalie inserite apposta (incassi doppi, testate non
allineate, contratti ricaricati) per dare qualcosa da trovare alle query di controllo.
"""
import os
import random
from datetime import date, datetime, timedelta
from pathlib import Path

import pandas as pd
from dotenv import load_dotenv
from sqlalchemy import create_engine, text

RADICE = Path(__file__).resolve().parent
SEED = 42
N_CLIENTI = 300
INIZIO = date(2024, 1, 1)
OGGI = date(2026, 6, 30)
TABELLE = ["rate", "piani_rateizzazione", "incassi", "fatture", "contratti", "clienti"]

COGNOMI = ["Rossi", "Russo", "Ferrari", "Esposito", "Bianchi", "Romano", "Colombo", "Ricci", "Marino", "Greco"]
NOMI = ["Maria", "Giuseppe", "Anna", "Antonio", "Giulia", "Luca", "Sara", "Marco", "Elena", "Paolo"]
PROVINCE = ["CE", "NA", "RM", "MI", "TO", "BA", "BO", "FI", "PA", "VR"]
OFFERTE = {"luce": ["Luce Fissa 12", "Luce Variabile", "Luce Verde"], "gas": ["Gas Fisso 12", "Gas Variabile"]}
CANALI = ["sdd", "bonifico", "carta", "bollettino"]


def primo_del_mese(giorno: date, mesi: int = 0) -> date:
    totale = giorno.year * 12 + giorno.month - 1 + mesi
    return date(totale // 12, totale % 12 + 1, 1)


def genera(rnd: random.Random) -> dict[str, pd.DataFrame]:
    clienti, contratti, fatture, incassi, piani, rate = [], [], [], [], [], []

    for cid in range(1, N_CLIENTI + 1):
        business = rnd.random() < 0.2
        nome = f"{rnd.choice(COGNOMI)} {rnd.choice(NOMI)}"
        clienti.append((cid, f"{nome.split()[0]} {rnd.choice(['Srl', 'Snc', 'SpA'])}" if business else nome,
                        "business" if business else "domestico", rnd.choice(PROVINCE)))

        for commodity in (["luce", "gas"] if rnd.random() < 0.35 else ["luce"]):
            pod = f"IT001{'E' if commodity == 'luce' else 'G'}{cid:06d}"
            inizio = primo_del_mese(INIZIO, rnd.randint(0, 26))
            # Storia del pod: uno o più contratti consecutivi, a volte con un periodo di assenza.
            while inizio < OGGI:
                durata = rnd.choice([6, 12, 12, 18, 24])
                fine = primo_del_mese(inizio, durata) - timedelta(days=1)
                attivo = fine >= OGGI or rnd.random() < 0.25
                cid_contratto = len(contratti) + 1
                contratti.append((cid_contratto, cid, pod, commodity, rnd.choice(OFFERTE[commodity]),
                                  inizio, None if attivo else fine, datetime.combine(inizio, datetime.min.time())))
                if rnd.random() < 0.03:   # stesso contratto ricaricato qualche giorno dopo
                    contratti.append((len(contratti) + 1, cid, pod, commodity, contratti[-1][4], inizio,
                                      None if attivo else fine,
                                      datetime.combine(inizio + timedelta(days=3), datetime.min.time())))
                if attivo:
                    break
                esito = rnd.random()
                if esito < 0.45:
                    break                                               # cliente uscito
                inizio = fine + timedelta(days=1) if esito < 0.85 else primo_del_mese(fine, rnd.randint(3, 9))

    for contratto_id, _cid, _pod, commodity, _off, inizio, fine, _car in contratti:
        mese = primo_del_mese(inizio, 1)
        while mese <= min(fine or OGGI, OGGI):
            fid = len(fatture) + 1
            importo = round(rnd.uniform(35, 180) * (1.4 if commodity == "gas" else 1), 2)
            scadenza = mese + timedelta(days=20)
            pagato = 0.0
            sorte = rnd.random()
            giorno = scadenza + timedelta(days=rnd.choice([-3, -1, 0, 0, 2, 5, 12, 35]))
            if sorte < 0.95 and giorno <= OGGI:                          # pagata, a volte in ritardo
                canale = rnd.choices(CANALI, weights=[60, 20, 12, 8])[0]
                incassi.append((len(incassi) + 1, fid, giorno, importo, canale))
                pagato = importo
                if rnd.random() < 0.004:                                 # anomalia: incasso doppio
                    incassi.append((len(incassi) + 1, fid, giorno, importo, canale))
            elif 0.95 <= sorte < 0.97 and scadenza + timedelta(days=10) <= OGGI:   # pagata in parte
                pagato = round(importo * rnd.choice([0.3, 0.5]), 2)
                incassi.append((len(incassi) + 1, fid, scadenza + timedelta(days=10), pagato, "bonifico"))
            if rnd.random() < 0.003:                                     # anomalia: testata non allineata
                pagato = round(pagato + 10, 2)
            fatture.append((fid, contratto_id, f"F{fid:07d}", mese, scadenza, importo, pagato))
            mese = primo_del_mese(mese, 1)

    for cid in rnd.sample(range(1, N_CLIENTI + 1), 25):
        pid = len(piani) + 1
        creato = primo_del_mese(OGGI, -rnd.randint(1, 10)) + timedelta(days=9)
        n_rate, rata = rnd.choice([3, 6, 12]), rnd.choice([40, 60, 80])
        piani.append((pid, cid, creato, n_rate * rata))
        pagate = rnd.randint(0, n_rate)
        for n in range(1, n_rate + 1):
            scadenza = primo_del_mese(creato, n) + timedelta(days=9)
            pagata = n <= pagate and scadenza <= OGGI
            rate.append((len(rate) + 1, pid, n, scadenza, rata, scadenza if pagata else None))

    return {
        "clienti": pd.DataFrame(clienti, columns=["cliente_id", "ragione_sociale", "tipo", "provincia"]),
        "contratti": pd.DataFrame(contratti, columns=["contratto_id", "cliente_id", "pod", "commodity", "offerta",
                                                      "data_inizio", "data_fine", "caricato_il"]),
        "fatture": pd.DataFrame(fatture, columns=["fattura_id", "contratto_id", "numero", "data_emissione",
                                                  "data_scadenza", "importo", "importo_pagato"]),
        "incassi": pd.DataFrame(incassi, columns=["incasso_id", "fattura_id", "data_incasso", "importo", "canale"]),
        "piani_rateizzazione": pd.DataFrame(piani, columns=["piano_id", "cliente_id", "data_creazione",
                                                            "importo_totale"]),
        "rate": pd.DataFrame(rate, columns=["rata_id", "piano_id", "numero_rata", "data_scadenza", "importo",
                                            "data_pagamento"]),
    }


def main() -> None:
    load_dotenv(RADICE / ".env")
    url = os.getenv("DATABASE_URL")
    if not url:
        raise SystemExit("DATABASE_URL non impostata: copia .env.example in .env")

    tabelle = genera(random.Random(SEED))
    engine = create_engine(url)
    with engine.begin() as conn:
        for nome in TABELLE:
            conn.execute(text(f"DROP TABLE IF EXISTS {nome} CASCADE"))
        conn.exec_driver_sql((RADICE / "schema.sql").read_text(encoding="utf-8"))
        for nome in reversed(TABELLE):
            tabelle[nome].to_sql(nome, conn, if_exists="append", index=False)
            print(f"{nome}: {len(tabelle[nome])} righe")


if __name__ == "__main__":
    main()
