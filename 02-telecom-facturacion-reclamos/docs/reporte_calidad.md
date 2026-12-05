# Reporte de calidad de datos

Reglas evaluadas: 17 · OK: 14 · Alertas: 1 · Errores: 2

| Regla | Tabla | Registros con falla | Resultado |
| --- | --- | --- | --- |
| Sin valores nulos | planes | 0 | OK |
| Sin valores nulos | clientes | 0 | OK |
| Sin valores nulos | consumos | 0 | OK |
| Sin valores nulos | facturas | 0 | OK |
| Sin valores nulos | reclamos | 0 | OK |
| Sin valores nulos | portabilidades | 0 | OK |
| factura_id unico | facturas | 0 | OK |
| Una factura por cliente y periodo | facturas | 46 | ERROR |
| Cliente de la factura existe | facturas | 0 | OK |
| Plan del cliente existe | clientes | 0 | OK |
| monto_total = monto_plan + monto_adicional | facturas | 0 | OK |
| Montos no negativos | facturas | 0 | OK |
| Adicional cobrado solo si hubo exceso de GB | facturas | 180 | ERROR |
| Monto del plan coincide con la tarifa | facturas | 0 | OK |
| Consumo con factura asociada | consumos | 0 | OK |
| dias_resolucion entre 1 y 60 | reclamos | 0 | OK |
| Reclamos resueltos en 30 dias o menos | reclamos | 8 | ALERTA |
