-- =====================================================================
-- MediSalud Integral - Avance Final - Semana 1 - E1
-- 02_ejecutar_ingesta.sql : guion de ejecucion de la ingesta (3 corridas)
-- Ejecutar bloque por bloque en DBeaver (seleccionar el bloque y Ctrl+Enter).
-- =====================================================================

-- 0) Marcas de agua actuales (las necesita la consulta de exportacion)
SELECT fuente, tipo_carga, columna_marca, marca_agua, filas_ultima, ultima_ejecucion
FROM ingesta.control_ingesta
ORDER BY fuente;

-- =====================================================================
-- CORRIDA 1 - Carga inicial (datos/lote1)
--   Oracle : 01_datos_prueba_lote1.sql ya ejecutado
--   MongoDB: 01_historiales_telemedicina_lote1.js y LOTE 1 de 03_resultados_laboratorio_adicionales.js
--   Exportar con marca 0 / 1900-01-01 e importar los 4 CSV en aterrizaje.*
-- =====================================================================
SELECT * FROM ingesta.cargar_pacientes_full();
SELECT * FROM ingesta.cargar_laboratorio_full();
SELECT * FROM ingesta.cargar_historias_incremental();
SELECT * FROM ingesta.cargar_telemedicina_incremental();

-- =====================================================================
-- CORRIDA 2 - Incremental con datos nuevos (datos/lote2)
--   Oracle : 02_datos_prueba_lote2.sql (incluye reprogramar la consulta 1012)
--   MongoDB: 02_historiales_telemedicina_lote2.js y LOTE 2 de 03_resultados_laboratorio_adicionales.js
--   Exportar usando las marcas de agua que devuelve el paso 0.
--   Resultado esperado en historias: 10 nuevas + 1 actualizada (la 1012 reprogramada).
-- =====================================================================
SELECT * FROM ingesta.cargar_pacientes_full();
SELECT * FROM ingesta.cargar_laboratorio_full();
SELECT * FROM ingesta.cargar_historias_incremental();
SELECT * FROM ingesta.cargar_telemedicina_incremental();

-- =====================================================================
-- CORRIDA 3 - Repetir la incremental SIN cambios en las fuentes (datos/lote3)
--   Las consultas de exportacion devuelven 0 filas (CSV solo con encabezado).
--   Resultado esperado: filas_leidas = 0, filas_insertadas = 0, marca sin cambio.
-- =====================================================================
SELECT * FROM ingesta.cargar_historias_incremental();
SELECT * FROM ingesta.cargar_telemedicina_incremental();

-- =====================================================================
-- EVIDENCIA E1
-- =====================================================================

-- a) Bitacora de todas las corridas
SELECT id_ejecucion, fuente, tipo_carga, marca_anterior, marca_nueva,
       filas_leidas, filas_insertadas, filas_actualizadas, filas_destino, fecha_ejecucion
FROM ingesta.bitacora_ingesta
ORDER BY id_ejecucion;

-- b) Conteos de destino (comparar con los conteos de origen de
--    fuentes/oracle/05_conteos_origen.sql y fuentes/mongodb/05_conteos_origen.js)
SELECT 'oracle.pacientes'                AS fuente, count(*) AS filas_destino FROM ingesta.pacientes
UNION ALL SELECT 'oracle.tabla_historias_clinicas', count(*) FROM ingesta.historias_clinicas
UNION ALL SELECT 'mongo.historiales_telemedicina',  count(*) FROM ingesta.historiales_telemedicina
UNION ALL SELECT 'mongo.resultados_laboratorio',    count(*) FROM ingesta.resultados_laboratorio;

-- c) Prueba de no duplicacion: las 4 filas deben decir CUMPLE
SELECT 'historias sin duplicados' AS prueba,
       CASE WHEN count(*) = count(DISTINCT id_historia) THEN 'CUMPLE' ELSE 'NO CUMPLE' END AS resultado
FROM ingesta.historias_clinicas
UNION ALL
SELECT 'telemedicina sin duplicados',
       CASE WHEN count(*) = count(DISTINCT _id) THEN 'CUMPLE' ELSE 'NO CUMPLE' END
FROM ingesta.historiales_telemedicina
UNION ALL
SELECT 'repetir incremental de historias no lee ni inserta',
       CASE WHEN filas_leidas = 0 AND filas_insertadas = 0 AND filas_actualizadas = 0 AND marca_anterior = marca_nueva THEN 'CUMPLE' ELSE 'NO CUMPLE' END
FROM ingesta.bitacora_ingesta
WHERE id_ejecucion = (SELECT max(id_ejecucion) FROM ingesta.bitacora_ingesta WHERE fuente = 'oracle.tabla_historias_clinicas')
UNION ALL
SELECT 'repetir incremental de telemedicina no lee ni inserta',
       CASE WHEN filas_leidas = 0 AND filas_insertadas = 0 AND filas_actualizadas = 0 AND marca_anterior = marca_nueva THEN 'CUMPLE' ELSE 'NO CUMPLE' END
FROM ingesta.bitacora_ingesta
WHERE id_ejecucion = (SELECT max(id_ejecucion) FROM ingesta.bitacora_ingesta WHERE fuente = 'mongo.historiales_telemedicina');
