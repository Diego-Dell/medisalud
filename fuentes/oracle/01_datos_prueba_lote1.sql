-- =====================================================================
-- MediSalud Integral - Avance Final - Datos de prueba en ORACLE
-- LOTE 1: antes de la primera ingesta
-- Requiere: esquema del Avance 1 (Semana2.sql) + PKG_GESTION_CONSULTAS
-- (PACKAGE_MEDISALUD.sql) y 00_verificar_estructura.sql ejecutado.
-- Las consultas se registran con PKG_GESTION_CONSULTAS.agendar/cerrar_consulta,
-- igual que en la operacion real. Las marcadas  -- [SUCIO]  con INSERT directo
-- simulan registros cargados fuera del paquete (el paquete los habria impedido)
-- para que la limpieza tenga casos reales que tratar.
-- =====================================================================
SET SERVEROUTPUT ON;

-- ---------- Completar las consultas del Avance 1, registradas antes de que existieran Medico y Hora_fin ----------
UPDATE Tabla_historias_clinicas h
   SET h.Fecha_historia = TO_DATE('2026-08-20 08:00', 'YYYY-MM-DD HH24:MI'),
       h.Hora_fin = TO_DATE('2026-08-20 08:30', 'YYYY-MM-DD HH24:MI'),
       h.Medico = 'Dr. Marco Quiroga'
 WHERE h.Id_historia = 1001 AND h.Medico IS NULL;
UPDATE Tabla_historias_clinicas h
   SET h.Fecha_historia = TO_DATE('2026-08-21 09:00', 'YYYY-MM-DD HH24:MI'),
       h.Hora_fin = TO_DATE('2026-08-21 09:40', 'YYYY-MM-DD HH24:MI'),
       h.Medico = 'Dr. Jorge Salinas'
 WHERE h.Id_historia = 1002 AND h.Medico IS NULL;
UPDATE Tabla_historias_clinicas h
   SET h.Fecha_historia = TO_DATE('2026-08-22 10:00', 'YYYY-MM-DD HH24:MI'),
       h.Hora_fin = TO_DATE('2026-08-22 10:25', 'YYYY-MM-DD HH24:MI'),
       h.Medico = 'Dr. Marco Quiroga'
 WHERE h.Id_historia = 1003 AND h.Medico IS NULL;

-- La consulta 3001 (prueba del Avance 2, Dr. Carlos Vaca) se conserva tal cual.

-- ---------- Pacientes nuevos ----------
INSERT INTO Pacientes VALUES (
    Tipo_paciente(
        5, 'Carlos Mamani', DATE '1985-02-11',
        Tipo_lista_contactos(
            Tipo_contacto_emergencia('Elena Mamani', '70112233', 'Esposa')
        ),
        'O+'
    )
);

INSERT INTO Pacientes VALUES (
    Tipo_paciente(
        6, 'Rosa Quispe', DATE '1979-07-23',
        Tipo_lista_contactos(
            Tipo_contacto_emergencia('Mario Quispe', '70223344', 'Hijo')
        ),
        'A+'
    )
);

INSERT INTO Pacientes VALUES (
    Tipo_paciente(
        7, 'Daniel Flores', DATE '1992-12-01',
        Tipo_lista_contactos(
            Tipo_contacto_emergencia('Ines Flores', '70334455', 'Madre')
        ),
        'B+'
    )
);

INSERT INTO Pacientes VALUES (
    Tipo_paciente(
        8, 'Valeria Choque', DATE '2001-05-30',
        Tipo_lista_contactos(
            Tipo_contacto_emergencia('Hugo Choque', '70445566', 'Padre')
        ),
        'O-'
    )
);

INSERT INTO Pacientes VALUES (
    Tipo_paciente(
        9, 'Andres Gutierrez', DATE '1968-09-14',
        Tipo_lista_contactos(
            Tipo_contacto_emergencia('Silvia Gutierrez', '70556677', 'Esposa')
        ),
        'A-'
    )
);

INSERT INTO Pacientes VALUES (
    Tipo_paciente(
        10, 'Camila Rocha', DATE '2015-03-08',
        Tipo_lista_contactos(
            Tipo_contacto_emergencia('Patricia Rocha', '70667788', 'Madre'),
            Tipo_contacto_emergencia('Ramiro Rocha', '70667799', 'Padre')
        ),
        'O+'
    )
);

