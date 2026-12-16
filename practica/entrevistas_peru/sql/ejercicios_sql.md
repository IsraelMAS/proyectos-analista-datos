# Ejercicios SQL para entrevistas — caso Bodegas Lima Norte

Cadena de 6 bodegas (Los Olivos, Comas, SMP, Independencia, Cercado y San Isidro). Ventas del 02/01/2026 al 15/12/2026.

**Reglas del caso** (te las suelen dar así en la prueba):

- `importe = cantidad * precio_unit` de `detalle_venta`. Los precios **incluyen IGV**.
- Solo cuentan ventas con `estado = 'EMITIDA'`, salvo que el enunciado diga otra cosa.
- `cliente_id` NULL = boleta a cliente varios.

**Tablas:** `tiendas`, `productos`, `clientes`, `empleados` (con `jefe_id`), `ventas` (cabecera: serie, número, fecha, medio de pago, estado) y `detalle_venta`.

Escribe tus respuestas en `mis_respuestas/` y compara con el resultado esperado. Las soluciones están en `soluciones/soluciones_sql.sql`.

Totales de control: **3,899** ventas emitidas · **S/ 207,125.30** vendidos · **109** anuladas.

## S1 · Básico

Lista nombre y precio de los productos de la categoría **Bebidas**, del más caro al más barato.

<details><summary>Pista</summary>ORDER BY</details>

**Resultado esperado:**

| nombre | precio_unit |
|---|---|
| Inca Kola 1.5 L | 7.50 |
| Coca-Cola 1.5 L | 7.20 |
| Cerveza Pilsen 630 ml | 6.90 |
| Chicha morada 1 L | 5.50 |
| Agua San Luis 625 ml | 1.80 |

## S2 · Básico

¿Cuántas ventas **emitidas** tiene cada tienda? Muestra el nombre de la tienda.

<details><summary>Pista</summary>JOIN + GROUP BY</details>

**Resultado esperado:**

| nombre | num_ventas |
|---|---|
| Bodega Los Olivos | 1208 |
| Bodega Comas | 851 |
| Bodega San Martín de Porres | 687 |
| Bodega Independencia | 542 |
| Bodega Cercado | 382 |
| Bodega San Isidro | 229 |

## S3 · Básico

Total vendido (importe) por tienda, de mayor a menor.

<details><summary>Pista</summary>JOIN de 3 tablas</details>

**Resultado esperado:**

| nombre | total |
|---|---|
| Bodega Los Olivos | 64,670.10 |
| Bodega Comas | 47,045.80 |
| Bodega San Martín de Porres | 35,652.00 |
| Bodega Independencia | 27,877.70 |
| Bodega Cercado | 19,954.10 |
| Bodega San Isidro | 11,925.60 |

## S4 · Intermedio

Total vendido por medio de pago y el **% que representa** del total general (2 decimales).

<details><summary>Pista</summary>SUM() OVER ()</details>

**Resultado esperado:**

| medio_pago | total | pct |
|---|---|---|
| Efectivo | 88,581.40 | 42.77 |
| Yape | 60,708.10 | 29.31 |
| Tarjeta | 32,171.00 | 15.53 |
| Plin | 25,664.80 | 12.39 |

## S5 · Intermedio

Productos que **nunca** se vendieron.

<details><summary>Pista</summary>NOT EXISTS / LEFT JOIN ... IS NULL</details>

**Resultado esperado:**

| producto_id | nombre |
|---|---|
| 27 | Quinua 500 g |
| 28 | Kiwicha pop 200 g |

## S6 · Intermedio

Clientes con **18 o más** compras emitidas (id, nombre, compras), de más a menos compras.

<details><summary>Pista</summary>HAVING</details>

**Resultado esperado:**

| cliente_id | nombre | compras |
|---|---|---|
| 90 | Javier Paredes Espinoza | 22 |
| 28 | Negocios Amazonas S.A.C. | 20 |
| 64 | Carlos García Ríos | 20 |
| 30 | Distribuidora Huaylas S.A.C. | 19 |
| 93 | Rosa Sánchez García | 19 |
| 3 | Distribuidora Lima Norte S.A.C. | 18 |
| … (13 filas en total) | | |

## S7 · Intermedio

