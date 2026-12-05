# Log del ETL

| Paso | Filas |
| --- | --- |
| Filas leidas de ventas_pos.csv | 64,740 |
| Fechas en formato dd/mm/aaaa corregidas | 19,156 |
| Precios con coma decimal corregidos | 16,376 |
| Codigos de producto normalizados (espacios/minusculas) | 3,230 |
| Filas duplicadas eliminadas | 637 |
| Devoluciones (cantidad negativa) separadas | 382 |
| Ventas con producto inexistente (descartadas) | 0 |
| Filas cargadas en fact_ventas | 64,103 |
| Filas cargadas en fact_inventario | 3,159 |
