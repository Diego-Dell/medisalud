-- =====================================================================
-- MediSalud Integral - Avance Final - Datos de prueba en ORACLE
-- LOTE 2: cambios DESPUES de la primera ingesta
-- Requiere: esquema del Avance 1 (Semana2.sql) + PKG_GESTION_CONSULTAS
-- (PACKAGE_MEDISALUD.sql) y 00_verificar_estructura.sql ejecutado.
-- Las consultas se registran con PKG_GESTION_CONSULTAS.agendar/cerrar_consulta,
-- igual que en la operacion real. Las marcadas  -- [SUCIO]  con INSERT directo
-- simulan registros cargados fuera del paquete (el paquete los habria impedido)
-- para que la limpieza tenga casos reales que tratar.
-- =====================================================================
SET SERVEROUTPUT ON;

-- Cambio en un maestro: la carga FULL de pacientes debe reflejarlo
UPDATE Pacientes p SET p.Grupo_sanguineo = 'A-' WHERE p.Id_paciente = 5;

-- Cambio en una consulta ya ingerida: la incremental debe capturarlo (ORA_ROWSCN cambia)
BEGIN
    PKG_GESTION_CONSULTAS.reprogramar(1012, TO_DATE('2026-09-11 15:00', 'YYYY-MM-DD HH24:MI'), TO_DATE('2026-09-11 15:50', 'YYYY-MM-DD HH24:MI'));
END;
/

-- [SUCIO] paciente temporal: se crea, se agenda la consulta 1036 y luego se elimina -> REF colgante
INSERT INTO Pacientes VALUES (
    Tipo_paciente(
        99, 'Paciente Temporal', DATE '1999-09-09',
        Tipo_lista_contactos(
            Tipo_contacto_emergencia('Contacto Temporal', '70000000', 'Otro')
        ),
        'O+'
    )
);

BEGIN
    PKG_GESTION_CONSULTAS.agendar(1031, 14, TO_DATE('2026-11-02 13:00', 'YYYY-MM-DD HH24:MI'), 'Control prenatal',
                                  'Dra. Elena Paz', TO_DATE('2026-11-02 13:21', 'YYYY-MM-DD HH24:MI'));
    PKG_GESTION_CONSULTAS.cerrar_consulta(1031, 'Control prenatal', Tipo_lista_diagnosticos(Tipo_diagnostico(126, 'Embarazo normal', 'Registro de prueba Avance Final')));
END;
/

BEGIN
    PKG_GESTION_CONSULTAS.agendar(1032, 15, TO_DATE('2026-11-05 14:00', 'YYYY-MM-DD HH24:MI'), 'Mareos frecuentes',
                                  'Dr. Raul Torrez', TO_DATE('2026-11-05 14:28', 'YYYY-MM-DD HH24:MI'));
    PKG_GESTION_CONSULTAS.cerrar_consulta(1032, 'Mareos frecuentes', Tipo_lista_diagnosticos(Tipo_diagnostico(127, 'Vertigo', 'Registro de prueba Avance Final')));
END;
/

BEGIN
    PKG_GESTION_CONSULTAS.agendar(1033, 1, TO_DATE('2026-11-08 15:00', 'YYYY-MM-DD HH24:MI'), 'Dolor de pecho',
                                  'Dra. Carla Mendez', TO_DATE('2026-11-08 15:35', 'YYYY-MM-DD HH24:MI'));
    PKG_GESTION_CONSULTAS.cerrar_consulta(1033, 'Dolor de pecho', Tipo_lista_diagnosticos(Tipo_diagnostico(128, 'Angina estable', 'Registro de prueba Avance Final')));
END;
/

BEGIN
    PKG_GESTION_CONSULTAS.agendar(1034, 2, TO_DATE('2026-11-11 16:00', 'YYYY-MM-DD HH24:MI'), 'Control pediatrico',
                                  'Dr. Luis Rojas', TO_DATE('2026-11-11 16:42', 'YYYY-MM-DD HH24:MI'));
    PKG_GESTION_CONSULTAS.cerrar_consulta(1034, 'Control pediatrico', Tipo_lista_diagnosticos(Tipo_diagnostico(129, 'Desarrollo normal', 'Registro de prueba Avance Final')));
