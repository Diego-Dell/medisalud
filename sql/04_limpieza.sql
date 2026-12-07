-- =====================================================================
-- MediSalud Integral - Avance Final - Semana 1 - E2
-- 04_limpieza.sql : tablas limpias y de rechazados (UN solo motivo por fila)
-- Reglas documentadas en docs/reglas_limpieza.md.
-- Cada fila de ingesta termina en su tabla limpia O en su tabla de rechazados.
-- El motivo es el PRIMERO que se cumple en el CASE (orden de prioridad).
-- Uso:  SELECT * FROM limpieza.ejecutar_limpieza();
-- =====================================================================

-- ---------------------------------------------------------------------
-- Funciones de conversion segura: devuelven NULL en lugar de fallar
-- ---------------------------------------------------------------------
-- Numero con coma o punto decimal: '150,50' -> 150.50 ; 'abc' -> NULL
CREATE OR REPLACE FUNCTION limpieza.a_numero(p TEXT) RETURNS NUMERIC
LANGUAGE plpgsql IMMUTABLE AS $$
BEGIN
    RETURN replace(trim(p), ',', '.')::NUMERIC;
EXCEPTION WHEN others THEN
    RETURN NULL;
END;
$$;

-- Entero al inicio del texto: '45 min' -> 45 ; '30' -> 30 ; 'sin dato' -> NULL
CREATE OR REPLACE FUNCTION limpieza.a_entero(p TEXT) RETURNS INTEGER
LANGUAGE sql IMMUTABLE AS $$
    SELECT (regexp_match(trim(p), '^(\d+)'))[1]::INTEGER
$$;

-- Fecha ISO o DD/MM/AAAA ; cualquier otra cosa -> NULL
CREATE OR REPLACE FUNCTION limpieza.a_fecha(p TEXT) RETURNS DATE
LANGUAGE plpgsql IMMUTABLE AS $$
BEGIN
    IF p ~ '^\d{2}/\d{2}/\d{4}$' THEN
        RETURN to_date(p, 'DD/MM/YYYY');
    END IF;
    RETURN left(trim(p), 10)::DATE;
EXCEPTION WHEN others THEN
    RETURN NULL;
END;
$$;

-- Fecha y hora 'AAAA-MM-DD HH24:MI:SS' (o solo fecha) ; cualquier otra cosa -> NULL
CREATE OR REPLACE FUNCTION limpieza.a_timestamp(p TEXT) RETURNS TIMESTAMP
LANGUAGE plpgsql IMMUTABLE AS $$
BEGIN
    RETURN trim(p)::TIMESTAMP;
EXCEPTION WHEN others THEN
    RETURN NULL;
END;
$$;

-- Texto de persona: sin espacios extra y con mayuscula inicial
CREATE OR REPLACE FUNCTION limpieza.normalizar_nombre(p TEXT) RETURNS TEXT
LANGUAGE sql IMMUTABLE AS $$
    SELECT nullif(initcap(regexp_replace(trim(p), '\s+', ' ', 'g')), '')
$$;