INSERT INTO Pacientes VALUES (
    Tipo_paciente(
        11, 'Jose Vargas', DATE '1955-01-19',
        Tipo_lista_contactos(
            Tipo_contacto_emergencia('Teresa Vargas', '70778899', 'Hija')
        ),
        'B-'
    )
);

INSERT INTO Pacientes VALUES (
    Tipo_paciente(
        12, 'Gabriela Torrez', DATE '1990-08-27',
        Tipo_lista_contactos(
            Tipo_contacto_emergencia('Luis Torrez', '70889900', 'Hermano')
        ),
        'AB-'
    )
);

INSERT INTO Pacientes VALUES (
    Tipo_paciente(
        13, 'Miguel Arias', DATE '1987-11-03',
        Tipo_lista_contactos(
            Tipo_contacto_emergencia('Carmen Arias', '71001122', 'Esposa')
        ),
        'O+'
    )
);

-- [SUCIO] nombre con espacios extra y en minusculas -> se CORRIGE
INSERT INTO Pacientes VALUES (
    Tipo_paciente(
        14, '  maria   lopez  ', DATE '1996-06-16',
        Tipo_lista_contactos(
            Tipo_contacto_emergencia('Jorge Lopez', '71112233', 'Padre')
        ),
        'A+'
    )
);

INSERT INTO Pacientes VALUES (
    Tipo_paciente(
        15, 'Sergio Medina', DATE '1975-04-09',
        Tipo_lista_contactos(
            Tipo_contacto_emergencia('Nora Medina', '71223344', 'Esposa')
        ),
        'O+'
    )
);

-- [SUCIO] fecha de nacimiento en el futuro -> se RECHAZA
INSERT INTO Pacientes VALUES (
    Tipo_paciente(
        16, 'Laura Rios', DATE '2030-01-01',
        Tipo_lista_contactos(
            Tipo_contacto_emergencia('Pablo Rios', '71334455', 'Padre')
        ),
        'B+'
    )
);

-- ---------- Consultas ----------
BEGIN
    PKG_GESTION_CONSULTAS.agendar(1005, 1, TO_DATE('2026-08-25 14:00', 'YYYY-MM-DD HH24:MI'), 'Control de rutina',
                                  'Dra. Ana Vargas', TO_DATE('2026-08-25 14:44', 'YYYY-MM-DD HH24:MI'));
    PKG_GESTION_CONSULTAS.cerrar_consulta(1005, 'Control de rutina', Tipo_lista_diagnosticos(Tipo_diagnostico(100, 'Chequeo general', 'Registro de prueba Avance Final')));
END;
/

BEGIN
    PKG_GESTION_CONSULTAS.agendar(1006, 2, TO_DATE('2026-08-27 15:00', 'YYYY-MM-DD HH24:MI'), 'Dolor de cabeza y fiebre',
                                  'Dr. Marco Quiroga', TO_DATE('2026-08-27 15:51', 'YYYY-MM-DD HH24:MI'));
    PKG_GESTION_CONSULTAS.cerrar_consulta(1006, 'Dolor de cabeza y fiebre', Tipo_lista_diagnosticos(Tipo_diagnostico(101, 'Infeccion respiratoria', 'Registro de prueba Avance Final')));
END;
/

BEGIN
    PKG_GESTION_CONSULTAS.agendar(1007, 3, TO_DATE('2026-08-29 16:00', 'YYYY-MM-DD HH24:MI'), 'Dolor abdominal',
                                  'Dr. Jorge Salinas', TO_DATE('2026-08-29 16:58', 'YYYY-MM-DD HH24:MI'));
    PKG_GESTION_CONSULTAS.cerrar_consulta(1007, 'Dolor abdominal', Tipo_lista_diagnosticos(Tipo_diagnostico(102, 'Gastritis', 'Registro de prueba Avance Final')));
END;
/

BEGIN
    PKG_GESTION_CONSULTAS.agendar(1008, 5, TO_DATE('2026-09-01 08:00', 'YYYY-MM-DD HH24:MI'), 'Tos persistente',
                                  'Dra. Ana Vargas', TO_DATE('2026-09-01 08:24', 'YYYY-MM-DD HH24:MI'));
    PKG_GESTION_CONSULTAS.cerrar_consulta(1008, 'Tos persistente', Tipo_lista_diagnosticos(Tipo_diagnostico(103, 'Bronquitis', 'Registro de prueba Avance Final')));
END;
/

