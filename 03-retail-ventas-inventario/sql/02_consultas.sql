-- =====================================================================
-- Minimarkets - analisis de ventas e inventario sobre el modelo estrella
-- SQL estandar (SQLite / SQL Server)
-- =====================================================================

-- @consulta: q1_ventas_mensuales
-- Ventas, margen, tickets y ticket promedio por mes, con crecimiento vs mes anterior (LAG)
WITH m AS (
    SELECT f.anio_mes,
           SUM(v.importe)            AS ventas,
           SUM(v.margen)             AS margen,
           COUNT(DISTINCT v.ticket)  AS tickets
    FROM fact_ventas v JOIN dim_fecha f ON f.fecha_key = v.fecha_key
    GROUP BY f.anio_mes
)
SELECT anio_mes,
       ROUND(ventas, 0) AS ventas,
       ROUND(100.0 * margen / ventas, 1) AS pct_margen,
       tickets,
       ROUND(ventas / tickets, 2) AS ticket_promedio,
       ROUND(100.0 * (ventas - LAG(ventas) OVER (ORDER BY anio_mes)) / LAG(ventas) OVER (ORDER BY anio_mes), 1) AS crecimiento_pct
FROM m
ORDER BY anio_mes;

-- @consulta: q2_categorias
-- Aporte de cada categoria a ventas y margen
SELECT p.categoria,
       ROUND(SUM(v.importe), 0) AS ventas,
       ROUND(100.0 * SUM(v.importe) / (SELECT SUM(importe) FROM fact_ventas), 1) AS pct_ventas,
       ROUND(100.0 * SUM(v.margen) / SUM(v.importe), 1) AS pct_margen
FROM fact_ventas v JOIN dim_producto p ON p.producto_key = v.producto_key
GROUP BY p.categoria
ORDER BY ventas DESC;

-- @consulta: q3_abc
-- Clasificacion ABC (Pareto): A = 80 % de las ventas, B = siguiente 15 %, C = ultimo 5 %
WITH vp AS (
    SELECT p.producto, p.categoria, SUM(v.importe) AS ventas
    FROM fact_ventas v JOIN dim_producto p ON p.producto_key = v.producto_key
    GROUP BY p.producto, p.categoria
), acum AS (
    SELECT producto, categoria, ventas,
           SUM(ventas) OVER (ORDER BY ventas DESC ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW) * 1.0
             / SUM(ventas) OVER () AS pct_acumulado
    FROM vp
)
SELECT producto, categoria, ROUND(ventas, 0) AS ventas,
       ROUND(100 * pct_acumulado, 1) AS pct_acumulado,
       CASE WHEN pct_acumulado <= 0.80 THEN 'A' WHEN pct_acumulado <= 0.95 THEN 'B' ELSE 'C' END AS clase
FROM acum
ORDER BY ventas DESC;

-- @consulta: q4_resumen_abc
WITH vp AS (
    SELECT p.producto, SUM(v.importe) AS ventas
    FROM fact_ventas v JOIN dim_producto p ON p.producto_key = v.producto_key
    GROUP BY p.producto
), acum AS (
    SELECT producto, ventas,
           SUM(ventas) OVER (ORDER BY ventas DESC ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW) * 1.0 / SUM(ventas) OVER () AS pa
    FROM vp
)
SELECT CASE WHEN pa <= 0.80 THEN 'A' WHEN pa <= 0.95 THEN 'B' ELSE 'C' END AS clase,
       COUNT(*) AS productos,
       ROUND(100.0 * SUM(ventas) / (SELECT SUM(ventas) FROM vp), 1) AS pct_ventas
FROM acum
GROUP BY CASE WHEN pa <= 0.80 THEN 'A' WHEN pa <= 0.95 THEN 'B' ELSE 'C' END
ORDER BY clase;

