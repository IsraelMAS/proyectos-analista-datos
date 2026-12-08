-- =====================================================================
-- Practica Oracle - Operador movil postpago (jun-nov 2026, datos simulados)
-- Ejecutar en Oracle Database 23ai Free / XE con SQL Developer o SQLcl
-- =====================================================================
BEGIN
  FOR t IN (SELECT table_name FROM user_tables
            WHERE table_name IN ('PORTABILIDADES','RECLAMOS','FACTURAS','CONSUMOS','CLIENTES','PLANES')) LOOP
    EXECUTE IMMEDIATE 'DROP TABLE ' || t.table_name || ' CASCADE CONSTRAINTS PURGE';
  END LOOP;
END;
/

CREATE TABLE planes (
    plan_id              NUMBER(3)     CONSTRAINT pk_planes PRIMARY KEY,
    plan                 VARCHAR2(40)  NOT NULL,
    precio_mensual       NUMBER(10,2)  NOT NULL,
    gb_incluidos         NUMBER(5)     NOT NULL,
    precio_gb_adicional  NUMBER(10,2)  NOT NULL
);

CREATE TABLE clientes (
    cliente_id  NUMBER(6)     CONSTRAINT pk_clientes PRIMARY KEY,
    region      VARCHAR2(30)  NOT NULL,
    segmento    VARCHAR2(20)  NOT NULL,
    plan_id     NUMBER(3)     NOT NULL CONSTRAINT fk_cli_plan REFERENCES planes(plan_id),
    fecha_alta  DATE          NOT NULL
);

CREATE TABLE consumos (
    cliente_id  NUMBER(6)     NOT NULL CONSTRAINT fk_con_cli REFERENCES clientes(cliente_id),
    periodo     VARCHAR2(7)   NOT NULL,            -- 'YYYY-MM'
    gb_usados   NUMBER(10,2)  NOT NULL,
    minutos     NUMBER(6)     NOT NULL,
    CONSTRAINT pk_consumos PRIMARY KEY (cliente_id, periodo)
);

-- Sin UNIQUE (cliente_id, periodo) a proposito: hay facturas duplicadas que debes encontrar
CREATE TABLE facturas (
    factura_id       VARCHAR2(10)  CONSTRAINT pk_facturas PRIMARY KEY,
    cliente_id       NUMBER(6)     NOT NULL CONSTRAINT fk_fac_cli REFERENCES clientes(cliente_id),
    periodo          VARCHAR2(7)   NOT NULL,
    monto_plan       NUMBER(10,2)  NOT NULL,
    monto_adicional  NUMBER(10,2)  NOT NULL,
    monto_total      NUMBER(10,2)  NOT NULL
);

CREATE TABLE reclamos (
    reclamo_id       VARCHAR2(10)  CONSTRAINT pk_reclamos PRIMARY KEY,
    cliente_id       NUMBER(6)     NOT NULL CONSTRAINT fk_rec_cli REFERENCES clientes(cliente_id),
    fecha_reclamo    DATE          NOT NULL,
    tipo             VARCHAR2(30)  NOT NULL,
    dias_resolucion  NUMBER(4)     NOT NULL,
    fundado          NUMBER(1)     NOT NULL CHECK (fundado IN (0,1))
);

CREATE TABLE portabilidades (
    cliente_id          NUMBER(6)     CONSTRAINT pk_portabilidades PRIMARY KEY
                                      CONSTRAINT fk_por_cli REFERENCES clientes(cliente_id),
    fecha_portabilidad  DATE          NOT NULL,
    operador_destino    VARCHAR2(30)  NOT NULL
);
