# Ejercicios Power BI — modelo telecom

Fuente: los CSV de `02-telecom-facturacion-reclamos/data/` o, mejor, tu base Oracle
(Obtener datos > Base de datos Oracle). Guarda tu archivo como `mi_telecom.pbix`.
Cada medida trae el **valor esperado** sin filtros (o con el filtro indicado) para que la compruebes en una tarjeta.
La solución está en `soluciones/medidas_solucion.dax`.

## Nivel 1 · Modelo y Power Query

**1.1 Limpieza en Power Query.** Tipos correctos (fechas como Fecha, montos como Decimal). En `facturas` agrega
un índice por grupo (cliente_id, periodo) ordenado por factura_id y una columna `Es duplicada` (índice > 1).
No borres las duplicadas: las necesitas para medir el error.

**1.2 Columna de fecha.** En `facturas` y `consumos` crea `Fecha periodo` = primer día del mes
(`Date.FromText([periodo] & "-01")`).

**1.3 Tabla calendario.** Desde 2026-06-01 hasta 2026-11-30 con Año, N° mes, Mes (texto) y Año-Mes.
Márcala como tabla de fechas.

**1.4 Modelo estrella.**

| Desde (1) | Hacia (*) | Columna |
| --- | --- | --- |
| planes | clientes | plan_id |
| clientes | facturas, consumos, reclamos, portabilidades | cliente_id |
| Calendario | facturas[Fecha periodo], reclamos[fecha_reclamo], portabilidades[fecha_portabilidad] | Fecha |

Filtro en una sola dirección. Oculta las columnas de llave en las tablas de hechos.

**1.5 Medidas básicas.**

| Medida | Esperado (sin filtros) |
| --- | --- |
| Facturado | 1 085 450.40 |
| Facturas | 14 446 |
| Clientes | 2 400 |
| Ticket promedio | 75.14 |
| Reclamos | 335 |

**1.6 Página "Resumen".** 4 tarjetas, línea de Facturado por Año-Mes, matriz región × plan y segmentación por región.

## Nivel 2 · DAX

| # | Medida | Pista | Esperado |
| --- | --- | --- | --- |
| 2.1 | Facturado Empresas | `CALCULATE` con filtro de segmento | 160 254.30 |
| 2.2 | Reclamos fundados | `CALCULATE` sobre fundado = 1 | 103 |
| 2.3 | Monto duplicado | `CALCULATE` con `Es duplicada` | 2 885.40 |
| 2.4 | Facturado mes anterior | `CALCULATE` + `DATEADD(Calendario[Fecha], -1, MONTH)` | en nov-2026: 183 368.40 |
| 2.5 | % var. vs mes anterior | `DIVIDE` | en nov-2026: −1.64 % |
| 2.6 | Facturado acumulado | `TOTALYTD` | en nov-2026: 1 085 450.40 |
| 2.7 | % Churn | `DIVIDE(portados, clientes)` | 3.88 % |
| 2.8 | % Churn con reclamo fundado | `CALCULATE` + `TREATAS` o `FILTER` sobre clientes | 22.35 % |
| 2.9 | % del total por región | `ALL` / `REMOVEFILTERS` | Lima: 47.04 % |
| 2.10 | Ranking de planes | `RANKX(ALL(planes[plan]), [Facturado])` | Max 55.90 = 1 |
| 2.11 | Semáforo SLA reclamos | `SWITCH(TRUE(), ...)` sobre días promedio: ≤ 5 verde, ≤ 15 ámbar, > 15 rojo | general: ámbar (9.29 días) |
| 2.12 | Total a devolver | duplicados + adicional indebido (columna calculada `Adicional indebido`) | 5 516.40 |

Usa `VAR` / `RETURN` en 2.5, 2.8 y 2.12.

**2.13 Parámetro de campo.** Crea un parámetro con Facturado, Reclamos y % Churn para que un solo gráfico cambie de métrica.

## Nivel 3 · Profesional

- **3.1 RLS:** rol "Lima" con `[region] = "Lima"` en clientes. En "Ver como" el Facturado debe ser 510 595.80.
- **3.2 Obtener detalles:** página "Detalle cliente" a la que se llega desde la matriz por región.
- **3.3 Información sobre herramientas:** página tooltip con reclamos por tipo al pasar el mouse por una región.
- **3.4 Rendimiento:** Analizador de rendimiento; anota la medida más lenta y mejórala con variables.
- **3.5 Documentación:** `powerbi/README.md` con captura del modelo, tabla de medidas (nombre, fórmula, para qué sirve) y 3 capturas del dashboard.
