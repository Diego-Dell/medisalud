-- =====================================================================
-- MediSalud Integral - Avance Final - E1
-- 05_conteos_origen.sql : conteos en Oracle para comparar con el destino
-- (comparar con la consulta b) de sql/02_ejecutar_ingesta.sql)
-- =====================================================================
SELECT 'oracle.pacientes' AS fuente, COUNT(*) AS filas_origen FROM Pacientes
UNION ALL
SELECT 'oracle.tabla_historias_clinicas', COUNT(*) FROM Tabla_historias_clinicas;

-- Historias con REF colgante (seran rechazadas como PACIENTE_INEXISTENTE)
SELECT h.Id_historia FROM Tabla_historias_clinicas h WHERE h.Ref_paciente IS DANGLING;
