import os
import sys
import uuid
from pathlib import Path

import pytest
from dotenv import load_dotenv
from sqlalchemy import create_engine, text
from sqlalchemy.exc import OperationalError

RADICE = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(RADICE))

from run_queries import esegui_query  # noqa: E402

load_dotenv(RADICE / ".env")
URL_PREDEFINITO = "postgresql+psycopg2://billing:billing@localhost:5432/billing"


@pytest.fixture(scope="session")
def connessione():
    """Carica schema e dati di prova in uno schema temporaneo, che a fine test viene eliminato."""
    engine = create_engine(os.getenv("DATABASE_URL", URL_PREDEFINITO))
    try:
        conn = engine.connect()
    except OperationalError:
        pytest.skip("PostgreSQL non raggiungibile: avvia il database con 'docker compose up -d'")

    schema = f"test_{uuid.uuid4().hex[:8]}"
    conn.execute(text(f"CREATE SCHEMA {schema}"))
    conn.execute(text(f"SET search_path TO {schema}"))
    conn.exec_driver_sql((RADICE / "schema.sql").read_text(encoding="utf-8"))
    conn.exec_driver_sql((RADICE / "tests" / "fixture.sql").read_text(encoding="utf-8"))
    yield conn
    conn.execute(text(f"DROP SCHEMA {schema} CASCADE"))
    conn.commit()
    conn.close()


@pytest.fixture
def query(connessione):
    """Esegue una query della cartella queries/ e restituisce le righe come lista di dizionari."""
    def _esegui(nome, data_rif="2026-06-30"):
        return esegui_query(connessione, nome, data_rif).to_dict("records")
    return _esegui
