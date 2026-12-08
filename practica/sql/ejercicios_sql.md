# Ejercicios SQL y PL/SQL en Oracle — modelo telecom

Antes de empezar ejecuta `../oracle/01_crear_tablas.sql` y `../oracle/02_carga_datos.sql`.
Guarda tus respuestas en `mis_respuestas/nivel1.sql`, `nivel2.sql` y `nivel3_plsql.sql`.
Cada ejercicio trae el **resultado esperado** para que compruebes tu consulta. Las soluciones
están en `soluciones/`: ábrelas solo después de intentarlo.

**Modelo**

| Tabla | Columnas | Notas |
| --- | --- | --- |
| `planes` | plan_id, plan, precio_mensual, gb_incluidos, precio_gb_adicional | 5 planes |
| `clientes` | cliente_id, region, segmento, plan_id, fecha_alta (DATE) | 2 400 clientes |
| `consumos` | cliente_id, periodo ('YYYY-MM'), gb_usados, minutos | 1 fila por cliente y mes |
| `facturas` | factura_id, cliente_id, periodo, monto_plan, monto_adicional, monto_total | tiene duplicados a propósito |
| `reclamos` | reclamo_id, cliente_id, fecha_reclamo (DATE), tipo, dias_resolucion, fundado (0/1) | 335 reclamos |
| `portabilidades` | cliente_id, fecha_portabilidad (DATE), operador_destino | 93 clientes que se fueron |

Periodo analizado: junio a noviembre de 2026.

---

## Nivel 1 · Intermedio

**1.1 Crear tablas.** Escribe tú el `CREATE TABLE` de `facturas` y `reclamos` con tipos Oracle
(`NUMBER`, `VARCHAR2`, `DATE`), llave primaria, llave foránea a `clientes` y un `CHECK` en `fundado`.
Compara con `../oracle/01_crear_tablas.sql`.

**1.2 Carga y control.** Ejecuta la carga y cuenta las filas de cada tabla en una sola consulta con `UNION ALL`.
> Esperado: planes 5 · clientes 2 400 · consumos 14 400 · facturas 14 446 · reclamos 335 · portabilidades 93.

**1.3 Clientes por región y segmento.** Cantidad y porcentaje sobre el total de clientes (2 decimales),
de mayor a menor. Usa una subconsulta o `SUM(COUNT(*)) OVER ()` para el total.
> Esperado (primeras filas): Lima–Personas 971 (40.46 %) · Piura–Personas 200 (8.33 %) · La Libertad–Personas 199 (8.29 %).

**1.4 Facturación por mes.** Total facturado (`monto_total`, incluye duplicados) por periodo, en orden cronológico.
Agrega una columna con el nombre del mes usando `TO_CHAR(TO_DATE(periodo, 'YYYY-MM'), 'Month', 'NLS_DATE_LANGUAGE=SPANISH')`.
> Esperado: 2026-06 178 956.00 · 2026-07 181 443.00 · 2026-08 179 866.00 · 2026-09 181 462.00 · 2026-10 183 368.40 · 2026-11 180 355.00.

**1.5 Clientes sin reclamos.** Resuélvelo de dos formas: `LEFT JOIN ... IS NULL` y `NOT EXISTS`.
> Esperado: 2 101 clientes.

**1.6 Clasificar consumo.** Por cliente: promedio de `gb_usados` dividido entre `gb_incluidos` de su plan.
Clasifica con `CASE`: menor a 0.5 = Bajo, de 0.5 a 1 = Medio, mayor a 1 = Alto. Cuenta clientes por clase.
Usa `NVL` por si algún cliente no tuviera consumos.
> Esperado: Medio 1 162 · Alto 969 · Bajo 269.

**1.7 Top 10 clientes por facturación.** Con `FETCH FIRST 10 ROWS ONLY`, y luego con `ROWNUM`
(ojo: `ROWNUM` se asigna antes del `ORDER BY`, necesitas una subconsulta).
> Esperado: el 1.º es el cliente 1911 con 4 826.40; el 10.º factura 2 837.40.

**1.8 Vista mensual.** Crea `v_facturacion_mensual` con periodo, región, plan, total facturado y clientes facturados
(`COUNT(DISTINCT cliente_id)`).
> Esperado: `SELECT COUNT(*) FROM v_facturacion_mensual` = 210 filas (6 meses × 7 regiones × 5 planes).

---

## Nivel 2 · Avanzado (funciones analíticas y calidad de datos)

**2.1 Facturas duplicadas.** Con `ROW_NUMBER() OVER (PARTITION BY cliente_id, periodo ORDER BY factura_id)`
marca como duplicada toda factura con número mayor a 1. Calcula cuántas son, el monto cobrado de más y los clientes afectados.
> Esperado: 46 facturas duplicadas · S/ 2 885.40 cobrados de más · 46 clientes.

**2.2 Ranking de planes por región.** Facturación por región y plan, y `RANK()` dentro de cada región.
Muestra solo el plan n.º 1 de cada región. Compara `RANK`, `DENSE_RANK` y `ROW_NUMBER`.
> Esperado: Lima, Cusco, Lambayeque y Piura → Max 55.90 · Arequipa y La Libertad → Ilimitado 69.90 · Junín → Max 39.90.