BEGIN
    PKG_GESTION_CONSULTAS.agendar(1009, 6, TO_DATE('2026-09-03 09:00', 'YYYY-MM-DD HH24:MI'), 'Control de presion arterial',
                                  'Dra. Carla Mendez', TO_DATE('2026-09-03 09:31', 'YYYY-MM-DD HH24:MI'));
    PKG_GESTION_CONSULTAS.cerrar_consulta(1009, 'Control de presion arterial', Tipo_lista_diagnosticos(Tipo_diagnostico(104, 'Hipertension', 'Registro de prueba Avance Final')));
END;
/

BEGIN
    PKG_GESTION_CONSULTAS.agendar(1010, 7, TO_DATE('2026-09-06 10:00', 'YYYY-MM-DD HH24:MI'), 'Erupcion en la piel',
                                  'Dra. Sofia Arce', TO_DATE('2026-09-06 10:38', 'YYYY-MM-DD HH24:MI'));
    PKG_GESTION_CONSULTAS.cerrar_consulta(1010, 'Erupcion en la piel', Tipo_lista_diagnosticos(Tipo_diagnostico(105, 'Dermatitis', 'Registro de prueba Avance Final')));
END;
/

BEGIN
    PKG_GESTION_CONSULTAS.agendar(1011, 8, TO_DATE('2026-09-08 11:00', 'YYYY-MM-DD HH24:MI'), 'Control prenatal',
                                  'Dra. Elena Paz', TO_DATE('2026-09-08 11:45', 'YYYY-MM-DD HH24:MI'));
    PKG_GESTION_CONSULTAS.cerrar_consulta(1011, 'Control prenatal', Tipo_lista_diagnosticos(Tipo_diagnostico(106, 'Embarazo normal', 'Registro de prueba Avance Final')));
END;
/

BEGIN
    PKG_GESTION_CONSULTAS.agendar(1012, 9, TO_DATE('2026-09-10 12:00', 'YYYY-MM-DD HH24:MI'), 'Mareos frecuentes',
                                  'Dr. Raul Torrez', TO_DATE('2026-09-10 12:52', 'YYYY-MM-DD HH24:MI'));
    PKG_GESTION_CONSULTAS.cerrar_consulta(1012, 'Mareos frecuentes', Tipo_lista_diagnosticos(Tipo_diagnostico(107, 'Vertigo', 'Registro de prueba Avance Final')));
END;
/

BEGIN
    PKG_GESTION_CONSULTAS.agendar(1013, 10, TO_DATE('2026-09-13 13:00', 'YYYY-MM-DD HH24:MI'), 'Dolor de pecho',
                                  'Dra. Carla Mendez', TO_DATE('2026-09-13 13:59', 'YYYY-MM-DD HH24:MI'));
    PKG_GESTION_CONSULTAS.cerrar_consulta(1013, 'Dolor de pecho', Tipo_lista_diagnosticos(Tipo_diagnostico(108, 'Angina estable', 'Registro de prueba Avance Final')));
END;
/

-- [SUCIO] medico con espacios y minusculas -> se CORRIGE
BEGIN
    PKG_GESTION_CONSULTAS.agendar(1014, 11, TO_DATE('2026-09-15 14:00', 'YYYY-MM-DD HH24:MI'), 'Control pediatrico',
                                  '  dra. elena  paz ', TO_DATE('2026-09-15 14:25', 'YYYY-MM-DD HH24:MI'));
    PKG_GESTION_CONSULTAS.cerrar_consulta(1014, 'Control pediatrico', Tipo_lista_diagnosticos(Tipo_diagnostico(109, 'Desarrollo normal', 'Registro de prueba Avance Final')));
END;
/

BEGIN
    PKG_GESTION_CONSULTAS.agendar(1015, 12, TO_DATE('2026-09-18 15:00', 'YYYY-MM-DD HH24:MI'), 'Control de rutina',
                                  'Dra. Ana Vargas', TO_DATE('2026-09-18 15:32', 'YYYY-MM-DD HH24:MI'));
    PKG_GESTION_CONSULTAS.cerrar_consulta(1015, 'Control de rutina', Tipo_lista_diagnosticos(Tipo_diagnostico(110, 'Chequeo general', 'Registro de prueba Avance Final')));
END;
/

BEGIN
    PKG_GESTION_CONSULTAS.agendar(1016, 13, TO_DATE('2026-09-20 16:00', 'YYYY-MM-DD HH24:MI'), 'Dolor de cabeza y fiebre',
                                  'Dr. Marco Quiroga', TO_DATE('2026-09-20 16:39', 'YYYY-MM-DD HH24:MI'));
    PKG_GESTION_CONSULTAS.cerrar_consulta(1016, 'Dolor de cabeza y fiebre', Tipo_lista_diagnosticos(Tipo_diagnostico(111, 'Infeccion respiratoria', 'Registro de prueba Avance Final')));
