-- =====================================================================
-- MediSalud Integral - Avance Final - Semana 1 - E2
-- 03_perfilado.sql : perfilado de la zona de ingesta
-- Duplicados, nulos, formatos y valores fuera de rango, por fuente.
-- Los hallazgos estan resumidos en docs/reglas_limpieza.md
-- =====================================================================

-- ---------------------------------------------------------------------
-- 1. Resumen de nulos y duplicados por fuente
-- ---------------------------------------------------------------------
SELECT 'pacientes' AS fuente,
       count(*)                                                          AS filas,
       count(*) - count(DISTINCT id_paciente)                            AS ids_duplicados,
       count(*) FILTER (WHERE nullif(trim(nombre_paciente), '') IS NULL) AS nombre_nulo,
       count(*) FILTER (WHERE fecha_nacimiento IS NULL)                  AS fecha_nula,
       count(*) FILTER (WHERE grupo_sanguineo IS NULL)                   AS grupo_nulo
FROM ingesta.pacientes;

SELECT 'historias_clinicas' AS fuente,
       count(*)                                                   AS filas,
       count(*) - count(DISTINCT id_historia)                     AS ids_duplicados,
       count(*) FILTER (WHERE id_paciente IS NULL)                AS paciente_nulo_ref_colgante,
       count(*) FILTER (WHERE fecha_historia IS NULL)             AS inicio_nulo,
       count(*) FILTER (WHERE hora_fin IS NULL)                   AS fin_nulo,
       count(*) FILTER (WHERE nullif(trim(medico), '') IS NULL)   AS medico_nulo,
       count(*) FILTER (WHERE cantidad_diagnosticos = '0')        AS sin_diagnosticos
FROM ingesta.historias_clinicas;

SELECT 'historiales_telemedicina' AS fuente,
       count(*)                                          AS documentos,
       count(*) - count(DISTINCT id_consulta)            AS consultas_repetidas,
       count(*) FILTER (WHERE especialidad IS NULL)      AS especialidad_nula,
       count(*) FILTER (WHERE clinica IS NULL)           AS clinica_nula,
       count(*) FILTER (WHERE costo_bs IS NULL)          AS costo_nulo,
       count(*) FILTER (WHERE modalidad IS NULL)         AS modalidad_nula
FROM ingesta.historiales_telemedicina;

SELECT 'resultados_laboratorio' AS fuente,
       count(*)                                       AS documentos,
       count(*) - count(DISTINCT _id)                 AS ids_duplicados,
       count(*) FILTER (WHERE id_historia IS NULL)    AS historia_nula,
       count(*) FILTER (WHERE categoria IS NULL)      AS categoria_nula
FROM ingesta.resultados_laboratorio;

-- ---------------------------------------------------------------------
-- 2. Formatos
-- ---------------------------------------------------------------------
-- 2a. Nombres de pacientes y medicos con espacios extra o sin mayusculas
SELECT 'paciente' AS tipo, id_paciente AS id, '"' || nombre_paciente || '"' AS valor_tal_cual
FROM ingesta.pacientes
WHERE nombre_paciente <> initcap(regexp_replace(trim(nombre_paciente), '\s+', ' ', 'g'))
UNION ALL
SELECT 'medico', id_historia, '"' || medico || '"'
FROM ingesta.historias_clinicas
WHERE medico <> initcap(regexp_replace(trim(medico), '\s+', ' ', 'g'));

-- 2b. Costos que no son numeros limpios
SELECT _id, id_consulta, costo_bs
FROM ingesta.historiales_telemedicina
WHERE costo_bs IS NULL OR costo_bs !~ '^-?\d+(\.\d+)?$';

-- 2c. Clinicas escritas de forma distinta al catalogo
SELECT t.clinica, count(*) AS documentos,
       CASE WHEN a.alias IS NULL THEN 'NO RECONOCIDA'
            WHEN c.nombre = t.clinica THEN 'OK'
            ELSE 'ALIAS -> ' || c.nombre END AS diagnostico
