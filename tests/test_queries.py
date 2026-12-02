"""Ogni query gira sui dati di tests/fixture.sql; i risultati attesi sono calcolati a mano."""
from datetime import date
from decimal import Decimal

import pandas as pd


def test_forniture_attive_una_riga_per_pod(query):
    righe = query("01_forniture_attive")
    # Il pod cessato (IT001E0002) e quello che parte a luglio (IT001E0005) restano fuori.
    assert [r["pod"] for r in righe] == ["IT001E0001", "IT001E0004", "IT001G0003"]


def test_forniture_attive_tiene_il_caricamento_piu_recente(query):
    riga = query("01_forniture_attive")[0]
    # Contratti 2 e 3 hanno la stessa data di inizio: vince quello caricato dopo.
    assert riga["contratto_id"] == 3
    assert riga["offerta"] == "Variabile Plus"


def test_forniture_attive_su_data_passata(query):
    righe = query("01_forniture_attive", data_rif="2025-06-30")
    assert {r["pod"]: r["contratto_id"] for r in righe} == {
        "IT001E0001": 1, "IT001E0002": 4, "IT001G0003": 5,
    }


def test_churn_dodici_mesi_completi(query):
    righe = query("02_churn_mensile")
    assert [r["mese"] for r in righe][0] == "2025-06"
    assert [r["mese"] for r in righe][-1] == "2026-05"
    assert len(righe) == 12


def test_churn_conta_la_cessazione_di_marzo(query):
    per_mese = {r["mese"]: r for r in query("02_churn_mensile")}
    assert per_mese["2026-03"]["attivi_inizio_mese"] == 4
    assert per_mese["2026-03"]["cessati"] == 1
    assert per_mese["2026-03"]["churn_pct"] == Decimal("25.00")
    assert per_mese["2026-04"]["attivi_inizio_mese"] == 3


def test_churn_il_cambio_offerta_non_e_una_cessazione(query):
    per_mese = {r["mese"]: r for r in query("02_churn_mensile")}
    # A dicembre 2025 il contratto 1 si chiude ma il pod riparte il 1° gennaio con il contratto 2.
    assert per_mese["2025-12"]["cessati"] == 0
    assert sum(r["cessati"] for r in per_mese.values()) == 1


def test_aging_fasce_e_totali(query):
    righe = query("03_aging_insoluti")
    assert [r["ragione_sociale"] for r in righe] == ["Bianchi Srl", "Rossi Mario"]

    bianchi, rossi = righe
    assert bianchi["fatture_scadute"] == 3
    assert bianchi["scaduto_1_30"] == Decimal("200.00")
    assert bianchi["scaduto_oltre_90"] == Decimal("800.00")
    assert bianchi["totale_scaduto"] == Decimal("1000.00")
    assert bianchi["giorni_scaduto_max"] == 130

    assert rossi["scaduto_31_60"] == Decimal("50.00")   # 80 di fattura meno 30 incassati
    assert rossi["totale_scaduto"] == Decimal("50.00")


def test_aging_ignora_gli_incassi_successivi_alla_data(query):
    # La F007 (300 euro) viene incassata il 5 luglio: al 30 giugno è ancora scaduta, al 31 luglio no.
    al_30_giugno = {r["ragione_sociale"]: r for r in query("03_aging_insoluti")}
    al_31_luglio = {r["ragione_sociale"]: r for r in query("03_aging_insoluti", data_rif="2026-07-31")}
    assert al_30_giugno["Bianchi Srl"]["totale_scaduto"] == Decimal("1000.00")
    assert al_31_luglio["Bianchi Srl"]["totale_scaduto"] == Decimal("700.00")


def test_controllo_saldi_trova_le_tre_anomalie(query):
    anomalie = {r["numero"]: r["anomalia"] for r in query("04_controllo_saldi")}
    assert anomalie == {
        "F004": "pagato in testata diverso dagli incassi",
        "F005": "incasso duplicato",
        "F006": "incassi superiori alla fattura",
    }


def test_rateizzazioni_stato_dei_piani(query):
    piani = {r["piano_id"]: r for r in query("05_rateizzazioni")}
    assert {k: v["stato"] for k, v in piani.items()} == {
        1: "concluso", 2: "decaduto", 3: "in ritardo", 4: "regolare",
    }
    assert 5 not in piani   # creato dopo la data di riferimento


def test_rateizzazioni_residuo_e_prossima_scadenza(query):
    piani = {r["piano_id"]: r for r in query("05_rateizzazioni")}
    # La rata 2 del piano 2 viene pagata il 2 luglio: al 30 giugno risulta ancora scaduta.
    assert piani[2]["rate_pagate"] == 1
    assert piani[2]["rate_scadute"] == 2
    assert piani[2]["importo_residuo"] == Decimal("300.00")
    assert piani[2]["prossima_scadenza"] == date(2026, 7, 1)
    assert piani[1]["importo_residuo"] == Decimal("0")
    assert piani[1]["prossima_scadenza"] is None


def test_classificazione_clienti(query):
    righe = {r["contratto_id"]: r for r in query("06_classificazione_clienti")}
    assert {k: v["classificazione"] for k, v in righe.items()} == {
        1: "nuovo", 2: "già cliente", 3: "già cliente",
        4: "nuovo", 5: "già cliente",
        6: "nuovo", 7: "rientro",
        8: "nuovo",
    }
    assert righe[7]["giorni_di_assenza"] == 397
    assert pd.isna(righe[2]["giorni_di_assenza"])   # pandas rende i NULL numerici come NaN


def test_incassi_per_canale(query):
    righe = query("07_incassi_per_canale")
    chiave = {(r["mese"], r["canale"]): r for r in righe}
    assert list(chiave) == [
        ("2026-03", "bonifico"), ("2026-03", "sdd"),
        ("2026-04", "carta"), ("2026-05", "bollettino"), ("2026-06", "bonifico"),
    ]
    assert chiave[("2026-03", "bonifico")]["quota_sul_mese_pct"] == Decimal("60.00")
    assert chiave[("2026-03", "sdd")]["ritardo_medio_giorni"] == Decimal("-2.0")   # incassata in anticipo
    assert chiave[("2026-04", "carta")]["numero_incassi"] == 2
    assert chiave[("2026-06", "bonifico")]["progressivo_anno"] == Decimal("180.00")
