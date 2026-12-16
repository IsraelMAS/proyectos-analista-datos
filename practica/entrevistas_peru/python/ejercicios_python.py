"""
EJERCICIOS DE PYTHON PARA ENTREVISTAS (PERÚ) — 25 ejercicios
==============================================================
Cómo trabajar:
  1. Completa cada función reemplazando `pass` por tu código.
  2. Ejecuta:  python corregir.py        (todos)
              python corregir.py 4       (solo el ejercicio 4)
  3. Verás "Correcto" o "Revisa" con lo que se esperaba.

Bloque A (1-10)  Lógica de negocio peruana: IGV, RUC, planilla, días hábiles
Bloque B (11-16) Clásicos de entrevista: strings, listas, diccionarios
Bloque C (17-25) pandas con los CSV de ../datos (caso Bodegas Lima Norte)

Requisitos: Python 3.10+ y pandas  (pip install pandas)
Las tasas de planilla son referenciales para practicar (ONP 13 %, AFP 11.37 %).
"""
import datetime as dt
import os

import pandas as pd

TASA_IGV = 0.18

# Feriados nacionales 2026 (referencial, para el ejercicio 10)
FERIADOS_2026 = [
    "2026-01-01", "2026-04-02", "2026-04-03", "2026-05-01", "2026-06-07", "2026-06-29",
    "2026-07-23", "2026-07-28", "2026-07-29", "2026-08-06", "2026-08-30", "2026-10-08",
    "2026-11-01", "2026-12-08", "2026-12-09", "2026-12-25",
]

# =====================================================================
# BLOQUE A — Lógica de negocio peruana
# =====================================================================

def calcular_igv(base):
    """1. Devuelve el IGV (18 %) de una base imponible, redondeado a 2 decimales.
    calcular_igv(100) -> 18.0
    """
    pass


def desglosar_precio(total):
    """2. Un precio de bodega YA incluye IGV. Devuelve una tupla (base, igv).
    Redondea la base a 2 decimales y calcula igv = total - base (también a 2).
    desglosar_precio(118) -> (100.0, 18.0)
    """
    pass


def formatear_soles(monto):
    """3. Formatea un monto como texto en soles con separador de miles.
    formatear_soles(1234.5) -> "S/ 1,234.50"
    """
    pass


def validar_ruc(ruc):
    """4. Valida un RUC peruano. Debe:
       - tener 11 dígitos numéricos
       - empezar con 10, 15, 16, 17 o 20
       - cumplir el dígito verificador (módulo 11):
           factores = [5,4,3,2,7,6,5,4,3,2] sobre los 10 primeros dígitos
           suma = Σ dígito * factor
           d = 11 - (suma % 11);  si d == 10 -> 0;  si d == 11 -> 1
           d debe ser igual al dígito 11
    validar_ruc("20100070970") -> True
    """
    pass


def tipo_comprobante(serie_numero):
    """5. Según la primera letra de la serie: F -> "Factura", B -> "Boleta", otro -> "Otro".
    Ignora espacios y minúsculas.   tipo_comprobante(" f001-000123") -> "Factura"
    """
    pass


def limpiar_nombre(texto):
    """6. Quita espacios de más y deja Nombre Propio.
    limpiar_nombre("  juan   PEREZ  quispe ") -> "Juan Perez Quispe"
    """
    pass


def gratificacion(sueldo, meses_completos):
    """7. Gratificación (julio o diciembre) incluyendo la bonificación extraordinaria del 9 %:
       sueldo * meses_completos / 6 * 1.09   -> redondeado a 2
    gratificacion(1130, 6) -> 1231.7
    """
    pass


def cts_semestral(sueldo, meses_completos):
    """8. CTS de un semestre. Remuneración computable = sueldo + 1/6 del sueldo
       (sexto de la gratificación). CTS = computable * meses / 12  -> redondeado a 2
    cts_semestral(1200, 6) -> 700.0
    """
    pass


def descuento_pension(sueldo, sistema):
    """9. Descuento de pensión: "ONP" 13 %, "AFP" 11.37 %. Redondea a 2.
       Si el sistema no es ONP ni AFP, lanza ValueError.
    descuento_pension(1500, "ONP") -> 195.0
    """
    pass


def dias_habiles(inicio, fin, feriados):
    """10. Cuenta los días de lunes a viernes entre inicio y fin (ambos incluidos,
       formato "YYYY-MM-DD") que NO sean feriado.
    dias_habiles("2026-07-27", "2026-07-31", FERIADOS_2026) -> 3
    """
    pass


