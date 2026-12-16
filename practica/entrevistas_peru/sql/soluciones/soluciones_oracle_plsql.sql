-- =====================================================================
-- SOLUCIONARIO ORACLE / PL-SQL — Bodegas Lima Norte
-- En SQL Developer: activa la salida con  SET SERVEROUTPUT ON  (o View > Dbms Output)
-- Ejecuta cada bloque por separado. Los bloques PL/SQL terminan con "/".
-- =====================================================================
SET SERVEROUTPUT ON;

-- ---------------------------------------------------------------------
-- O1  NVL: ventas a "CLIENTE VARIOS" (boletas sin cliente identificado)
-- ---------------------------------------------------------------------
SELECT NVL(c.nombre, 'CLIENTE VARIOS')        AS cliente,
       COUNT(DISTINCT v.venta_id)              AS ventas,
       SUM(d.cantidad * d.precio_unit)         AS monto
FROM ventas v
JOIN detalle_venta d ON d.venta_id = v.venta_id
LEFT JOIN clientes c ON c.cliente_id = v.cliente_id
WHERE v.estado = 'EMITIDA'
  AND v.cliente_id IS NULL
GROUP BY NVL(c.nombre, 'CLIENTE VARIOS');
-- NVL2(expr, si_no_es_null, si_es_null) y COALESCE(a, b, c) son las otras opciones.

-- ---------------------------------------------------------------------
-- O2  DECODE vs CASE: agrupar medios de pago
-- ---------------------------------------------------------------------
SELECT DECODE(v.medio_pago, 'Yape', 'Digital', 'Plin', 'Digital', v.medio_pago) AS canal,
       SUM(d.cantidad * d.precio_unit) AS total
FROM ventas v
JOIN detalle_venta d ON d.venta_id = v.venta_id
WHERE v.estado = 'EMITIDA'
GROUP BY DECODE(v.medio_pago, 'Yape', 'Digital', 'Plin', 'Digital', v.medio_pago)
ORDER BY total DESC;

-- Mismo resultado con CASE (más legible y estándar ANSI):
-- CASE WHEN v.medio_pago IN ('Yape','Plin') THEN 'Digital' ELSE v.medio_pago END

-- ---------------------------------------------------------------------
-- O3  TO_CHAR: reporte mensual con nombre del mes en español y formato S/
-- ---------------------------------------------------------------------
SELECT TO_CHAR(TRUNC(v.fecha, 'MM'), 'fmMonth YYYY', 'NLS_DATE_LANGUAGE=SPANISH') AS mes,
       'S/ ' || TRIM(TO_CHAR(SUM(d.cantidad * d.precio_unit), '999,999,990.00'))   AS total
FROM ventas v
JOIN detalle_venta d ON d.venta_id = v.venta_id
WHERE v.estado = 'EMITIDA'
GROUP BY TRUNC(v.fecha, 'MM')
ORDER BY TRUNC(v.fecha, 'MM');
-- Se agrupa por TRUNC(fecha,'MM') (una fecha) para poder ordenar cronológicamente;
-- si ordenas por el texto, "Abril" saldría antes que "Enero".

-- ---------------------------------------------------------------------
-- O4  Top 3 clientes por monto: la trampa de ROWNUM
-- ---------------------------------------------------------------------
-- MAL: ROWNUM se asigna ANTES del ORDER BY -> toma 3 filas cualquiera y luego las ordena
-- SELECT ... FROM ... WHERE ROWNUM <= 3 ORDER BY monto DESC;

-- BIEN (Oracle 11g y anteriores): ordenar en una subconsulta y filtrar afuera
SELECT *
FROM (
  SELECT c.cliente_id, c.nombre, SUM(d.cantidad * d.precio_unit) AS monto
  FROM ventas v
  JOIN detalle_venta d ON d.venta_id = v.venta_id
  JOIN clientes c      ON c.cliente_id = v.cliente_id
  WHERE v.estado = 'EMITIDA'
  GROUP BY c.cliente_id, c.nombre
  ORDER BY monto DESC
)
WHERE ROWNUM <= 3;

-- BIEN (Oracle 12c+):
SELECT c.cliente_id, c.nombre, SUM(d.cantidad * d.precio_unit) AS monto
FROM ventas v
JOIN detalle_venta d ON d.venta_id = v.venta_id
JOIN clientes c      ON c.cliente_id = v.cliente_id
WHERE v.estado = 'EMITIDA'
GROUP BY c.cliente_id, c.nombre
ORDER BY monto DESC
FETCH FIRST 3 ROWS ONLY;

