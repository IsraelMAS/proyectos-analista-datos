# Práctica de Excel, SQL (Oracle) y Power BI — de intermedio a avanzado

Banco de ejercicios con **resultado esperado** y **solucionario**, todos sobre el mismo caso:
un operador móvil postpago (datos simulados, jun–nov 2026) del proyecto
[`02-telecom-facturacion-reclamos`](../02-telecom-facturacion-reclamos).

| Carpeta | Qué hay | Ejercicios |
| --- | --- | --- |
| [`oracle/`](oracle) | `01_crear_tablas.sql` (DDL Oracle) y `02_carga_datos.sql` (31 600 filas con `INSERT ALL`) | — |
| [`sql/`](sql) | [`ejercicios_sql.md`](sql/ejercicios_sql.md), `mis_respuestas/`, `soluciones/` | 8 intermedios · 10 avanzados · 9 PL/SQL |
| [`excel/`](excel) | `practica_excel.xlsx` (caso telecom) y `Excel_Entrevistas_Peru.xlsx` (6 casos tipo prueba técnica + preguntas de entrevista); ambos se corrigen solos. Solucionarios en `excel/soluciones/` | 14 + 49 con autocorrección · 8 avanzados · 18 preguntas |
| [`powerbi/`](powerbi) | [`ejercicios_powerbi.md`](powerbi/ejercicios_powerbi.md) y `soluciones/medidas_solucion.dax` | modelo · 13 medidas DAX · RLS |
| [`entrevistas_peru/`](entrevistas_peru) | Caso **Bodegas Lima Norte**: Python con corrector automático, SQL y Oracle/PL-SQL sobre los mismos datos | 25 Python · 20 SQL · 15 Oracle/PL-SQL |
| `resultados_esperados.json` | Todos los valores esperados, calculados con pandas sobre los CSV | — |

## Cómo empezar

1. Instala **Oracle Database 23ai Free** y **SQL Developer** (o usa SQLcl).
2. Ejecuta `oracle/01_crear_tablas.sql` y luego `oracle/02_carga_datos.sql` (F5 en SQL Developer, toma 1–2 minutos).
3. Resuelve `sql/ejercicios_sql.md` en orden. Guarda tus consultas en `sql/mis_respuestas/`.
4. Abre `excel/practica_excel.xlsx`, hoja **Ejercicios**: escribe tu fórmula en la columna amarilla.
5. Arma el `.pbix` siguiendo `powerbi/ejercicios_powerbi.md`, conectado a tu Oracle.
6. Abre las soluciones solo después de intentarlo.

Las soluciones SQL se validaron ejecutándolas (traducidas) contra los mismos datos; los resultados
coinciden con `resultados_esperados.json`. Las partes exclusivas de Oracle (PIVOT, MERGE, PL/SQL,
DBMS_SCHEDULER) se revisaron a mano: si alguna da error en tu versión, anótalo y lo vemos.

Ruta de estudio de 4 semanas: [Ruta de ejercicios](https://claude.ai/artifact/AKkPVZAqxqTPj32agCgvKK).
