"""Carga los CSV en telecom.db (SQLite) usando el esquema de sql/01_crear_tablas.sql."""
from pathlib import Path
import sqlite3
import pandas as pd

BASE = Path(__file__).resolve().parent.parent
DB = BASE / "telecom.db"
DB.unlink(missing_ok=True)
con = sqlite3.connect(DB)
con.executescript((BASE / "sql" / "01_crear_tablas.sql").read_text(encoding="utf-8"))
for t in ["planes", "clientes", "consumos", "facturas", "reclamos", "portabilidades"]:
    pd.read_csv(BASE / "data" / f"{t}.csv").to_sql(t, con, if_exists="append", index=False)
con.commit()
for t in ["clientes", "facturas", "reclamos", "portabilidades"]:
    print(t, con.execute(f"SELECT COUNT(*) FROM {t}").fetchone()[0])
con.close()
