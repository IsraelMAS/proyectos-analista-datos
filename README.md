# Proyectos de Analista de Datos · Israel Angulo Salas

Portafolio de análisis de datos sobre **problemas reales de negocio**: soporte de aplicaciones,
facturación de telecomunicaciones y retail. Cada proyecto va del dato crudo a una recomendación,
con SQL, Excel, Python y Power BI.

> Los datos son **simulados** (se generan con el script `python/generar_datos.py` de cada proyecto)
> para no exponer información de ninguna empresa, pero siguen patrones reales del rubro.

| # | Proyecto | Nivel | Problema que resuelve | Herramientas |
| --- | --- | --- | --- | --- |
| 01 | [Mesa de ayuda: control de SLA e incidencias](01-mesa-de-ayuda-sla/) | Intermedio | Dónde se pierde el SLA, backlog vencido, carga por día y efecto de los despliegues | SQL, Excel (`COUNTIFS`, `INDEX/MATCH`), Power BI |
| 02 | [Operador móvil: auditoría de facturación y reclamos](02-telecom-facturacion-reclamos/) | Avanzado | Cobros indebidos tras una migración, reclamos y fuga de clientes por portabilidad | SQL (CTE, `ROW_NUMBER`, `LAG`), Python (calidad de datos), Excel (conciliación), Power BI |
| 03 | [Minimarkets: ETL, ABC y quiebres de stock](03-retail-ventas-inventario/) | Avanzado | Limpieza de datos del POS, modelo estrella, productos clave y ventas perdidas por falta de stock | Python (ETL), SQL (modelo estrella, ventanas), Excel (ABC), Power BI (DAX) |

## Hallazgos destacados

- **01:** solo el 65.1 % de los tickets cumple el SLA; las incidencias de Integración/API en Facturación quedan fuera en el 72.7 % de los casos.
- **02:** se detectaron **S/ 5,584.40** en cobros indebidos (226 facturas); quien reclamó un cobro indebido se fue a otro operador **7.7 veces más**.
- **03:** 15 de 39 productos hacen el 79.4 % de las ventas; 4 productos pasan casi todo el semestre sin stock.

## Cómo ejecutar cualquier proyecto

```bash
pip install pandas numpy
cd 0X-.../python
python generar_datos.py
python cargar_bd.py   # o etl.py en el proyecto 03
```

Las consultas SQL usan SQL estándar y corren en **SQLite** (con *DB Browser for SQLite*) y en **SQL Server**.
Los Excel se abren directo y se recalculan al cambiar los parámetros en azul.
En `powerbi/` de cada proyecto están las medidas DAX y los pasos para armar el dashboard.

## Práctica

[`practica/`](practica): banco de ejercicios de Excel, SQL/PL/SQL en Oracle y Power BI (intermedio a avanzado) con resultados esperados y solucionario, sobre el caso telecom.
