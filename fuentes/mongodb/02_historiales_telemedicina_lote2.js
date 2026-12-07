// =====================================================================
// MediSalud Integral - Avance Final - Coleccion historiales_telemedicina
// LOTE2: 9 documentos. Un documento = la atencion de una consulta
// (id_consulta = Oracle Id_historia). Aporta lo que Oracle no tiene:
// especialidad, clinica, modalidad y costo.
// Ejecutar en mongosh (MongoDB Atlas o local) o en la shell de Compass.
// Los documentos marcados con // [SUCIO] tienen errores a proposito.
// =====================================================================
db = db.getSiblingDB("medisalud_u3_semana2");

db.historiales_telemedicina.insertMany([
  {_id: "TEL-1031", id_consulta: 1031, id_paciente: 14, modalidad: "presencial", especialidad: "Ginecologia", clinica: "Cochabamba Norte", costo_bs: 200.0, fecha_registro: ISODate("2026-11-02T13:52:00Z")},
  {_id: "TEL-1032", id_consulta: 1032, id_paciente: 15, modalidad: "telemedicina", especialidad: "Neurologia", clinica: "Sucre Recoleta", costo_bs: 224.0, fecha_registro: ISODate("2026-11-05T15:00:00Z")},
  {_id: "TEL-1033", id_consulta: 1033, id_paciente: 1, modalidad: "domicilio", especialidad: "Cardiologia", clinica: "Cochabamba Centro", costo_bs: 250.0, fecha_registro: ISODate("2026-11-08T16:08:00Z")},   // [SUCIO] rechaza: modalidad no valida
  {_id: "TEL-1034", id_consulta: 1034, id_paciente: 2, modalidad: "presencial", especialidad: "Pediatria", clinica: "Cochabamba Norte", costo_bs: 150.0, fecha_registro: ISODate("2026-11-11T17:16:00Z")},
  {_id: "TEL-1035", id_consulta: 1035, id_paciente: 3, modalidad: "presencial", especialidad: "Medicina General", clinica: "Cochabamba Centro", costo_bs: 120.0, fecha_registro: ISODate("2026-11-14T09:24:00Z")},
  {_id: "TEL-1037", id_consulta: 1037, id_paciente: 6, modalidad: "presencial", especialidad: "Gastroenterologia", clinica: "Sucre Centro", costo_bs: 220.0, fecha_registro: ISODate("2026-11-14T10:37:00Z")},
  {_id: "TEL-1036", id_consulta: 1036, id_paciente: 99, modalidad: "telemedicina", especialidad: "Medicina General", clinica: "Sucre Centro", costo_bs: 96.0, fecha_registro: ISODate("2026-11-17T10:32:00Z")},
  {_id: "TEL-1039", id_consulta: 1039, id_paciente: 16, modalidad: "presencial", especialidad: "Cardiologia", clinica: "Cochabamba Centro", costo_bs: 250.0, fecha_registro: ISODate("2026-11-26T13:15:00Z")},
  {_id: "TEL-1040", id_consulta: 1040, id_paciente: 9, modalidad: "telemedicina", especialidad: "Dermatologia", clinica: "Sucre Recoleta", costo_bs: 144.0, fecha_registro: ISODate("2026-11-29T14:23:00Z")},
]);

print("Documentos en historiales_telemedicina: " + db.historiales_telemedicina.countDocuments());
