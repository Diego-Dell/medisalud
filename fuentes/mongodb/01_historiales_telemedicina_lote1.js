// =====================================================================
// MediSalud Integral - Avance Final - Coleccion historiales_telemedicina
// LOTE1: 31 documentos. Un documento = la atencion de una consulta
// (id_consulta = Oracle Id_historia). Aporta lo que Oracle no tiene:
// especialidad, clinica, modalidad y costo.
// Ejecutar en mongosh (MongoDB Atlas o local) o en la shell de Compass.
// Los documentos marcados con // [SUCIO] tienen errores a proposito.
// =====================================================================
db = db.getSiblingDB("medisalud_u3_semana2");

db.historiales_telemedicina.insertMany([
  {_id: "TEL-1001", id_consulta: 1001, id_paciente: 1, modalidad: "presencial", especialidad: "Medicina General", clinica: "Sucre Centro", costo_bs: 120.0, fecha_registro: ISODate("2026-08-20T09:01:00Z")},
  {_id: "TEL-1002", id_consulta: 1002, id_paciente: 2, modalidad: "presencial", especialidad: "Gastroenterologia", clinica: "Sucre Centro", costo_bs: 220.0, fecha_registro: ISODate("2026-08-21T10:12:00Z")},
  {_id: "TEL-1003", id_consulta: 1003, id_paciente: 3, modalidad: "presencial", especialidad: "Medicina General", clinica: "Sucre Centro", costo_bs: 120.0, fecha_registro: ISODate("2026-08-22T10:58:00Z")},
  {_id: "TEL-1005", id_consulta: 1005, id_paciente: 1, modalidad: "presencial", especialidad: "Medicina General", clinica: "Cochabamba Centro", costo_bs: 120.0, fecha_registro: ISODate("2026-08-25T15:19:00Z")},
  {_id: "TEL-1006", id_consulta: 1006, id_paciente: 2, modalidad: "presencial", especialidad: "Medicina General", clinica: "Sucre Centro", costo_bs: 120.0, fecha_registro: ISODate("2026-08-27T16:27:00Z")},
  {_id: "TEL-1007", id_consulta: 1007, id_paciente: 3, modalidad: "presencial", especialidad: "Gastroenterologia", clinica: "Sucre Centro", costo_bs: 220.0, fecha_registro: ISODate("2026-08-29T17:35:00Z")},
  {_id: "TEL-1008", id_consulta: 1008, id_paciente: 5, modalidad: "telemedicina", especialidad: "Medicina General", clinica: "Cochabamba Centro", costo_bs: "150,50", fecha_registro: ISODate("2026-09-01T09:02:00Z")},   // [SUCIO] corrige: costo con coma decimal
  {_id: "TEL-1009", id_consulta: 1009, id_paciente: 6, modalidad: "presencial", especialidad: "Cardiologia", clinica: "Cochabamba Centro", costo_bs: 250.0, fecha_registro: ISODate("2026-09-03T10:10:00Z")},
  {_id: "TEL-1010", id_consulta: 1010, id_paciente: 7, modalidad: "presencial", especialidad: "Dermatologia", clinica: "Sucre Recoleta", costo_bs: 180.0, fecha_registro: ISODate("2026-09-06T11:18:00Z")},
  {_id: "TEL-1010-B", id_consulta: 1010, id_paciente: 7, modalidad: "presencial", especialidad: "Dermatologia", clinica: "Sucre Recoleta", costo_bs: 160.0, fecha_registro: ISODate("2026-09-06T14:18:00Z")},   // [SUCIO] segundo documento de la consulta 1010 (mas reciente, se conserva; el anterior es DUPLICADO)
  {_id: "TEL-1011", id_consulta: 1011, id_paciente: 8, modalidad: "presencial", especialidad: "Ginecologia", clinica: "Cochabamba Norte", costo_bs: 200.0, fecha_registro: ISODate("2026-09-08T12:26:00Z")},
  {_id: "TEL-1012", id_consulta: 1012, id_paciente: 9, modalidad: "telemedicina", especialidad: "Neurologia", clinica: "Sucre Recoleta", costo_bs: 224.0, fecha_registro: ISODate("2026-09-10T13:34:00Z")},
  {_id: "TEL-1013", id_consulta: 1013, id_paciente: 10, modalidad: "presencial", especialidad: "Cardiologia", clinica: "Cochabamba Centro", costo_bs: 250.0, fecha_registro: ISODate("2026-09-13T14:42:00Z")},
  {_id: "TEL-1014", id_consulta: 1014, id_paciente: 11, modalidad: "presencial", especialidad: "Ginecologia", clinica: "Cochabamba Norte", costo_bs: 200.0, fecha_registro: ISODate("2026-09-15T15:09:00Z")},
  {_id: "TEL-1015", id_consulta: 1015, id_paciente: 12, modalidad: "presencial", especialidad: "Medicina General", clinica: "cbba centro", costo_bs: 120.0, fecha_registro: ISODate("2026-09-18T16:17:00Z")},   // [SUCIO] corrige: alias de clinica
  {_id: "TEL-1016", id_consulta: 1016, id_paciente: 13, modalidad: "telemedicina", especialidad: "Medicina General", clinica: "Sucre Centro", costo_bs: 96.0, fecha_registro: ISODate("2026-09-20T17:25:00Z")},
  {_id: "TEL-1017", id_consulta: 1017, id_paciente: 14, modalidad: "presencial", especialidad: "Gastroenterologia", clinica: "Sucre Centro", costo_bs: 220.0, fecha_registro: ISODate("2026-09-22T09:33:00Z")},
  {_id: "TEL-1018", id_consulta: 1018, id_paciente: 15, modalidad: "presencial", especialidad: "MEDICINA GENERAL", clinica: "Cochabamba Centro", costo_bs: 120.0, fecha_registro: ISODate("2026-09-25T10:41:00Z")},   // [SUCIO] corrige: especialidad en mayusculas
  {_id: "TEL-1019", id_consulta: 1019, id_paciente: 1, modalidad: "presencial", especialidad: "Cardiologia", clinica: "Cochabamba Centro", costo_bs: 250.0, fecha_registro: ISODate("2026-09-27T11:49:00Z")},
  {_id: "TEL-1020", id_consulta: 1020, id_paciente: 2, modalidad: "telemedicina", especialidad: "Dermatologia", clinica: "Sucre Recoleta", costo_bs: -120, fecha_registro: ISODate("2026-09-30T11:46:00Z")},   // [SUCIO] rechaza: costo negativo
  {_id: "TEL-3001", id_consulta: 3001, id_paciente: 1, modalidad: "presencial", especialidad: "Medicina General", clinica: "Cochabamba Centro", costo_bs: 120.0, fecha_registro: ISODate("2026-10-01T15:00:00Z")},
  {_id: "TEL-1021", id_consulta: 1021, id_paciente: 3, modalidad: "presencial", especialidad: "Ginecologia", clinica: "Cochabamba Norte", costo_bs: 200.0, fecha_registro: ISODate("2026-10-02T12:54:00Z")},
  {_id: "TEL-1099", id_consulta: 1099, id_paciente: 7, modalidad: "telemedicina", especialidad: "Neurologia", clinica: "Sucre Recoleta", costo_bs: 224.0, fecha_registro: ISODate("2026-10-05T12:30:00Z")},   // [SUCIO] rechaza: consulta inexistente en Oracle
  {_id: "TEL-1023", id_consulta: 1023, id_paciente: 6, modalidad: "presencial", especialidad: "Cardiologia", clinica: "Cochabamba Centro", costo_bs: 250.0, fecha_registro: ISODate("2026-10-07T13:53:00Z")},
  {_id: "TEL-1024", id_consulta: 1024, id_paciente: 7, modalidad: "telemedicina", especialidad: "Pediatria", clinica: "Cochabamba Norte", costo_bs: 120.0, fecha_registro: ISODate("2026-10-09T16:18:00Z")},
  {_id: "TEL-1025", id_consulta: 1025, id_paciente: 8, modalidad: "presencial", especialidad: "Medicina General", clinica: "Cochabamba Centro", costo_bs: 120.0, fecha_registro: ISODate("2026-10-12T16:45:00Z")},
  {_id: "TEL-1026", id_consulta: 1026, id_paciente: 9, modalidad: "presencial", especialidad: "Medicina General", clinica: "Sucre Centro", costo_bs: 120.0, fecha_registro: ISODate("2026-10-14T08:53:00Z")},
  {_id: "TEL-1027", id_consulta: 1027, id_paciente: 10, modalidad: "presencial", especialidad: "Medicina General", clinica: "Cochabamba Centro", costo_bs: 120.0, fecha_registro: ISODate("2026-10-16T10:01:00Z")},
  {_id: "TEL-1028", id_consulta: 1028, id_paciente: 11, modalidad: "telemedicina", especialidad: "Medicina General", clinica: "La Paz Sur", costo_bs: 96.0, fecha_registro: ISODate("2026-10-19T11:09:00Z")},   // [SUCIO] rechaza: clinica fuera de la red
  {_id: "TEL-1029", id_consulta: 1029, id_paciente: 12, modalidad: "presencial", especialidad: "Cardiologia", clinica: "Cochabamba Centro", costo_bs: 250.0, fecha_registro: ISODate("2026-10-21T12:17:00Z")},
  {_id: "TEL-1030", id_consulta: 1030, id_paciente: 13, modalidad: "presencial", especialidad: "Dermatologia", clinica: "Sucre Recoleta", costo_bs: 180.0, fecha_registro: ISODate("2026-10-24T13:25:00Z")},
]);

db.historiales_telemedicina.createIndex({ fecha_registro: 1 });
db.historiales_telemedicina.createIndex({ id_consulta: 1 });
print("Documentos en historiales_telemedicina: " + db.historiales_telemedicina.countDocuments());
