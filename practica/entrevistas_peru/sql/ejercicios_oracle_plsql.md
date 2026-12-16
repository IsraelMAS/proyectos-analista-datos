# Ejercicios Oracle y PL/SQL para entrevistas — Bodegas Lima Norte

Lo que más preguntan en pruebas técnicas de Oracle en Perú (bancos, telcos, retail): funciones propias de Oracle,
jerarquías, MERGE, y PL/SQL con funciones, procedimientos, cursores, triggers y paquetes.

Antes de empezar ejecuta `01_crear_tablas.sql` y `02_carga_datos.sql`. Activa la salida con `SET SERVEROUTPUT ON`.
Hazlos **en orden** (el O8 debe existir antes del O9 y el O12 cambia datos). Soluciones: `soluciones/soluciones_oracle_plsql.sql`.

---

## Bloque 1 · Funciones propias de Oracle

### O1 · NVL
Las boletas sin cliente deben mostrarse como **"CLIENTE VARIOS"**. ¿Cuántas ventas emitidas hay a cliente varios y por qué monto?
> Esperado: **1,457** ventas · **S/ 76,043.90**. Pregunta de entrevista: diferencia entre `NVL`, `NVL2` y `COALESCE`.

### O2 · DECODE vs CASE
Agrupa los medios de pago en canales: Yape y Plin = **Digital**; Efectivo y Tarjeta se quedan igual. Total por canal.
> Esperado: Efectivo 88,581.40 · Digital 86,372.90 · Tarjeta 32,171.00. Resuélvelo con `DECODE` y luego con `CASE`.

### O3 · TO_CHAR con fechas y números
Reporte mensual con el **nombre del mes en español** ("Enero 2026") y el total con formato `S/ 18,894.20`, ordenado cronológicamente.
> Esperado: 12 filas; Enero 2026 = S/ 18,894.20 … Diciembre 2026 = S/ 9,685.50. Trampa: si ordenas por el texto, Abril sale primero.

### O4 · La trampa de ROWNUM
Top 3 clientes por monto comprado. Hazlo con `ROWNUM` (correctamente) y con `FETCH FIRST`.
> Esperado: 89 Fernando Paredes Cárdenas 1,439.80 · 90 Javier Paredes Espinoza 1,321.30 · 94 Lucía García Rojas 1,183.10.
> Explica por qué `WHERE ROWNUM <= 3 ORDER BY monto DESC` da un resultado equivocado.

### O5 · CONNECT BY (jerarquías)
Arma el **organigrama** desde el Gerente General con `LEVEL`, sangría con `LPAD` y la ruta con `SYS_CONNECT_BY_PATH`.
> Esperado: 29 filas. Por nivel: 1 gerente · 7 en nivel 2 (6 administradores + 1 analista) · 21 en nivel 3.

### O6 · LISTAGG
Una fila por categoría con la cantidad de productos y sus nombres separados por coma (en orden alfabético).
> Esperado: Abarrotes 7 · Bebidas 5 · Frescos 2 · Limpieza 4 · Lácteos 4 · Panadería 2 · Snacks 4.

## Bloque 2 · DML avanzado

### O7 · SEQUENCE
Crea `seq_ventas` (inicia en 5001) y registra una venta nueva: boleta `B001` con el número siguiente al máximo de esa serie,
fecha 16/12/2026, tienda 1, empleado 9, pago Yape, 2 unidades del producto 1. Usa un bloque anónimo.
> Esperado: `Venta 5001 registrada: B001-001000` (si no cambiaste nada antes).

### O8 · TRIGGER de auditoría
Crea `trg_productos_precio`: cada vez que cambie `precio_unit` en `productos`, inserta en `productos_log`
el id, precio anterior, precio nuevo, usuario y fecha. Solo si el precio realmente cambió.

### O9 · MERGE
Usa `precios_nuevos` para actualizar precios de productos existentes e **insertar** los que no existen.
> Esperado: 6 filas fusionadas (5 actualizadas + Gaseosa Guaraná insertada) y **5 filas** en `productos_log` gracias al O8.

## Bloque 3 · PL/SQL

### O10 · Función `fn_validar_ruc`
Devuelve 1 si el RUC es válido y 0 si no (11 dígitos, prefijo 10/15/16/17/20 y dígito verificador módulo 11 con factores 5,4,3,2,7,6,5,4,3,2).
Úsala en un SELECT para listar clientes con RUC inválido.
> Esperado: **6** clientes: 7, 8, 21, 33, 42, 58 (los mismos que el ejercicio 25 de Python).

### O11 · Función + Vista
Crea `fn_sin_igv(monto)` (monto / 1.18 redondeado a 2) y la vista `vw_ventas_detalle` con comprobante `B001-000123`,
tienda, producto, total, base imponible e IGV. Luego resume base, IGV y total por tienda.
> Esperado: el total por tienda coincide con el S3 (Los Olivos 64,670.10).

### O12 · Procedimiento con excepciones
`sp_anular_venta(p_venta_id, p_motivo)`: cambia el estado a ANULADA y registra en `ventas_log`.
Debe manejar: venta que **no existe** (`NO_DATA_FOUND`), venta **ya anulada** (excepción propia) y cualquier otro error (`OTHERS` → log + `RAISE`).
> Prueba con 1 (se anula), 29 (ya estaba anulada) y 99999 (no existe).

### O13 · Cursor
Recorre las tiendas con un cursor y muestra con `DBMS_OUTPUT` el nombre y su total, más una línea TOTAL al final.
> Esperado: TOTAL S/ 207,125.30 (si ya corriste el O7 y O12, cambia un poco: explica por qué).

### O14 · Paquete `pkg_planilla`
Paquete con constantes de tasas y tres funciones: `gratificacion(sueldo, meses)`, `cts(sueldo, meses)` y
`descuento_pension(sueldo, sistema)`. Úsalo para listar la planilla y obtener totales.
> Esperado (6 meses): descuentos 6,787.99 · neto 51,432.01 · gratificación diciembre 63,459.80 · CTS 33,961.70.

### O15 · Índices y EXPLAIN PLAN
Mira el plan de `SELECT * FROM ventas WHERE cliente_id = 90 AND estado = 'EMITIDA'`, crea un índice compuesto y compara.
Responde: ¿por qué un índice puede no usarse con `WHERE TRUNC(fecha) = ...`?

---

## Preguntas orales frecuentes (respóndelas en 30 segundos)

1. ¿Diferencia entre `DELETE`, `TRUNCATE` y `DROP`?
2. ¿Qué es un `COMMIT` implícito? ¿Qué sentencias lo provocan? (DDL como CREATE/ALTER/DROP/TRUNCATE)
3. Procedimiento vs función en PL/SQL.
4. ¿Qué es un cursor implícito y uno explícito? ¿Qué es `SQL%ROWCOUNT`?
5. `%TYPE` y `%ROWTYPE`: ¿para qué sirven?
6. ¿Qué hace `BULK COLLECT` y `FORALL`? ¿Cuándo los usarías?
7. `UNION` vs `UNION ALL`.
8. `WHERE` vs `HAVING`.
9. ¿Qué es una vista materializada?
10. ¿Qué es el error "mutating table" en un trigger?
