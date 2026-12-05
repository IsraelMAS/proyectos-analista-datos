-- =====================================================================
-- Mesa de ayuda - consultas de analisis (SQL estandar: corre en SQLite y SQL Server)
-- Cada bloque responde una pregunta del jefe de soporte.
-- =====================================================================

-- @consulta: q1_volumen_mensual
-- Pregunta: ¿Cuantos tickets entran por mes y cuantos se cierran?
SELECT mes,
       COUNT(*)                                             AS tickets,
       SUM(CASE WHEN estado = 'Cerrado' THEN 1 ELSE 0 END)  AS cerrados,
       SUM(CASE WHEN prioridad = 'P1-Critica' THEN 1 ELSE 0 END) AS criticos
FROM tickets
GROUP BY mes
ORDER BY mes;

-- @consulta: q2_cumplimiento_sla
-- Pregunta: ¿Que porcentaje de tickets cerrados cumple el SLA en cada prioridad?
SELECT t.prioridad,
       s.horas_objetivo,
       COUNT(*)                                                         AS cerrados,
       SUM(CASE WHEN t.horas_resolucion <= s.horas_objetivo THEN 1 ELSE 0 END) AS dentro_sla,
       ROUND(100.0 * SUM(CASE WHEN t.horas_resolucion <= s.horas_objetivo THEN 1 ELSE 0 END) / COUNT(*), 1) AS pct_cumplimiento,
       ROUND(AVG(t.horas_resolucion), 1)                                AS mttr_horas
FROM tickets t
JOIN sla s ON s.prioridad = t.prioridad
WHERE t.estado = 'Cerrado'
GROUP BY t.prioridad, s.horas_objetivo
ORDER BY s.horas_objetivo;

-- @consulta: q3_peores_categorias
-- Pregunta: ¿Que combinacion aplicacion + categoria incumple mas el SLA? (minimo 20 tickets)
SELECT t.aplicacion,
       t.categoria,
       COUNT(*) AS cerrados,
       ROUND(100.0 * SUM(CASE WHEN t.horas_resolucion > s.horas_objetivo THEN 1 ELSE 0 END) / COUNT(*), 1) AS pct_fuera_sla,
       ROUND(AVG(t.horas_resolucion / s.horas_objetivo), 2) AS veces_el_objetivo
FROM tickets t
JOIN sla s ON s.prioridad = t.prioridad
WHERE t.estado = 'Cerrado'
GROUP BY t.aplicacion, t.categoria
HAVING COUNT(*) >= 20
ORDER BY pct_fuera_sla DESC;

-- @consulta: q4_backlog_vencido
-- Pregunta: ¿Que tickets siguen abiertos y ya pasaron su SLA? (lista para el daily)
SELECT t.ticket_id, t.aplicacion, t.categoria, t.prioridad, t.estado,
       a.analista,
       ROUND(t.horas_abierto, 1)                    AS horas_abierto,
       ROUND(t.horas_abierto - s.horas_objetivo, 1) AS horas_de_atraso
FROM tickets t
JOIN sla s       ON s.prioridad = t.prioridad
JOIN analistas a ON a.analista_id = t.analista_id
WHERE t.estado <> 'Cerrado'
  AND t.horas_abierto > s.horas_objetivo
ORDER BY s.horas_objetivo, horas_de_atraso DESC;

-- @consulta: q5_ranking_analistas
-- Pregunta: ¿Como rinde cada analista dentro de su nivel? (funcion de ventana RANK)
WITH base AS (
    SELECT a.analista, a.nivel,
           COUNT(*)                               AS cerrados,
           ROUND(AVG(t.horas_resolucion / s.horas_objetivo), 2) AS indice_tiempo,
           ROUND(100.0 * SUM(t.reabierto) / COUNT(*), 1)        AS pct_reabiertos,
           ROUND(AVG(t.satisfaccion), 2)          AS satisfaccion
    FROM tickets t
    JOIN analistas a ON a.analista_id = t.analista_id
    JOIN sla s       ON s.prioridad   = t.prioridad
    WHERE t.estado = 'Cerrado'
    GROUP BY a.analista, a.nivel
)
SELECT nivel, analista, cerrados, indice_tiempo, pct_reabiertos, satisfaccion,
       RANK() OVER (PARTITION BY nivel ORDER BY indice_tiempo) AS puesto_en_su_nivel
FROM base
ORDER BY nivel, puesto_en_su_nivel;

-- @consulta: q6_reincidencia
-- Pregunta: ¿Que aplicaciones generan mas tickets reabiertos? (problema de calidad, no de soporte)
SELECT aplicacion,
       COUNT(*)                                AS cerrados,
       SUM(reabierto)                          AS reabiertos,
       ROUND(100.0 * SUM(reabierto) / COUNT(*), 1) AS pct_reabiertos
FROM tickets
WHERE estado = 'Cerrado'
GROUP BY aplicacion
ORDER BY pct_reabiertos DESC;

-- @consulta: q7_dia_semana
-- Pregunta: ¿Que dia de la semana entra mas carga? (para planificar turnos)
SELECT dia_semana,
       COUNT(*) AS tickets,
       ROUND(100.0 * COUNT(*) / (SELECT COUNT(*) FROM tickets), 1) AS pct
FROM tickets
GROUP BY dia_semana
ORDER BY tickets DESC;

-- @consulta: q8_picos_despliegue
-- Pregunta: ¿Se disparan los tickets despues de cada despliegue? Media movil de 7 dias.
WITH diario AS (
    SELECT fecha, COUNT(*) AS tickets FROM tickets GROUP BY fecha
)
SELECT fecha, tickets,
       ROUND(AVG(tickets * 1.0) OVER (ORDER BY fecha ROWS BETWEEN 6 PRECEDING AND CURRENT ROW), 1) AS media_movil_7d
FROM diario
ORDER BY fecha;

-- @consulta: q9_satisfaccion_vs_tiempo
-- Pregunta: ¿Baja la satisfaccion cuando nos pasamos del SLA?
SELECT CASE WHEN t.horas_resolucion <= s.horas_objetivo THEN 'Dentro del SLA' ELSE 'Fuera del SLA' END AS resultado,
       COUNT(*) AS cerrados,
       ROUND(AVG(t.satisfaccion), 2) AS satisfaccion_promedio
FROM tickets t
JOIN sla s ON s.prioridad = t.prioridad
WHERE t.estado = 'Cerrado'
GROUP BY CASE WHEN t.horas_resolucion <= s.horas_objetivo THEN 'Dentro del SLA' ELSE 'Fuera del SLA' END;

-- @consulta: q10_escalamiento
-- Pregunta: ¿Cuanto de la carga resuelve el N1 sin escalar?
SELECT nivel_atencion,
       COUNT(*) AS tickets,
       ROUND(100.0 * COUNT(*) / (SELECT COUNT(*) FROM tickets), 1) AS pct
FROM tickets
GROUP BY nivel_atencion
ORDER BY nivel_atencion;
