-- =====================================================================
-- MediSalud Integral - Avance Final - Semana 1 - E1
-- 01_funciones_ingesta.sql : ingesta FULL e INCREMENTAL con marca de agua
--
-- Flujo de cada ejecucion:
--   1) Exportar desde la fuente a CSV (fuentes/oracle/03-04, fuentes/mongodb/04).
--      Las incrementales filtran en la fuente con la marca de agua de
--      control_ingesta, asi que si no hay cambios el CSV llega vacio.
--   2) Importar el CSV en la tabla aterrizaje.* con el asistente de DBeaver.
--   3) SELECT * FROM ingesta.cargar_xxx();   (este archivo)
--      - FULL        : reemplaza todo el contenido de la tabla de ingesta.
--      - INCREMENTAL : solo toma lo que supera la marca de agua y escribe
--                      con ON CONFLICT sobre la clave primaria (historias:
--                      UPSERT ; telemedicina: DO NOTHING).
--                      Doble barrera: repetirla nunca duplica filas.
--   4) Se registra la ejecucion en bitacora_ingesta, se actualiza
--      control_ingesta y se vacia la tabla de aterrizaje.
-- Cada funcion corre en una sola transaccion: si algo falla, no queda nada a medias.
-- =====================================================================

-- ---------------------------------------------------------------------
-- FULL: Oracle Pacientes
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION ingesta.cargar_pacientes_full()
RETURNS SETOF ingesta.bitacora_ingesta
LANGUAGE plpgsql AS $$
DECLARE
    v_fuente  CONSTANT TEXT := 'oracle.pacientes';
    v_leidas  INTEGER;
    v_ins     INTEGER;
    v_id      BIGINT;
BEGIN
    SELECT count(*) INTO v_leidas FROM aterrizaje.oracle_pacientes;
    IF v_leidas = 0 THEN
        RAISE EXCEPTION 'aterrizaje.oracle_pacientes esta vacia: importe primero el CSV (una carga FULL vacia borraria la tabla).';
    END IF;

    INSERT INTO ingesta.bitacora_ingesta (fuente, tipo_carga, filas_leidas, filas_insertadas, filas_destino)
    VALUES (v_fuente, 'FULL', v_leidas, 0, 0) RETURNING id_ejecucion INTO v_id;

    DELETE FROM ingesta.pacientes;
    INSERT INTO ingesta.pacientes (id_paciente, nombre_paciente, fecha_nacimiento, grupo_sanguineo, cantidad_contactos, _id_ejecucion)
    SELECT DISTINCT ON (id_paciente)
           id_paciente, nombre_paciente, fecha_nacimiento, grupo_sanguineo, cantidad_contactos, v_id
    FROM aterrizaje.oracle_pacientes
    ORDER BY id_paciente;
    GET DIAGNOSTICS v_ins = ROW_COUNT;

    UPDATE ingesta.bitacora_ingesta
       SET filas_insertadas = v_ins,
           filas_destino    = (SELECT count(*) FROM ingesta.pacientes)
     WHERE id_ejecucion = v_id;
    UPDATE ingesta.control_ingesta
       SET filas_ultima = v_ins, ultima_ejecucion = now()
     WHERE fuente = v_fuente;
    TRUNCATE aterrizaje.oracle_pacientes;

    RETURN QUERY SELECT * FROM ingesta.bitacora_ingesta WHERE id_ejecucion = v_id;
END;
$$;

-- ---------------------------------------------------------------------
-- FULL: MongoDB resultados_laboratorio
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION ingesta.cargar_laboratorio_full()
RETURNS SETOF ingesta.bitacora_ingesta
LANGUAGE plpgsql AS $$
DECLARE
    v_fuente  CONSTANT TEXT := 'mongo.resultados_laboratorio';
    v_leidas  INTEGER;
    v_ins     INTEGER;
    v_id      BIGINT;
