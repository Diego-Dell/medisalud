-- =====================================================================
-- MediSalud Integral - Avance Final - E1
-- 04_export_historias_incremental.sql : exportacion INCREMENTAL de consultas
--
-- Marca de agua: ORA_ROWSCN (numero de cambio del sistema del ultimo COMMIT
-- que modifico la fila). Por que no Id_historia ni Fecha_historia:
--   * PKG_GESTION_CONSULTAS.agendar recibe el Id desde afuera (ej. 3001),
--     asi que el Id no es creciente en el tiempo.
--   * reprogramar cambia Fecha_historia/Hora_fin y cerrar_consulta cambia el
--     motivo y los diagnosticos de filas YA existentes: una marca por Id o por
--     fecha no veria esos cambios. ORA_ROWSCN si cambia en cada UPDATE.
-- No requiere modificar la tabla de origen.
--
-- Antes de exportar, leer la marca en RDS:
--     SELECT marca_agua FROM ingesta.control_ingesta
--     WHERE fuente = 'oracle.tabla_historias_clinicas';
-- DBeaver pide :marca_agua al ejecutar (primera vez = 0).
-- Exportar el resultado a CSV: oracle_historias_clinicas.csv
-- Sin cambios desde la ultima ingesta -> 0 filas: la incremental no lee nada.
--
-- Nota: por defecto ORA_ROWSCN se registra por bloque, asi que una fila que
-- comparte bloque con otra modificada puede volver a salir. No genera
-- duplicados: en RDS se hace UPSERT por Id_historia.
-- DEREF devuelve NULL si el REF esta colgante (paciente borrado).
-- =====================================================================
SELECT h.Id_historia                                        AS id_historia,
       DEREF(h.Ref_paciente).Id_paciente                    AS id_paciente,
       TO_CHAR(h.Fecha_historia, 'YYYY-MM-DD HH24:MI:SS')   AS fecha_historia,
       TO_CHAR(h.Hora_fin, 'YYYY-MM-DD HH24:MI:SS')         AS hora_fin,
       h.Medico                                             AS medico,
       h.Motivo_consulta                                    AS motivo_consulta,
       (SELECT COUNT(*) FROM TABLE(h.Diagnosticos))         AS cantidad_diagnosticos,
       (SELECT LISTAGG(d.Descripcion, '; ') WITHIN GROUP (ORDER BY d.Id_diagnostico)
          FROM TABLE(h.Diagnosticos) d)                     AS diagnosticos,
       ORA_ROWSCN                                           AS ora_rowscn
FROM Tabla_historias_clinicas h
WHERE ORA_ROWSCN > :marca_agua
ORDER BY ORA_ROWSCN, h.Id_historia;