**2.3 Variación mensual.** Con `LAG`: facturación del mes, del mes anterior, diferencia y % de variación.
> Esperado: noviembre vs octubre = −3 013.40 (−1.64 %).

**2.4 Acumulado (YTD).** Con `SUM(...) OVER (ORDER BY periodo)`.
> Esperado: acumulado a septiembre 721 727.00 · a noviembre 1 085 450.40.

**2.5 Promedio móvil de reclamos.** Reclamos por mes (`TO_CHAR(fecha_reclamo, 'YYYY-MM')`) y su promedio
móvil de 3 meses con `AVG(...) OVER (ORDER BY ... ROWS BETWEEN 2 PRECEDING AND CURRENT ROW)`.
> Esperado: jun 33 · jul 27 · ago 40 · sep 67 · oct 97 · nov 71; promedio móvil de noviembre = 78.33.

**2.6 Churn y reclamos.** % de clientes que se portaron, separando a quienes tienen al menos un reclamo
fundado de quienes no. Una sola consulta con `CASE` dentro de `COUNT` o `AVG`.
> Esperado: con reclamo fundado 22.35 % (85 clientes) · sin reclamo fundado 3.20 %.

**2.7 Adicionales mal cobrados.** Sobre facturas no duplicadas (resultado de 2.1), une con `consumos` y `planes`:
cuenta las facturas con `monto_adicional > 0` aunque `gb_usados <= gb_incluidos`, y suma ese monto.
> Esperado: 175 facturas · S/ 2 631.00.

**2.8 MERGE.** Crea `resumen_cliente (cliente_id, total_facturado, reclamos, fecha_actualizacion)`.
Con un solo `MERGE` inserta a los clientes nuevos y actualiza a los existentes. Ejecútalo dos veces: la segunda
no debe crear filas nuevas.
> Esperado: 2 400 filas después de ambas ejecuciones.

**2.9 PIVOT.** Reclamos por tipo (columnas) y mes (filas) con `PIVOT`.
> Esperado para 2026-11: Cobro indebido 33 · Calidad de señal 19 · Atención 10 · Equipo 9.

**2.10 Rendimiento.** Ejecuta `EXPLAIN PLAN FOR` la consulta 2.1 y revisa con
`SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY)`. Crea un índice en `facturas (cliente_id, periodo)` y vuelve a ver el plan.
Anota qué cambió (tipo de acceso y costo).

---

## Nivel 3 · PL/SQL

**3.1 Bloque anónimo.** Con `DBMS_OUTPUT.PUT_LINE` imprime el total facturado de un periodo guardado en una variable.
> Esperado para '2026-10': 183 368.40.

**3.2 Función `fn_monto_a_devolver(p_cliente_id)`.** Devuelve lo que se le debe a un cliente: monto de sus
facturas duplicadas + adicionales mal cobrados (lógica de 2.1 y 2.7).
> Esperado: el cliente con más a devolver es el 1270 con S/ 234.90; la suma para todos los clientes es S/ 5 516.40.

**3.3 Procedimiento `sp_carga_facturas`.** Lee una tabla `stg_facturas` (créala con la misma estructura) y por
cada fila valida: montos negativos, cliente inexistente, `monto_total <> monto_plan + monto_adicional`.
Las filas válidas pasan a `facturas`; las inválidas a `log_errores (factura_id, motivo, fecha)`.
Prueba con 5 filas tuyas (3 buenas y 2 malas).

**3.4 Cursor.** Cursor explícito que recorra los reclamos fundados con más de 15 días de resolución
e inserte cada uno en `reclamos_criticos`.
> Esperado: 27 reclamos críticos.

**3.5 Excepciones.** En una función `fn_plan_de_cliente(p_cliente_id)` maneja `NO_DATA_FOUND` y lanza un error propio
con `RAISE_APPLICATION_ERROR(-20001, 'Cliente no existe')`. Pruébala con el cliente 99999.

**3.6 BULK COLLECT y FORALL.** Copia todas las facturas a `facturas_hist` primero fila por fila con un `LOOP`
y luego con `BULK COLLECT` + `FORALL`. Mide ambos tiempos con `DBMS_UTILITY.GET_TIME`.

**3.7 Trigger de auditoría.** `trg_auditoria_facturas` guarda en `auditoria_facturas` (factura_id, monto_anterior,
monto_nuevo, usuario, fecha) cada `UPDATE` de `monto_total`. Prueba con una actualización y un `ROLLBACK`.

**3.8 Paquete `pkg_facturacion`.** Especificación y cuerpo con `fn_monto_a_devolver`, `sp_carga_facturas` y
`sp_reporte_mes(p_periodo)` (imprime facturado, duplicados y adicionales indebidos del mes).

**3.9 Job diario.** Con `DBMS_SCHEDULER.CREATE_JOB` programa `pkg_facturacion.sp_carga_facturas` todos los días
a las 6:00. Consulta `USER_SCHEDULER_JOBS` para verificarlo y luego deshabilítalo.
