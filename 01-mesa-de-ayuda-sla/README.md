# 01 · Mesa de ayuda de aplicaciones: control de SLA e incidencias

**Nivel:** intermedio · **Herramientas:** SQL (SQLite / SQL Server), Excel con fórmulas, Power BI (DAX), Python (pandas)

> Datos **simulados** de 1 850 tickets (junio–noviembre 2026) de una empresa con 6 aplicaciones internas.
> Se generan con `python/generar_datos.py` imitando patrones reales: picos los lunes, más incidencias
> tras cada despliegue, tickets reabiertos y analistas N1/N2/N3.

## El problema

El jefe de soporte recibe quejas de que "la mesa de ayuda tarda". No sabe **dónde** se pierde el SLA,
si es un problema de personas o de aplicaciones, ni cuántos tickets están vencidos hoy.
Preguntas a responder:

1. ¿Qué porcentaje de tickets cumple el SLA en cada prioridad?
2. ¿Qué aplicación y tipo de incidencia concentran los incumplimientos?
3. ¿Qué tickets abiertos ya están vencidos (lista para el *daily*)?
4. ¿Cómo rinde cada analista frente a su nivel?
5. ¿Los despliegues generan picos de tickets? ¿Qué día conviene reforzar el turno?
6. ¿Incumplir el SLA afecta la satisfacción del usuario?

## Resultados principales

![Cumplimiento SLA](img/sla_por_prioridad.png)

| Prioridad | SLA (h) | Cerrados | % dentro del SLA | MTTR (h) |
| --- | --- | --- | --- | --- |
| P1-Crítica | 4 | 96 | **81.3 %** | 3.2 |
| P2-Alta | 8 | 322 | **65.8 %** | 7.7 |
| P3-Media | 24 | 947 | **62.2 %** | 24.9 |
| P4-Baja | 72 | 449 | **67.3 %** | 68.1 |

- **Ninguna prioridad llega a la meta de 85 %.** El cumplimiento global es **65.1 %**.
- El tiempo medio (MTTR) está casi igual al objetivo en todas las prioridades: el equipo trabaja "al límite" y cualquier pico lo saca del SLA.

![Dónde se pierde el SLA](img/peores_categorias.png)

- Las incidencias de **Integración/API** son el principal problema: en **Facturación** el **72.7 %** queda fuera del SLA y tardan **2.05 veces** el objetivo.
- **Facturación** concentra 536 de 1 850 tickets (29 %) y el mayor % fuera de SLA (42.9 %).

![Picos tras despliegues](img/picos_despliegue.png)

- Después de cada despliegue (6 jul, 7 sep, 19 oct) la entrada diaria de tickets **pasa de unos 10 a entre 25 y 40 durante unos 4 días**.
- El **lunes** entra el **26.8 %** de la carga semanal, frente a 15–18 % del resto de días hábiles.
- Satisfacción: **4.72** cuando se cumple el SLA y **3.79** cuando no (−0.93 puntos).
- Al corte (30/11) hay **20 tickets abiertos y vencidos**, 2 de ellos críticos (consulta `q4_backlog_vencido`).
- El N1 resuelve el **69.6 %** de la carga sin escalar.

## Recomendaciones

1. Crear un procedimiento y una base de conocimiento para incidencias de **Integración/API** y asignarlas directo a N2.
2. **Reforzar el turno de los lunes** y los 4 días posteriores a cada despliegue (*hypercare*).
3. Revisar con desarrollo la calidad de **Facturación** (mayor volumen y tiempos).
4. Revisar a diario la lista de backlog vencido (`q4`) en la reunión de seguimiento.

## Qué contiene

| Carpeta | Contenido |
| --- | --- |
| `data/` | `tickets.csv`, `sla.csv`, `analistas.csv` |
| `sql/01_crear_tablas.sql` | Modelo relacional con claves e índices |
| `sql/02_consultas.sql` | 10 consultas: `JOIN`, `GROUP BY`/`HAVING`, `CASE`, subconsultas, CTE y funciones de ventana (`RANK`, media móvil) |
| `python/` | `generar_datos.py` (datos simulados) y `cargar_bd.py` (carga a SQLite con columnas calculadas) |
| `excel/control_sla_mesa_ayuda.xlsx` | Libro con fórmulas: `INDEX/MATCH`, `IF`, `COUNTIFS`, `AVERAGEIFS`, `SUMPRODUCT`, `IFERROR`; resumen con gráfico y meta editable |
| `powerbi/` | `medidas.dax` (KPIs, calendario, media móvil, semáforo) y guía para armar el dashboard |
| `img/` | Gráficos del análisis |

## Cómo ejecutarlo

```bash
cd python
python generar_datos.py   # crea data/*.csv
python cargar_bd.py       # crea mesa_ayuda.db
```

Luego abre `mesa_ayuda.db` en *DB Browser for SQLite* (o ejecuta `01_crear_tablas.sql` en SQL Server)
y corre `sql/02_consultas.sql`. El Excel se abre directo; si cambias el SLA en la hoja **SLA**, el resumen se recalcula.
