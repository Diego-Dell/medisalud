// =====================================================================
// MediSalud Integral - Avance Final - E1
// 05_conteos_origen.js : conteos en MongoDB para comparar con el destino
// (comparar con la consulta b) de sql/02_ejecutar_ingesta.sql)
// =====================================================================
db = db.getSiblingDB("medisalud_u3_semana2");

print("mongo.historiales_telemedicina : " + db.historiales_telemedicina.countDocuments());
print("mongo.resultados_laboratorio   : " + db.resultados_laboratorio.countDocuments());

// Cuantos documentos traeria la proxima incremental (reemplazar por la marca de control_ingesta)
const marca = ISODate("1900-01-01T00:00:00.000Z");
print("telemedicina despues de la marca: " +
      db.historiales_telemedicina.countDocuments({ fecha_registro: { $gt: marca } }));
