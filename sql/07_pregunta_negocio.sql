-- =====================================================================
-- MediSalud Integral - Avance Final
-- 07_pregunta_negocio.sql : respuesta a la pregunta de negocio con UNA consulta
--
-- Pregunta: ¿Que clinicas y que medicos concentran las consultas de
-- MediSalud Integral, con que costo total y que duracion promedio?
--   Oracle  : consulta, fecha, paciente, medico (Avance 2), duracion (Hora_fin - Fecha_historia)
--   MongoDB : clinica, especialidad, costo
-- =====================================================================

SELECT clinica,
       medico,
       especialidad,
       count(*)                                            AS consultas,
       round(100.0 * count(*) / sum(count(*)) OVER (), 1)  AS pct_consultas,
       sum(costo_bs)                                       AS costo_total_bs,
       round(avg(duracion_min), 1)                         AS duracion_promedio_min,
       sum(duracion_min)                                   AS minutos_ocupados
FROM curada.consultas_curada
GROUP BY clinica, medico, especialidad
ORDER BY consultas DESC, costo_total_bs DESC;
