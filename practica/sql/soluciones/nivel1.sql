-- =====================================================================
-- SOLUCIONES NIVEL 1 (Oracle). Intenta primero tú: ../ejercicios_sql.md
-- =====================================================================

-- 1.1 -> ver ../../oracle/01_crear_tablas.sql

-- 1.2 Conteo de filas por tabla
SELECT 'planes' AS tabla, COUNT(*) AS filas FROM planes
UNION ALL SELECT 'clientes',       COUNT(*) FROM clientes
UNION ALL SELECT 'consumos',       COUNT(*) FROM consumos
UNION ALL SELECT 'facturas',       COUNT(*) FROM facturas
UNION ALL SELECT 'reclamos',       COUNT(*) FROM reclamos
UNION ALL SELECT 'portabilidades', COUNT(*) FROM portabilidades;

-- 1.3 Clientes por region y segmento con % del total
SELECT region,
       segmento,
       COUNT(*)                                                  AS clientes,
       ROUND(COUNT(*) * 100 / SUM(COUNT(*)) OVER (), 2)          AS pct_total
FROM   clientes
GROUP  BY region, segmento
ORDER  BY clientes DESC;

-- 1.4 Facturacion por mes (incluye duplicados)
SELECT periodo,
       TRIM(TO_CHAR(TO_DATE(periodo, 'YYYY-MM'), 'Month', 'NLS_DATE_LANGUAGE=SPANISH')) AS mes,
       SUM(monto_total)                                                                 AS facturado
FROM   facturas
GROUP  BY periodo
ORDER  BY periodo;

-- 1.5 Clientes sin reclamos
-- a) LEFT JOIN
SELECT COUNT(*) AS clientes_sin_reclamo
FROM   clientes c
LEFT   JOIN reclamos r ON r.cliente_id = c.cliente_id
WHERE  r.reclamo_id IS NULL;
-- b) NOT EXISTS (suele ser mas eficiente y no duplica filas)
SELECT COUNT(*) AS clientes_sin_reclamo
FROM   clientes c
WHERE  NOT EXISTS (SELECT 1 FROM reclamos r WHERE r.cliente_id = c.cliente_id);

-- 1.6 Clasificacion de consumo
WITH consumo_cliente AS (
    SELECT c.cliente_id,
           NVL(AVG(co.gb_usados), 0) / p.gb_incluidos AS ratio
    FROM   clientes c
    JOIN   planes   p  ON p.plan_id = c.plan_id
    LEFT   JOIN consumos co ON co.cliente_id = c.cliente_id
    GROUP  BY c.cliente_id, p.gb_incluidos
)
SELECT CASE
         WHEN ratio < 0.5 THEN 'Bajo'
         WHEN ratio <= 1  THEN 'Medio'
         ELSE 'Alto'
       END        AS clase,
       COUNT(*)   AS clientes
FROM   consumo_cliente
GROUP  BY CASE WHEN ratio < 0.5 THEN 'Bajo' WHEN ratio <= 1 THEN 'Medio' ELSE 'Alto' END
ORDER  BY clientes DESC;
-- Variante con DECODE + SIGN (estilo clasico Oracle) para el mismo corte en 1:
-- DECODE(SIGN(ratio - 1), 1, 'Alto', 'No alto')

-- 1.7 Top 10 clientes por facturacion
-- a) FETCH FIRST (Oracle 12c+)
SELECT cliente_id, SUM(monto_total) AS facturado
FROM   facturas
GROUP  BY cliente_id
ORDER  BY facturado DESC
FETCH  FIRST 10 ROWS ONLY;
-- b) ROWNUM: se filtra DESPUES de ordenar, por eso va en una subconsulta
SELECT *
FROM  (SELECT cliente_id, SUM(monto_total) AS facturado
       FROM   facturas
       GROUP  BY cliente_id
       ORDER  BY facturado DESC)
WHERE  ROWNUM <= 10;

-- 1.8 Vista de facturacion mensual
CREATE OR REPLACE VIEW v_facturacion_mensual AS
SELECT f.periodo,
       c.region,
       p.plan,
       SUM(f.monto_total)           AS facturado,
       COUNT(DISTINCT f.cliente_id) AS clientes_facturados
FROM   facturas f
JOIN   clientes c ON c.cliente_id = f.cliente_id
JOIN   planes   p ON p.plan_id    = c.plan_id
GROUP  BY f.periodo, c.region, p.plan;

SELECT COUNT(*) FROM v_facturacion_mensual;   -- 210
