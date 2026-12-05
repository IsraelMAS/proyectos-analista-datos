"""
ETL: limpia las ventas crudas del POS y construye un modelo estrella en retail.db (SQLite).

Extract  : data/raw/*.csv
Transform: normaliza fechas (2 formatos), decimales con coma, codigos con espacios/minusculas,
           elimina duplicados exactos, separa devoluciones, calcula importe, costo y margen.
Load     : dim_producto, dim_tienda, dim_fecha, fact_ventas, fact_inventario
           y deja un log de calidad en docs/log_etl.md

Uso:  python etl.py
"""
from pathlib import Path
import sqlite3
import pandas as pd

BASE = Path(__file__).resolve().parent.parent
RAW = BASE / "data" / "raw"
DB = BASE / "retail.db"
log = []

# ---------- Extract ----------
v = pd.read_csv(RAW / "ventas_pos.csv", dtype=str)
prod = pd.read_csv(RAW / "productos.csv")
tie = pd.read_csv(RAW / "tiendas.csv")
inv = pd.read_csv(RAW / "inventario_semanal.csv")
log.append(("Filas leidas de ventas_pos.csv", len(v)))

# ---------- Transform ----------
iso = v.fecha.str.match(r"^\d{4}-\d{2}-\d{2}$")
log.append(("Fechas en formato dd/mm/aaaa corregidas", int((~iso).sum())))
v["fecha"] = pd.to_datetime(v.fecha.where(iso), format="%Y-%m-%d").fillna(
    pd.to_datetime(v.fecha.where(~iso), format="%d/%m/%Y"))

coma = v.precio_unitario.str.contains(",")
log.append(("Precios con coma decimal corregidos", int(coma.sum())))
v["precio_unitario"] = v.precio_unitario.str.replace(",", ".", regex=False).astype(float)

sucio = v.codigo != v.codigo.str.strip().str.upper()
log.append(("Codigos de producto normalizados (espacios/minusculas)", int(sucio.sum())))
v["codigo"] = v.codigo.str.strip().str.upper()
v["cantidad"] = v.cantidad.astype(int)
v["tienda_id"] = v.tienda_id.astype(int)
v["ticket"] = v.ticket.astype(int)

antes = len(v)
v = v.drop_duplicates()
log.append(("Filas duplicadas eliminadas", antes - len(v)))
log.append(("Devoluciones (cantidad negativa) separadas", int((v.cantidad < 0).sum())))
huerfanos = ~v.codigo.isin(prod.codigo)
log.append(("Ventas con producto inexistente (descartadas)", int(huerfanos.sum())))
v = v[~huerfanos]

dim_producto = prod.rename(columns={"codigo": "producto_id"})
dim_producto["producto_key"] = range(1, len(dim_producto) + 1)
key = dict(zip(dim_producto.producto_id, dim_producto.producto_key))
costo = dict(zip(dim_producto.producto_id, dim_producto.costo_unitario))

v["producto_key"] = v.codigo.map(key)
v["fecha_key"] = v.fecha.dt.strftime("%Y%m%d").astype(int)
v["tipo"] = v.cantidad.map(lambda q: "Devolucion" if q < 0 else "Venta")
v["importe"] = (v.cantidad * v.precio_unitario).round(2)
v["costo"] = (v.cantidad * v.codigo.map(costo)).round(2)
v["margen"] = (v.importe - v.costo).round(2)
fact_ventas = v[["ticket", "fecha_key", "tienda_id", "producto_key", "tipo", "cantidad", "precio_unitario", "importe", "costo", "margen"]]

f = pd.date_range("2026-06-01", "2026-11-30")
meses = ["Ene", "Feb", "Mar", "Abr", "May", "Jun", "Jul", "Ago", "Set", "Oct", "Nov", "Dic"]
dim_fecha = pd.DataFrame({"fecha_key": f.strftime("%Y%m%d").astype(int), "fecha": f.strftime("%Y-%m-%d"),
                          "anio": f.year, "mes": f.month, "nombre_mes": [meses[m - 1] for m in f.month],
                          "anio_mes": f.strftime("%Y-%m"), "semana": f.isocalendar().week.values,
                          "dia_semana": f.dayofweek + 1, "es_fin_de_semana": (f.dayofweek >= 4).astype(int)})

inv["producto_key"] = inv.codigo.map(key)
inv["fecha_key"] = pd.to_datetime(inv.fecha_corte).dt.strftime("%Y%m%d").astype(int)
fact_inventario = inv[["fecha_key", "tienda_id", "producto_key", "stock"]]

# ---------- Load ----------
DB.unlink(missing_ok=True)
con = sqlite3.connect(DB)
con.executescript((BASE / "sql" / "01_modelo_estrella.sql").read_text(encoding="utf-8"))
dim_producto[["producto_key", "producto_id", "producto", "categoria", "precio_lista", "costo_unitario"]].to_sql("dim_producto", con, if_exists="append", index=False)
tie.to_sql("dim_tienda", con, if_exists="append", index=False)
dim_fecha.to_sql("dim_fecha", con, if_exists="append", index=False)
fact_ventas.to_sql("fact_ventas", con, if_exists="append", index=False)
fact_inventario.to_sql("fact_inventario", con, if_exists="append", index=False)
con.commit()
log.append(("Filas cargadas en fact_ventas", len(fact_ventas)))
log.append(("Filas cargadas en fact_inventario", len(fact_inventario)))
con.close()

(BASE / "docs").mkdir(exist_ok=True)
md = ["# Log del ETL", "", "| Paso | Filas |", "| --- | --- |"] + [f"| {a} | {b:,} |" for a, b in log]
(BASE / "docs" / "log_etl.md").write_text("\n".join(md) + "\n", encoding="utf-8")
for a, b in log:
    print(f"{a:<55} {b:>8,}")