-- ---------------------------------------------------------------------
-- O5  CONNECT BY: organigrama
-- ---------------------------------------------------------------------
SELECT LEVEL                                          AS nivel,
       LPAD(' ', (LEVEL - 1) * 4) || nombre           AS organigrama,
       cargo,
       SYS_CONNECT_BY_PATH(empleado_id, ' > ')        AS ruta
FROM empleados
START WITH jefe_id IS NULL
CONNECT BY PRIOR empleado_id = jefe_id
ORDER SIBLINGS BY nombre;

-- Conteo por nivel (esperado: 1 / 7 / 21)
SELECT LEVEL AS nivel, COUNT(*) AS personas
FROM empleados
START WITH jefe_id IS NULL
CONNECT BY PRIOR empleado_id = jefe_id
GROUP BY LEVEL
ORDER BY nivel;

-- ---------------------------------------------------------------------
-- O6  LISTAGG: productos de cada categoría en una sola línea
-- ---------------------------------------------------------------------
SELECT categoria,
       COUNT(*) AS productos,
       LISTAGG(nombre, ', ') WITHIN GROUP (ORDER BY nombre) AS lista
FROM productos
GROUP BY categoria
ORDER BY categoria;

-- ---------------------------------------------------------------------
-- O7  SEQUENCE: registrar una venta nueva con su detalle
-- ---------------------------------------------------------------------
CREATE SEQUENCE seq_ventas START WITH 5001 INCREMENT BY 1 NOCACHE;

DECLARE
  v_id     ventas.venta_id%TYPE;
  v_numero ventas.numero%TYPE;
BEGIN
  v_id := seq_ventas.NEXTVAL;
  SELECT NVL(MAX(numero), 0) + 1 INTO v_numero FROM ventas WHERE serie = 'B001';

  INSERT INTO ventas (venta_id, serie, numero, fecha, tienda_id, cliente_id, empleado_id, medio_pago, estado)
  VALUES (v_id, 'B001', v_numero, DATE '2026-12-16', 1, NULL, 9, 'Yape', 'EMITIDA');

  INSERT INTO detalle_venta (venta_id, item, producto_id, cantidad, precio_unit)
  SELECT v_id, 1, producto_id, 2, precio_unit FROM productos WHERE producto_id = 1;

  COMMIT;
  DBMS_OUTPUT.PUT_LINE('Venta ' || v_id || ' registrada: B001-' || LPAD(v_numero, 6, '0'));
END;
/
-- Desde Oracle 12c también puedes usar columnas IDENTITY (como en productos_log).

-- ---------------------------------------------------------------------
-- O8  TRIGGER: auditar cambios de precio (crear ANTES del O9)
-- ---------------------------------------------------------------------
CREATE OR REPLACE TRIGGER trg_productos_precio
AFTER UPDATE OF precio_unit ON productos
FOR EACH ROW
WHEN (NEW.precio_unit <> OLD.precio_unit)
BEGIN
  INSERT INTO productos_log (producto_id, precio_antes, precio_ahora, usuario, fecha_cambio)
  VALUES (:OLD.producto_id, :OLD.precio_unit, :NEW.precio_unit, USER, SYSDATE);
END;
/

-- ---------------------------------------------------------------------
-- O9  MERGE: actualizar precios desde precios_nuevos e insertar lo que no existe
-- ---------------------------------------------------------------------
MERGE INTO productos p
USING precios_nuevos n
   ON (p.producto_id = n.producto_id)
WHEN MATCHED THEN
  UPDATE SET p.precio_unit = n.precio_unit
WHEN NOT MATCHED THEN
  INSERT (producto_id, nombre, categoria, precio_unit, costo_unit)
  VALUES (n.producto_id, n.nombre, n.categoria, n.precio_unit, n.costo_unit);
-- Esperado: 6 filas fusionadas (5 actualizadas + 1 insertada: Gaseosa Guaraná)
COMMIT;

SELECT * FROM productos_log ORDER BY log_id;   -- esperado: 5 filas gracias al trigger

-- ---------------------------------------------------------------------
-- O10 FUNCIÓN: validar RUC con módulo 11 y usarla en un SELECT
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION fn_validar_ruc (p_ruc IN VARCHAR2) RETURN NUMBER IS
  TYPE t_fact IS VARRAY(10) OF NUMBER;
  v_fact   t_fact := t_fact(5, 4, 3, 2, 7, 6, 5, 4, 3, 2);
  v_suma   NUMBER := 0;
  v_digito NUMBER;
