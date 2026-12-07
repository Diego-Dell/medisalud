-- =====================================================================
-- MediSalud Integral - Avance Final - E1
-- 03_export_pacientes_full.sql : exportacion FULL de Pacientes (Oracle)
-- Ejecutar en la conexion Oracle. En el resultado de DBeaver:
--   Exportar datos -> CSV -> separador "," -> encabezado arriba -> UTF-8
--   Nombre: oracle_pacientes.csv
-- No modifica la fuente: solo lee.
-- Se aplana el objeto: la coleccion Lista_contactos se resume en una cantidad.
-- =====================================================================
SELECT p.Id_paciente                                       AS id_paciente,
       p.Nombre_paciente                                   AS nombre_paciente,
       TO_CHAR(p.Fecha_nacimiento, 'YYYY-MM-DD')           AS fecha_nacimiento,
       p.Grupo_sanguineo                                   AS grupo_sanguineo,
       (SELECT COUNT(*) FROM TABLE(p.Lista_contactos))     AS cantidad_contactos
FROM Pacientes p
ORDER BY p.Id_paciente;
