-- =====================================================================
-- SOLUCIONES NIVEL 3: PL/SQL (Oracle)
-- En SQL Developer activa la salida: Ver > Salida de DBMS / SET SERVEROUTPUT ON
-- =====================================================================
SET SERVEROUTPUT ON

-- 3.1 Bloque anonimo
DECLARE
    v_periodo   facturas.periodo%TYPE := '2026-10';
    v_total     NUMBER(14,2);
BEGIN
    SELECT SUM(monto_total) INTO v_total
    FROM   facturas
    WHERE  periodo = v_periodo;

    DBMS_OUTPUT.PUT_LINE('Facturado ' || v_periodo || ': ' || TO_CHAR(v_total, 'FM999G999G990D00'));
END;
/

-- 3.2 Funcion: monto a devolver a un cliente
CREATE OR REPLACE FUNCTION fn_monto_a_devolver (p_cliente_id IN clientes.cliente_id%TYPE)
RETURN NUMBER
IS
    v_dup  NUMBER := 0;
    v_adic NUMBER := 0;
BEGIN
    -- facturas duplicadas (de la 2.a en adelante en el mismo periodo)
    SELECT NVL(SUM(monto_total), 0) INTO v_dup
    FROM  (SELECT monto_total,
                  ROW_NUMBER() OVER (PARTITION BY cliente_id, periodo ORDER BY factura_id) AS rn
           FROM   facturas
           WHERE  cliente_id = p_cliente_id)
    WHERE  rn > 1;

    -- adicionales cobrados sin exceso de GB (sobre facturas no duplicadas)
    SELECT NVL(SUM(f.monto_adicional), 0) INTO v_adic
    FROM  (SELECT f.*,
                  ROW_NUMBER() OVER (PARTITION BY cliente_id, periodo ORDER BY factura_id) AS rn
           FROM   facturas f
           WHERE  cliente_id = p_cliente_id) f
    JOIN   consumos co ON co.cliente_id = f.cliente_id AND co.periodo = f.periodo
    JOIN   clientes c  ON c.cliente_id  = f.cliente_id
    JOIN   planes   p  ON p.plan_id     = c.plan_id
    WHERE  f.rn = 1
    AND    f.monto_adicional > 0
    AND    co.gb_usados <= p.gb_incluidos;

    RETURN v_dup + v_adic;
END fn_monto_a_devolver;
/

-- Prueba: cliente con mas a devolver y total general
SELECT cliente_id, fn_monto_a_devolver(cliente_id) AS a_devolver
FROM   clientes
ORDER  BY a_devolver DESC
FETCH  FIRST 5 ROWS ONLY;                                 -- 1270 -> 234.90

SELECT SUM(fn_monto_a_devolver(cliente_id)) FROM clientes;   -- 5516.40

-- 3.3 Procedimiento de carga con validaciones
CREATE TABLE stg_facturas AS SELECT * FROM facturas WHERE 1 = 0;

CREATE TABLE log_errores (
    factura_id VARCHAR2(10),
    motivo     VARCHAR2(200),
    fecha      DATE DEFAULT SYSDATE
);

CREATE OR REPLACE PROCEDURE sp_carga_facturas
IS
    v_existe  NUMBER;
    v_motivo  VARCHAR2(200);
    v_ok      NUMBER := 0;
    v_error   NUMBER := 0;
BEGIN
    FOR r IN (SELECT * FROM stg_facturas) LOOP
        v_motivo := NULL;

        SELECT COUNT(*) INTO v_existe FROM clientes WHERE cliente_id = r.cliente_id;

        IF v_existe = 0 THEN
            v_motivo := 'Cliente inexistente';
        ELSIF r.monto_plan < 0 OR r.monto_adicional < 0 OR r.monto_total < 0 THEN
            v_motivo := 'Monto negativo';
        ELSIF ROUND(r.monto_plan + r.monto_adicional, 2) <> ROUND(r.monto_total, 2) THEN
            v_motivo := 'Total no cuadra con plan + adicional';
        END IF;

        IF v_motivo IS NULL THEN
            INSERT INTO facturas VALUES r;
            v_ok := v_ok + 1;
        ELSE
            INSERT INTO log_errores (factura_id, motivo) VALUES (r.factura_id, v_motivo);
            v_error := v_error + 1;
        END IF;
    END LOOP;

    DELETE FROM stg_facturas;
    COMMIT;
    DBMS_OUTPUT.PUT_LINE('Cargadas: ' || v_ok || ' | Con error: ' || v_error);
