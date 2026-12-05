"""
Control de calidad de datos antes del analisis (pandas).
Revisa nulos, duplicados, integridad referencial y reglas de negocio,
y genera docs/reporte_calidad.md con el resultado de cada regla.

Uso:  python validar_calidad.py
"""
from pathlib import Path
import pandas as pd

BASE = Path(__file__).resolve().parent.parent
D = {n: pd.read_csv(BASE / "data" / f"{n}.csv") for n in
     ["planes", "clientes", "consumos", "facturas", "reclamos", "portabilidades"]}
f, c, co, p = D["facturas"], D["clientes"], D["consumos"], D["planes"]

reglas = []
def regla(nombre, tabla, fallas, critica=True):
    reglas.append({"regla": nombre, "tabla": tabla, "registros_con_falla": int(fallas),
                   "resultado": "OK" if fallas == 0 else ("ERROR" if critica else "ALERTA")})

for n, df in D.items():
    regla(f"Sin valores nulos", n, df.isna().sum().sum())
regla("factura_id unico", "facturas", f.factura_id.duplicated().sum())
regla("Una factura por cliente y periodo", "facturas", f.duplicated(["cliente_id", "periodo"]).sum())
regla("Cliente de la factura existe", "facturas", (~f.cliente_id.isin(c.cliente_id)).sum())
regla("Plan del cliente existe", "clientes", (~c.plan_id.isin(p.plan_id)).sum())
regla("monto_total = monto_plan + monto_adicional", "facturas",
      ((f.monto_plan + f.monto_adicional - f.monto_total).abs() > 0.01).sum())
regla("Montos no negativos", "facturas", (f[["monto_plan", "monto_adicional", "monto_total"]] < 0).any(axis=1).sum())
m = f.merge(co, on=["cliente_id", "periodo"]).merge(c[["cliente_id", "plan_id"]], on="cliente_id").merge(p, on="plan_id")
regla("Adicional cobrado solo si hubo exceso de GB", "facturas",
      ((m.monto_adicional > 0) & (m.gb_usados <= m.gb_incluidos)).sum())
regla("Monto del plan coincide con la tarifa", "facturas", ((m.monto_plan - m.precio_mensual).abs() > 0.01).sum())
regla("Consumo con factura asociada", "consumos",
      len(co.merge(f[["cliente_id", "periodo"]].drop_duplicates(), how="left", indicator=True).query("_merge=='left_only'")))
r = D["reclamos"]
regla("dias_resolucion entre 1 y 60", "reclamos", (~r.dias_resolucion.between(1, 60)).sum(), critica=False)
regla("Reclamos resueltos en 30 dias o menos", "reclamos", (r.dias_resolucion > 30).sum(), critica=False)

out = pd.DataFrame(reglas)
(BASE / "docs").mkdir(exist_ok=True)
lineas = ["# Reporte de calidad de datos", "",
          f"Reglas evaluadas: {len(out)} · OK: {(out.resultado == 'OK').sum()} · "
          f"Alertas: {(out.resultado == 'ALERTA').sum()} · Errores: {(out.resultado == 'ERROR').sum()}", "",
          "| Regla | Tabla | Registros con falla | Resultado |", "| --- | --- | --- | --- |"]
lineas += [f"| {x.regla} | {x.tabla} | {x.registros_con_falla} | {x.resultado} |" for x in out.itertuples()]
(BASE / "docs" / "reporte_calidad.md").write_text("\n".join(lineas) + "\n", encoding="utf-8")
print(out.to_string(index=False))
