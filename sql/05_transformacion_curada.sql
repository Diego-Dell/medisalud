-- =====================================================================
-- MediSalud Integral - Avance Final - Semana 1 - E2
-- 05_transformacion_curada.sql : etapa -> CONSULTAS_CURADA
--
-- Grano: UNA fila por consulta (Oracle Id_historia = MongoDB id_consulta).
--   Oracle  : fecha, hora, paciente, medico, duracion (historias_limpia + pacientes_limpia)
--   MongoDB : especialidad, clinica, modalidad, costo  (telemedicina_limpia)
--   MongoDB : cantidad de estudios de laboratorio     (laboratorio_limpia)
-- Una historia limpia sin atencion valida en MongoDB no tiene clinica ni
-- costo: se rechaza con SIN_ATENCION_VALIDA.
-- Uso:  SELECT * FROM curada.construir_consultas_curada();
-- (En la Semana 2 la carga final a CONSULTAS_CURADA se hara por lotes con el rol de carga.)
-- =====================================================================

CREATE OR REPLACE FUNCTION curada.construir_consultas_curada()
RETURNS TABLE (paso TEXT, filas BIGINT)
LANGUAGE plpgsql AS $$
BEGIN
    TRUNCATE limpieza.etapa_consultas, limpieza.consultas_rechazadas;

    -- 1) Tabla de etapa: integra las fuentes limpias
    INSERT INTO limpieza.etapa_consultas
    SELECT h.id_historia,
           h.inicio::DATE,
           h.inicio::TIME,
           p.id_paciente,
           p.nombre_paciente,
           h.medico,
           t.especialidad,
           c.nombre,
           c.ciudad,
           t.modalidad,
           t.costo_bs,
           h.duracion_min,
           coalesce(l.estudios, 0)
    FROM limpieza.historias_limpia h
    JOIN limpieza.pacientes_limpia    p ON p.id_paciente = h.id_paciente
    JOIN limpieza.telemedicina_limpia t ON t.id_consulta = h.id_historia
    JOIN limpieza.clinicas            c ON c.id_clinica  = t.id_clinica
    LEFT JOIN (SELECT id_historia, count(*) AS estudios
               FROM limpieza.laboratorio_limpia GROUP BY id_historia) l
           ON l.id_historia = h.id_historia;

    -- 2) Consultas rechazadas, un solo motivo por consulta:
    --    2a. rechazadas ya en la limpieza de Oracle
    INSERT INTO limpieza.consultas_rechazadas (id_consulta, motivo, detalle)
    SELECT id_historia, motivo, 'Rechazada en la limpieza de historias clinicas (Oracle)'
    FROM limpieza.historias_rechazadas;

    --    2b. historia limpia sin atencion valida en MongoDB
    INSERT INTO limpieza.consultas_rechazadas (id_consulta, motivo, detalle)
    SELECT h.id_historia::TEXT,
           'SIN_ATENCION_VALIDA',
           coalesce('Documento de telemedicina rechazado: ' ||
                    (SELECT string_agg(r._id || ' (' || r.motivo || ')', ', ' ORDER BY r._id)
                     FROM limpieza.telemedicina_rechazados r
                     WHERE r.id_consulta = h.id_historia::TEXT),
                    'No existe documento en historiales_telemedicina')
    FROM limpieza.historias_limpia h
    WHERE NOT EXISTS (SELECT 1 FROM limpieza.etapa_consultas e WHERE e.id_consulta = h.id_historia);

    -- 3) Tabla curada
    TRUNCATE curada.consultas_curada;
    INSERT INTO curada.consultas_curada
           (id_consulta, fecha, hora_inicio, id_paciente, paciente, medico, especialidad, clinica, ciudad,
            modalidad, costo_bs, duracion_min, estudios_lab)
    SELECT id_consulta, fecha, hora_inicio, id_paciente, paciente, medico, especialidad, clinica, ciudad,
           modalidad, costo_bs, duracion_min, estudios_lab
    FROM limpieza.etapa_consultas;

    RETURN QUERY
    SELECT 'historias en ingesta (origen)', (SELECT count(*) FROM ingesta.historias_clinicas)
    UNION ALL SELECT 'etapa_consultas',      (SELECT count(*) FROM limpieza.etapa_consultas)
    UNION ALL SELECT 'consultas_curada',     (SELECT count(*) FROM curada.consultas_curada)
    UNION ALL SELECT 'consultas_rechazadas', (SELECT count(*) FROM limpieza.consultas_rechazadas);
END;
$$;

SELECT * FROM curada.construir_consultas_curada();

SELECT * FROM curada.consultas_curada ORDER BY id_consulta;
SELECT * FROM limpieza.consultas_rechazadas ORDER BY id_consulta;