BEGIN
    SELECT count(*) INTO v_leidas FROM aterrizaje.mongo_resultados_laboratorio;
    IF v_leidas = 0 THEN
        RAISE EXCEPTION 'aterrizaje.mongo_resultados_laboratorio esta vacia: importe primero el CSV.';
    END IF;

    INSERT INTO ingesta.bitacora_ingesta (fuente, tipo_carga, filas_leidas, filas_insertadas, filas_destino)
    VALUES (v_fuente, 'FULL', v_leidas, 0, 0) RETURNING id_ejecucion INTO v_id;

    DELETE FROM ingesta.resultados_laboratorio;
    INSERT INTO ingesta.resultados_laboratorio (_id, id_paciente, id_historia, categoria, nombre, fecha, _id_ejecucion)
    SELECT DISTINCT ON (_id) _id, id_paciente, id_historia, categoria, nombre, fecha, v_id
    FROM aterrizaje.mongo_resultados_laboratorio
    ORDER BY _id;
    GET DIAGNOSTICS v_ins = ROW_COUNT;

    UPDATE ingesta.bitacora_ingesta
       SET filas_insertadas = v_ins,
           filas_destino    = (SELECT count(*) FROM ingesta.resultados_laboratorio)
     WHERE id_ejecucion = v_id;
    UPDATE ingesta.control_ingesta
       SET filas_ultima = v_ins, ultima_ejecucion = now()
     WHERE fuente = v_fuente;
    TRUNCATE aterrizaje.mongo_resultados_laboratorio;

    RETURN QUERY SELECT * FROM ingesta.bitacora_ingesta WHERE id_ejecucion = v_id;
END;
$$;

-- ---------------------------------------------------------------------
-- INCREMENTAL: Oracle Tabla_historias_clinicas   (marca de agua: ORA_ROWSCN)
-- Las consultas cambian despues de creadas (reprogramar, cerrar_consulta),
-- por eso es UPSERT: fila nueva -> INSERT ; fila con SCN mayor Y contenido
-- distinto -> UPDATE. Una fila que vuelve a llegar sin cambios no se toca.
-- ORA_ROWSCN es por bloque: al modificar una fila, las demas del mismo bloque
-- tambien reciben un SCN nuevo y se vuelven a exportar. Comparar el contenido
-- evita contarlas como actualizadas (solo cuenta la que cambio de verdad).
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION ingesta.cargar_historias_incremental()
RETURNS SETOF ingesta.bitacora_ingesta
LANGUAGE plpgsql AS $$
DECLARE
    v_fuente  CONSTANT TEXT := 'oracle.tabla_historias_clinicas';
    v_marca   NUMERIC;
    v_nueva   NUMERIC;
    v_leidas  INTEGER;
    v_ins     INTEGER;
    v_upd     INTEGER;
    v_id      BIGINT;
BEGIN
    SELECT marca_agua::NUMERIC INTO v_marca
      FROM ingesta.control_ingesta WHERE fuente = v_fuente FOR UPDATE;
    SELECT count(*) INTO v_leidas FROM aterrizaje.oracle_historias_clinicas;

    INSERT INTO ingesta.bitacora_ingesta (fuente, tipo_carga, marca_anterior, filas_leidas, filas_insertadas, filas_destino)
    VALUES (v_fuente, 'INCREMENTAL', v_marca::TEXT, v_leidas, 0, 0) RETURNING id_ejecucion INTO v_id;

    WITH upsert AS (
        INSERT INTO ingesta.historias_clinicas AS d
               (id_historia, id_paciente, fecha_historia, hora_fin, medico, motivo_consulta,
                cantidad_diagnosticos, diagnosticos, ora_rowscn, _id_ejecucion)
        SELECT DISTINCT ON (id_historia)
               id_historia, id_paciente, fecha_historia, hora_fin, medico, motivo_consulta,
               cantidad_diagnosticos, diagnosticos, ora_rowscn, v_id
          FROM aterrizaje.oracle_historias_clinicas
         WHERE ora_rowscn::NUMERIC > v_marca
         ORDER BY id_historia, ora_rowscn::NUMERIC DESC
        ON CONFLICT (id_historia) DO UPDATE
           SET id_paciente = EXCLUDED.id_paciente,
               fecha_historia = EXCLUDED.fecha_historia,
               hora_fin = EXCLUDED.hora_fin,
               medico = EXCLUDED.medico,
               motivo_consulta = EXCLUDED.motivo_consulta,
               cantidad_diagnosticos = EXCLUDED.cantidad_diagnosticos,
               diagnosticos = EXCLUDED.diagnosticos,
               ora_rowscn = EXCLUDED.ora_rowscn,
               _id_ejecucion = EXCLUDED._id_ejecucion,
               _fecha_ingesta = now()
         WHERE d.ora_rowscn::NUMERIC < EXCLUDED.ora_rowscn::NUMERIC
           AND (d.id_paciente, d.fecha_historia, d.hora_fin, d.medico, d.motivo_consulta,
                d.cantidad_diagnosticos, d.diagnosticos)
               IS DISTINCT FROM
               (EXCLUDED.id_paciente, EXCLUDED.fecha_historia, EXCLUDED.hora_fin, EXCLUDED.medico,
                EXCLUDED.motivo_consulta, EXCLUDED.cantidad_diagnosticos, EXCLUDED.diagnosticos)
        RETURNING (xmax = 0) AS es_nueva
    )
    SELECT count(*) FILTER (WHERE es_nueva), count(*) FILTER (WHERE NOT es_nueva)
      INTO v_ins, v_upd
      FROM upsert;

    SELECT coalesce(max(ora_rowscn::NUMERIC), v_marca) INTO v_nueva FROM ingesta.historias_clinicas;

    UPDATE ingesta.bitacora_ingesta
       SET marca_nueva        = v_nueva::TEXT,
           filas_insertadas   = v_ins,
           filas_actualizadas = v_upd,
           filas_destino      = (SELECT count(*) FROM ingesta.historias_clinicas)
     WHERE id_ejecucion = v_id;
    UPDATE ingesta.control_ingesta
       SET marca_agua = v_nueva::TEXT, filas_ultima = v_ins + v_upd, ultima_ejecucion = now()
     WHERE fuente = v_fuente;
    TRUNCATE aterrizaje.oracle_historias_clinicas;

    RETURN QUERY SELECT * FROM ingesta.bitacora_ingesta WHERE id_ejecucion = v_id;
