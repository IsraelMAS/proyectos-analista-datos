# Entrevistas Perú: Python, SQL y Oracle/PL-SQL

Un solo caso de negocio para las tres herramientas, como en una prueba técnica real:
**Bodegas Lima Norte**, una cadena de 6 bodegas (Los Olivos, Comas, SMP, Independencia, Cercado y San Isidro)
con 4,008 comprobantes del 2026, 300 clientes (60 empresas con RUC) y 29 empleados con jerarquía.

| Carpeta | Qué hay | Ejercicios |
|---|---|---|
| `datos/` | Los mismos datos en CSV (para Python, Excel o Power BI) | — |
| `python/ejercicios_python.py` | Funciones para completar + `corregir.py` que te dice Correcto / Revisa | 25 |
| `sql/ejercicios_sql.md` | SQL de básico a avanzado, con el resultado esperado de cada uno | 20 |
| `sql/ejercicios_oracle_plsql.md` | NVL, DECODE, ROWNUM, CONNECT BY, MERGE, funciones, procedimientos, cursores, triggers, paquetes | 15 |
| `*/soluciones/` | Solucionarios (míralos después de intentar) | — |

## Errores sembrados a propósito
Como en datos reales, hay cosas que el entrevistador espera que detectes:
- **8 comprobantes duplicados** (misma serie y número registrados dos veces).
- **6 RUC con dígito verificador inválido**.
- **2 productos** que nunca se vendieron.
- **109 ventas anuladas** que no deben sumar.

## Cómo empezar

**Python**
```bash
cd python
pip install pandas
python corregir.py        # todos (al inicio verás 0/25)
python corregir.py 4      # solo el ejercicio 4
```

**Oracle** (Oracle XE, SQL Developer o Live SQL)
1. Ejecuta `sql/01_crear_tablas.sql` y luego `sql/02_carga_datos.sql` con F5 (Run Script).
2. Resuelve `ejercicios_sql.md` y después `ejercicios_oracle_plsql.md`, en orden.
3. Guarda tus respuestas en `sql/mis_respuestas/`.

Totales de control: 3,899 ventas emitidas · S/ 207,125.30 vendidos.

> Las tasas de planilla (ONP 13 %, AFP 11.37 %, bonificación 9 %) y la lista de feriados 2026 son referenciales para practicar.
