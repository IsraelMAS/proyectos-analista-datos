-- =====================================================================
-- Operador movil postpago - modelo relacional (SQL Server / SQLite)
-- =====================================================================
CREATE TABLE planes (
    plan_id              INT PRIMARY KEY,
    plan                 VARCHAR(40) NOT NULL,
    precio_mensual       DECIMAL(10,2) NOT NULL,
    gb_incluidos         INT NOT NULL,
    precio_gb_adicional  DECIMAL(10,2) NOT NULL
);

CREATE TABLE clientes (
    cliente_id  INT PRIMARY KEY,
    region      VARCHAR(30) NOT NULL,
    segmento    VARCHAR(20) NOT NULL,
    plan_id     INT NOT NULL REFERENCES planes(plan_id),
    fecha_alta  VARCHAR(10) NOT NULL
);

CREATE TABLE consumos (
    cliente_id  INT NOT NULL REFERENCES clientes(cliente_id),
    periodo     VARCHAR(7) NOT NULL,              -- 'YYYY-MM'
    gb_usados   DECIMAL(10,2) NOT NULL,
    minutos     INT NOT NULL,
    PRIMARY KEY (cliente_id, periodo)
);

-- Sin UNIQUE(cliente_id, periodo) a proposito: el analisis detecta duplicados
CREATE TABLE facturas (
    factura_id       VARCHAR(10) PRIMARY KEY,
    cliente_id       INT NOT NULL REFERENCES clientes(cliente_id),
    periodo          VARCHAR(7) NOT NULL,
    monto_plan       DECIMAL(10,2) NOT NULL,
    monto_adicional  DECIMAL(10,2) NOT NULL,
    monto_total      DECIMAL(10,2) NOT NULL
);

CREATE TABLE reclamos (
    reclamo_id       VARCHAR(10) PRIMARY KEY,
    cliente_id       INT NOT NULL REFERENCES clientes(cliente_id),
    fecha_reclamo    VARCHAR(10) NOT NULL,
    tipo             VARCHAR(30) NOT NULL,
    dias_resolucion  INT NOT NULL,
    fundado          INT NOT NULL                 -- 1 = se le dio la razon al cliente
);

CREATE TABLE portabilidades (
    cliente_id          INT PRIMARY KEY REFERENCES clientes(cliente_id),
    fecha_portabilidad  VARCHAR(10) NOT NULL,
    operador_destino    VARCHAR(30) NOT NULL
);

CREATE INDEX ix_fact_cliente_periodo ON facturas(cliente_id, periodo);
CREATE INDEX ix_rec_cliente ON reclamos(cliente_id);
