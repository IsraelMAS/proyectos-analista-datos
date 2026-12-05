-- =====================================================================
-- Facturacion y reclamos - auditoria y analisis (SQL estandar: SQLite y SQL Server)
-- =====================================================================

-- @consulta: q1_facturas_duplicadas
-- ¿Hay clientes facturados dos veces en el mismo periodo? (CTE + ROW_NUMBER)
WITH numeradas AS (
    SELECT factura_id, cliente_id, periodo, monto_total,
           ROW_NUMBER() OVER (PARTITION BY cliente_id, periodo ORDER BY factura_id) AS n
    FROM facturas
)
SELECT periodo,
       COUNT(*)                   AS facturas_duplicadas,
       ROUND(SUM(monto_total), 2) AS monto_cobrado_de_mas
FROM numeradas
WHERE n > 1
GROUP BY periodo;

-- @consulta: q2_adicionales_sin_exceso
-- ¿Se cobraron GB adicionales a clientes que NO superaron los GB de su plan?
SELECT f.periodo,
       COUNT(*)                         AS facturas_con_error,
       ROUND(SUM(f.monto_adicional), 2) AS monto_indebido
FROM facturas f
JOIN consumos c ON c.cliente_id = f.cliente_id AND c.periodo = f.periodo
JOIN clientes cl ON cl.cliente_id = f.cliente_id
JOIN planes p   ON p.plan_id = cl.plan_id
WHERE f.monto_adicional > 0
  AND c.gb_usados <= p.gb_incluidos
GROUP BY f.periodo
ORDER BY f.periodo;

-- @consulta: q3_saltos_de_factura
-- Clientes cuya factura subio mas de 30 % frente al mes anterior (LAG)
WITH unicas AS (
    SELECT cliente_id, periodo, MAX(monto_total) AS monto
    FROM facturas GROUP BY cliente_id, periodo
), con_previo AS (
    SELECT cliente_id, periodo, monto,
           LAG(monto) OVER (PARTITION BY cliente_id ORDER BY periodo) AS monto_previo
    FROM unicas
)
SELECT periodo,
       COUNT(*) AS clientes_con_salto
FROM con_previo
WHERE monto_previo IS NOT NULL AND monto > monto_previo * 1.30
GROUP BY periodo
ORDER BY periodo;

-- @consulta: q4_reclamos_por_tipo
-- Volumen, % fundado y tiempo de resolucion por tipo de reclamo
SELECT tipo,
       COUNT(*)                                   AS reclamos,
       ROUND(100.0 * SUM(fundado) / COUNT(*), 1)  AS pct_fundados,
       ROUND(AVG(dias_resolucion * 1.0), 1)       AS dias_promedio,
       SUM(CASE WHEN dias_resolucion > 30 THEN 1 ELSE 0 END) AS fuera_de_plazo_30d
FROM reclamos
GROUP BY tipo
ORDER BY reclamos DESC;

-- @consulta: q5_churn_por_plan
-- Tasa de portabilidad (baja) por plan
SELECT p.plan,
       COUNT(*) AS clientes,
       COUNT(pt.cliente_id) AS portados,
       ROUND(100.0 * COUNT(pt.cliente_id) / COUNT(*), 1) AS pct_churn
FROM clientes c
JOIN planes p ON p.plan_id = c.plan_id
LEFT JOIN portabilidades pt ON pt.cliente_id = c.cliente_id
GROUP BY p.plan, p.precio_mensual
ORDER BY p.precio_mensual;

-- @consulta: q6_churn_segun_reclamo
-- ¿Se van mas los clientes que reclamaron un cobro indebido?
WITH perfil AS (
    SELECT c.cliente_id,
           CASE WHEN EXISTS (SELECT 1 FROM reclamos r WHERE r.cliente_id = c.cliente_id AND r.tipo = 'Cobro indebido') THEN '1. Reclamo por cobro indebido'
                WHEN EXISTS (SELECT 1 FROM reclamos r WHERE r.cliente_id = c.cliente_id) THEN '2. Otro tipo de reclamo'
                ELSE '3. Sin reclamos' END AS grupo
    FROM clientes c
)
SELECT pf.grupo,
       COUNT(*) AS clientes,
       COUNT(pt.cliente_id) AS portados,
       ROUND(100.0 * COUNT(pt.cliente_id) / COUNT(*), 1) AS pct_churn
FROM perfil pf
LEFT JOIN portabilidades pt ON pt.cliente_id = pf.cliente_id
GROUP BY pf.grupo
ORDER BY pf.grupo;

-- @consulta: q7_ingreso_perdido
-- Ingreso mensual que se pierde por clientes portados que tenian reclamo de cobro
SELECT ROUND(SUM(p.precio_mensual), 2)      AS ingreso_mensual_perdido,
       ROUND(SUM(p.precio_mensual) * 12, 2) AS ingreso_anual_perdido,
       COUNT(*)                             AS clientes
FROM portabilidades pt
JOIN clientes c ON c.cliente_id = pt.cliente_id
JOIN planes p   ON p.plan_id = c.plan_id
WHERE EXISTS (SELECT 1 FROM reclamos r WHERE r.cliente_id = pt.cliente_id AND r.tipo = 'Cobro indebido');

-- @consulta: q8_reclamos_por_region
-- Reclamos por cada 1 000 clientes y region (normalizado)
SELECT c.region,
       COUNT(DISTINCT c.cliente_id) AS clientes,
       COUNT(r.reclamo_id)          AS reclamos,
       ROUND(1000.0 * COUNT(r.reclamo_id) / COUNT(DISTINCT c.cliente_id), 1) AS reclamos_x_1000
FROM clientes c
LEFT JOIN reclamos r ON r.cliente_id = c.cliente_id
GROUP BY c.region
ORDER BY reclamos_x_1000 DESC;

-- @consulta: q9_reclamos_mensuales
-- Evolucion mensual de reclamos por cobro indebido vs el resto
SELECT SUBSTR(fecha_reclamo, 1, 7) AS mes,
       SUM(CASE WHEN tipo = 'Cobro indebido' THEN 1 ELSE 0 END)  AS cobro_indebido,
       SUM(CASE WHEN tipo <> 'Cobro indebido' THEN 1 ELSE 0 END) AS otros
FROM reclamos
GROUP BY SUBSTR(fecha_reclamo, 1, 7)
ORDER BY mes;

-- @consulta: q10_uso_vs_plan
-- ¿Los clientes estan en el plan correcto? Uso promedio frente a GB incluidos
SELECT p.plan, p.gb_incluidos,
       ROUND(AVG(co.gb_usados), 1) AS gb_promedio,
       ROUND(100.0 * SUM(CASE WHEN co.gb_usados > p.gb_incluidos THEN 1 ELSE 0 END) / COUNT(*), 1) AS pct_meses_con_exceso
FROM consumos co
JOIN clientes c ON c.cliente_id = co.cliente_id
JOIN planes p   ON p.plan_id = c.plan_id
GROUP BY p.plan, p.gb_incluidos
ORDER BY p.gb_incluidos;