Ticket promedio por tienda = total vendido / número de ventas (2 decimales).

<details><summary>Pista</summary>COUNT(DISTINCT)</details>

**Resultado esperado:**

| nombre | ticket_promedio |
|---|---|
| Bodega Comas | 55.28 |
| Bodega Los Olivos | 53.53 |
| Bodega Cercado | 52.24 |
| Bodega San Isidro | 52.08 |
| Bodega San Martín de Porres | 51.90 |
| Bodega Independencia | 51.43 |

## S8 · Intermedio

Top 5 productos por importe vendido.

<details><summary>Pista</summary>FETCH FIRST / ROWNUM</details>

**Resultado esperado:**

| nombre | total |
|---|---|
| Arroz Costeño 5 kg | 25,647.00 |
| Paneton D'Onofrio 900 g | 20,858.60 |
| Queso fresco 500 g | 14,485.50 |
| Aceite Primor 1 L | 12,709.20 |
| Detergente Bolívar 800 g | 11,950.00 |

## S9 · Intermedio

Empleados (con tienda) cuyo sueldo es **mayor al promedio de su tienda**.

<details><summary>Pista</summary>Subconsulta correlacionada</details>

**Resultado esperado:**

| nombre | cargo | tienda_id | sueldo |
|---|---|---|---|
| Elena Ramírez Huamán | Administrador de Tienda | 1 | 3,200.00 |
| Lucía Valverde García | Administrador de Tienda | 2 | 3,200.00 |
| Sofía Torres Sánchez | Administrador de Tienda | 3 | 3,000.00 |
| Lucía Torres Aguilar | Administrador de Tienda | 4 | 3,500.00 |
| María Torres Aguilar | Administrador de Tienda | 5 | 3,500.00 |
| Diana Chávez Rojas | Administrador de Tienda | 6 | 2,800.00 |

## S10 · Intermedio

Cada empleado con el nombre de su jefe. Debe aparecer también quien no tiene jefe.

<details><summary>Pista</summary>SELF JOIN + LEFT JOIN</details>

**Resultado esperado:**

| empleado | cargo | jefe |
|---|---|---|
| Roberto Salazar Ríos | Gerente General | NULL |
| Andrea Paredes Díaz | Analista de Datos | Roberto Salazar Ríos |
| Elena Ramírez Huamán | Administrador de Tienda | Roberto Salazar Ríos |
| Lucía Valverde García | Administrador de Tienda | Roberto Salazar Ríos |
| … (29 filas en total) | | |

## S11 · Intermedio

Total vendido por mes (formato `2026-01`). Diciembre llega solo hasta el 15.

<details><summary>Pista</summary>TO_CHAR(fecha,'YYYY-MM')</details>

**Resultado esperado:**

| mes | total |
|---|---|
| 2026-01 | 18,894.20 |
| 2026-02 | 15,604.60 |
| 2026-03 | 17,702.60 |
| 2026-04 | 17,214.70 |
| 2026-05 | 21,285.20 |
| 2026-06 | 15,937.50 |
| 2026-07 | 19,071.80 |
| 2026-08 | 18,004.80 |
| 2026-09 | 16,654.90 |
| 2026-10 | 18,927.40 |
| 2026-11 | 18,142.10 |
| 2026-12 | 9,685.50 |

## S12 · Intermedio

Detecta **comprobantes duplicados**: misma serie y número registrados más de una vez (usa todas las ventas).

<details><summary>Pista</summary>GROUP BY + HAVING</details>

**Resultado esperado:**

| serie | numero | veces |
|---|---|---|
| B001 | 700 | 2 |
| B001 | 787 | 2 |
| B002 | 529 | 2 |
| B002 | 548 | 2 |
| B002 | 563 | 2 |
| B004 | 216 | 2 |
| F001 | 74 | 2 |
| F001 | 154 | 2 |

## S13 · Avanzado

Ranking de tiendas por total vendido con `RANK()`.

<details><summary>Pista</summary>Funciones analíticas</details>

**Resultado esperado:**

| nombre | total | puesto |
|---|---|---|
| Bodega Los Olivos | 64,670.10 | 1 |
| Bodega Comas | 47,045.80 | 2 |
| Bodega San Martín de Porres | 35,652.00 | 3 |
| Bodega Independencia | 27,877.70 | 4 |
| Bodega Cercado | 19,954.10 | 5 |
| Bodega San Isidro | 11,925.60 | 6 |

