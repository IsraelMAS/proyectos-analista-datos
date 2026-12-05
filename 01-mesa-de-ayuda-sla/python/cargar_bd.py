"""
Carga los CSV en una base SQLite (mesa_ayuda.db) aplicando el esquema de sql/01_crear_tablas.sql
y calculando columnas derivadas (mes, horas de resolucion, antiguedad).

Uso:  python cargar_bd.py
Luego abre mesa_ayuda.db con DB Browser for SQLite o ejecuta sql/02_consultas.sql.
"""
from pathlib import Path
import sqlite3
import pandas as pd

BASE = Path(__file__).resolve().parent.parent
DB = BASE / "mesa_ayuda.db"
CORTE = pd.Timestamp("2026-11-30 23:59")
DIAS = ["Lunes", "Martes", "Miercoles", "Jueves", "Viernes", "Sabado", "Domingo"]

t = pd.read_csv(BASE / "data" / "tickets.csv", keep_default_na=False, na_values=[""])
ap = pd.to_datetime(t.fecha_apertura)
ci = pd.to_datetime(t.fecha_cierre)
t["fecha"] = ap.dt.strftime("%Y-%m-%d")
t["mes"] = ap.dt.strftime("%Y-%m")
t["dia_semana"] = ap.dt.dayofweek.map(dict(enumerate(DIAS)))
t["horas_resolucion"] = ((ci - ap).dt.total_seconds() / 3600).round(2)
t["horas_abierto"] = ((CORTE - ap).dt.total_seconds() / 3600).round(2).where(ci.isna())

DB.unlink(missing_ok=True)
con = sqlite3.connect(DB)
con.executescript((BASE / "sql" / "01_crear_tablas.sql").read_text(encoding="utf-8"))
pd.read_csv(BASE / "data" / "sla.csv").to_sql("sla", con, if_exists="append", index=False)
pd.read_csv(BASE / "data" / "analistas.csv").to_sql("analistas", con, if_exists="append", index=False)
t.to_sql("tickets", con, if_exists="append", index=False)
con.commit()
print("Filas cargadas:", con.execute("SELECT COUNT(*) FROM tickets").fetchone()[0])
con.close()