END;
/

BEGIN
    PKG_GESTION_CONSULTAS.agendar(1017, 14, TO_DATE('2026-09-22 08:00', 'YYYY-MM-DD HH24:MI'), 'Dolor abdominal',
                                  'Dr. Jorge Salinas', TO_DATE('2026-09-22 08:46', 'YYYY-MM-DD HH24:MI'));
    PKG_GESTION_CONSULTAS.cerrar_consulta(1017, 'Dolor abdominal', Tipo_lista_diagnosticos(Tipo_diagnostico(112, 'Gastritis', 'Registro de prueba Avance Final')));
END;
/

BEGIN
    PKG_GESTION_CONSULTAS.agendar(1018, 15, TO_DATE('2026-09-25 09:00', 'YYYY-MM-DD HH24:MI'), 'Tos persistente',
                                  'Dra. Ana Vargas', TO_DATE('2026-09-25 09:53', 'YYYY-MM-DD HH24:MI'));
    PKG_GESTION_CONSULTAS.cerrar_consulta(1018, 'Tos persistente', Tipo_lista_diagnosticos(Tipo_diagnostico(113, 'Bronquitis', 'Registro de prueba Avance Final')));
END;
/

BEGIN
    PKG_GESTION_CONSULTAS.agendar(1019, 1, TO_DATE('2026-09-27 10:00', 'YYYY-MM-DD HH24:MI'), 'Control de presion arterial',
                                  'Dra. Carla Mendez', TO_DATE('2026-09-27 11:00', 'YYYY-MM-DD HH24:MI'));
    PKG_GESTION_CONSULTAS.cerrar_consulta(1019, 'Control de presion arterial', Tipo_lista_diagnosticos(Tipo_diagnostico(114, 'Hipertension', 'Registro de prueba Avance Final')));
END;
/

BEGIN
    PKG_GESTION_CONSULTAS.agendar(1020, 2, TO_DATE('2026-09-30 11:00', 'YYYY-MM-DD HH24:MI'), 'Erupcion en la piel',
                                  'Dra. Sofia Arce', TO_DATE('2026-09-30 11:26', 'YYYY-MM-DD HH24:MI'));
    PKG_GESTION_CONSULTAS.cerrar_consulta(1020, 'Erupcion en la piel', Tipo_lista_diagnosticos(Tipo_diagnostico(115, 'Dermatitis', 'Registro de prueba Avance Final')));
END;
/

BEGIN
    PKG_GESTION_CONSULTAS.agendar(1021, 3, TO_DATE('2026-10-02 12:00', 'YYYY-MM-DD HH24:MI'), 'Control prenatal',
                                  'Dra. Elena Paz', TO_DATE('2026-10-02 12:33', 'YYYY-MM-DD HH24:MI'));
    PKG_GESTION_CONSULTAS.cerrar_consulta(1021, 'Control prenatal', Tipo_lista_diagnosticos(Tipo_diagnostico(116, 'Embarazo normal', 'Registro de prueba Avance Final')));
END;
/

BEGIN
    PKG_GESTION_CONSULTAS.agendar(1022, 5, TO_DATE('2026-10-04 13:00', 'YYYY-MM-DD HH24:MI'), 'Mareos frecuentes',
                                  'Dr. Raul Torrez', TO_DATE('2026-10-04 13:40', 'YYYY-MM-DD HH24:MI'));
    PKG_GESTION_CONSULTAS.cerrar_consulta(1022, 'Mareos frecuentes', Tipo_lista_diagnosticos(Tipo_diagnostico(117, 'Vertigo', 'Registro de prueba Avance Final')));
END;
/

-- [SUCIO] Hora_fin anterior al inicio (cargada fuera del paquete) -> se RECHAZA
INSERT INTO Tabla_historias_clinicas
SELECT 1023, REF(p), TO_DATE('2026-10-07 14:00', 'YYYY-MM-DD HH24:MI'), 'Dolor de pecho',
       Tipo_lista_diagnosticos(Tipo_diagnostico(118, 'Angina estable', 'Registro de prueba Avance Final')),
       'Dra. Carla Mendez', TO_DATE('2026-10-07 13:30', 'YYYY-MM-DD HH24:MI')