-- @consulta: q5_quiebres_stock
-- Productos que llegaron a stock 0 en la foto del lunes, por tienda
SELECT t.tienda,
       COUNT(*) AS fotos_en_cero,
       COUNT(DISTINCT i.producto_key) AS productos_afectados,
       ROUND(100.0 * COUNT(*) / (SELECT COUNT(*) FROM fact_inventario i2 WHERE i2.tienda_id = t.tienda_id), 1) AS pct_fotos_en_cero
FROM fact_inventario i JOIN dim_tienda t ON t.tienda_id = i.tienda_id
WHERE i.stock = 0
GROUP BY t.tienda, t.tienda_id
ORDER BY fotos_en_cero DESC;

-- @consulta: q6_quiebres_por_producto
-- Productos con mas semanas en quiebre (los que mas venta pierden)
SELECT p.producto, p.categoria,
       COUNT(*) AS semanas_en_cero_x_tienda
FROM fact_inventario i JOIN dim_producto p ON p.producto_key = i.producto_key
WHERE i.stock = 0
GROUP BY p.producto, p.categoria
HAVING COUNT(*) >= 5
ORDER BY semanas_en_cero_x_tienda DESC;

-- @consulta: q7_rotacion
-- Rotacion = unidades vendidas / stock promedio; dias de inventario = 182 / rotacion
WITH u AS (
    SELECT producto_key, SUM(cantidad) AS unidades FROM fact_ventas WHERE tipo = 'Venta' GROUP BY producto_key
), s AS (
    SELECT producto_key, AVG(stock * 1.0) AS stock_prom FROM fact_inventario GROUP BY producto_key
)
SELECT p.producto, p.categoria, u.unidades,
       ROUND(s.stock_prom, 1) AS stock_promedio,
       ROUND(u.unidades / (s.stock_prom * 3), 1) AS rotacion,               -- 3 tiendas
       ROUND(182 / (u.unidades / (s.stock_prom * 3)), 0) AS dias_inventario
FROM u JOIN s ON s.producto_key = u.producto_key
JOIN dim_producto p ON p.producto_key = u.producto_key
ORDER BY dias_inventario DESC;

-- @consulta: q8_top3_por_tienda
-- Los 3 productos mas vendidos en cada tienda (ROW_NUMBER por particion)
WITH r AS (
    SELECT t.tienda, p.producto, SUM(v.importe) AS ventas,
           ROW_NUMBER() OVER (PARTITION BY t.tienda ORDER BY SUM(v.importe) DESC) AS puesto
    FROM fact_ventas v
    JOIN dim_tienda t ON t.tienda_id = v.tienda_id
    JOIN dim_producto p ON p.producto_key = v.producto_key
    GROUP BY t.tienda, p.producto
)
SELECT tienda, puesto, producto, ROUND(ventas, 0) AS ventas FROM r WHERE puesto <= 3 ORDER BY tienda, puesto;

-- @consulta: q9_fin_de_semana
-- ¿Cuanto mas se vende de viernes a domingo?
SELECT CASE WHEN f.es_fin_de_semana = 1 THEN 'Vie-Dom' ELSE 'Lun-Jue' END AS tramo,
       COUNT(DISTINCT f.fecha_key) AS dias,
       ROUND(SUM(v.importe) / COUNT(DISTINCT f.fecha_key), 0) AS venta_promedio_dia
FROM fact_ventas v JOIN dim_fecha f ON f.fecha_key = v.fecha_key
GROUP BY CASE WHEN f.es_fin_de_semana = 1 THEN 'Vie-Dom' ELSE 'Lun-Jue' END;

-- @consulta: q10_tiendas
SELECT t.tienda, t.zona,
       ROUND(SUM(v.importe), 0) AS ventas,
       COUNT(DISTINCT v.ticket) AS tickets,
       ROUND(SUM(v.importe) / COUNT(DISTINCT v.ticket), 2) AS ticket_promedio,
       ROUND(100.0 * SUM(v.margen) / SUM(v.importe), 1) AS pct_margen
FROM fact_ventas v JOIN dim_tienda t ON t.tienda_id = v.tienda_id
GROUP BY t.tienda, t.zona
ORDER BY ventas DESC;