END;
/

BEGIN
    PKG_GESTION_CONSULTAS.agendar(1035, 3, TO_DATE('2026-11-14 08:00', 'YYYY-MM-DD HH24:MI'), 'Control de rutina',
                                  'Dra. Ana Vargas', TO_DATE('2026-11-14 08:49', 'YYYY-MM-DD HH24:MI'));
    PKG_GESTION_CONSULTAS.cerrar_consulta(1035, 'Control de rutina', Tipo_lista_diagnosticos(Tipo_diagnostico(130, 'Chequeo general', 'Registro de prueba Avance Final')));
END;
/

-- [SUCIO] REF colgante: el paciente 99 se elimina despues
BEGIN
    PKG_GESTION_CONSULTAS.agendar(1036, 99, TO_DATE('2026-11-17 09:00', 'YYYY-MM-DD HH24:MI'), 'Dolor de cabeza y fiebre',
                                  'Dr. Marco Quiroga', TO_DATE('2026-11-17 09:56', 'YYYY-MM-DD HH24:MI'));
    PKG_GESTION_CONSULTAS.cerrar_consulta(1036, 'Dolor de cabeza y fiebre', Tipo_lista_diagnosticos(Tipo_diagnostico(131, 'Infeccion respiratoria', 'Registro de prueba Avance Final')));
END;
/

-- [SUCIO] Fecha_historia nula (cargada fuera del paquete) -> se RECHAZA
INSERT INTO Tabla_historias_clinicas
SELECT 1037, REF(p), NULL, 'Dolor abdominal',
       Tipo_lista_diagnosticos(Tipo_diagnostico(132, 'Gastritis', 'Registro de prueba Avance Final')),
       'Dr. Jorge Salinas', NULL
FROM Pacientes p WHERE p.Id_paciente = 6;

-- [SUCIO] consulta agendada a futuro: aun no se atendio -> se RECHAZA
BEGIN
    PKG_GESTION_CONSULTAS.agendar(1038, 7, TO_DATE('2027-03-15 09:00', 'YYYY-MM-DD HH24:MI'), 'Tos persistente',
                                  'Dra. Ana Vargas', TO_DATE('2027-03-15 09:30', 'YYYY-MM-DD HH24:MI'));
END;
/

-- [SUCIO] paciente 16 (rechazado por fecha de nacimiento)
BEGIN
    PKG_GESTION_CONSULTAS.agendar(1039, 16, TO_DATE('2026-11-26 12:00', 'YYYY-MM-DD HH24:MI'), 'Control de presion arterial',
                                  'Dra. Carla Mendez', TO_DATE('2026-11-26 12:36', 'YYYY-MM-DD HH24:MI'));
    PKG_GESTION_CONSULTAS.cerrar_consulta(1039, 'Control de presion arterial', Tipo_lista_diagnosticos(Tipo_diagnostico(134, 'Hipertension', 'Registro de prueba Avance Final')));
END;
/

BEGIN
    PKG_GESTION_CONSULTAS.agendar(1040, 9, TO_DATE('2026-11-29 13:00', 'YYYY-MM-DD HH24:MI'), 'Erupcion en la piel',
                                  'Dra. Sofia Arce', TO_DATE('2026-11-29 13:43', 'YYYY-MM-DD HH24:MI'));
    PKG_GESTION_CONSULTAS.cerrar_consulta(1040, 'Erupcion en la piel', Tipo_lista_diagnosticos(Tipo_diagnostico(135, 'Dermatitis', 'Registro de prueba Avance Final')));
END;
/

DELETE FROM Pacientes p WHERE p.Id_paciente = 99;

COMMIT;

-- Debe aparecer la 1036
SELECT h.Id_historia FROM Tabla_historias_clinicas h WHERE h.Ref_paciente IS DANGLING;