BEGIN
  IF p_ruc IS NULL OR LENGTH(p_ruc) <> 11 OR NOT REGEXP_LIKE(p_ruc, '^[0-9]{11}$') THEN
    RETURN 0;
  END IF;
  IF SUBSTR(p_ruc, 1, 2) NOT IN ('10', '15', '16', '17', '20') THEN
    RETURN 0;
  END IF;
  FOR i IN 1 .. 10 LOOP
    v_suma := v_suma + TO_NUMBER(SUBSTR(p_ruc, i, 1)) * v_fact(i);
  END LOOP;
  v_digito := 11 - MOD(v_suma, 11);
  IF v_digito = 10 THEN v_digito := 0;
  ELSIF v_digito = 11 THEN v_digito := 1;
  END IF;
  RETURN CASE WHEN v_digito = TO_NUMBER(SUBSTR(p_ruc, 11, 1)) THEN 1 ELSE 0 END;
END fn_validar_ruc;
/

SELECT cliente_id, nombre, ruc
FROM clientes
WHERE ruc IS NOT NULL
  AND fn_validar_ruc(ruc) = 0
ORDER BY cliente_id;          -- esperado: 6 clientes (7, 8, 21, 33, 42, 58)

-- ---------------------------------------------------------------------
-- O11 FUNCIÓN + VISTA: base imponible e IGV por línea de venta
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION fn_sin_igv (p_monto IN NUMBER) RETURN NUMBER
DETERMINISTIC IS
BEGIN
  RETURN ROUND(p_monto / 1.18, 2);
END fn_sin_igv;
/

CREATE OR REPLACE VIEW vw_ventas_detalle AS
SELECT v.venta_id,
       v.serie || '-' || LPAD(v.numero, 6, '0')                  AS comprobante,
       v.fecha, t.nombre AS tienda, p.nombre AS producto, p.categoria,
       d.cantidad, d.precio_unit,
       d.cantidad * d.precio_unit                                AS total,
       fn_sin_igv(d.cantidad * d.precio_unit)                    AS base_imponible,
       d.cantidad * d.precio_unit - fn_sin_igv(d.cantidad * d.precio_unit) AS igv
FROM ventas v
JOIN detalle_venta d ON d.venta_id = v.venta_id
JOIN tiendas t       ON t.tienda_id = v.tienda_id
JOIN productos p     ON p.producto_id = d.producto_id
WHERE v.estado = 'EMITIDA';

SELECT tienda, SUM(base_imponible) AS base, SUM(igv) AS igv, SUM(total) AS total
FROM vw_ventas_detalle
GROUP BY tienda
ORDER BY total DESC;

-- ---------------------------------------------------------------------
-- O12 PROCEDIMIENTO con excepciones: anular una venta
-- ---------------------------------------------------------------------
CREATE OR REPLACE PROCEDURE sp_anular_venta (
  p_venta_id IN ventas.venta_id%TYPE,
  p_motivo   IN VARCHAR2
) IS
  v_estado      ventas.estado%TYPE;
  e_ya_anulada  EXCEPTION;
BEGIN
  SELECT estado INTO v_estado
  FROM ventas
  WHERE venta_id = p_venta_id
  FOR UPDATE;                       -- bloquea la fila mientras la cambio

  IF v_estado = 'ANULADA' THEN
    RAISE e_ya_anulada;
  END IF;

  UPDATE ventas SET estado = 'ANULADA' WHERE venta_id = p_venta_id;
  INSERT INTO ventas_log (venta_id, accion, detalle) VALUES (p_venta_id, 'ANULACION', p_motivo);
  COMMIT;
  DBMS_OUTPUT.PUT_LINE('Venta ' || p_venta_id || ' anulada.');

EXCEPTION
  WHEN NO_DATA_FOUND THEN
    DBMS_OUTPUT.PUT_LINE('Error: la venta ' || p_venta_id || ' no existe.');
  WHEN e_ya_anulada THEN
    ROLLBACK;
    DBMS_OUTPUT.PUT_LINE('Error: la venta ' || p_venta_id || ' ya estaba anulada.');
  WHEN OTHERS THEN
    ROLLBACK;
    INSERT INTO ventas_log (venta_id, accion, detalle) VALUES (p_venta_id, 'ERROR', SUBSTR(SQLERRM, 1, 200));
    COMMIT;
    RAISE;
END sp_anular_venta;
/

BEGIN
  sp_anular_venta(1,     'Cliente desistió');   -- Venta 1 anulada.
  sp_anular_venta(29,    'Prueba');             -- Error: ya estaba anulada.
  sp_anular_venta(99999, 'Prueba');             -- Error: no existe.
END;
/