FROM ingesta.historiales_telemedicina t
LEFT JOIN limpieza.clinicas_alias a ON a.alias = lower(regexp_replace(trim(t.clinica), '\s+', ' ', 'g'))
LEFT JOIN limpieza.clinicas c       ON c.id_clinica = a.id_clinica
GROUP BY t.clinica, a.alias, c.nombre
ORDER BY diagnostico, t.clinica;

-- 2d. Especialidades y modalidades distintas
SELECT 'especialidad' AS campo, especialidad AS valor, count(*) FROM ingesta.historiales_telemedicina GROUP BY especialidad
UNION ALL
SELECT 'modalidad', modalidad, count(*) FROM ingesta.historiales_telemedicina GROUP BY modalidad
ORDER BY 1, 2;

-- 2e. Categorias de laboratorio
SELECT categoria, count(*) FROM ingesta.resultados_laboratorio GROUP BY categoria ORDER BY 1;

-- ---------------------------------------------------------------------
-- 3. Valores fuera de rango
-- ---------------------------------------------------------------------
-- 3a. Fechas de nacimiento futuras o anteriores a 1900
SELECT id_paciente, nombre_paciente, fecha_nacimiento
FROM ingesta.pacientes
WHERE fecha_nacimiento::DATE > current_date OR fecha_nacimiento::DATE < DATE '1900-01-01';

-- 3b. Consultas a futuro (agendadas, aun no atendidas) o anteriores a 2020
SELECT id_historia, fecha_historia
FROM ingesta.historias_clinicas
WHERE fecha_historia::TIMESTAMP > now() OR fecha_historia::TIMESTAMP < DATE '2020-01-01';

-- 3c. Duracion (Hora_fin - Fecha_historia) negativa o fuera de 5..240 minutos
SELECT id_historia, fecha_historia, hora_fin,
       round(extract(epoch FROM hora_fin::TIMESTAMP - fecha_historia::TIMESTAMP) / 60) AS duracion_min
FROM ingesta.historias_clinicas
WHERE hora_fin IS NOT NULL AND fecha_historia IS NOT NULL
  AND extract(epoch FROM hora_fin::TIMESTAMP - fecha_historia::TIMESTAMP) / 60 NOT BETWEEN 5 AND 240;

-- 3d. Costos <= 0 o > 5000 Bs
SELECT _id, id_consulta, costo_bs
FROM ingesta.historiales_telemedicina
WHERE costo_bs ~ '^-?\d+(\.\d+)?$' AND (costo_bs::NUMERIC <= 0 OR costo_bs::NUMERIC > 5000);

-- ---------------------------------------------------------------------
-- 4. Integridad entre fuentes
-- ---------------------------------------------------------------------
-- 4a. Historias cuyo paciente no existe (REF colgante o paciente faltante)
SELECT h.id_historia, h.id_paciente
FROM ingesta.historias_clinicas h
LEFT JOIN ingesta.pacientes p ON p.id_paciente = h.id_paciente
WHERE p.id_paciente IS NULL;

-- 4b. Documentos de telemedicina/laboratorio que apuntan a una consulta inexistente
SELECT 'telemedicina' AS coleccion, t._id, t.id_consulta AS id_historia
FROM ingesta.historiales_telemedicina t
LEFT JOIN ingesta.historias_clinicas h ON h.id_historia = t.id_consulta
WHERE h.id_historia IS NULL
UNION ALL
SELECT 'laboratorio', l._id, l.id_historia
FROM ingesta.resultados_laboratorio l
LEFT JOIN ingesta.historias_clinicas h ON h.id_historia = l.id_historia
WHERE h.id_historia IS NULL;

-- 4c. Consultas de Oracle sin ningun documento de atencion en MongoDB
SELECT h.id_historia, h.fecha_historia, h.medico
FROM ingesta.historias_clinicas h
LEFT JOIN ingesta.historiales_telemedicina t ON t.id_consulta = h.id_historia
WHERE t._id IS NULL;

-- 4d. Consultas con mas de un documento de atencion (duplicados)
SELECT id_consulta, count(*) AS documentos,
       string_agg(_id || ' @ ' || fecha_registro, ' | ' ORDER BY fecha_registro) AS detalle
FROM ingesta.historiales_telemedicina
GROUP BY id_consulta
HAVING count(*) > 1;