EXCEPTION
    WHEN OTHERS THEN
        ROLLBACK;
        RAISE;
END sp_carga_facturas;
/

-- Prueba: 3 buenas y 2 malas
INSERT INTO stg_facturas VALUES ('T0001', 1, '2026-12', 39.90, 0,    39.90);
INSERT INTO stg_facturas VALUES ('T0002', 2, '2026-12', 55.90, 8,    63.90);
INSERT INTO stg_facturas VALUES ('T0003', 3, '2026-12', 29.90, 0,    29.90);
INSERT INTO stg_facturas VALUES ('T0004', 99999, '2026-12', 29.90, 0, 29.90);   -- cliente inexistente
INSERT INTO stg_facturas VALUES ('T0005', 4, '2026-12', 39.90, 5,    50.00);   -- no cuadra
EXEC sp_carga_facturas;
SELECT * FROM log_errores;
-- Para limpiar la prueba: DELETE FROM facturas WHERE factura_id LIKE 'T%'; COMMIT;

-- 3.4 Cursor explicito: reclamos criticos
CREATE TABLE reclamos_criticos AS SELECT * FROM reclamos WHERE 1 = 0;

DECLARE
    CURSOR c_criticos IS
        SELECT * FROM reclamos
        WHERE  fundado = 1 AND dias_resolucion > 15;
    r_rec  c_criticos%ROWTYPE;
    v_n    PLS_INTEGER := 0;
BEGIN
    OPEN c_criticos;
    LOOP
        FETCH c_criticos INTO r_rec;
        EXIT WHEN c_criticos%NOTFOUND;
        INSERT INTO reclamos_criticos VALUES r_rec;
        v_n := v_n + 1;
    END LOOP;
    CLOSE c_criticos;
    COMMIT;
    DBMS_OUTPUT.PUT_LINE('Reclamos criticos: ' || v_n);     -- 27
END;
/

-- 3.5 Excepciones
CREATE OR REPLACE FUNCTION fn_plan_de_cliente (p_cliente_id IN NUMBER)
RETURN VARCHAR2
IS
    v_plan planes.plan%TYPE;
BEGIN
    SELECT p.plan INTO v_plan
    FROM   clientes c JOIN planes p ON p.plan_id = c.plan_id
    WHERE  c.cliente_id = p_cliente_id;
    RETURN v_plan;
EXCEPTION
    WHEN NO_DATA_FOUND THEN
        RAISE_APPLICATION_ERROR(-20001, 'Cliente no existe: ' || p_cliente_id);
    WHEN TOO_MANY_ROWS THEN
        RAISE_APPLICATION_ERROR(-20002, 'Cliente duplicado: ' || p_cliente_id);
END fn_plan_de_cliente;
/

SELECT fn_plan_de_cliente(1) FROM dual;        -- devuelve el plan
SELECT fn_plan_de_cliente(99999) FROM dual;    -- ORA-20001: Cliente no existe: 99999

-- 3.6 Fila por fila vs BULK COLLECT + FORALL
CREATE TABLE facturas_hist AS SELECT * FROM facturas WHERE 1 = 0;

DECLARE
    TYPE t_fact IS TABLE OF facturas%ROWTYPE;
    v_tab   t_fact;
    v_t0    PLS_INTEGER;