## S14 · Avanzado

Para **Bodega Los Olivos** (tienda_id 1): total por mes, total del mes anterior y variación %.

<details><summary>Pista</summary>CTE + LAG</details>

**Resultado esperado:**

| mes | total | mes_anterior | variacion_pct |
|---|---|---|---|
| 2026-01 | 6,385.70 | NULL | NULL |
| 2026-02 | 4,495.00 | 6,385.70 | -29.61 |
| 2026-03 | 5,549.30 | 4,495.00 | 23.45 |
| 2026-04 | 4,787.20 | 5,549.30 | -13.73 |
| … (12 filas en total) | | | |

## S15 · Avanzado

Ventas por mes y **acumulado** del año.

<details><summary>Pista</summary>SUM() OVER (ORDER BY)</details>

**Resultado esperado:**

| mes | total | acumulado |
|---|---|---|
| 2026-01 | 18,894.20 | 18,894.20 |
| 2026-02 | 15,604.60 | 34,498.80 |
| 2026-03 | 17,702.60 | 52,201.40 |
| 2026-04 | 17,214.70 | 69,416.10 |
| … (12 filas en total) | | |

## S16 · Avanzado

Producto con más **unidades** vendidas en cada categoría.

<details><summary>Pista</summary>ROW_NUMBER() PARTITION BY</details>

**Resultado esperado:**

| categoria | nombre | unidades |
|---|---|---|
| Abarrotes | Aceite Primor 1 L | 1068 |
| Bebidas | Cerveza Pilsen 630 ml | 1115 |
| Frescos | Pollo entero kg | 1039 |
| Limpieza | Papel higiénico Elite x4 | 982 |
| Lácteos | Mantequilla Gloria 200 g | 1019 |
| Panadería | Paneton D'Onofrio 900 g | 634 |
| Snacks | Chocolate Sublime | 1020 |

## S17 · Avanzado

¿Cuántos clientes tienen su última compra hace **más de 90 días** al 31/12/2026?

<details><summary>Pista</summary>MAX(fecha) + resta de fechas</details>

**Resultado esperado:**

| clientes_inactivos |
|---|
| 57 |

## S18 · Avanzado

Clientes que compraron en **las 6 tiendas**.

<details><summary>Pista</summary>COUNT(DISTINCT) en HAVING</details>

**Resultado esperado:**

| cliente_id | nombre | tiendas |
|---|---|---|
| 1 | Comercial El Sol S.A.C. | 6 |
| 3 | Distribuidora Lima Norte S.A.C. | 6 |
| 10 | Negocios Andina S.A.C. | 6 |
| 15 | Corporación Los Andes S.A.C. | 6 |
| … (30 filas en total) | | |

## S19 · Avanzado

Margen bruto por categoría: venta sin IGV (importe/1.18), costo (cantidad × costo_unit) y margen %.

<details><summary>Pista</summary>Agregados combinados</details>

**Resultado esperado:**

| categoria | venta_sin_igv | costo | margen_pct |
|---|---|---|---|
| Bebidas | 24,645.85 | 17,192.30 | 30.24 |
| Snacks | 9,848.56 | 7,269.70 | 26.19 |
| Limpieza | 23,883.81 | 18,926.10 | 20.76 |
| Panadería | 19,171.69 | 15,205.80 | 20.69 |
| Lácteos | 30,596.27 | 24,381.55 | 20.31 |
| Abarrotes | 49,333.81 | 40,488.15 | 17.93 |
| Frescos | 18,049.92 | 16,162.50 | 10.46 |

## S20 · Avanzado

Ventas **anuladas** por tienda: número de comprobantes y monto.

<details><summary>Pista</summary>Filtro por estado</details>

**Resultado esperado:**

| nombre | anuladas | monto_anulado |
|---|---|---|
| Bodega Los Olivos | 30 | 1,548.80 |
| Bodega Comas | 23 | 1,540.10 |
| Bodega Independencia | 15 | 828.30 |
| Bodega Cercado | 14 | 847.90 |
| Bodega San Martín de Porres | 14 | 580.60 |
| Bodega San Isidro | 13 | 772.90 |
