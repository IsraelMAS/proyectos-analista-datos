-- =============================================================
-- Caso: Bodegas Lima Norte  |  Oracle 19c / 21c XE / Live SQL
-- Ejecutar en SQL Developer como script (F5)
-- =============================================================
BEGIN
  FOR t IN (SELECT table_name FROM user_tables WHERE table_name IN
    ('DETALLE_VENTA','VENTAS','EMPLEADOS','CLIENTES','PRODUCTOS','TIENDAS',
     'PRECIOS_NUEVOS','PRODUCTOS_LOG','VENTAS_LOG')) LOOP
    EXECUTE IMMEDIATE 'DROP TABLE ' || t.table_name || ' CASCADE CONSTRAINTS';
  END LOOP;
END;
/

CREATE TABLE tiendas (
  tienda_id      NUMBER(3)     PRIMARY KEY,
  nombre         VARCHAR2(60)  NOT NULL,
  distrito       VARCHAR2(40)  NOT NULL,
  fecha_apertura DATE          NOT NULL
);

CREATE TABLE productos (
  producto_id NUMBER(5)     PRIMARY KEY,
  nombre      VARCHAR2(60)  NOT NULL,
  categoria   VARCHAR2(30)  NOT NULL,
  precio_unit NUMBER(8,2)   NOT NULL,   -- precio de venta CON IGV
  costo_unit  NUMBER(8,2)   NOT NULL    -- costo SIN IGV
);

CREATE TABLE clientes (
  cliente_id     NUMBER(6)     PRIMARY KEY,
  nombre         VARCHAR2(80)  NOT NULL,
  tipo_cliente   VARCHAR2(10)  CHECK (tipo_cliente IN ('PERSONA','EMPRESA')),
  ruc            VARCHAR2(11),
  distrito       VARCHAR2(40),
  fecha_registro DATE
);

CREATE TABLE empleados (
  empleado_id     NUMBER(5)    PRIMARY KEY,
  nombre          VARCHAR2(80) NOT NULL,
  cargo           VARCHAR2(40) NOT NULL,
  tienda_id       NUMBER(3)    REFERENCES tiendas,
  jefe_id         NUMBER(5)    REFERENCES empleados,
  sueldo          NUMBER(9,2)  NOT NULL,
  fecha_ingreso   DATE         NOT NULL,
  sistema_pension VARCHAR2(3)  CHECK (sistema_pension IN ('ONP','AFP'))
);

-- Sin UNIQUE(serie, numero) a propósito: hay comprobantes duplicados para detectar
CREATE TABLE ventas (
  venta_id    NUMBER(8)    PRIMARY KEY,
  serie       VARCHAR2(4)  NOT NULL,     -- F001 factura, B001 boleta
  numero      NUMBER(8)    NOT NULL,
  fecha       DATE         NOT NULL,
  tienda_id   NUMBER(3)    NOT NULL REFERENCES tiendas,
  cliente_id  NUMBER(6)    REFERENCES clientes,   -- NULL = cliente varios
  empleado_id NUMBER(5)    NOT NULL REFERENCES empleados,
  medio_pago  VARCHAR2(10) NOT NULL,
  estado      VARCHAR2(8)  DEFAULT 'EMITIDA' CHECK (estado IN ('EMITIDA','ANULADA'))
);

CREATE TABLE detalle_venta (
  venta_id    NUMBER(8)   REFERENCES ventas,
  item        NUMBER(3),
  producto_id NUMBER(5)   NOT NULL REFERENCES productos,
  cantidad    NUMBER(5)   NOT NULL,
  precio_unit NUMBER(8,2) NOT NULL,      -- precio CON IGV al momento de la venta
  CONSTRAINT pk_detalle PRIMARY KEY (venta_id, item)
);

-- Tablas de apoyo para ejercicios de Oracle / PL-SQL
CREATE TABLE precios_nuevos (
  producto_id NUMBER(5) PRIMARY KEY,
  nombre      VARCHAR2(60),
  categoria   VARCHAR2(30),
  precio_unit NUMBER(8,2) NOT NULL,
  costo_unit  NUMBER(8,2)
);

CREATE TABLE productos_log (
  log_id        NUMBER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  producto_id   NUMBER(5),
  precio_antes  NUMBER(8,2),
  precio_ahora  NUMBER(8,2),
  usuario       VARCHAR2(60),
  fecha_cambio  DATE
);

CREATE TABLE ventas_log (
  log_id    NUMBER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  venta_id  NUMBER(8),
  accion    VARCHAR2(20),
  detalle   VARCHAR2(200),
  fecha     DATE DEFAULT SYSDATE
);
