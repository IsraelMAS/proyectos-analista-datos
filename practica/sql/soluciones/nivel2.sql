-- =====================================================================
-- SOLUCIONES NIVEL 2 (Oracle): funciones analiticas y calidad de datos
-- =====================================================================

-- 2.1 Facturas duplicadas (mismo cliente y periodo)
WITH f AS (
    SELECT f.*,
           ROW_NUMBER() OVER (PARTITION BY cliente_id, periodo ORDER BY factura_id) AS rn
    FROM   facturas f
)
SELECT COUNT(*)                   AS facturas_duplicadas,
       SUM(monto_total)           AS monto_cobrado_de_mas,
       COUNT(DISTINCT cliente_id) AS clientes_afectados
FROM   f
WHERE  rn > 1;

-- 2.2 Plan numero 1 por region
WITH ventas AS (
    SELECT c.region, p.plan, SUM(f.monto_total) AS facturado
    FROM   facturas f
    JOIN   clientes c ON c.cliente_id = f.cliente_id
    JOIN   planes   p ON p.plan_id    = c.plan_id
    GROUP  BY c.region, p.plan
), rk AS (
    SELECT v.*,
           RANK()       OVER (PARTITION BY region ORDER BY facturado DESC) AS rnk,
           DENSE_RANK() OVER (PARTITION BY region ORDER BY facturado DESC) AS drnk,
           ROW_NUMBER() OVER (PARTITION BY region ORDER BY facturado DESC) AS rnum
    FROM   ventas v
)
SELECT region, plan, facturado
FROM   rk
WHERE  rnk = 1
ORDER  BY region;
-- RANK deja huecos en empates (1,1,3), DENSE_RANK no (1,1,2), ROW_NUMBER nunca empata (1,2,3).

-- 2.3 Variacion mensual con LAG
WITH m AS (
    SELECT periodo, SUM(monto_total) AS facturado
    FROM   facturas
    GROUP  BY periodo
)
SELECT periodo,
       facturado,
       LAG(facturado) OVER (ORDER BY periodo)                                     AS mes_anterior,
       facturado - LAG(facturado) OVER (ORDER BY periodo)                         AS diferencia,
       ROUND((facturado / LAG(facturado) OVER (ORDER BY periodo) - 1) * 100, 2)   AS variacion_pct
FROM   m
ORDER  BY periodo;

-- 2.4 Acumulado (YTD)
SELECT periodo,
       SUM(monto_total)                                    AS facturado,
       SUM(SUM(monto_total)) OVER (ORDER BY periodo)       AS acumulado
FROM   facturas
GROUP  BY periodo
ORDER  BY periodo;

-- 2.5 Reclamos por mes y promedio movil de 3 meses
SELECT TO_CHAR(fecha_reclamo, 'YYYY-MM') AS periodo,
       COUNT(*)                          AS reclamos,
       ROUND(AVG(COUNT(*)) OVER (ORDER BY TO_CHAR(fecha_reclamo, 'YYYY-MM')
                                 ROWS BETWEEN 2 PRECEDING AND CURRENT ROW), 2) AS promedio_movil_3m
FROM   reclamos
GROUP  BY TO_CHAR(fecha_reclamo, 'YYYY-MM')
ORDER  BY periodo;

-- 2.6 Churn con y sin reclamo fundado
WITH base AS (
    SELECT c.cliente_id,
           CASE WHEN EXISTS (SELECT 1 FROM reclamos r
                             WHERE r.cliente_id = c.cliente_id AND r.fundado = 1)
                THEN 'Con reclamo fundado' ELSE 'Sin reclamo fundado' END AS grupo,
           CASE WHEN p.cliente_id IS NOT NULL THEN 1 ELSE 0 END          AS portado
    FROM   clientes c
    LEFT   JOIN portabilidades p ON p.cliente_id = c.cliente_id
)
SELECT grupo,
       COUNT(*)                     AS clientes,
       SUM(portado)                 AS portados,
       ROUND(AVG(portado) * 100, 2) AS churn_pct
FROM   base
GROUP  BY grupo;

-- 2.7 Adicionales cobrados sin exceso de GB (sobre facturas no duplicadas)
WITH f AS (
    SELECT f.*,
           ROW_NUMBER() OVER (PARTITION BY cliente_id, periodo ORDER BY factura_id) AS rn
    FROM   facturas f
)
SELECT COUNT(*)               AS facturas_con_adicional_indebido,
       SUM(f.monto_adicional) AS monto_adicional_indebido
FROM   f
JOIN   consumos co ON co.cliente_id = f.cliente_id AND co.periodo = f.periodo
JOIN   clientes c  ON c.cliente_id  = f.cliente_id
JOIN   planes   p  ON p.plan_id     = c.plan_id
WHERE  f.rn = 1
AND    f.monto_adicional > 0
AND    co.gb_usados <= p.gb_incluidos;

-- 2.8 MERGE en resumen_cliente (ejecutalo dos veces: siempre 2 400 filas)
CREATE TABLE resumen_cliente (
    cliente_id          NUMBER(6) PRIMARY KEY,
    total_facturado     NUMBER(12,2),
    reclamos            NUMBER(5),
    fecha_actualizacion DATE
);

MERGE INTO resumen_cliente d
USING (
    SELECT c.cliente_id,
           NVL((SELECT SUM(f.monto_total) FROM facturas f WHERE f.cliente_id = c.cliente_id), 0) AS total_facturado,
           (SELECT COUNT(*) FROM reclamos r WHERE r.cliente_id = c.cliente_id)                   AS reclamos
    FROM   clientes c
) s
ON (d.cliente_id = s.cliente_id)
WHEN MATCHED THEN UPDATE
     SET d.total_facturado     = s.total_facturado,
         d.reclamos            = s.reclamos,
         d.fecha_actualizacion = SYSDATE
WHEN NOT MATCHED THEN INSERT (cliente_id, total_facturado, reclamos, fecha_actualizacion)
     VALUES (s.cliente_id, s.total_facturado, s.reclamos, SYSDATE);
COMMIT;

SELECT COUNT(*) FROM resumen_cliente;   -- 2400

-- 2.9 PIVOT de reclamos por tipo y mes
SELECT *
FROM  (SELECT TO_CHAR(fecha_reclamo, 'YYYY-MM') AS periodo, tipo FROM reclamos)
PIVOT (COUNT(*) FOR tipo IN ('Cobro indebido'   AS cobro_indebido,
                             'Calidad de senal' AS calidad_senal,
                             'Atencion'         AS atencion,
                             'Equipo'           AS equipo))
ORDER BY periodo;

-- 2.10 Plan de ejecucion antes y despues del indice
EXPLAIN PLAN FOR
SELECT cliente_id, periodo, COUNT(*)
FROM   facturas
GROUP  BY cliente_id, periodo
HAVING COUNT(*) > 1;

SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

CREATE INDEX ix_fact_cliente_periodo ON facturas (cliente_id, periodo);
EXEC DBMS_STATS.GATHER_TABLE_STATS(USER, 'FACTURAS');

EXPLAIN PLAN FOR
SELECT cliente_id, periodo, COUNT(*)
FROM   facturas
GROUP  BY cliente_id, periodo
HAVING COUNT(*) > 1;

SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);
-- Antes: TABLE ACCESS FULL sobre FACTURAS. Despues lo normal es INDEX FAST FULL SCAN
-- sobre IX_FACT_CLIENTE_PERIODO (lee el indice, mas chico que la tabla) y un costo menor.