BEGIN
    -- a) fila por fila
    v_t0 := DBMS_UTILITY.GET_TIME;
    FOR r IN (SELECT * FROM facturas) LOOP
        INSERT INTO facturas_hist VALUES r;
    END LOOP;
    DBMS_OUTPUT.PUT_LINE('Fila por fila: ' || (DBMS_UTILITY.GET_TIME - v_t0) / 100 || ' s');
    ROLLBACK;

    -- b) en bloque
    v_t0 := DBMS_UTILITY.GET_TIME;
    SELECT * BULK COLLECT INTO v_tab FROM facturas;
    FORALL i IN 1 .. v_tab.COUNT
        INSERT INTO facturas_hist VALUES v_tab(i);
    DBMS_OUTPUT.PUT_LINE('BULK + FORALL: ' || (DBMS_UTILITY.GET_TIME - v_t0) / 100 || ' s');
    COMMIT;
END;
/

-- 3.7 Trigger de auditoria
CREATE TABLE auditoria_facturas (
    factura_id     VARCHAR2(10),
    monto_anterior NUMBER(10,2),
    monto_nuevo    NUMBER(10,2),
    usuario        VARCHAR2(128),
    fecha          DATE
);

CREATE OR REPLACE TRIGGER trg_auditoria_facturas
AFTER UPDATE OF monto_total ON facturas
FOR EACH ROW
WHEN (NVL(OLD.monto_total, -1) <> NVL(NEW.monto_total, -1))
BEGIN
    INSERT INTO auditoria_facturas (factura_id, monto_anterior, monto_nuevo, usuario, fecha)
    VALUES (:OLD.factura_id, :OLD.monto_total, :NEW.monto_total, USER, SYSDATE);
END;
/

UPDATE facturas SET monto_total = monto_total + 1 WHERE factura_id = 'F500001';
SELECT * FROM auditoria_facturas;   -- 1 fila
ROLLBACK;                           -- deshace el UPDATE y tambien la fila de auditoria

-- 3.8 Paquete (la logica de 3.2 y 3.3 vive DENTRO del paquete: es la practica recomendada;
--      despues puedes borrar las versiones sueltas con DROP FUNCTION / DROP PROCEDURE)
CREATE OR REPLACE PACKAGE pkg_facturacion AS
    FUNCTION  fn_monto_a_devolver (p_cliente_id IN NUMBER) RETURN NUMBER;
    PROCEDURE sp_carga_facturas;
    PROCEDURE sp_reporte_mes (p_periodo IN VARCHAR2);
END pkg_facturacion;
/