FROM Pacientes p WHERE p.Id_paciente = 6;

BEGIN
    PKG_GESTION_CONSULTAS.agendar(1024, 7, TO_DATE('2026-10-09 15:00', 'YYYY-MM-DD HH24:MI'), 'Control pediatrico',
                                  'Dr. Luis Rojas', TO_DATE('2026-10-09 15:54', 'YYYY-MM-DD HH24:MI'));
    PKG_GESTION_CONSULTAS.cerrar_consulta(1024, 'Control pediatrico', Tipo_lista_diagnosticos(Tipo_diagnostico(119, 'Desarrollo normal', 'Registro de prueba Avance Final')));
END;
/

BEGIN
    PKG_GESTION_CONSULTAS.agendar(1025, 8, TO_DATE('2026-10-12 16:00', 'YYYY-MM-DD HH24:MI'), 'Control de rutina',
                                  'Dra. Ana Vargas', TO_DATE('2026-10-12 16:20', 'YYYY-MM-DD HH24:MI'));
    PKG_GESTION_CONSULTAS.cerrar_consulta(1025, 'Control de rutina', Tipo_lista_diagnosticos(Tipo_diagnostico(120, 'Chequeo general', 'Registro de prueba Avance Final')));
END;
/

BEGIN
    PKG_GESTION_CONSULTAS.agendar(1026, 9, TO_DATE('2026-10-14 08:00', 'YYYY-MM-DD HH24:MI'), 'Dolor de cabeza y fiebre',
                                  'Dr. Marco Quiroga', TO_DATE('2026-10-14 08:27', 'YYYY-MM-DD HH24:MI'));
    PKG_GESTION_CONSULTAS.cerrar_consulta(1026, 'Dolor de cabeza y fiebre', Tipo_lista_diagnosticos(Tipo_diagnostico(121, 'Infeccion respiratoria', 'Registro de prueba Avance Final')));
END;
/

-- [SUCIO] sin medico (cargada fuera del paquete) -> se RECHAZA
INSERT INTO Tabla_historias_clinicas
SELECT 1027, REF(p), TO_DATE('2026-10-16 09:00', 'YYYY-MM-DD HH24:MI'), 'Dolor abdominal',
       Tipo_lista_diagnosticos(Tipo_diagnostico(122, 'Gastritis', 'Registro de prueba Avance Final')),
       NULL, TO_DATE('2026-10-16 09:34', 'YYYY-MM-DD HH24:MI')
FROM Pacientes p WHERE p.Id_paciente = 10;

BEGIN
    PKG_GESTION_CONSULTAS.agendar(1028, 11, TO_DATE('2026-10-19 10:00', 'YYYY-MM-DD HH24:MI'), 'Tos persistente',
                                  'Dra. Ana Vargas', TO_DATE('2026-10-19 10:41', 'YYYY-MM-DD HH24:MI'));
    PKG_GESTION_CONSULTAS.cerrar_consulta(1028, 'Tos persistente', Tipo_lista_diagnosticos(Tipo_diagnostico(123, 'Bronquitis', 'Registro de prueba Avance Final')));
END;
/

BEGIN
    PKG_GESTION_CONSULTAS.agendar(1029, 12, TO_DATE('2026-10-21 11:00', 'YYYY-MM-DD HH24:MI'), 'Control de presion arterial',
                                  'Dra. Carla Mendez', TO_DATE('2026-10-21 11:48', 'YYYY-MM-DD HH24:MI'));
    PKG_GESTION_CONSULTAS.cerrar_consulta(1029, 'Control de presion arterial', Tipo_lista_diagnosticos(Tipo_diagnostico(124, 'Hipertension', 'Registro de prueba Avance Final')));
END;
/

BEGIN
    PKG_GESTION_CONSULTAS.agendar(1030, 13, TO_DATE('2026-10-24 12:00', 'YYYY-MM-DD HH24:MI'), 'Erupcion en la piel',
                                  'Dra. Sofia Arce', TO_DATE('2026-10-24 12:55', 'YYYY-MM-DD HH24:MI'));
    PKG_GESTION_CONSULTAS.cerrar_consulta(1030, 'Erupcion en la piel', Tipo_lista_diagnosticos(Tipo_diagnostico(125, 'Dermatitis', 'Registro de prueba Avance Final')));
END;
/

COMMIT;

SELECT COUNT(*) AS pacientes FROM Pacientes;
SELECT COUNT(*) AS historias FROM Tabla_historias_clinicas;
