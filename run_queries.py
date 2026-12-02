"""Esegue le query della cartella queries/ e salva i risultati in un file Excel, un foglio per query.

Uso:  python run_queries.py [--data 2026-06-30]
"""
import argparse
import os
from datetime import date
from pathlib import Path

import pandas as pd
from dotenv import load_dotenv
from sqlalchemy import create_engine, text

RADICE = Path(__file__).resolve().parent
CARTELLA_QUERY = RADICE / "queries"
FILE_USCITA = RADICE / "output" / "report.xlsx"


def esegui_query(conn, nome: str, data_rif: str) -> pd.DataFrame:
    """Esegue queries/<nome>.sql passando la data di riferimento come parametro."""
    sql = (CARTELLA_QUERY / f"{nome}.sql").read_text(encoding="utf-8")
    return pd.read_sql(text(sql), conn, params={"data_rif": data_rif})


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--data", default=date.today().isoformat(),
                        help="data di riferimento in formato AAAA-MM-GG (predefinita: oggi)")
    args = parser.parse_args()
    date.fromisoformat(args.data)  # ferma subito l'esecuzione se la data non è valida

    load_dotenv(RADICE / ".env")
    url = os.getenv("DATABASE_URL")
    if not url:
        raise SystemExit("DATABASE_URL non impostata: copia .env.example in .env")

    FILE_USCITA.parent.mkdir(exist_ok=True)
    engine = create_engine(url)
    with engine.connect() as conn, pd.ExcelWriter(FILE_USCITA, engine="openpyxl") as writer:
        for file in sorted(CARTELLA_QUERY.glob("*.sql")):
            df = esegui_query(conn, file.stem, args.data)
            df.to_excel(writer, sheet_name=file.stem[:31], index=False)
            print(f"{file.name}: {len(df)} righe")
    print(f"Risultati al {args.data} salvati in {FILE_USCITA}")


if __name__ == "__main__":
    main()
