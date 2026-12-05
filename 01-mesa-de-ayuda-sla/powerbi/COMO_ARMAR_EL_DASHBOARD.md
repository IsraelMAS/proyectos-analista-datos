# Cómo armar el dashboard en Power BI (15 minutos)

1. **Obtener datos → Texto/CSV**: carga `data/tickets.csv`, `data/sla.csv` y `data/analistas.csv`.
   (O conéctate a `mesa_ayuda.db` con el conector ODBC de SQLite, o a SQL Server si ejecutaste `sql/01_crear_tablas.sql` allí.)
2. **Power Query**: en `tickets` cambia `fecha_apertura` y `fecha_cierre` a *Fecha/hora*, `satisfaccion` a decimal.
   Agrega columna personalizada `horas_resolucion = Duration.TotalHours([fecha_cierre]-[fecha_apertura])`
   y `fecha = DateTime.Date([fecha_apertura])`.
3. **Modelo** (vista de relaciones):
   - `sla[prioridad]` 1 → * `tickets[prioridad]`
   - `analistas[analista_id]` 1 → * `tickets[analista_id]`
   - `Calendario[Date]` 1 → * `tickets[fecha]` (crea la tabla con el código de `medidas.dax`)
4. Pega las medidas de `medidas.dax`.
5. **Página 1 – Resumen**: tarjetas (Tickets, % Cumplimiento SLA, MTTR, Backlog vencido, Satisfacción),
   gráfico de columnas *% Cumplimiento SLA por prioridad* con formato condicional `Semaforo SLA`,
   línea *Tickets y Media móvil 7d por fecha*.
6. **Página 2 – Detalle**: matriz aplicación × categoría con `% Cumplimiento SLA` (mapa de calor),
   tabla de backlog vencido, segmentadores por mes, canal y nivel.
7. Guarda como `dashboard_mesa_ayuda.pbix` y exporta una captura a `img/dashboard.png`.
