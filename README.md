# MediSalud Integral — Avance Final (Grupo 2)

Base de Datos III · Unidad 4 · Capa analítica en la nube (Amazon RDS para PostgreSQL).

Integrantes: Diego Aron Dell Fernandez (integrador) · Helen Darlin Rios Gutierrez (arquitectura) · Matías Ruiz Decourt (datos) · Mikaela Gutierrez Urquiza (seguridad) · Miguel Angelo Mendoza Coronado (operación). Detalle en [docs/arquitectura.md](docs/arquitectura.md#2-roles-del-equipo).

Flujo: **Oracle (local) + MongoDB Atlas → CSV → RDS: aterrizaje → ingesta → limpieza → `CONSULTAS_CURADA`**.
La pregunta de negocio, la Figura 1 y las decisiones de diseño están en [docs/arquitectura.md](docs/arquitectura.md). Las reglas de limpieza están en [docs/reglas_limpieza.md](docs/reglas_limpieza.md).

## Estructura

```
fuentes/oracle/    00 verificar Medico/Hora_fin · 01-02 datos de prueba · 03-04 exportación · 05 conteos
fuentes/mongodb/   01-03 datos de prueba · 04 exportación (mongoexport) · 05 conteos
datos/lote1..3/    CSV de referencia (lo que deben producir las exportaciones)
sql/               00 esquema · 01 funciones de ingesta · 02 guion de ingesta · 03 perfilado
                   04 limpieza · 05 transformación a la curada · 06 reconciliación · 07 pregunta de negocio
docs/              arquitectura, reglas de limpieza, evidencias
```

## Ejecución (Semana 1: E1 y E2)

Requisitos: DBeaver; Oracle con el esquema del Avance 1 (`Semana2.sql`) y `PKG_GESTION_CONSULTAS` (`PACKAGE_MEDISALUD.sql`) más `TRG_VALIDA_HORARIO_CONSULTA`; MongoDB Atlas con la base `medisalud_u3_semana2`; una instancia RDS PostgreSQL con conexión SSL.

1. **Oracle**: ejecutar `fuentes/oracle/00_verificar_estructura.sql`. `Tipo_historia_clinica` debe tener `MEDICO` y `HORA_FIN`.
2. **RDS**: abrir la conexión en DBeaver (SSL `require`) y ejecutar `sql/00_esquema.sql` y luego `sql/01_funciones_ingesta.sql`.
3. **Datos de prueba, lote 1**:
   - Oracle: `fuentes/oracle/01_datos_prueba_lote1.sql`, que agenda y cierra consultas con el paquete.
   - MongoDB: `fuentes/mongodb/01_historiales_telemedicina_lote1.js` y el bloque LOTE 1 de `03_resultados_laboratorio_adicionales.js`.
4. **Corrida 1**:
   - Ver las marcas con el paso 0 de `sql/02_ejecutar_ingesta.sql`.
   - Exportar con `fuentes/oracle/03`, `fuentes/oracle/04` (marca `0`) y `fuentes/mongodb/04_exportar.ps1 -Uri <atlas> -MarcaTelemedicina 1900-01-01T00:00:00.000Z`.
   - Importar cada CSV en su tabla `aterrizaje.*` (DBeaver → clic derecho en la tabla → *Importar datos* → CSV).
   - Ejecutar el bloque CORRIDA 1.
5. **Corrida 2**: cargar el lote 2 (`02_datos_prueba_lote2.sql`, que además reprograma la consulta 1012; `02_historiales_telemedicina_lote2.js`; LOTE 2 de laboratorio). Exportar con las **marcas nuevas**, importar y ejecutar el bloque CORRIDA 2. Resultado esperado en historias: 10 nuevas y 1 actualizada.
6. **Corrida 3**: sin cambiar nada en las fuentes, exportar de nuevo las incrementales (salen 0 filas), importar y ejecutar el bloque CORRIDA 3.
7. **Evidencia E1**: el bloque EVIDENCIA de `02_ejecutar_ingesta.sql`, más `fuentes/oracle/05_conteos_origen.sql` y `fuentes/mongodb/05_conteos_origen.js`.
8. **E2**: ejecutar `sql/03_perfilado.sql`, `04_limpieza.sql`, `05_transformacion_curada.sql`, `06_reconciliacion.sql` y `07_pregunta_negocio.sql`.

Resultado esperado: todas las pruebas dicen **CUMPLE** y la reconciliación da **40 = 30 curadas + 10 rechazadas**. Estas cifras suponen que en Oracle existen las consultas 1001-1003 y la 3001 de las pruebas del paquete.

## Evidencias (ejecución real)

El flujo se ejecutó completo con Oracle 26ai Free (local), MongoDB Atlas y dos destinos: PostgreSQL 18 local (prueba) y **Amazon RDS para PostgreSQL 18** (entrega). Las salidas están en [docs/evidencias/](docs/evidencias/):

| Carpeta | Contenido |
|---|---|
| `fuentes/` | Conteos de origen en Oracle y MongoDB (E1) |
| `rds/` | Bitácora de las 3 corridas, conteos de destino y pruebas de no duplicación (E1); perfilado, limpieza, curada, reconciliación y pregunta de negocio (E2); controles de la instancia RDS |
| `local/` | Las mismas salidas en la base PostgreSQL local |

Resumen: corrida 1 = 30 historias y 31 documentos; corrida 2 = 10 historias nuevas + 1 actualizada (la 1012 reprogramada) y 9 documentos; corrida 3 = 0 leídas y 0 insertadas con la marca sin cambio. Conteos origen = destino (15 · 40 · 40 · 11). Las 17 pruebas dicen CUMPLE en ambos destinos.

> Los CSV de `datos/` son la referencia de lo que deben producir las exportaciones. Los valores de `ora_rowscn` de esos CSV son simulados; los reales están en las evidencias.

## Seguridad

No se guardan contraseñas, *endpoints*, URIs de Atlas ni llaves en el repositorio: la URI de Atlas se pasa como parámetro al exportar. `.gitignore` excluye las conexiones de DBeaver y las llaves `.pem`.