-- ---------------------------------------------------------------------
-- Proceso completo de limpieza (re-ejecutable: reconstruye todo)
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION limpieza.ejecutar_limpieza()
RETURNS TABLE (tabla TEXT, filas_origen BIGINT, filas_limpias BIGINT, filas_rechazadas BIGINT)
LANGUAGE plpgsql AS $$
BEGIN
    TRUNCATE limpieza.pacientes_limpia, limpieza.pacientes_rechazados,
             limpieza.historias_limpia, limpieza.historias_rechazadas,
             limpieza.telemedicina_limpia, limpieza.telemedicina_rechazados,
             limpieza.laboratorio_limpia, limpieza.laboratorio_rechazados;

    -- =================================================================
    -- PACIENTES (Oracle)
    -- Corrige : espacios extra y mayusculas del nombre; grupo en mayusculas.
    -- Rechaza : ID_INVALIDO > NOMBRE_NULO > FECHA_NACIMIENTO_INVALIDA
    --           > FECHA_NACIMIENTO_FUERA_DE_RANGO > GRUPO_SANGUINEO_INVALIDO
    -- =================================================================
    DROP TABLE IF EXISTS tmp_pac;
    CREATE TEMP TABLE tmp_pac ON COMMIT DROP AS
    SELECT p.*,
           CASE
               WHEN p.id_paciente !~ '^\d+$'                                   THEN 'ID_INVALIDO'
               WHEN limpieza.normalizar_nombre(p.nombre_paciente) IS NULL      THEN 'NOMBRE_NULO'
               WHEN limpieza.a_fecha(p.fecha_nacimiento) IS NULL               THEN 'FECHA_NACIMIENTO_INVALIDA'
               WHEN limpieza.a_fecha(p.fecha_nacimiento) > current_date
                 OR limpieza.a_fecha(p.fecha_nacimiento) < DATE '1900-01-01'   THEN 'FECHA_NACIMIENTO_FUERA_DE_RANGO'
               WHEN upper(trim(p.grupo_sanguineo)) NOT IN ('A+','A-','B+','B-','AB+','AB-','O+','O-')
                 OR p.grupo_sanguineo IS NULL                                  THEN 'GRUPO_SANGUINEO_INVALIDO'
           END AS motivo
    FROM ingesta.pacientes p;

    INSERT INTO limpieza.pacientes_limpia
    SELECT id_paciente::INTEGER,
           limpieza.normalizar_nombre(nombre_paciente),
           limpieza.a_fecha(fecha_nacimiento),
           upper(trim(grupo_sanguineo)),
           limpieza.a_entero(cantidad_contactos)
    FROM tmp_pac WHERE motivo IS NULL;

    INSERT INTO limpieza.pacientes_rechazados
    SELECT id_paciente, motivo,
           to_jsonb(t) - 'motivo' - '_id_ejecucion' - '_fecha_ingesta'
    FROM tmp_pac t WHERE motivo IS NOT NULL;

    -- =================================================================
    -- HISTORIAS CLINICAS (Oracle) = consultas (Avance 1 + Medico/Hora_fin del Avance 2)
    -- Corrige : espacios y mayusculas del medico; espacios del motivo.
    -- Calcula : duracion_min = Hora_fin - Fecha_historia (en minutos).
    -- Rechaza : ID_INVALIDO > PACIENTE_INEXISTENTE (REF colgante) > FECHA_NULA
    --           > FECHA_FORMATO_INVALIDO > CONSULTA_FUTURA (agendada, aun no atendida)
    --           > FECHA_FUERA_DE_RANGO (antes de 2020) > MEDICO_NULO
    --           > DURACION_INVALIDA (sin Hora_fin, fin <= inicio o fuera de 5..240 min)
    --           > PACIENTE_RECHAZADO
    -- =================================================================
    DROP TABLE IF EXISTS tmp_his;
    CREATE TEMP TABLE tmp_his ON COMMIT DROP AS
    SELECT h.*,
           limpieza.a_timestamp(h.fecha_historia) AS inicio_ok,
           limpieza.a_timestamp(h.hora_fin)       AS fin_ok
    FROM ingesta.historias_clinicas h;

    ALTER TABLE tmp_his ADD COLUMN duracion_ok INTEGER, ADD COLUMN motivo TEXT;
    UPDATE tmp_his SET duracion_ok = round(extract(epoch FROM fin_ok - inicio_ok) / 60);
    UPDATE tmp_his h SET motivo =
           CASE
               WHEN h.id_historia !~ '^\d+$'                                       THEN 'ID_INVALIDO'
               WHEN h.id_paciente IS NULL
                 OR NOT EXISTS (SELECT 1 FROM ingesta.pacientes p
                                WHERE p.id_paciente = h.id_paciente)               THEN 'PACIENTE_INEXISTENTE'
               WHEN nullif(trim(h.fecha_historia), '') IS NULL                     THEN 'FECHA_NULA'
               WHEN h.inicio_ok IS NULL                                            THEN 'FECHA_FORMATO_INVALIDO'
               WHEN h.inicio_ok > localtimestamp                                   THEN 'CONSULTA_FUTURA'
               WHEN h.inicio_ok < DATE '2020-01-01'                                THEN 'FECHA_FUERA_DE_RANGO'
               WHEN limpieza.normalizar_nombre(h.medico) IS NULL                   THEN 'MEDICO_NULO'
               WHEN h.duracion_ok IS NULL OR h.duracion_ok NOT BETWEEN 5 AND 240   THEN 'DURACION_INVALIDA'
               WHEN NOT EXISTS (SELECT 1 FROM limpieza.pacientes_limpia p
                                WHERE p.id_paciente::TEXT = h.id_paciente)         THEN 'PACIENTE_RECHAZADO'
           END;

    INSERT INTO limpieza.historias_limpia
    SELECT id_historia::INTEGER, id_paciente::INTEGER, inicio_ok, fin_ok, duracion_ok,
           limpieza.normalizar_nombre(medico),
           regexp_replace(trim(motivo_consulta), '\s+', ' ', 'g'), diagnosticos
    FROM tmp_his WHERE motivo IS NULL;

    INSERT INTO limpieza.historias_rechazadas
    SELECT id_historia, motivo,
           to_jsonb(t) - 'motivo' - 'inicio_ok' - 'fin_ok' - 'duracion_ok' - '_id_ejecucion' - '_fecha_ingesta'
    FROM tmp_his t WHERE motivo IS NOT NULL;

    -- =================================================================
    -- HISTORIALES DE TELEMEDICINA (MongoDB) = datos de la atencion que Oracle no tiene
    -- Corrige : coma decimal en costo ('150,50'), alias de clinica ('cbba centro'),
    --           mayusculas/espacios de especialidad, modalidad en minusculas.
    -- Rechaza : ID_CONSULTA_INVALIDO > CONSULTA_INEXISTENTE > DUPLICADO
    --           > ESPECIALIDAD_NULA > CLINICA_DESCONOCIDA > MODALIDAD_INVALIDA
    --           > COSTO_INVALIDO
    -- DUPLICADO: si una consulta tiene varios documentos se conserva el de
    -- fecha_registro mas reciente (la ultima correccion) y se rechazan los demas.
    -- =================================================================
    DROP TABLE IF EXISTS tmp_tel;
    CREATE TEMP TABLE tmp_tel ON COMMIT DROP AS
    SELECT t.*,
           a.id_clinica,
           limpieza.a_numero(t.costo_bs) AS costo_ok,
           row_number() OVER (PARTITION BY t.id_consulta
                              ORDER BY t.fecha_registro::TIMESTAMPTZ DESC, t._id DESC) AS version
    FROM ingesta.historiales_telemedicina t
    LEFT JOIN limpieza.clinicas_alias a
           ON a.alias = lower(regexp_replace(trim(t.clinica), '\s+', ' ', 'g'));

    ALTER TABLE tmp_tel ADD COLUMN motivo TEXT;
    UPDATE tmp_tel t SET motivo =
           CASE
               WHEN t.id_consulta IS NULL OR t.id_consulta !~ '^\d+$'                THEN 'ID_CONSULTA_INVALIDO'
               WHEN NOT EXISTS (SELECT 1 FROM ingesta.historias_clinicas h
                                WHERE h.id_historia = t.id_consulta)                 THEN 'CONSULTA_INEXISTENTE'
               WHEN t.version > 1                                                    THEN 'DUPLICADO'
               WHEN limpieza.normalizar_nombre(t.especialidad) IS NULL               THEN 'ESPECIALIDAD_NULA'
               WHEN t.id_clinica IS NULL                                             THEN 'CLINICA_DESCONOCIDA'
               WHEN t.modalidad IS NULL
                 OR lower(trim(t.modalidad)) NOT IN ('presencial', 'telemedicina')   THEN 'MODALIDAD_INVALIDA'
               WHEN t.costo_ok IS NULL OR t.costo_ok <= 0 OR t.costo_ok > 5000       THEN 'COSTO_INVALIDO'
           END;

    INSERT INTO limpieza.telemedicina_limpia
    SELECT _id, id_consulta::INTEGER, lower(trim(modalidad)),
           limpieza.normalizar_nombre(especialidad), id_clinica,
           round(costo_ok, 2), fecha_registro::TIMESTAMPTZ
    FROM tmp_tel WHERE motivo IS NULL;

    INSERT INTO limpieza.telemedicina_rechazados
    SELECT _id, id_consulta, motivo,
           to_jsonb(t) - 'motivo' - 'version' - 'id_clinica' - 'costo_ok' - '_id_ejecucion' - '_fecha_ingesta'
    FROM tmp_tel t WHERE motivo IS NOT NULL;

    -- =================================================================
    -- RESULTADOS DE LABORATORIO (MongoDB)
    -- Corrige : categoria escrita con otras mayusculas.
    -- Rechaza : HISTORIA_NULA > HISTORIA_INEXISTENTE > CATEGORIA_INVALIDA
    -- =================================================================
    DROP TABLE IF EXISTS tmp_lab;
    CREATE TEMP TABLE tmp_lab ON COMMIT DROP AS
    SELECT l.*,
           CASE lower(trim(l.categoria))
               WHEN 'analisis de sangre' THEN 'Analisis de sangre'
               WHEN 'imagenologia'       THEN 'Imagenologia'
               WHEN 'pruebas rapidas'    THEN 'Pruebas rapidas'
               WHEN 'cultivo'            THEN 'Cultivo'
           END AS categoria_ok
    FROM ingesta.resultados_laboratorio l;

    ALTER TABLE tmp_lab ADD COLUMN motivo TEXT;
    UPDATE tmp_lab l SET motivo =
           CASE
               WHEN l.id_historia IS NULL OR l.id_historia !~ '^\d+$'                THEN 'HISTORIA_NULA'
               WHEN NOT EXISTS (SELECT 1 FROM ingesta.historias_clinicas h
                                WHERE h.id_historia = l.id_historia)                 THEN 'HISTORIA_INEXISTENTE'
               WHEN l.categoria_ok IS NULL                                           THEN 'CATEGORIA_INVALIDA'
           END;

    INSERT INTO limpieza.laboratorio_limpia
    SELECT _id, id_historia::INTEGER, categoria_ok, trim(nombre), limpieza.a_fecha(fecha)
    FROM tmp_lab WHERE motivo IS NULL;

    INSERT INTO limpieza.laboratorio_rechazados
    SELECT _id, motivo, to_jsonb(l) - 'motivo' - 'categoria_ok' - '_id_ejecucion' - '_fecha_ingesta'
    FROM tmp_lab l WHERE motivo IS NOT NULL;

    -- Resumen
    RETURN QUERY
    SELECT 'pacientes', (SELECT count(*) FROM ingesta.pacientes),
           (SELECT count(*) FROM limpieza.pacientes_limpia), (SELECT count(*) FROM limpieza.pacientes_rechazados)
    UNION ALL
    SELECT 'historias_clinicas', (SELECT count(*) FROM ingesta.historias_clinicas),
           (SELECT count(*) FROM limpieza.historias_limpia), (SELECT count(*) FROM limpieza.historias_rechazadas)
    UNION ALL
    SELECT 'historiales_telemedicina', (SELECT count(*) FROM ingesta.historiales_telemedicina),
           (SELECT count(*) FROM limpieza.telemedicina_limpia), (SELECT count(*) FROM limpieza.telemedicina_rechazados)
    UNION ALL
    SELECT 'resultados_laboratorio', (SELECT count(*) FROM ingesta.resultados_laboratorio),
           (SELECT count(*) FROM limpieza.laboratorio_limpia), (SELECT count(*) FROM limpieza.laboratorio_rechazados);
END;
$$;

-- Ejecutar y ver los rechazos con su motivo
SELECT * FROM limpieza.ejecutar_limpieza();

SELECT 'pacientes' AS tabla, id_paciente AS id, motivo FROM limpieza.pacientes_rechazados
UNION ALL SELECT 'historias', id_historia, motivo FROM limpieza.historias_rechazadas
UNION ALL SELECT 'telemedicina', _id, motivo FROM limpieza.telemedicina_rechazados
UNION ALL SELECT 'laboratorio', _id, motivo FROM limpieza.laboratorio_rechazados
ORDER BY 1, 2;
