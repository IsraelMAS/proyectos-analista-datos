"""
Corrector automático — ejercicios_python.py
Uso:  python corregir.py        -> corrige los 25
      python corregir.py 7      -> solo el ejercicio 7
"""
import json, math, os, sys, traceback

AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, AQUI)
DATOS = os.path.join(AQUI, "..", "datos")
import ejercicios_python as ej

TESTS = json.loads(r"""[{"n": 1, "fn": "calcular_igv", "args": [100], "esperado": 18.0}, {"n": 1, "fn": "calcular_igv", "args": [59.9], "esperado": 10.78}, {"n": 1, "fn": "calcular_igv", "args": [1234.56], "esperado": 222.22}, {"n": 2, "fn": "desglosar_precio", "args": [118], "esperado": [100.0, 18.0]}, {"n": 2, "fn": "desglosar_precio", "args": [7.5], "esperado": [6.36, 1.14]}, {"n": 2, "fn": "desglosar_precio", "args": [24.9], "esperado": [21.1, 3.8]}, {"n": 3, "fn": "formatear_soles", "args": [1234.5], "esperado": "S/ 1,234.50"}, {"n": 3, "fn": "formatear_soles", "args": [7], "esperado": "S/ 7.00"}, {"n": 3, "fn": "formatear_soles", "args": [1085450.4], "esperado": "S/ 1,085,450.40"}, {"n": 4, "fn": "validar_ruc", "args": ["20100070970"], "esperado": true}, {"n": 4, "fn": "validar_ruc", "args": ["20100070971"], "esperado": false}, {"n": 4, "fn": "validar_ruc", "args": ["10456789012"], "esperado": false}, {"n": 4, "fn": "validar_ruc", "args": ["30123456789"], "esperado": false}, {"n": 4, "fn": "validar_ruc", "args": ["2010007097"], "esperado": false}, {"n": 4, "fn": "validar_ruc", "args": ["2010007097A"], "esperado": false}, {"n": 5, "fn": "tipo_comprobante", "args": [" f001-000123"], "esperado": "Factura"}, {"n": 5, "fn": "tipo_comprobante", "args": ["B002-000045"], "esperado": "Boleta"}, {"n": 5, "fn": "tipo_comprobante", "args": ["T001-1"], "esperado": "Otro"}, {"n": 6, "fn": "limpiar_nombre", "args": ["  juan   PEREZ  quispe "], "esperado": "Juan Perez Quispe"}, {"n": 6, "fn": "limpiar_nombre", "args": ["MARÍA del   carmen"], "esperado": "María Del Carmen"}, {"n": 7, "fn": "gratificacion", "args": [1130, 6], "esperado": 1231.7}, {"n": 7, "fn": "gratificacion", "args": [2500, 4], "esperado": 1816.67}, {"n": 7, "fn": "gratificacion", "args": [1500, 0], "esperado": 0.0}, {"n": 8, "fn": "cts_semestral", "args": [1200, 6], "esperado": 700.0}, {"n": 8, "fn": "cts_semestral", "args": [1130, 3], "esperado": 329.58}, {"n": 8, "fn": "cts_semestral", "args": [3000, 6], "esperado": 1750.0}, {"n": 9, "fn": "descuento_pension", "args": [1500, "ONP"], "esperado": 195.0}, {"n": 9, "fn": "descuento_pension", "args": [1500, "AFP"], "esperado": 170.55}, {"n": 9, "fn": "descuento_pension", "args": [2800, "AFP"], "esperado": 318.36}, {"n": 9, "fn": "descuento_pension", "args": [1500, "SPP"], "esperado": "ValueError"}, {"n": 10, "fn": "dias_habiles", "args": ["2026-07-27", "2026-07-31", ["2026-01-01", "2026-04-02", "2026-04-03", "2026-05-01", "2026-06-07", "2026-06-29", "2026-07-23", "2026-07-28", "2026-07-29", "2026-08-06", "2026-08-30", "2026-10-08", "2026-11-01", "2026-12-08", "2026-12-09", "2026-12-25"]], "esperado": 3}, {"n": 10, "fn": "dias_habiles", "args": ["2026-12-01", "2026-12-31", ["2026-01-01", "2026-04-02", "2026-04-03", "2026-05-01", "2026-06-07", "2026-06-29", "2026-07-23", "2026-07-28", "2026-07-29", "2026-08-06", "2026-08-30", "2026-10-08", "2026-11-01", "2026-12-08", "2026-12-09", "2026-12-25"]], "esperado": 20}, {"n": 10, "fn": "dias_habiles", "args": ["2026-01-01", "2026-01-31", ["2026-01-01", "2026-04-02", "2026-04-03", "2026-05-01", "2026-06-07", "2026-06-29", "2026-07-23", "2026-07-28", "2026-07-29", "2026-08-06", "2026-08-30", "2026-10-08", "2026-11-01", "2026-12-08", "2026-12-09", "2026-12-25"]], "esperado": 21}, {"n": 11, "fn": "es_palindromo", "args": ["Anita lava la tina"], "esperado": true}, {"n": 11, "fn": "es_palindromo", "args": ["Dábale arroz a la zorra el abad"], "esperado": true}, {"n": 11, "fn": "es_palindromo", "args": ["Lima Norte"], "esperado": false}, {"n": 12, "fn": "segundo_mayor", "args": [[5, 9, 9, 3]], "esperado": 5}, {"n": 12, "fn": "segundo_mayor", "args": [[4, 4]], "esperado": null}, {"n": 12, "fn": "segundo_mayor", "args": [[-1, -5, -3]], "esperado": -3}, {"n": 12, "fn": "segundo_mayor", "args": [[]], "esperado": null}, {"n": 13, "fn": "contar_palabras", "args": ["Yape, yape y PLIN."], "esperado": {"yape": 2, "y": 1, "plin": 1}}, {"n": 13, "fn": "contar_palabras", "args": ["¿Boleta o factura? Factura."], "esperado": {"boleta": 1, "o": 1, "factura": 2}}, {"n": 14, "fn": "eliminar_duplicados", "args": [[3, 1, 3, 2, 1]], "esperado": [3, 1, 2]}, {"n": 14, "fn": "eliminar_duplicados", "args": [["F001", "B001", "F001"]], "esperado": ["F001", "B001"]}, {"n": 14, "fn": "eliminar_duplicados", "args": [[]], "esperado": []}, {"n": 15, "fn": "yape_plin", "args": [5], "esperado": ["1", "2", "Yape", "4", "Plin"]}, {"n": 15, "fn": "yape_plin", "args": [15], "esperado": ["1", "2", "Yape", "4", "Plin", "Yape", "7", "8", "Yape", "Plin", "11", "Yape", "13", "14", "YapePlin"]}, {"n": 16, "fn": "sumar_por", "args": [[{"t": "A", "m": 10}, {"t": "B", "m": 5}, {"t": "A", "m": 2.5}], "t", "m"], "esperado": {"A": 12.5, "B": 5}}, {"n": 16, "fn": "sumar_por", "args": [[{"d": "Comas", "v": 7.5}, {"d": "Comas", "v": 7.2}, {"d": "Los Olivos", "v": 1.8}], "d", "v"], "esperado": {"Comas": 14.7, "Los Olivos": 1.8}}, {"n": 17, "fn": "cargar_ventas", "args": ["@"], "esperado": {"filas": 10310, "suma_importe": 207125.3}}, {"n": 18, "fn": "total_por_tienda", "args": ["@"], "esperado": {"Bodega Los Olivos": 64670.1, "Bodega Comas": 47045.8, "Bodega San Martín de Porres": 35652.0, "Bodega Independencia": 27877.7, "Bodega Cercado": 19954.1, "Bodega San Isidro": 11925.6}}, {"n": 19, "fn": "ventas_por_mes", "args": ["@"], "esperado": {"2026-01": 18894.2, "2026-02": 15604.6, "2026-03": 17702.6, "2026-04": 17214.7, "2026-05": 21285.2, "2026-06": 15937.5, "2026-07": 19071.8, "2026-08": 18004.8, "2026-09": 16654.9, "2026-10": 18927.4, "2026-11": 18142.1, "2026-12": 9685.5}}, {"n": 20, "fn": "top_productos", "args": ["@"], "esperado": ["Cerveza Pilsen 630 ml", "Aceite Primor 1 L", "Fideos Don Vittorio 500 g", "Pollo entero kg", "Lentejas 500 g"]}, {"n": 20, "fn": "top_productos", "args": ["@", 3], "esperado": ["Cerveza Pilsen 630 ml", "Aceite Primor 1 L", "Fideos Don Vittorio 500 g"]}, {"n": 21, "fn": "ticket_promedio_por_medio", "args": ["@"], "esperado": {"Efectivo": 54.41, "Plin": 54.26, "Tarjeta": 54.07, "Yape": 50.46}}, {"n": 22, "fn": "clientes_inactivos", "args": ["@"], "esperado": 57}, {"n": 22, "fn": "clientes_inactivos", "args": ["@", "2026-12-31", 30], "esperado": 200}, {"n": 23, "fn": "comprobantes_duplicados", "args": ["@"], "esperado": ["B001-000700", "B001-000787", "B002-000529", "B002-000548", "B002-000563", "B004-000216", "F001-000074", "F001-000154"]}, {"n": 24, "fn": "margen_por_categoria", "args": ["@"], "esperado": {"Abarrotes": 0.1793, "Bebidas": 0.3024, "Frescos": 0.1046, "Limpieza": 0.2076, "Lácteos": 0.2031, "Panadería": 0.2069, "Snacks": 0.2619}}, {"n": 25, "fn": "rucs_invalidos", "args": ["@"], "esperado": [7, 8, 21, 33, 42, 58]}]""")


