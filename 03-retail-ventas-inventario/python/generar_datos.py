"""
Genera datos SIMULADOS y "sucios" de una cadena de 3 minimarkets (jun-nov 2026),
tal como llegan de los puntos de venta: fechas en dos formatos, decimales con coma,
codigos de producto en minusculas o con espacios, filas duplicadas y devoluciones.
El script python/etl.py se encarga de limpiarlos.

Uso:  python generar_datos.py   -> crea ../data/raw/*.csv
"""
from pathlib import Path
import numpy as np
import pandas as pd

rng = np.random.default_rng(7)
RAW = Path(__file__).resolve().parent.parent / "data" / "raw"
RAW.mkdir(parents=True, exist_ok=True)

catalogo = {
    "Abarrotes": [("Arroz extra 5kg", 23.9), ("Azucar rubia 1kg", 4.2), ("Aceite vegetal 1L", 9.5), ("Fideo spaghetti 500g", 3.4),
                  ("Atun en lata", 6.9), ("Leche evaporada", 4.1), ("Avena 900g", 7.8), ("Lentejas 500g", 5.6)],
    "Bebidas": [("Gaseosa 1.5L", 6.5), ("Agua mineral 625ml", 2.0), ("Jugo nectar 1L", 5.2), ("Bebida energizante", 4.5),
                ("Cerveza six pack", 32.0), ("Te helado 500ml", 3.2), ("Agua 2.5L", 3.9)],
    "Lacteos": [("Yogurt 1L", 7.2), ("Queso fresco 500g", 14.5), ("Mantequilla 200g", 8.9), ("Leche UHT 1L", 5.3)],
    "Snacks": [("Papas fritas 150g", 6.8), ("Galletas surtidas", 3.5), ("Chocolate barra", 2.8), ("Mani salado", 4.0),
               ("Galleta soda pack", 4.9)],
    "Limpieza": [("Detergente 2kg", 19.9), ("Lejia 1L", 3.9), ("Lavavajilla 900g", 6.4), ("Papel higienico x12", 21.5),
                 ("Suavizante 1L", 9.9)],
    "Cuidado personal": [("Shampoo 400ml", 15.9), ("Jabon x3", 7.5), ("Pasta dental", 6.2), ("Desodorante", 12.9)],
    "Panaderia": [("Pan de molde", 7.9), ("Keke de vainilla", 9.5), ("Pan francés x6", 2.4)],
    "Congelados": [("Hamburguesas x4", 13.9), ("Nuggets 500g", 16.5), ("Helado 1L", 18.9)],
}
rows, pid = [], 100
for cat, items in catalogo.items():
    for nombre, precio in items:
        pid += 1
        costo = round(precio * rng.uniform(0.62, 0.82), 2)
        rows.append((f"P{pid}", nombre, cat, precio, costo))
productos = pd.DataFrame(rows, columns=["codigo", "producto", "categoria", "precio_lista", "costo_unitario"])
tiendas = pd.DataFrame({"tienda_id": [1, 2, 3], "tienda": ["Los Olivos", "Cercado de Lima", "San Isidro"],
                        "zona": ["Lima Norte", "Lima Centro", "Lima Moderna"]})

# popularidad tipo Pareto: pocos productos venden mucho
pop = rng.pareto(1.3, len(productos)) + 0.3
pop /= pop.sum()
dias = pd.date_range("2026-06-01", "2026-11-30")
# politica "reponer hasta un nivel objetivo"; algunos productos estan mal planificados (k < 1)
demanda_semana = 1650 * pop                       # unidades esperadas por tienda y semana
k = rng.uniform(1.6, 2.8, len(productos)); k[rng.choice(len(productos), 4, replace=False)] = rng.uniform(0.65, 0.85, 4)
objetivo = {c: max(6, int(d * kk)) for c, d, kk in zip(productos.codigo, demanda_semana, k)}
ventas, inv = [], []
stock = {(t, c): objetivo[c] for t in tiendas.tienda_id for c in productos.codigo}
tk = 0
for d in dias:
    factor = 1.35 if d.dayofweek >= 4 else 1.0
    if d.day >= 28 or d.day <= 2:
        factor *= 1.25                                   # quincena / fin de mes
    for t in tiendas.tienda_id:
        n_tickets = rng.poisson(38 * factor * (1.25 if t == 2 else 1.0))
        for _ in range(n_tickets):
            tk += 1
            for idx in rng.choice(len(productos), size=rng.integers(1, 5), p=pop, replace=False):
                c = productos.codigo[idx]
                q = int(rng.integers(1, 4))
                if stock[(t, c)] < q:                    # quiebre de stock: venta perdida
                    continue
                stock[(t, c)] -= q
                precio = productos.precio_lista[idx] * (0.9 if rng.random() < 0.08 else 1.0)
                ventas.append((tk, d, t, c, q, round(precio, 2)))
    if d.dayofweek == 0:                                  # reposicion los lunes + foto de inventario
        for t in tiendas.tienda_id:
            for c in productos.codigo:
                inv.append((d.strftime("%Y-%m-%d"), t, c, stock[(t, c)]))
                if rng.random() < 0.90:                   # a veces el proveedor no llega
                    stock[(t, c)] = max(stock[(t, c)], objetivo[c])

v = pd.DataFrame(ventas, columns=["ticket", "fecha", "tienda_id", "codigo", "cantidad", "precio_unitario"])
# --- "ensuciar" los datos como vienen del POS ---
fmt_b = rng.random(len(v)) < 0.3
v["fecha"] = np.where(fmt_b, v.fecha.dt.strftime("%d/%m/%Y"), v.fecha.dt.strftime("%Y-%m-%d"))
coma = rng.random(len(v)) < 0.25
v["precio_unitario"] = np.where(coma, v.precio_unitario.map(lambda x: f"{x:.2f}".replace(".", ",")), v.precio_unitario.map(lambda x: f"{x:.2f}"))
raro = rng.random(len(v)) < 0.05
v.loc[raro, "codigo"] = " " + v.loc[raro, "codigo"].str.lower() + " "
dev = v.sample(frac=0.006, random_state=3).copy(); dev["cantidad"] *= -1      # devoluciones
dup = v.sample(frac=0.01, random_state=4)                                       # duplicados del POS
v = pd.concat([v, dev, dup]).sample(frac=1, random_state=5).reset_index(drop=True)

productos.to_csv(RAW / "productos.csv", index=False)
tiendas.to_csv(RAW / "tiendas.csv", index=False)
v.to_csv(RAW / "ventas_pos.csv", index=False)
pd.DataFrame(inv, columns=["fecha_corte", "tienda_id", "codigo", "stock"]).to_csv(RAW / "inventario_semanal.csv", index=False)
print("lineas de venta (crudas):", len(v), "| productos:", len(productos))
