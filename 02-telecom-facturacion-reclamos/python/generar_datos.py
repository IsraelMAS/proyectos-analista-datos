"""
Genera datos SIMULADOS de un operador movil (postpago), jun-nov 2026:
planes, clientes, consumos, facturas, reclamos y portabilidades.

Se inyectan errores tipicos de facturacion para que el analisis los encuentre:
  - facturas duplicadas (mismo cliente y periodo)
  - cargos por datos adicionales sin haber superado los GB del plan
  - clientes con cobros indebidos que reclaman y luego se van por portabilidad

Uso:  python generar_datos.py   -> crea ../data/*.csv
"""
from pathlib import Path
import numpy as np
import pandas as pd

rng = np.random.default_rng(55)
DATA = Path(__file__).resolve().parent.parent / "data"
DATA.mkdir(exist_ok=True)
PERIODOS = ["2026-06", "2026-07", "2026-08", "2026-09", "2026-10", "2026-11"]

planes = pd.DataFrame({
    "plan_id": [1, 2, 3, 4, 5],
    "plan": ["Max 29.90", "Max 39.90", "Max 55.90", "Ilimitado 69.90", "Ilimitado 89.90"],
    "precio_mensual": [29.90, 39.90, 55.90, 69.90, 89.90],
    "gb_incluidos": [6, 15, 30, 60, 120],
    "precio_gb_adicional": [5.0, 5.0, 4.0, 3.0, 3.0],
})

n = 2400
regiones = ["Lima", "Arequipa", "La Libertad", "Piura", "Cusco", "Junin", "Lambayeque"]
clientes = pd.DataFrame({
    "cliente_id": np.arange(1, n + 1),
    "region": rng.choice(regiones, n, p=[0.48, 0.10, 0.10, 0.09, 0.08, 0.08, 0.07]),
    "segmento": rng.choice(["Personas", "Empresas"], n, p=[0.85, 0.15]),
    "plan_id": rng.choice(planes.plan_id, n, p=[0.22, 0.30, 0.25, 0.15, 0.08]),
    "fecha_alta": (pd.Timestamp("2022-01-01") + pd.to_timedelta(rng.integers(0, 1550, n), unit="D")).strftime("%Y-%m-%d"),
})

# --- consumos y facturas ---------------------------------------------------
cons, fact = [], []
fid = 500000
p = clientes.merge(planes, on="plan_id")
perfil = rng.lognormal(0, 0.45, n)                       # cada cliente consume distinto
indebido = rng.random(n) < 0.07                          # 7 % sufre algun cobro indebido
for k, per in enumerate(PERIODOS):
    gb = np.round(p.gb_incluidos * perfil * rng.lognormal(-0.15, 0.3, n), 2)
    minutos = rng.integers(80, 1500, n)
    exceso = np.clip(gb - p.gb_incluidos, 0, None)
    adicional = np.round(np.ceil(exceso) * p.precio_gb_adicional, 2)
    # error: cobro de adicionales sin exceso (en los meses de la migracion de sistema: sep-oct)
    err = indebido & (exceso == 0) & (per in ("2026-09", "2026-10")) & (rng.random(n) < 0.8)
    adicional = np.where(err, np.round(rng.choice([2, 3, 4, 5], n) * p.precio_gb_adicional, 2), adicional)
    for i in range(n):
        cons.append((int(p.cliente_id[i]), per, float(gb[i]), int(minutos[i])))
        fid += 1
        total = round(p.precio_mensual[i] + adicional[i], 2)
        fact.append((f"F{fid}", int(p.cliente_id[i]), per, float(p.precio_mensual[i]), float(adicional[i]), total))
consumos = pd.DataFrame(cons, columns=["cliente_id", "periodo", "gb_usados", "minutos"])
facturas = pd.DataFrame(fact, columns=["factura_id", "cliente_id", "periodo", "monto_plan", "monto_adicional", "monto_total"])

# error: facturas duplicadas en octubre (reproceso)
dup = facturas[(facturas.periodo == "2026-10")].sample(46, random_state=1).copy()
dup["factura_id"] = [f"F{fid + 1 + i}" for i in range(len(dup))]
facturas = pd.concat([facturas, dup]).sort_values(["periodo", "cliente_id"]).reset_index(drop=True)
afectados = set(dup.cliente_id) | set(clientes.cliente_id[indebido])

# --- reclamos ---------------------------------------------------------------
rec = []
rid = 9000
for cid in clientes.cliente_id:
    base = 0.10
    if cid in afectados:
        base = 0.75
    for _ in range(rng.poisson(base)):
        rid += 1
        tipo = rng.choice(["Cobro indebido", "Calidad de senal", "Atencion", "Equipo"],
                          p=[0.8, 0.1, 0.05, 0.05] if cid in afectados else [0.15, 0.45, 0.25, 0.15])
        mes = rng.choice(PERIODOS[3:] if cid in afectados else PERIODOS)
        fecha = pd.Timestamp(mes + "-01") + pd.Timedelta(days=int(rng.integers(0, 28)))
        dias = int(np.clip(rng.gamma(2.2, 6 if tipo == "Cobro indebido" else 3.5), 1, 60))
        fundado = int(cid in afectados and tipo == "Cobro indebido") if rng.random() < 0.95 else int(rng.random() < 0.3)
        rec.append((f"R{rid}", int(cid), fecha.strftime("%Y-%m-%d"), tipo, dias, fundado))
reclamos = pd.DataFrame(rec, columns=["reclamo_id", "cliente_id", "fecha_reclamo", "tipo", "dias_resolucion", "fundado"])

# --- portabilidades (bajas) -------------------------------------------------
port = []
for cid in clientes.cliente_id:
    r = reclamos[reclamos.cliente_id == cid]
    prob = 0.025
    if (r.tipo == "Cobro indebido").any():
        prob = 0.22
    elif len(r):
        prob = 0.07
    if rng.random() < prob:
        ultimo = pd.to_datetime(r.fecha_reclamo).max() if len(r) else pd.Timestamp("2026-06-01")
        f = min(ultimo + pd.Timedelta(days=int(rng.integers(10, 50))), pd.Timestamp("2026-11-30"))
        port.append((int(cid), f.strftime("%Y-%m-%d"), rng.choice(["Operador A", "Operador B", "Operador C"])))
portabilidades = pd.DataFrame(port, columns=["cliente_id", "fecha_portabilidad", "operador_destino"])

for name, df in [("planes", planes), ("clientes", clientes), ("consumos", consumos), ("facturas", facturas),
                 ("reclamos", reclamos), ("portabilidades", portabilidades)]:
    df.to_csv(DATA / f"{name}.csv", index=False)
print("clientes", len(clientes), "| facturas", len(facturas), "| reclamos", len(reclamos), "| portados", len(portabilidades))
