// =====================================================================
// MediSalud Integral - Avance Final - Coleccion resultados_laboratorio (documentos adicionales)
// Se suman a LAB-001..LAB-003 del Avance 3 (mismo formato de fecha AAAA-MM-DD)
// Ejecutar en mongosh (MongoDB Atlas o local) o en la shell de Compass.
// Los documentos marcados con // [SUCIO] tienen errores a proposito.
// =====================================================================
db = db.getSiblingDB("medisalud_u3_semana2");

// ---- LOTE 1 ----
db.resultados_laboratorio.insertMany([
  {_id: "LAB-004", id_paciente: 1, id_historia: 1005, categoria: "Analisis de sangre", nombre: "Hemograma completo", fecha: "2026-08-25", datos_prueba: true},
  {_id: "LAB-005", id_paciente: 5, id_historia: 1008, categoria: "imagenologia", nombre: "Radiografia de torax", fecha: "2026-09-01", datos_prueba: true},   // [SUCIO] corrige: categoria en minusculas
  {_id: "LAB-006", id_paciente: 8, id_historia: 1011, categoria: "Analisis de sangre", nombre: "Perfil lipidico", fecha: "2026-09-08", datos_prueba: true},
  {_id: "LAB-007", id_paciente: 13, id_historia: 1016, categoria: "Pruebas rapidas", nombre: "Prueba rapida de influenza", fecha: "2026-09-20", datos_prueba: true},
  {_id: "LAB-008", id_paciente: 7, id_historia: 1024, categoria: "Analisis de sangre", nombre: "Glucosa en sangre", fecha: "2026-10-09", datos_prueba: true},
  {_id: "LAB-009", id_paciente: 7, id_historia: 1099, categoria: "Analisis de sangre", nombre: "Hemograma completo", fecha: "2026-10-05", datos_prueba: true},   // [SUCIO] rechaza: historia inexistente en Oracle
]);

// ---- LOTE 2 (ejecutar despues de la primera ingesta) ----
db.resultados_laboratorio.insertMany([
  {_id: "LAB-010", id_paciente: 15, id_historia: 1032, categoria: "Imagenologia", nombre: "Electrocardiograma", fecha: "2026-11-05", datos_prueba: true},
  {_id: "LAB-011", id_paciente: 2, id_historia: 1034, categoria: "Analisis de sangre", nombre: "Hemograma completo", fecha: "2026-11-11", datos_prueba: true},
]);

print("Documentos en resultados_laboratorio: " + db.resultados_laboratorio.countDocuments());