-- ---------------------------------------------------------------------
-- O13 CURSOR: recorrer tiendas e imprimir su total
-- ---------------------------------------------------------------------
DECLARE
  CURSOR c_tiendas IS
    SELECT t.tienda_id, t.nombre, NVL(SUM(d.cantidad * d.precio_unit), 0) AS total
    FROM tiendas t
    LEFT JOIN ventas v        ON v.tienda_id = t.tienda_id AND v.estado = 'EMITIDA'
    LEFT JOIN detalle_venta d ON d.venta_id = v.venta_id
    GROUP BY t.tienda_id, t.nombre
    ORDER BY total DESC;
  v_total_general NUMBER := 0;
BEGIN
  FOR r IN c_tiendas LOOP
    DBMS_OUTPUT.PUT_LINE(RPAD(r.nombre, 32, '.') || ' S/ ' || TO_CHAR(r.total, '999,990.00'));
    v_total_general := v_total_general + r.total;
  END LOOP;
  DBMS_OUTPUT.PUT_LINE(RPAD('TOTAL', 32, '.') || ' S/ ' || TO_CHAR(v_total_general, '999,990.00'));
END;
/
-- Para miles de filas se usa BULK COLLECT ... LIMIT + FORALL en vez de fila por fila.

-- ---------------------------------------------------------------------
-- O14 PAQUETE de planilla: gratificación, CTS y descuento de pensión
-- ---------------------------------------------------------------------
CREATE OR REPLACE PACKAGE pkg_planilla AS
  c_tasa_onp CONSTANT NUMBER := 0.13;
  c_tasa_afp CONSTANT NUMBER := 0.1137;   -- referencial
  FUNCTION gratificacion (p_sueldo NUMBER, p_meses NUMBER) RETURN NUMBER;
  FUNCTION cts (p_sueldo NUMBER, p_meses NUMBER) RETURN NUMBER;
  FUNCTION descuento_pension (p_sueldo NUMBER, p_sistema VARCHAR2) RETURN NUMBER;
END pkg_planilla;
/

CREATE OR REPLACE PACKAGE BODY pkg_planilla AS
  FUNCTION gratificacion (p_sueldo NUMBER, p_meses NUMBER) RETURN NUMBER IS
  BEGIN
    RETURN ROUND(p_sueldo * p_meses / 6 * 1.09, 2);
  END;

  FUNCTION cts (p_sueldo NUMBER, p_meses NUMBER) RETURN NUMBER IS
  BEGIN
    RETURN ROUND((p_sueldo + p_sueldo / 6) * p_meses / 12, 2);
  END;

  FUNCTION descuento_pension (p_sueldo NUMBER, p_sistema VARCHAR2) RETURN NUMBER IS
  BEGIN
    RETURN ROUND(p_sueldo * CASE p_sistema WHEN 'ONP' THEN c_tasa_onp ELSE c_tasa_afp END, 2);
  END;
END pkg_planilla;
/

SELECT nombre, cargo, sistema_pension, sueldo,
       pkg_planilla.descuento_pension(sueldo, sistema_pension)          AS descuento,
       sueldo - pkg_planilla.descuento_pension(sueldo, sistema_pension) AS neto,
       pkg_planilla.gratificacion(sueldo, 6)                            AS grati_diciembre,
       pkg_planilla.cts(sueldo, 6)                                      AS cts_semestre
FROM empleados
ORDER BY sueldo DESC;

SELECT SUM(pkg_planilla.descuento_pension(sueldo, sistema_pension))          AS total_descuentos,  -- 6,787.99
       SUM(sueldo - pkg_planilla.descuento_pension(sueldo, sistema_pension)) AS total_neto,        -- 51,432.01
       SUM(pkg_planilla.gratificacion(sueldo, 6))                            AS total_grati,       -- 63,459.80
       SUM(pkg_planilla.cts(sueldo, 6))                                      AS total_cts          -- 33,961.70
FROM empleados;

-- ---------------------------------------------------------------------
-- O15 ÍNDICES y EXPLAIN PLAN
-- ---------------------------------------------------------------------
EXPLAIN PLAN FOR
SELECT * FROM ventas WHERE cliente_id = 90 AND estado = 'EMITIDA';
SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);        -- antes: TABLE ACCESS FULL

CREATE INDEX idx_ventas_cliente ON ventas (cliente_id, estado);

EXPLAIN PLAN FOR
SELECT * FROM ventas WHERE cliente_id = 90 AND estado = 'EMITIDA';
SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);        -- después: INDEX RANGE SCAN + TABLE ACCESS BY INDEX ROWID
-- Nota: con 4,000 filas Oracle a veces prefiere FULL igual; lo importante es saber leer el plan.
-- Un índice NO se usa si aplicas una función a la columna (ej. WHERE TRUNC(fecha) = ...)
-- salvo que crees un índice basado en función.
