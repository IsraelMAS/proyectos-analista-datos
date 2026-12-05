-- =====================================================================
-- Mesa de ayuda de aplicaciones - modelo de datos
-- Compatible con SQL Server y SQLite (tipos genericos).
-- =====================================================================

CREATE TABLE sla (
    prioridad       VARCHAR(20) PRIMARY KEY,
    horas_objetivo  INT NOT NULL
);

CREATE TABLE analistas (
    analista_id  INT PRIMARY KEY,
    analista     VARCHAR(60) NOT NULL,
    nivel        VARCHAR(5)  NOT NULL          -- N1, N2, N3
);

CREATE TABLE tickets (
    ticket_id         VARCHAR(12) PRIMARY KEY,
    fecha_apertura    VARCHAR(16) NOT NULL,     -- 'YYYY-MM-DD HH:MM'
    fecha_cierre      VARCHAR(16),              -- NULL si sigue abierto
    aplicacion        VARCHAR(40) NOT NULL,
    categoria         VARCHAR(40) NOT NULL,
    prioridad         VARCHAR(20) NOT NULL REFERENCES sla(prioridad),
    canal             VARCHAR(20) NOT NULL,
    nivel_atencion    VARCHAR(5)  NOT NULL,
    analista_id       INT NOT NULL REFERENCES analistas(analista_id),
    estado            VARCHAR(30) NOT NULL,
    reabierto         INT NOT NULL,             -- 1 = el usuario lo reabrio
    satisfaccion      DECIMAL(3,1),             -- encuesta 1 a 5
    -- Columnas derivadas (las calcula python/cargar_bd.py)
    fecha             VARCHAR(10),              -- 'YYYY-MM-DD'
    mes               VARCHAR(7),               -- 'YYYY-MM'
    dia_semana        VARCHAR(10),
    horas_resolucion  DECIMAL(10,2),            -- NULL si sigue abierto
    horas_abierto     DECIMAL(10,2)             -- antiguedad al corte (30/11/2026)
);

CREATE INDEX ix_tickets_prioridad ON tickets(prioridad);
CREATE INDEX ix_tickets_mes       ON tickets(mes);
CREATE INDEX ix_tickets_analista  ON tickets(analista_id);
