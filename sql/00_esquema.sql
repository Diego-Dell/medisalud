-- =====================================================================
-- MediSalud Integral - Avance Final - Semana 1
-- 00_esquema.sql : zonas del flujo en Amazon RDS para PostgreSQL
-- Ejecutar con el usuario administrador de la instancia (DBeaver, Alt+X).
-- Es re-ejecutable: borra y vuelve a crear todo el flujo.
--
--   aterrizaje : copia exacta del CSV importado con DBeaver (todo TEXT).
--                Se vacia sola despues de cada ingesta.
--   ingesta    : datos sin transformar + clave que evita duplicados
--                + control_ingesta (marca de agua) + bitacora_ingesta.
--   limpieza   : tablas limpias, tablas de rechazados (1 motivo por fila),
--                catalogo de clinicas y tabla de etapa.
--   curada     : CONSULTAS_CURADA (destino) y errores_carga.
-- =====================================================================

DROP SCHEMA IF EXISTS curada     CASCADE;
DROP SCHEMA IF EXISTS limpieza   CASCADE;
DROP SCHEMA IF EXISTS ingesta    CASCADE;
DROP SCHEMA IF EXISTS aterrizaje CASCADE;

CREATE SCHEMA aterrizaje;
CREATE SCHEMA ingesta;
CREATE SCHEMA limpieza;
CREATE SCHEMA curada;

-- ---------------------------------------------------------------------
-- ZONA DE ATERRIZAJE (destino del asistente de importacion CSV de DBeaver)
-- Las columnas siguen el orden de las consultas de exportacion.
-- ---------------------------------------------------------------------
CREATE TABLE aterrizaje.oracle_pacientes (
    id_paciente         TEXT,
    nombre_paciente     TEXT,
    fecha_nacimiento    TEXT,
    grupo_sanguineo     TEXT,
    cantidad_contactos  TEXT
);

CREATE TABLE aterrizaje.oracle_historias_clinicas (
    id_historia            TEXT,
    id_paciente            TEXT,
    fecha_historia         TEXT,
    hora_fin               TEXT,
    medico                 TEXT,
    motivo_consulta        TEXT,
    cantidad_diagnosticos  TEXT,
    diagnosticos           TEXT,
    ora_rowscn             TEXT
);

CREATE TABLE aterrizaje.mongo_historiales_telemedicina (
    _id             TEXT,
    id_consulta     TEXT,
    id_paciente     TEXT,
    modalidad       TEXT,
    especialidad    TEXT,
    clinica         TEXT,
    costo_bs        TEXT,
    fecha_registro  TEXT
);

CREATE TABLE aterrizaje.mongo_resultados_laboratorio (
    _id          TEXT,
    id_paciente  TEXT,
    id_historia  TEXT,
    categoria    TEXT,
    nombre       TEXT,
    fecha        TEXT
);

-- ---------------------------------------------------------------------
-- ZONA DE INGESTA (sin transformar; la clave primaria impide duplicar)
-- ---------------------------------------------------------------------
CREATE TABLE ingesta.control_ingesta (
    fuente            TEXT PRIMARY KEY,
    tipo_carga        TEXT NOT NULL CHECK (tipo_carga IN ('FULL', 'INCREMENTAL')),
    columna_marca     TEXT,          -- columna de la fuente usada como marca de agua
    marca_agua        TEXT,          -- ultimo valor cargado (NULL en cargas FULL)
    filas_ultima      INTEGER NOT NULL DEFAULT 0,
    ultima_ejecucion  TIMESTAMPTZ
);

INSERT INTO ingesta.control_ingesta (fuente, tipo_carga, columna_marca, marca_agua) VALUES
    ('oracle.pacientes',                'FULL',        NULL,             NULL),
    ('oracle.tabla_historias_clinicas', 'INCREMENTAL', 'ORA_ROWSCN',     '0'),
    ('mongo.historiales_telemedicina',  'INCREMENTAL', 'fecha_registro', '1900-01-01T00:00:00Z'),
    ('mongo.resultados_laboratorio',    'FULL',        NULL,             NULL);

