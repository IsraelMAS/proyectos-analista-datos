# 03 · Cadena de minimarkets: ETL, modelo estrella, análisis ABC y quiebres de stock

**Nivel:** avanzado · **Herramientas:** Python (ETL con pandas), SQL (modelo estrella, funciones de ventana `SUM() OVER`, `ROW_NUMBER`, `LAG`), Excel (ABC con parámetros y formato condicional), Power BI (DAX con inteligencia de tiempo, medidas semi-aditivas y ABC dinámico)

> Datos **simulados** de 3 minimarkets en Lima (Los Olivos, Cercado de Lima y San Isidro), 39 productos en 8 categorías,
> junio–noviembre 2026. Las ventas llegan **sucias** desde los POS, como en la vida real, y se limpian con un ETL.

## El problema

El dueño de la cadena siente que "se pierden ventas" pero no sabe por qué. Los reportes del POS no cuadran:
fechas en dos formatos, precios con coma, códigos escritos distinto y tickets duplicados.
Preguntas:

1. ¿Se pueden limpiar y unificar los datos en un modelo confiable?
2. ¿Qué productos sostienen el negocio (análisis ABC)?
3. ¿Qué productos se quedan sin stock y en qué tienda?
4. ¿Cuándo y dónde se vende más?

## 1. ETL: de datos sucios a un modelo estrella

`python/etl.py` lee los CSV crudos, los limpia y carga el modelo `dim_producto`, `dim_tienda`, `dim_fecha`,
`fact_ventas` y `fact_inventario` (`sql/01_modelo_estrella.sql`). Log completo en [`docs/log_etl.md`](docs/log_etl.md).

| Problema en el dato crudo | Filas corregidas |
| --- | --- |
| Fechas en formato `dd/mm/aaaa` mezcladas con `aaaa-mm-dd` | 19 156 |
| Precios con coma decimal (`4,50`) | 16 376 |
| Códigos de producto con espacios o minúsculas | 3 230 |
| Filas duplicadas por el POS | 637 eliminadas |
| Devoluciones (cantidad negativa) | 382 separadas como tipo *Devolución* |

## 2. Resultados

![ABC](img/pareto_abc.png)

- **15 de 39 productos (38 %) generan el 79.4 % de las ventas** (clase A). Los 11 de clase C solo aportan el 5 %.
- **Abarrotes** es la categoría principal (41 % de las ventas); **Congelados** tiene el mejor margen (32.8 %).

![Quiebres](img/quiebres_producto.png)

- **4 productos están mal planificados**: Leche UHT 1L, Jabón x3, Pasta dental y Galleta soda pack llegan al lunes **en stock 0 casi todas las semanas** (59 a 76 de 81 posibles). Su nivel de reposición está por debajo de la demanda real.
- **Cercado de Lima** tiene **18.7 %** de fotos de inventario en cero, frente a 12.3 % en Los Olivos y 11.4 % en San Isidro: vende un **23 % más** que las otras tiendas pero recibe la misma reposición.
- De viernes a domingo se vende **S/ 6,112 por día**, un **30 % más** que de lunes a jueves (S/ 4,705).
- Margen bruto estable en **27.6–27.8 %** todos los meses.

## Recomendaciones

1. Recalcular el nivel de reposición de los 4 productos en quiebre con su venta semanal real (hoja **ABC** del Excel, columna *semanas_cobertura*).
2. Asignar la reposición **por tienda según su demanda**: Cercado de Lima necesita más stock que las otras dos.
3. Priorizar el control diario de stock en los 15 productos clase A, y reponer antes del viernes por el pico de fin de semana.

## Qué contiene

| Carpeta | Contenido |
| --- | --- |
| `data/raw/` | CSV crudos del POS (ventas, inventario semanal, productos, tiendas) |
| `python/generar_datos.py` | Genera los datos simulados y los "ensucia" |
| `python/etl.py` | Limpieza, transformación y carga al modelo estrella + log |
| `sql/01_modelo_estrella.sql` | Dimensiones y hechos con claves |
| `sql/02_consultas.sql` | 10 consultas: crecimiento con `LAG`, ABC con `SUM() OVER`, top 3 por tienda con `ROW_NUMBER`, rotación, quiebres |
| `excel/abc_cobertura_stock.xlsx` | ABC y cobertura con fórmulas, parámetros editables y alertas de reposición |
| `powerbi/medidas.dax` | Ventas, margen, crecimiento, acumulado, stock semi-aditivo, % quiebre y ABC dinámico |

## Cómo ejecutarlo

```bash
cd python
python generar_datos.py
python etl.py              # crea retail.db y docs/log_etl.md
```
