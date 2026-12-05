# 02 · Operador móvil: auditoría de facturación, reclamos y fuga de clientes

**Nivel:** avanzado · **Herramientas:** SQL (CTE, `ROW_NUMBER`, `LAG`, `EXISTS`), Python (pandas, control de calidad), Excel (conciliación con `INDEX/MATCH`, `COUNTIF`, `SUMIFS`, formato condicional), Power BI (modelo estrella, DAX con `TREATAS` y `LOOKUPVALUE`)

> Datos **simulados** de un operador móvil postpago: 2 400 clientes, 5 planes, 14 446 facturas,
> 14 400 registros de consumo, 335 reclamos y 93 portabilidades (junio–noviembre 2026).
> En septiembre y octubre ocurrió una **migración del sistema de facturación**; el generador
> (`python/generar_datos.py`) inyecta los errores típicos de una migración para que el análisis los detecte.

## El problema

Desde septiembre suben los reclamos y el área comercial reporta más clientes que se van a otro operador
por portabilidad. La gerencia pide:

1. ¿Hay errores de facturación? ¿Cuántos clientes y cuánto dinero hay que devolver?
2. ¿Los reclamos están relacionados con esos errores?
3. ¿Cuánto ingreso se pierde por los clientes que se van después de un cobro indebido?
4. ¿Qué regiones y planes concentran el problema?

## Proceso

1. **Calidad de datos** (`python/validar_calidad.py`): 17 reglas sobre nulos, duplicados, integridad
   referencial y reglas de negocio. Resultado en [`docs/reporte_calidad.md`](docs/reporte_calidad.md):
   **2 errores críticos** (46 facturas duplicadas y 180 adicionales cobrados sin exceso) y 1 alerta (8 reclamos resueltos en más de 30 días).
2. **Auditoría en SQL** (`sql/02_consultas.sql`): 10 consultas que cuantifican el impacto.
3. **Conciliación en Excel** (`excel/conciliacion_facturacion.xlsx`): cada factura de sep–oct busca su consumo y su plan,
   y se marca sola como *duplicada* o *adicional sin exceso*; las filas con error se pintan en rojo.
4. **Dashboard en Power BI** (`powerbi/medidas.dax`).

## Resultados

| Error detectado | Periodo | Facturas | Monto a devolver |
| --- | --- | --- | --- |
| Factura duplicada (reproceso) | Oct 2026 | 46 | S/ 2,885.40 |
| GB adicionales cobrados sin superar el plan | Sep 2026 | 80 | S/ 1,196.00 |
| GB adicionales cobrados sin superar el plan | Oct 2026 | 100 | S/ 1,503.00 |
| **Total** | | **226** | **S/ 5,584.40** |

![Reclamos mensuales](img/reclamos_mensuales.png)

- Los reclamos por **cobro indebido** pasan de 1–4 por mes (jun–ago) a **31 en septiembre y 51 en octubre**, justo cuando aparecen los errores.
- El **80.5 %** de esos reclamos fue declarado **fundado**: el cliente tenía razón. Tardan **12.9 días** en resolverse (el doble que el resto) y 8 superaron los 30 días.

![Churn por reclamo](img/churn_por_reclamo.png)

- Los clientes que reclamaron un cobro indebido se fueron en un **20.8 %**, frente a **2.7 %** de los que nunca reclamaron: **7.7 veces más**.
- Esos 22 clientes perdidos representan **S/ 1,097.80 al mes** (**S/ 13,173.60 al año**): más del doble de lo que costaba devolverles el dinero a tiempo.
- **La Libertad** (194.9) y **Arequipa** (190.5) tienen más reclamos por cada 1 000 clientes que Lima (120.8).

## Recomendaciones

1. Devolver de oficio los **S/ 5,584.40** a los 226 casos y comunicarlo antes de que el cliente reclame.
2. Agregar al proceso de cierre de facturación las 2 reglas que fallaron (una factura por cliente y periodo; adicional solo con exceso de GB) como **control automático** antes de emitir.
3. Priorizar los reclamos de cobro con un plazo interno de 7 días: retener un cliente cuesta menos que perderlo.
4. Revisar la atención en La Libertad y Arequipa.

## Qué contiene

| Carpeta | Contenido |
| --- | --- |
| `data/` | 6 tablas en CSV |
| `sql/01_crear_tablas.sql` | Modelo relacional con claves foráneas e índices |
| `sql/02_consultas.sql` | Duplicados con `ROW_NUMBER`, saltos de factura con `LAG`, cohortes con `EXISTS`, churn, ingreso perdido |
| `python/` | `generar_datos.py`, `cargar_bd.py`, `validar_calidad.py` |
| `docs/reporte_calidad.md` | Resultado de las 17 reglas de calidad |
| `excel/conciliacion_facturacion.xlsx` | Conciliación con fórmulas, formato condicional y resumen con gráfico |
| `powerbi/medidas.dax` | Columnas y medidas DAX |

## Cómo ejecutarlo

```bash
cd python
python generar_datos.py
python validar_calidad.py
python cargar_bd.py        # crea telecom.db; luego ejecuta sql/02_consultas.sql
```
