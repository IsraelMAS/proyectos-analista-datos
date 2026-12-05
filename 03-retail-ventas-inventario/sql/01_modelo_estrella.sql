-- =====================================================================
-- Minimarkets - modelo estrella (SQL Server / SQLite)
--   dim_producto, dim_tienda, dim_fecha  ->  fact_ventas, fact_inventario
-- =====================================================================
CREATE TABLE dim_producto (
    producto_key    INT PRIMARY KEY,
    producto_id     VARCHAR(10) NOT NULL UNIQUE,   -- codigo del POS
    producto        VARCHAR(60) NOT NULL,
    categoria       VARCHAR(30) NOT NULL,
    precio_lista    DECIMAL(10,2) NOT NULL,
    costo_unitario  DECIMAL(10,2) NOT NULL
);

CREATE TABLE dim_tienda (
    tienda_id  INT PRIMARY KEY,
    tienda     VARCHAR(40) NOT NULL,
    zona       VARCHAR(30) NOT NULL
);

CREATE TABLE dim_fecha (
    fecha_key         INT PRIMARY KEY,           -- AAAAMMDD
    fecha             VARCHAR(10) NOT NULL,
    anio              INT, mes INT, nombre_mes VARCHAR(3), anio_mes VARCHAR(7),
    semana            INT, dia_semana INT, es_fin_de_semana INT
);

CREATE TABLE fact_ventas (
    ticket           INT NOT NULL,
    fecha_key        INT NOT NULL REFERENCES dim_fecha(fecha_key),
    tienda_id        INT NOT NULL REFERENCES dim_tienda(tienda_id),
    producto_key     INT NOT NULL REFERENCES dim_producto(producto_key),
    tipo             VARCHAR(12) NOT NULL,       -- Venta / Devolucion
    cantidad         INT NOT NULL,
    precio_unitario  DECIMAL(10,2) NOT NULL,
    importe          DECIMAL(12,2) NOT NULL,
    costo            DECIMAL(12,2) NOT NULL,
    margen           DECIMAL(12,2) NOT NULL
);

CREATE TABLE fact_inventario (                    -- foto del stock cada lunes antes de reponer
    fecha_key     INT NOT NULL REFERENCES dim_fecha(fecha_key),
    tienda_id     INT NOT NULL REFERENCES dim_tienda(tienda_id),
    producto_key  INT NOT NULL REFERENCES dim_producto(producto_key),
    stock         INT NOT NULL,
    PRIMARY KEY (fecha_key, tienda_id, producto_key)
);

CREATE INDEX ix_fv_fecha    ON fact_ventas(fecha_key);
CREATE INDEX ix_fv_producto ON fact_ventas(producto_key);