-- Una fila por cada ejecucion: es la evidencia de "lee 0 filas / inserta 0 filas"
CREATE TABLE ingesta.bitacora_ingesta (
    id_ejecucion      BIGSERIAL PRIMARY KEY,
    fuente            TEXT NOT NULL REFERENCES ingesta.control_ingesta (fuente),
    tipo_carga        TEXT NOT NULL,
    marca_anterior    TEXT,
    marca_nueva       TEXT,
    filas_leidas      INTEGER NOT NULL,   -- filas que llegaron en el CSV
    filas_insertadas  INTEGER NOT NULL,   -- filas nuevas en la tabla de ingesta
    filas_actualizadas INTEGER NOT NULL DEFAULT 0,  -- filas existentes que cambiaron en la fuente
    filas_destino     INTEGER NOT NULL,   -- total en la tabla de ingesta al terminar
    fecha_ejecucion   TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE ingesta.pacientes (
    id_paciente         TEXT PRIMARY KEY,
    nombre_paciente     TEXT,
    fecha_nacimiento    TEXT,
    grupo_sanguineo     TEXT,
    cantidad_contactos  TEXT,
    _id_ejecucion       BIGINT,
    _fecha_ingesta      TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE ingesta.historias_clinicas (
    id_historia            TEXT PRIMARY KEY,
    id_paciente            TEXT,
    fecha_historia         TEXT,
    hora_fin               TEXT,
    medico                 TEXT,
    motivo_consulta        TEXT,
    cantidad_diagnosticos  TEXT,
    diagnosticos           TEXT,
    ora_rowscn             TEXT,
    _id_ejecucion          BIGINT,
    _fecha_ingesta         TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE ingesta.historiales_telemedicina (
    _id             TEXT PRIMARY KEY,
    id_consulta     TEXT,
    id_paciente     TEXT,
    modalidad       TEXT,
    especialidad    TEXT,
    clinica         TEXT,
    costo_bs        TEXT,
    fecha_registro  TEXT,
    _id_ejecucion   BIGINT,
    _fecha_ingesta  TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE ingesta.resultados_laboratorio (
    _id             TEXT PRIMARY KEY,
    id_paciente     TEXT,
    id_historia     TEXT,
    categoria       TEXT,
    nombre          TEXT,
    fecha           TEXT,
    _id_ejecucion   BIGINT,
    _fecha_ingesta  TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- ---------------------------------------------------------------------
-- ZONA DE LIMPIEZA Y TRANSFORMACION
-- ---------------------------------------------------------------------

-- Catalogo de las 4 clinicas de la red y sus formas de escritura conocidas
CREATE TABLE limpieza.clinicas (
    id_clinica  SMALLINT PRIMARY KEY,
    nombre      TEXT NOT NULL UNIQUE,
    ciudad      TEXT NOT NULL
);
INSERT INTO limpieza.clinicas VALUES
    (1, 'Cochabamba Centro', 'Cochabamba'),
    (2, 'Cochabamba Norte',  'Cochabamba'),
    (3, 'Sucre Centro',      'Sucre'),
    (4, 'Sucre Recoleta',    'Sucre');

CREATE TABLE limpieza.clinicas_alias (
    alias       TEXT PRIMARY KEY,           -- en minusculas y sin espacios extra
    id_clinica  SMALLINT NOT NULL REFERENCES limpieza.clinicas
);
INSERT INTO limpieza.clinicas_alias VALUES
    ('cochabamba centro', 1), ('cbba centro', 1), ('cbba. centro', 1),
    ('cochabamba norte', 2),  ('cbba norte', 2),  ('cbba. norte', 2),
    ('sucre centro', 3),      ('scr centro', 3),
    ('sucre recoleta', 4),    ('recoleta', 4);

CREATE TABLE limpieza.pacientes_limpia (
    id_paciente         INTEGER PRIMARY KEY,
    nombre_paciente     VARCHAR(100) NOT NULL,
    fecha_nacimiento    DATE NOT NULL,
    grupo_sanguineo     VARCHAR(3) NOT NULL,
    cantidad_contactos  INTEGER
);
CREATE TABLE limpieza.pacientes_rechazados (
    id_paciente  TEXT,
    motivo       TEXT NOT NULL,
    fila_origen  JSONB NOT NULL
);

CREATE TABLE limpieza.historias_limpia (
    id_historia      INTEGER PRIMARY KEY,
    id_paciente      INTEGER NOT NULL,
    inicio           TIMESTAMP NOT NULL,     -- Fecha_historia (fecha y hora)
    fin              TIMESTAMP NOT NULL,     -- Hora_fin
    duracion_min     INTEGER NOT NULL,       -- (Hora_fin - Fecha_historia) en minutos
    medico           VARCHAR(100) NOT NULL,
    motivo_consulta  VARCHAR(300),
    diagnosticos     TEXT
);
CREATE TABLE limpieza.historias_rechazadas (
    id_historia  TEXT,
    motivo       TEXT NOT NULL,
    fila_origen  JSONB NOT NULL
);

CREATE TABLE limpieza.telemedicina_limpia (
    _id             TEXT PRIMARY KEY,
    id_consulta     INTEGER NOT NULL UNIQUE,
    modalidad       VARCHAR(15) NOT NULL,
    especialidad    VARCHAR(60) NOT NULL,
    id_clinica      SMALLINT NOT NULL REFERENCES limpieza.clinicas,
    costo_bs        NUMERIC(10,2) NOT NULL,
    fecha_registro  TIMESTAMPTZ NOT NULL
);
CREATE TABLE limpieza.telemedicina_rechazados (
    _id          TEXT,
    id_consulta  TEXT,
    motivo       TEXT NOT NULL,
    fila_origen  JSONB NOT NULL
);

CREATE TABLE limpieza.laboratorio_limpia (
    _id          TEXT PRIMARY KEY,
    id_historia  INTEGER NOT NULL,
    categoria    VARCHAR(40) NOT NULL,
    nombre       VARCHAR(120) NOT NULL,
    fecha        DATE
);
CREATE TABLE limpieza.laboratorio_rechazados (
    _id          TEXT,
    motivo       TEXT NOT NULL,
    fila_origen  JSONB NOT NULL
);

-- Tabla de etapa: una fila por consulta con todas las columnas ya integradas
CREATE TABLE limpieza.etapa_consultas (
    id_consulta        INTEGER PRIMARY KEY,
    fecha              DATE,
    hora_inicio        TIME,
    id_paciente        INTEGER,
    paciente           VARCHAR(100),
    medico             VARCHAR(100),
    especialidad       VARCHAR(60),
    clinica            VARCHAR(40),
    ciudad             VARCHAR(20),
    modalidad          VARCHAR(15),
    costo_bs           NUMERIC(10,2),
    duracion_min       INTEGER,
    estudios_lab       INTEGER
);

-- Rechazos a nivel de consulta (reconciliacion: historias = curadas + rechazadas)
CREATE TABLE limpieza.consultas_rechazadas (
    id_consulta  TEXT,
    motivo       TEXT NOT NULL,
    detalle      TEXT
);

-- ---------------------------------------------------------------------
-- DESTINO
-- ---------------------------------------------------------------------
CREATE TABLE curada.consultas_curada (
    id_consulta    INTEGER       PRIMARY KEY,           -- = Oracle Id_historia
    fecha          DATE          NOT NULL,              -- Oracle Fecha_historia
    hora_inicio    TIME          NOT NULL,              -- Oracle Fecha_historia
    id_paciente    INTEGER       NOT NULL,              -- Oracle DEREF(Ref_paciente)
    paciente       VARCHAR(100)  NOT NULL,              -- Oracle Pacientes
    medico         VARCHAR(100)  NOT NULL,              -- Oracle Medico (Avance 2)
    especialidad   VARCHAR(60)   NOT NULL,              -- MongoDB
    clinica        VARCHAR(40)   NOT NULL,              -- MongoDB + catalogo
    ciudad         VARCHAR(20)   NOT NULL,              -- catalogo
    modalidad      VARCHAR(15)   NOT NULL,              -- MongoDB
    costo_bs       NUMERIC(10,2) NOT NULL CHECK (costo_bs > 0),       -- MongoDB
    duracion_min   INTEGER       NOT NULL CHECK (duracion_min BETWEEN 5 AND 240),  -- Oracle Hora_fin - Fecha_historia
    estudios_lab   INTEGER       NOT NULL DEFAULT 0,    -- MongoDB resultados_laboratorio
    fecha_carga    TIMESTAMPTZ   NOT NULL DEFAULT now()
);

-- Filas que no se pudieron cargar (lo escribe el rol de carga en la Semana 2)
CREATE TABLE curada.errores_carga (
    id_error     BIGSERIAL PRIMARY KEY,
    id_consulta  TEXT,
    error        TEXT NOT NULL,
    fila         JSONB,
    fecha        TIMESTAMPTZ NOT NULL DEFAULT now()
);