END;
$$;

-- ---------------------------------------------------------------------
-- INCREMENTAL: MongoDB historiales_telemedicina   (marca de agua: fecha_registro)
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION ingesta.cargar_telemedicina_incremental()
RETURNS SETOF ingesta.bitacora_ingesta
LANGUAGE plpgsql AS $$
DECLARE
    v_fuente  CONSTANT TEXT := 'mongo.historiales_telemedicina';
    v_marca   TIMESTAMPTZ;
    v_nueva   TIMESTAMPTZ;
    v_leidas  INTEGER;
    v_ins     INTEGER;
    v_id      BIGINT;
BEGIN
    SELECT marca_agua::TIMESTAMPTZ INTO v_marca
      FROM ingesta.control_ingesta WHERE fuente = v_fuente FOR UPDATE;
    SELECT count(*) INTO v_leidas FROM aterrizaje.mongo_historiales_telemedicina;

    INSERT INTO ingesta.bitacora_ingesta (fuente, tipo_carga, marca_anterior, filas_leidas, filas_insertadas, filas_destino)
    VALUES (v_fuente, 'INCREMENTAL', ingesta.iso_utc(v_marca), v_leidas, 0, 0) RETURNING id_ejecucion INTO v_id;

    INSERT INTO ingesta.historiales_telemedicina
           (_id, id_consulta, id_paciente, modalidad, especialidad, clinica, costo_bs, fecha_registro, _id_ejecucion)
    SELECT _id, id_consulta, id_paciente, modalidad, especialidad, clinica, costo_bs, fecha_registro, v_id
      FROM aterrizaje.mongo_historiales_telemedicina
     WHERE fecha_registro::TIMESTAMPTZ > v_marca
    ON CONFLICT (_id) DO NOTHING;
    GET DIAGNOSTICS v_ins = ROW_COUNT;

    SELECT coalesce(max(fecha_registro::TIMESTAMPTZ), v_marca) INTO v_nueva FROM ingesta.historiales_telemedicina;

    UPDATE ingesta.bitacora_ingesta
       SET marca_nueva      = ingesta.iso_utc(v_nueva),
           filas_insertadas = v_ins,
           filas_destino    = (SELECT count(*) FROM ingesta.historiales_telemedicina)
     WHERE id_ejecucion = v_id;
    UPDATE ingesta.control_ingesta
       SET marca_agua = ingesta.iso_utc(v_nueva), filas_ultima = v_ins, ultima_ejecucion = now()
     WHERE fuente = v_fuente;
    TRUNCATE aterrizaje.mongo_historiales_telemedicina;

    RETURN QUERY SELECT * FROM ingesta.bitacora_ingesta WHERE id_ejecucion = v_id;
END;
$$;

-- Formato de la marca de agua tal como la necesita el filtro de mongoexport
CREATE OR REPLACE FUNCTION ingesta.iso_utc(p TIMESTAMPTZ) RETURNS TEXT
LANGUAGE sql IMMUTABLE AS $$
    SELECT to_char(p AT TIME ZONE 'UTC', 'YYYY-MM-DD"T"HH24:MI:SS.MS"Z"')
$$;