CREATE OR REPLACE PACKAGE BODY pkg_facturacion AS

    FUNCTION fn_monto_a_devolver (p_cliente_id IN NUMBER) RETURN NUMBER IS
        v_dup  NUMBER := 0;
        v_adic NUMBER := 0;
    BEGIN
        SELECT NVL(SUM(monto_total), 0) INTO v_dup
        FROM  (SELECT monto_total,
                      ROW_NUMBER() OVER (PARTITION BY cliente_id, periodo ORDER BY factura_id) rn
               FROM   facturas WHERE cliente_id = p_cliente_id)
        WHERE  rn > 1;

        SELECT NVL(SUM(f.monto_adicional), 0) INTO v_adic
        FROM  (SELECT f.*, ROW_NUMBER() OVER (PARTITION BY cliente_id, periodo ORDER BY factura_id) rn
               FROM facturas f WHERE cliente_id = p_cliente_id) f
        JOIN   consumos co ON co.cliente_id = f.cliente_id AND co.periodo = f.periodo
        JOIN   clientes c  ON c.cliente_id  = f.cliente_id
        JOIN   planes   p  ON p.plan_id     = c.plan_id
        WHERE  f.rn = 1 AND f.monto_adicional > 0 AND co.gb_usados <= p.gb_incluidos;

        RETURN v_dup + v_adic;
    END fn_monto_a_devolver;

    PROCEDURE sp_carga_facturas IS
        v_existe NUMBER;
        v_motivo VARCHAR2(200);
    BEGIN
        FOR r IN (SELECT * FROM stg_facturas) LOOP
            v_motivo := NULL;
            SELECT COUNT(*) INTO v_existe FROM clientes WHERE cliente_id = r.cliente_id;
            IF v_existe = 0 THEN
                v_motivo := 'Cliente inexistente';
            ELSIF r.monto_plan < 0 OR r.monto_adicional < 0 OR r.monto_total < 0 THEN
                v_motivo := 'Monto negativo';
            ELSIF ROUND(r.monto_plan + r.monto_adicional, 2) <> ROUND(r.monto_total, 2) THEN
                v_motivo := 'Total no cuadra con plan + adicional';
            END IF;

            IF v_motivo IS NULL THEN
                INSERT INTO facturas VALUES r;
            ELSE
                INSERT INTO log_errores (factura_id, motivo) VALUES (r.factura_id, v_motivo);
            END IF;
        END LOOP;
        DELETE FROM stg_facturas;
        COMMIT;
    EXCEPTION
        WHEN OTHERS THEN
            ROLLBACK;
            RAISE;
    END sp_carga_facturas;

    PROCEDURE sp_reporte_mes (p_periodo IN VARCHAR2) IS
        v_fact NUMBER;
        v_dup  NUMBER;
        v_adic NUMBER;
    BEGIN
        SELECT SUM(monto_total) INTO v_fact FROM facturas WHERE periodo = p_periodo;

        SELECT NVL(SUM(monto_total), 0) INTO v_dup
        FROM  (SELECT monto_total,
                      ROW_NUMBER() OVER (PARTITION BY cliente_id, periodo ORDER BY factura_id) rn
               FROM   facturas WHERE periodo = p_periodo)
        WHERE  rn > 1;

        SELECT NVL(SUM(f.monto_adicional), 0) INTO v_adic
        FROM  (SELECT f.*, ROW_NUMBER() OVER (PARTITION BY cliente_id, periodo ORDER BY factura_id) rn
               FROM facturas f WHERE periodo = p_periodo) f
        JOIN   consumos co ON co.cliente_id = f.cliente_id AND co.periodo = f.periodo
        JOIN   clientes c  ON c.cliente_id  = f.cliente_id
        JOIN   planes   p  ON p.plan_id     = c.plan_id
        WHERE  f.rn = 1 AND f.monto_adicional > 0 AND co.gb_usados <= p.gb_incluidos;

        DBMS_OUTPUT.PUT_LINE('Periodo ' || p_periodo);
        DBMS_OUTPUT.PUT_LINE('  Facturado:          ' || TO_CHAR(v_fact, 'FM999G999G990D00'));
        DBMS_OUTPUT.PUT_LINE('  Duplicados:         ' || TO_CHAR(v_dup,  'FM999G999G990D00'));
        DBMS_OUTPUT.PUT_LINE('  Adicional indebido: ' || TO_CHAR(v_adic, 'FM999G999G990D00'));
    END sp_reporte_mes;

END pkg_facturacion;
/

EXEC pkg_facturacion.sp_reporte_mes('2026-10');
SELECT SUM(pkg_facturacion.fn_monto_a_devolver(cliente_id)) FROM clientes;   -- 5516.40

-- 3.9 Job diario a las 6:00
BEGIN
    DBMS_SCHEDULER.CREATE_JOB(
        job_name        => 'JOB_CARGA_FACTURAS',
        job_type        => 'STORED_PROCEDURE',
        job_action      => 'PKG_FACTURACION.SP_CARGA_FACTURAS',
        start_date      => SYSTIMESTAMP,
        repeat_interval => 'FREQ=DAILY; BYHOUR=6; BYMINUTE=0; BYSECOND=0',
        enabled         => TRUE,
        comments        => 'Carga diaria de facturas desde staging');
END;
/

SELECT job_name, enabled, state, next_run_date FROM user_scheduler_jobs;

EXEC DBMS_SCHEDULER.DISABLE('JOB_CARGA_FACTURAS');
