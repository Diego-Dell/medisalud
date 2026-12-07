-- =====================================================================
-- MediSalud Integral - Avance Final
-- 00_verificar_estructura.sql : comprobar que Oracle tiene lo del Avance 2
--
-- PKG_GESTION_CONSULTAS (PACKAGE_MEDISALUD.sql) usa los atributos Medico y
-- Hora_fin de Tipo_historia_clinica. Si el equipo tiene la version del
-- Avance 1 sin esos atributos, el paquete no compila y la tabla curada no
-- tendria medico ni duracion.
-- =====================================================================

-- 1) Atributos de la historia clinica: deben aparecer MEDICO y HORA_FIN
SELECT attr_no, attr_name, attr_type_name, length
FROM user_type_attrs
WHERE type_name = 'TIPO_HISTORIA_CLINICA'
ORDER BY attr_no;

-- 2) SOLO si faltan MEDICO y HORA_FIN: agregarlos (CASCADE propaga el cambio
--    a Tabla_historias_clinicas; las filas existentes quedan con NULL y
--    01_datos_prueba_lote1.sql completa las del Avance 1).
-- ALTER TYPE Tipo_historia_clinica ADD ATTRIBUTE (Medico VARCHAR2(100), Hora_fin DATE) CASCADE;

-- 3) Objetos del Avance 2: deben estar VALID
SELECT object_name, object_type, status
FROM user_objects
WHERE object_name IN ('PKG_GESTION_CONSULTAS', 'TRG_VALIDA_HORARIO_CONSULTA',
                      'PACIENTES', 'TABLA_HISTORIAS_CLINICAS')
ORDER BY object_name, object_type;

-- 4) Estado actual de las consultas (se espera 1001-1003 y la 3001 de las pruebas del paquete)
SELECT h.Id_historia,
       DEREF(h.Ref_paciente).Id_paciente AS id_paciente,
       TO_CHAR(h.Fecha_historia, 'YYYY-MM-DD HH24:MI') AS inicio,
       TO_CHAR(h.Hora_fin, 'YYYY-MM-DD HH24:MI')       AS fin,
       h.Medico
FROM Tabla_historias_clinicas h
ORDER BY h.Id_historia;