# =====================================================================
# BLOQUE B — Clásicos de entrevista
# =====================================================================

def es_palindromo(texto):
    """11. True si se lee igual al derecho y al revés, ignorando espacios,
       mayúsculas, tildes y signos.   es_palindromo("Anita lava la tina") -> True
    """
    pass


def segundo_mayor(numeros):
    """12. Segundo número más grande SIN contar repetidos. Si no existe -> None.
    segundo_mayor([5, 9, 9, 3]) -> 5        segundo_mayor([4, 4]) -> None
    """
    pass


def contar_palabras(texto):
    """13. Diccionario palabra -> veces que aparece (en minúsculas, sin . , ; : ! ? ¡ ¿).
    contar_palabras("Yape, yape y PLIN.") -> {"yape": 2, "y": 1, "plin": 1}
    """
    pass


def eliminar_duplicados(lista):
    """14. Quita duplicados manteniendo el orden de primera aparición.
    eliminar_duplicados([3, 1, 3, 2, 1]) -> [3, 1, 2]
    """
    pass


def yape_plin(n):
    """15. FizzBuzz peruano: lista de textos del 1 a n.
       múltiplo de 3 -> "Yape", de 5 -> "Plin", de ambos -> "YapePlin", si no el número como texto.
    yape_plin(5) -> ["1", "2", "Yape", "4", "Plin"]
    """
    pass


def sumar_por(registros, clave, valor):
    """16. Agrupa una lista de diccionarios y suma un campo (sin pandas), redondeando a 2.
    sumar_por([{"t": "A", "m": 10}, {"t": "B", "m": 5}, {"t": "A", "m": 2.5}], "t", "m")
        -> {"A": 12.5, "B": 5}
    """
    pass


# =====================================================================
# BLOQUE C — pandas con los datos de Bodegas Lima Norte
#   `carpeta` es la ruta a la carpeta datos (corregir.py la pasa sola).
#   Precios con IGV. importe = cantidad * precio_unit. Solo ventas EMITIDA.
# =====================================================================

def cargar_ventas(carpeta):
    """17. Lee ventas.csv (fecha como fecha) y detalle_venta.csv, únelas por venta_id,
       deja solo estado "EMITIDA" y agrega la columna importe = cantidad * precio_unit.
       Devuelve el DataFrame (una fila por ítem vendido).
    """
    pass


def total_por_tienda(carpeta):
    """18. Diccionario {nombre de tienda: total vendido}, de mayor a menor, redondeado a 2."""
    pass


def ventas_por_mes(carpeta):
    """19. Diccionario {"2026-01": total, "2026-02": total, ...} redondeado a 2."""
    pass


def top_productos(carpeta, n=5):
    """20. Lista con los NOMBRES de los n productos con más UNIDADES vendidas (de mayor a menor)."""
    pass


def ticket_promedio_por_medio(carpeta):
    """21. Ticket promedio (importe total de cada venta, promediado) por medio de pago.
       Diccionario {"Efectivo": x, "Plin": y, ...} redondeado a 2.
       Ojo: primero suma por venta, luego promedia.
    """
    pass


def clientes_inactivos(carpeta, fecha_corte="2026-12-31", dias=90):
    """22. Cuántos clientes (con cliente_id) tienen su ÚLTIMA compra hace más de `dias`
       días respecto a fecha_corte. Devuelve un entero.
    """
    pass


def comprobantes_duplicados(carpeta):
    """23. Usa ventas.csv completo (todos los estados). Arma el comprobante "B001-000123"
       (número con 6 dígitos) y devuelve la lista ORDENADA de los que aparecen más de una vez.
    """
    pass


def margen_por_categoria(carpeta):
    """24. Margen bruto por categoría = (venta sin IGV - costo) / venta sin IGV
       venta sin IGV = importe / 1.18 ; costo = cantidad * costo_unit (productos.csv)
       Diccionario {categoria: margen} redondeado a 4 decimales (0.3125 = 31.25 %).
    """
    pass


def rucs_invalidos(carpeta):
    """25. Lee clientes.csv (lee ruc como texto) y, usando tu validar_ruc, devuelve la lista
       ORDENADA de cliente_id cuyo RUC (no vacío) es inválido.
    """
    pass
