"""
SOLUCIONARIO — Ejercicios de Python para entrevistas (Perú)
Míralo solo después de intentar cada ejercicio.
"""
import datetime as dt
import os
import unicodedata

import pandas as pd

TASA_IGV = 0.18

# =====================================================================
# BLOQUE A — Lógica de negocio peruana
# =====================================================================

def calcular_igv(base):
    return round(base * TASA_IGV, 2)


def desglosar_precio(total):
    base = round(total / (1 + TASA_IGV), 2)
    igv = round(total - base, 2)
    return base, igv


def formatear_soles(monto):
    return f"S/ {monto:,.2f}"


def validar_ruc(ruc):
    ruc = str(ruc).strip()
    if len(ruc) != 11 or not ruc.isdigit():
        return False
    if ruc[:2] not in ("10", "15", "16", "17", "20"):
        return False
    factores = [5, 4, 3, 2, 7, 6, 5, 4, 3, 2]
    suma = sum(int(d) * f for d, f in zip(ruc[:10], factores))
    digito = 11 - suma % 11
    if digito == 10:
        digito = 0
    elif digito == 11:
        digito = 1
    return digito == int(ruc[10])


def tipo_comprobante(serie_numero):
    letra = serie_numero.strip().upper()[:1]
    return {"F": "Factura", "B": "Boleta"}.get(letra, "Otro")


def limpiar_nombre(texto):
    return " ".join(texto.split()).title()


def gratificacion(sueldo, meses_completos):
    return round(sueldo * meses_completos / 6 * 1.09, 2)


def cts_semestral(sueldo, meses_completos):
    computable = sueldo + sueldo / 6
    return round(computable * meses_completos / 12, 2)


def descuento_pension(sueldo, sistema):
    tasas = {"ONP": 0.13, "AFP": 0.1137}
    if sistema not in tasas:
        raise ValueError("Sistema de pensión no válido")
    return round(sueldo * tasas[sistema], 2)


def dias_habiles(inicio, fin, feriados):
    a = dt.date.fromisoformat(inicio)
    b = dt.date.fromisoformat(fin)
    fer = {dt.date.fromisoformat(f) for f in feriados}
    total = 0
    d = a
    while d <= b:
        if d.weekday() < 5 and d not in fer:
            total += 1
        d += dt.timedelta(days=1)
    return total


# =====================================================================
# BLOQUE B — Clásicos de entrevista
# =====================================================================

def _sin_tildes(texto):
    return "".join(c for c in unicodedata.normalize("NFD", texto) if unicodedata.category(c) != "Mn")


def es_palindromo(texto):
    limpio = "".join(c for c in _sin_tildes(texto).lower() if c.isalnum())
    return limpio == limpio[::-1]


def segundo_mayor(numeros):
    distintos = sorted(set(numeros), reverse=True)
    return distintos[1] if len(distintos) >= 2 else None


def contar_palabras(texto):
    conteo = {}
    for p in texto.lower().split():
        p = p.strip(".,;:!?¡¿")
        if p:
            conteo[p] = conteo.get(p, 0) + 1
    return conteo


def eliminar_duplicados(lista):
    vistos, salida = set(), []
    for x in lista:
        if x not in vistos:
            vistos.add(x)
            salida.append(x)
    return salida


def yape_plin(n):
    salida = []
    for i in range(1, n + 1):
        if i % 15 == 0:
            salida.append("YapePlin")
        elif i % 3 == 0:
            salida.append("Yape")
        elif i % 5 == 0:
            salida.append("Plin")
        else:
            salida.append(str(i))
    return salida


def sumar_por(registros, clave, valor):
    totales = {}
    for r in registros:
        totales[r[clave]] = round(totales.get(r[clave], 0) + r[valor], 2)
    return totales


# =====================================================================
# BLOQUE C — pandas con los datos de Bodegas Lima Norte
# =====================================================================

def cargar_ventas(carpeta):
    v = pd.read_csv(os.path.join(carpeta, "ventas.csv"), parse_dates=["fecha"])
    d = pd.read_csv(os.path.join(carpeta, "detalle_venta.csv"))
    df = d.merge(v, on="venta_id")
    df = df[df["estado"] == "EMITIDA"].copy()
    df["importe"] = df["cantidad"] * df["precio_unit"]
    return df


def total_por_tienda(carpeta):
    df = cargar_ventas(carpeta)
    t = pd.read_csv(os.path.join(carpeta, "tiendas.csv"))
    r = df.merge(t[["tienda_id", "nombre"]], on="tienda_id").groupby("nombre")["importe"].sum()
    return {k: round(v, 2) for k, v in r.sort_values(ascending=False).items()}


def ventas_por_mes(carpeta):
    df = cargar_ventas(carpeta)
    r = df.groupby(df["fecha"].dt.strftime("%Y-%m"))["importe"].sum()
    return {k: round(v, 2) for k, v in r.items()}


def top_productos(carpeta, n=5):
    df = cargar_ventas(carpeta)
    p = pd.read_csv(os.path.join(carpeta, "productos.csv"))
    r = (df.groupby("producto_id")["cantidad"].sum()
           .sort_values(ascending=False, kind="mergesort").head(n))
    nombres = p.set_index("producto_id")["nombre"]
    return [nombres[i] for i in r.index]


def ticket_promedio_por_medio(carpeta):
    df = cargar_ventas(carpeta)
    por_venta = df.groupby(["venta_id", "medio_pago"])["importe"].sum().reset_index()
    r = por_venta.groupby("medio_pago")["importe"].mean()
    return {k: round(v, 2) for k, v in r.items()}


def clientes_inactivos(carpeta, fecha_corte="2026-12-31", dias=90):
    df = cargar_ventas(carpeta).dropna(subset=["cliente_id"])
    ultima = df.groupby("cliente_id")["fecha"].max()
    corte = pd.Timestamp(fecha_corte)
    return int(((corte - ultima).dt.days > dias).sum())


def comprobantes_duplicados(carpeta):
    v = pd.read_csv(os.path.join(carpeta, "ventas.csv"))
    v["comprobante"] = v["serie"] + "-" + v["numero"].astype(str).str.zfill(6)
    c = v["comprobante"].value_counts()
    return sorted(c[c > 1].index.tolist())


def margen_por_categoria(carpeta):
    df = cargar_ventas(carpeta)
    p = pd.read_csv(os.path.join(carpeta, "productos.csv"))
    df = df.merge(p[["producto_id", "categoria", "costo_unit"]], on="producto_id")
    df["venta_sin_igv"] = df["importe"] / 1.18
    df["costo_total"] = df["cantidad"] * df["costo_unit"]
    g = df.groupby("categoria")[["venta_sin_igv", "costo_total"]].sum()
    margen = (g["venta_sin_igv"] - g["costo_total"]) / g["venta_sin_igv"]
    return {k: round(v, 4) for k, v in margen.items()}


def rucs_invalidos(carpeta):
    c = pd.read_csv(os.path.join(carpeta, "clientes.csv"), dtype={"ruc": str})
    con_ruc = c.dropna(subset=["ruc"])
    malos = con_ruc[~con_ruc["ruc"].apply(validar_ruc)]
    return sorted(malos["cliente_id"].astype(int).tolist())
