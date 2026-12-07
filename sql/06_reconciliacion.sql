-- =====================================================================
-- MediSalud Integral - Avance Final - Semana 1 - E2
-- 06_reconciliacion.sql : prueba de reconciliacion y calidad de CONSULTAS_CURADA
-- Todas las filas deben decir CUMPLE.
-- =====================================================================

WITH r AS (
    -- Reconciliacion principal: filas de origen = curadas + rechazadas
    SELECT 1 AS n, 'RECONCILIACION: historias (origen) = consultas_curada + consultas_rechazadas' AS prueba,
           (SELECT count(*) FROM ingesta.historias_clinicas) AS origen,
           (SELECT count(*) FROM curada.consultas_curada)    AS curadas_o_limpias,
           (SELECT count(*) FROM limpieza.consultas_rechazadas) AS rechazadas
    UNION ALL
    -- Reconciliacion de cada fuente: ingesta = limpia + rechazados
    SELECT 2, 'pacientes: ingesta = limpia + rechazados',
           (SELECT count(*) FROM ingesta.pacientes),
           (SELECT count(*) FROM limpieza.pacientes_limpia),
           (SELECT count(*) FROM limpieza.pacientes_rechazados)
    UNION ALL
    SELECT 3, 'historias: ingesta = limpia + rechazadas',
           (SELECT count(*) FROM ingesta.historias_clinicas),
           (SELECT count(*) FROM limpieza.historias_limpia),
           (SELECT count(*) FROM limpieza.historias_rechazadas)
    UNION ALL
    SELECT 4, 'telemedicina: ingesta = limpia + rechazados',
           (SELECT count(*) FROM ingesta.historiales_telemedicina),
           (SELECT count(*) FROM limpieza.telemedicina_limpia),
           (SELECT count(*) FROM limpieza.telemedicina_rechazados)
    UNION ALL
    SELECT 5, 'laboratorio: ingesta = limpia + rechazados',
           (SELECT count(*) FROM ingesta.resultados_laboratorio),
           (SELECT count(*) FROM limpieza.laboratorio_limpia),
           (SELECT count(*) FROM limpieza.laboratorio_rechazados)
)
SELECT n, prueba, origen, curadas_o_limpias, rechazadas,
       CASE WHEN origen = curadas_o_limpias + rechazadas THEN 'CUMPLE' ELSE 'NO CUMPLE' END AS resultado
FROM r
ORDER BY n;

-- Calidad de la tabla curada y de los rechazos
SELECT prueba, CASE WHEN ok THEN 'CUMPLE' ELSE 'NO CUMPLE' END AS resultado
FROM (
    SELECT 1 AS n, 'Cada consulta rechazada tiene un unico motivo' AS prueba,
           (SELECT count(*) = count(DISTINCT id_consulta) FROM limpieza.consultas_rechazadas) AS ok
    UNION ALL
    SELECT 2, 'Cada documento/fila rechazado en las fuentes tiene un unico motivo',
           (SELECT count(*) = count(DISTINCT id_paciente) FROM limpieza.pacientes_rechazados)
       AND (SELECT count(*) = count(DISTINCT id_historia) FROM limpieza.historias_rechazadas)
       AND (SELECT count(*) = count(DISTINCT _id) FROM limpieza.telemedicina_rechazados)
       AND (SELECT count(*) = count(DISTINCT _id) FROM limpieza.laboratorio_rechazados)
    UNION ALL
    SELECT 3, 'Ninguna consulta esta a la vez en curada y en rechazadas',
           NOT EXISTS (SELECT 1 FROM curada.consultas_curada c
                       JOIN limpieza.consultas_rechazadas r ON r.id_consulta = c.id_consulta::TEXT)
    UNION ALL
    SELECT 4, 'Toda historia de origen aparece en curada o en rechazadas',
           NOT EXISTS (SELECT 1 FROM ingesta.historias_clinicas h
                       WHERE NOT EXISTS (SELECT 1 FROM curada.consultas_curada c WHERE c.id_consulta::TEXT = h.id_historia)
                         AND NOT EXISTS (SELECT 1 FROM limpieza.consultas_rechazadas r WHERE r.id_consulta = h.id_historia))
    UNION ALL
    SELECT 5, 'CONSULTAS_CURADA sin duplicados de id_consulta',
           (SELECT count(*) = count(DISTINCT id_consulta) FROM curada.consultas_curada)
    UNION ALL
    SELECT 6, 'CONSULTAS_CURADA sin nulos en columnas obligatorias',
           NOT EXISTS (SELECT 1 FROM curada.consultas_curada
                       WHERE id_consulta IS NULL OR fecha IS NULL OR hora_inicio IS NULL OR paciente IS NULL OR medico IS NULL
                          OR clinica IS NULL OR costo_bs IS NULL OR duracion_min IS NULL)
    UNION ALL
    SELECT 7, 'CONSULTAS_CURADA reune al menos dos fuentes (Oracle + MongoDB)',
           (SELECT count(*) > 0 FROM curada.consultas_curada c
            JOIN limpieza.historias_limpia h    ON h.id_historia = c.id_consulta
            JOIN limpieza.telemedicina_limpia t ON t.id_consulta = c.id_consulta)
    UNION ALL
    SELECT 8, 'Suma de costo curada = suma de costo en etapa',
           (SELECT coalesce(sum(costo_bs), 0) FROM curada.consultas_curada)
         = (SELECT coalesce(sum(costo_bs), 0) FROM limpieza.etapa_consultas)
) x
ORDER BY n;

-- Detalle de rechazos por motivo (para el documento y la defensa)
SELECT 'consultas' AS nivel, motivo, count(*) AS filas FROM limpieza.consultas_rechazadas GROUP BY motivo
UNION ALL SELECT 'pacientes',    motivo, count(*) FROM limpieza.pacientes_rechazados    GROUP BY motivo
UNION ALL SELECT 'telemedicina', motivo, count(*) FROM limpieza.telemedicina_rechazados GROUP BY motivo
UNION ALL SELECT 'laboratorio',  motivo, count(*) FROM limpieza.laboratorio_rechazados  GROUP BY motivo
ORDER BY 1, 2;
