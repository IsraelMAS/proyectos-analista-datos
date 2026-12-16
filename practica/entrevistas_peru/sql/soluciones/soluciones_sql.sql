-- =====================================================================
-- SOLUCIONARIO SQL (sintaxis Oracle) — Bodegas Lima Norte
-- Regla del caso: importe = cantidad * precio_unit (precio con IGV)
--                 solo cuentan ventas con estado = 'EMITIDA' salvo que se diga otra cosa
-- =====================================================================

-- @S1 Productos de la categoría Bebidas, del más caro al más barato
SELECT nombre, precio_unit
FROM productos
WHERE categoria = 'Bebidas'
ORDER BY precio_unit DESC;

-- @S2 Número de ventas emitidas por tienda
SELECT t.nombre, COUNT(*) AS num_ventas
FROM ventas v
JOIN tiendas t ON t.tienda_id = v.tienda_id
WHERE v.estado = 'EMITIDA'
GROUP BY t.nombre
ORDER BY num_ventas DESC;

-- @S3 Total vendido por tienda
SELECT t.nombre, SUM(d.cantidad * d.precio_unit) AS total
FROM ventas v
JOIN detalle_venta d ON d.venta_id = v.venta_id
JOIN tiendas t       ON t.tienda_id = v.tienda_id
WHERE v.estado = 'EMITIDA'
GROUP BY t.nombre
ORDER BY total DESC;

-- @S4 Total por medio de pago y su porcentaje del total
SELECT v.medio_pago,
       SUM(d.cantidad * d.precio_unit) AS total,
       ROUND(100 * SUM(d.cantidad * d.precio_unit) / SUM(SUM(d.cantidad * d.precio_unit)) OVER (), 2) AS pct
FROM ventas v
JOIN detalle_venta d ON d.venta_id = v.venta_id
WHERE v.estado = 'EMITIDA'
GROUP BY v.medio_pago
ORDER BY total DESC;

-- @S5 Productos que nunca se vendieron
SELECT p.producto_id, p.nombre
FROM productos p
WHERE NOT EXISTS (SELECT 1 FROM detalle_venta d WHERE d.producto_id = p.producto_id)
ORDER BY p.producto_id;

-- @S6 Clientes con 18 o más compras emitidas
SELECT c.cliente_id, c.nombre, COUNT(*) AS compras
FROM ventas v
JOIN clientes c ON c.cliente_id = v.cliente_id
WHERE v.estado = 'EMITIDA'
GROUP BY c.cliente_id, c.nombre
HAVING COUNT(*) >= 18
ORDER BY compras DESC, c.cliente_id;

-- @S7 Ticket promedio por tienda (total / número de ventas)
SELECT t.nombre,
       ROUND(SUM(d.cantidad * d.precio_unit) / COUNT(DISTINCT v.venta_id), 2) AS ticket_promedio
FROM ventas v
JOIN detalle_venta d ON d.venta_id = v.venta_id
JOIN tiendas t       ON t.tienda_id = v.tienda_id
WHERE v.estado = 'EMITIDA'
GROUP BY t.nombre
ORDER BY ticket_promedio DESC;

-- @S8 Top 5 productos por importe vendido
SELECT p.nombre, SUM(d.cantidad * d.precio_unit) AS total
FROM detalle_venta d
JOIN ventas v    ON v.venta_id = d.venta_id
JOIN productos p ON p.producto_id = d.producto_id
WHERE v.estado = 'EMITIDA'
GROUP BY p.nombre
ORDER BY total DESC
FETCH FIRST 5 ROWS ONLY;

-- @S9 Empleados que ganan más que el promedio de su tienda (subconsulta correlacionada)
SELECT e.nombre, e.cargo, e.tienda_id, e.sueldo
FROM empleados e
WHERE e.tienda_id IS NOT NULL
  AND e.sueldo > (SELECT AVG(e2.sueldo) FROM empleados e2 WHERE e2.tienda_id = e.tienda_id)
ORDER BY e.tienda_id, e.sueldo DESC;

-- @S10 Cada empleado con el nombre de su jefe (incluye al que no tiene jefe)
SELECT e.nombre AS empleado, e.cargo, j.nombre AS jefe
FROM empleados e
LEFT JOIN empleados j ON j.empleado_id = e.jefe_id
ORDER BY e.empleado_id;

-- @S11 Total vendido por mes
SELECT TO_CHAR(v.fecha, 'YYYY-MM') AS mes, SUM(d.cantidad * d.precio_unit) AS total
FROM ventas v
JOIN detalle_venta d ON d.venta_id = v.venta_id
WHERE v.estado = 'EMITIDA'
GROUP BY TO_CHAR(v.fecha, 'YYYY-MM')
ORDER BY mes;

-- @S12 Comprobantes duplicados (misma serie y número registrados más de una vez)
SELECT serie, numero, COUNT(*) AS veces
FROM ventas
GROUP BY serie, numero
HAVING COUNT(*) > 1
ORDER BY serie, numero;