def igual(a, b):
    if isinstance(a, tuple): a = list(a)
    if isinstance(a, float) or isinstance(b, float):
        try: return math.isclose(float(a), float(b), abs_tol=0.011)
        except (TypeError, ValueError): return False
    if isinstance(a, dict) and isinstance(b, dict):
        return set(map(str, a)) == set(map(str, b)) and all(igual(a[k], b[str(k)] if str(k) in b else b[k]) for k in a)
    if isinstance(a, list) and isinstance(b, list):
        return len(a) == len(b) and all(igual(x, y) for x, y in zip(a, b))
    return a == b


def correr(t):
    args = [DATOS if x == "@" else x for x in t["args"]]
    f = getattr(ej, t["fn"])
    if t["esperado"] == "ValueError":
        try:
            f(*args)
            return False, "no lanzó ValueError"
        except ValueError:
            return True, None
    r = f(*args)
    if t["fn"] == "cargar_ventas":
        if r is None or "importe" not in getattr(r, "columns", []):
            return False, "debe devolver un DataFrame con la columna importe"
        r = {"filas": int(len(r)), "suma_importe": round(float(r["importe"].sum()), 2)}
    if hasattr(r, "item"): r = r.item()
    return igual(r, t["esperado"]), r


def main():
    solo = int(sys.argv[1]) if len(sys.argv) > 1 else None
    ok_por_ej, total_por_ej = {}, {}
    for t in TESTS:
        if solo and t["n"] != solo: continue
        n = t["n"]; total_por_ej[n] = total_por_ej.get(n, 0) + 1
        try:
            ok, obtenido = correr(t)
        except Exception as e:
            ok, obtenido = False, f"ERROR: {type(e).__name__}: {e}"
        if ok:
            ok_por_ej[n] = ok_por_ej.get(n, 0) + 1
        elif solo or total_por_ej[n] == 1 or True:
            args = ", ".join(repr(a) if a != "@" else "datos" for a in t["args"])
            texto = repr(obtenido)
            if len(texto) > 160: texto = texto[:160] + "..."
            esp = repr(t["esperado"])
            if len(esp) > 160: esp = esp[:160] + "..."
            print(f"  Ej {n:>2} {t['fn']}({args[:60]})\n        esperado: {esp}\n        obtenido: {texto}")
    print()
    print("=" * 46)
    bien = 0
    for n in sorted(total_por_ej):
        estado = "Correcto" if ok_por_ej.get(n, 0) == total_por_ej[n] else "Revisa"
        bien += estado == "Correcto"
        print(f"  Ejercicio {n:>2}: {estado}  ({ok_por_ej.get(n, 0)}/{total_por_ej[n]} casos)")
    print("=" * 46)
    print(f"  Resultado: {bien}/{len(total_por_ej)} ejercicios correctos")


if __name__ == "__main__":
    main()