-- @S13 Ranking de tiendas por total vendido
SELECT t.nombre,
       SUM(d.cantidad * d.precio_unit) AS total,
       RANK() OVER (ORDER BY SUM(d.cantidad * d.precio_unit) DESC) AS puesto
FROM ventas v
JOIN detalle_venta d ON d.venta_id = v.venta_id
JOIN tiendas t       ON t.tienda_id = v.tienda_id
WHERE v.estado = 'EMITIDA'
GROUP BY t.nombre;

-- @S14 Variación mensual de Bodega Los Olivos con LAG
WITH mensual AS (
  SELECT TO_CHAR(v.fecha, 'YYYY-MM') AS mes, SUM(d.cantidad * d.precio_unit) AS total
  FROM ventas v
  JOIN detalle_venta d ON d.venta_id = v.venta_id
  WHERE v.estado = 'EMITIDA' AND v.tienda_id = 1
  GROUP BY TO_CHAR(v.fecha, 'YYYY-MM')
)
SELECT mes, total,
       LAG(total) OVER (ORDER BY mes) AS mes_anterior,
       ROUND(100 * (total - LAG(total) OVER (ORDER BY mes)) / LAG(total) OVER (ORDER BY mes), 2) AS variacion_pct
FROM mensual
ORDER BY mes;

-- @S15 Ventas acumuladas mes a mes (running total)
WITH mensual AS (
  SELECT TO_CHAR(v.fecha, 'YYYY-MM') AS mes, SUM(d.cantidad * d.precio_unit) AS total
  FROM ventas v
  JOIN detalle_venta d ON d.venta_id = v.venta_id
  WHERE v.estado = 'EMITIDA'
  GROUP BY TO_CHAR(v.fecha, 'YYYY-MM')
)
SELECT mes, total,
       SUM(total) OVER (ORDER BY mes ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW) AS acumulado
FROM mensual
ORDER BY mes;

-- @S16 Producto con más unidades vendidas en cada categoría
WITH ranking AS (
  SELECT p.categoria, p.nombre, SUM(d.cantidad) AS unidades,
         ROW_NUMBER() OVER (PARTITION BY p.categoria ORDER BY SUM(d.cantidad) DESC) AS rn
  FROM detalle_venta d
  JOIN ventas v    ON v.venta_id = d.venta_id
  JOIN productos p ON p.producto_id = d.producto_id
  WHERE v.estado = 'EMITIDA'
  GROUP BY p.categoria, p.nombre
)
SELECT categoria, nombre, unidades
FROM ranking
WHERE rn = 1
ORDER BY categoria;

-- @S17 Clientes inactivos: última compra hace más de 90 días al 31/12/2026
SELECT COUNT(*) AS clientes_inactivos
FROM (
  SELECT cliente_id, MAX(fecha) AS ultima_compra
  FROM ventas
  WHERE estado = 'EMITIDA' AND cliente_id IS NOT NULL
  GROUP BY cliente_id
) u
WHERE DATE '2026-12-31' - u.ultima_compra > 90;

-- @S18 Clientes que compraron en las 6 tiendas
SELECT c.cliente_id, c.nombre, COUNT(DISTINCT v.tienda_id) AS tiendas
FROM ventas v
JOIN clientes c ON c.cliente_id = v.cliente_id
WHERE v.estado = 'EMITIDA'
GROUP BY c.cliente_id, c.nombre
HAVING COUNT(DISTINCT v.tienda_id) = 6
ORDER BY tiendas DESC, c.cliente_id;

-- @S19 Margen bruto por categoría (venta sin IGV vs costo)
SELECT p.categoria,
       ROUND(SUM(d.cantidad * d.precio_unit) / 1.18, 2)                AS venta_sin_igv,
       SUM(d.cantidad * p.costo_unit)                                  AS costo,
       ROUND(100 * (SUM(d.cantidad * d.precio_unit) / 1.18 - SUM(d.cantidad * p.costo_unit))
             / (SUM(d.cantidad * d.precio_unit) / 1.18), 2)            AS margen_pct
FROM detalle_venta d
JOIN ventas v    ON v.venta_id = d.venta_id
JOIN productos p ON p.producto_id = d.producto_id
WHERE v.estado = 'EMITIDA'
GROUP BY p.categoria
ORDER BY margen_pct DESC;

-- @S20 Ventas anuladas por tienda: cantidad de comprobantes y monto
SELECT t.nombre,
       COUNT(DISTINCT v.venta_id)      AS anuladas,
       SUM(d.cantidad * d.precio_unit) AS monto_anulado
FROM ventas v
JOIN detalle_venta d ON d.venta_id = v.venta_id
JOIN tiendas t       ON t.tienda_id = v.tienda_id
WHERE v.estado = 'ANULADA'
GROUP BY t.nombre
ORDER BY anuladas DESC, t.nombre;
