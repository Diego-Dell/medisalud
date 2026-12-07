# Arquitectura — Avance Final · MediSalud Integral (Grupo 2)

## 1. Pregunta de negocio

> **¿Qué clínicas y qué médicos concentran las consultas de MediSalud Integral, con qué costo total y qué duración promedio?**

- Se responde con **una sola consulta SQL** sobre `CONSULTAS_CURADA` ([sql/07_pregunta_negocio.sql](../sql/07_pregunta_negocio.sql)).
- Usa **dos fuentes**:
  - **Oracle** aporta la consulta, la fecha y hora, el paciente, el **médico** y la **duración** (`Hora_fin − Fecha_historia`, atributos del Avance 2).
  - **MongoDB** aporta la **clínica**, la especialidad, la modalidad y el **costo** de la atención.
- Apoya el análisis de **ocupación y demanda por especialidad**: la columna `minutos_ocupados` por médico y clínica muestra cómo distribuir médicos y horarios entre las sedes.

## 2. Roles del equipo (propuesta, confirmar en el tablero)

| Rol | Integrante | Responsabilidad en la Semana 1 |
|---|---|---|
| Arquitectura | _por asignar_ | Pregunta de negocio, Figura 1, decisión full/incremental |
| Datos | _por asignar_ | Ingesta, perfilado, limpieza, tabla curada |
| Seguridad | _por asignar_ | RDS: IP restringida, cifrado, `.gitignore` sin credenciales |
| Operación | _por asignar_ | Alerta de presupuesto, bitácora de ejecuciones, evidencias |
| Integrador | _por asignar_ | Repositorio, tablero, que todo se ejecute siguiendo el README |

Integrantes: Matías Ruiz Decourt · Helen Darlin Rios Gutierrez · Miguel Angelo Mendoza Coronado · Diego Aron Dell Fernandez · Mikaela Gutierrez Urquiza.

## 3. Figura 1 — Arquitectura híbrida

```mermaid
flowchart LR
    subgraph FUENTES["Fuentes (Avances 1 a 3)"]
        O1[("Oracle (local)<br/>Pacientes · Tabla_historias_clinicas<br/>PKG_GESTION_CONSULTAS · TRG_VALIDA_HORARIO_CONSULTA")]
        M1[("MongoDB Atlas<br/>historiales_telemedicina<br/>resultados_laboratorio")]
        R1[("Redis Cloud<br/>signos_vitales_monitoreo<br/>(no se usa)")]
        CSV["CSV en el equipo del estudiante<br/>DBeaver / mongoexport"]
        O1 -- "FULL / WHERE ORA_ROWSCN > marca" --> CSV
        M1 -- "FULL / fecha_registro > marca" --> CSV
    end

    subgraph AWS["AWS · Amazon RDS para PostgreSQL (cifrado, solo IP del equipo)"]
        A["aterrizaje.*<br/>(CSV tal cual)"]
        I["ingesta.*<br/>+ control_ingesta<br/>+ bitacora_ingesta"]
        L["limpieza.*_limpia<br/>limpieza.*_rechazados"]
        E["limpieza.etapa_consultas"]
        C[("curada.CONSULTAS_CURADA")]
        X["curada.errores_carga"]
        A --> I --> L --> E --> C
        C -.-> X
    end

    CSV -- "importación DBeaver<br/>conexión TLS" --> A
    R1 -. "opcional" .-> CSV
```

| Parte | Dónde está | Quién la administra |
|---|---|---|
| Oracle (esquema, paquete, trigger) y exportación a CSV | Local (equipo del estudiante) | El equipo |
| MongoDB Atlas / Redis Cloud (servicios de los Avances 3) | Nube del proveedor | El proveedor administra el servicio; el equipo, los datos |
| Instancia RDS, almacenamiento, copias automáticas, parches del motor | Nube (AWS) | AWS |
| Esquemas, tablas, funciones, reglas de limpieza, usuarios y roles, regla de entrada, presupuesto | Nube (AWS) | El equipo |

## 4. Fuentes: carga full o incremental

| Fuente | Motor | Carga | Marca de agua | Justificación |
|---|---|---|---|---|
| `Pacientes` (`TIPO_PACIENTE`) | Oracle | **FULL** | — | Es un maestro pequeño que **se modifica en el lugar** (el CRUD del Avance 1 actualiza el grupo sanguíneo y los contactos) y no tiene columna de auditoría. Reemplazarlo completo es barato y siempre refleja el estado actual. |
| `Tabla_historias_clinicas` | Oracle | **INCREMENTAL** | `ORA_ROWSCN` | Es la tabla transaccional. **No sirve `Id_historia`**: `agendar` recibe el Id desde afuera (por ejemplo, la 3001 de las pruebas), así que no crece con el tiempo. **Tampoco sirve `Fecha_historia`**: `reprogramar` la cambia y `cerrar_consulta` modifica filas ya existentes. `ORA_ROWSCN` es el número de cambio del último COMMIT que tocó la fila: sube con cada INSERT y UPDATE y no exige modificar la tabla de origen. En RDS se hace **UPSERT** por `Id_historia`. |
| `historiales_telemedicina` | MongoDB | **INCREMENTAL** | `fecha_registro` | Un documento por atención, que se registra una sola vez. `fecha_registro` es la hora del sistema, no la escribe el usuario. Una corrección se registra como documento nuevo y la limpieza conserva el más reciente. |
| `resultados_laboratorio` | MongoDB | **FULL** | — | Su único campo de fecha (`fecha`) es un **día escrito como texto** (`AAAA-MM-DD`): con `>` se perderían resultados del mismo día y con `>=` se releerían. Además es pequeña. |
| `signos_vitales_monitoreo` | Redis | No se usa | — | No aporta a la pregunta de negocio (es opcional en la guía). |

### Cómo funciona la ingesta ([sql/01_funciones_ingesta.sql](../sql/01_funciones_ingesta.sql))

1. Se lee la marca en `ingesta.control_ingesta` y se exporta desde la fuente **solo lo que la supera**. Si no hay cambios, el CSV llega vacío: **no se lee nada**.
2. El CSV se importa en `aterrizaje.*` con el asistente de DBeaver.
3. `SELECT * FROM ingesta.cargar_xxx();` escribe en `ingesta.*` con **doble barrera** contra duplicados: el filtro por marca de agua y `ON CONFLICT` sobre la clave primaria. Las historias usan UPSERT, que solo actualiza si el SCN es mayor; telemedicina usa `DO NOTHING`. Después actualiza la marca, escribe una fila en `bitacora_ingesta` (con leídas, insertadas, actualizadas y destino) y vacía `aterrizaje`.
4. Si se importa dos veces el mismo CSV, la función lo lee pero **no inserta ni actualiza nada**.

**Límite conocido (comprobado en la ejecución real):** `ORA_ROWSCN` se registra por bloque, así que las filas que comparten bloque con una modificada reciben un SCN nuevo y vuelven a exportarse (en la corrida 2 salieron las 40 historias, no solo las 11 nuevas o cambiadas). No duplica nada, porque se hace UPSERT por clave, y la función solo actualiza si **el contenido cambió**: por eso la bitácora registra 10 nuevas + 1 actualizada. La alternativa sería crear la tabla con `ROWDEPENDENCIES` (SCN por fila), lo que exige recrearla en el origen. Si se borra una historia en Oracle, la incremental no lo detecta; eso queda para el plan de mantenimiento.

## 5. Tabla curada `CONSULTAS_CURADA`

Tiene una fila por consulta. Clave primaria `id_consulta` = Oracle `Id_historia` = MongoDB `id_consulta`.

| Columna | Origen | Obligatoria |
|---|---|---|
| `id_consulta` | Oracle `Id_historia` | Sí (PK) |
| `fecha`, `hora_inicio` | Oracle `Fecha_historia` | Sí |
| `id_paciente`, `paciente` | Oracle `DEREF(Ref_paciente)` + `Pacientes` | Sí |
| `medico` | Oracle `Medico` (Avance 2) | Sí |
| `duracion_min` | Oracle `Hora_fin − Fecha_historia`, entre 5 y 240 | Sí |
| `especialidad`, `modalidad` | MongoDB `historiales_telemedicina` | Sí |
| `clinica`, `ciudad` | MongoDB `clinica` + catálogo `limpieza.clinicas` | Sí |
| `costo_bs` | MongoDB `costo_bs`, mayor que 0 | Sí |
| `estudios_lab` | MongoDB `resultados_laboratorio` (conteo) | Sí (0 si no tiene) |

**Decisión:** Oracle no registra en qué clínica se atendió la consulta ni cuánto costó. Ese dato lo aporta `historiales_telemedicina`, con un documento por consulta. Por eso la tabla curada siempre une Oracle con MongoDB.

**Requisito previo:** `Tipo_historia_clinica` debe tener `Medico` y `Hora_fin`, igual que en `PACKAGE_MEDISALUD.sql`. Se comprueba con [fuentes/oracle/00_verificar_estructura.sql](../fuentes/oracle/00_verificar_estructura.sql).

## 6. Instancia Amazon RDS (Laboratorio 1): verificación

| Control | Cómo verificarlo | Evidencia |
|---|---|---|
| Motor PostgreSQL, sin acceso público abierto | Consola RDS → la instancia → *Connectivity & security* | captura |
| Regla de entrada solo con la IP del equipo (`x.x.x.x/32`, puerto 5432), nunca `0.0.0.0/0` | EC2 → Security Groups → *Inbound rules* | captura |
| Cifrado de almacenamiento activo | RDS → *Configuration* → *Encryption: Enabled* | captura |
| Conexión TLS desde DBeaver | Conexión → SSL → `require`; en SQL: `SELECT ssl FROM pg_stat_ssl WHERE pid = pg_backend_pid();` debe dar `t` | captura |
| Alerta de presupuesto | Billing → Budgets → presupuesto mensual con alerta por correo | captura |

```powershell
aws rds describe-db-instances --query "DBInstances[].{id:DBInstanceIdentifier,motor:Engine,cifrado:StorageEncrypted,publico:PubliclyAccessible,sg:VpcSecurityGroups[].VpcSecurityGroupId}"
aws ec2 describe-security-groups --group-ids <sg-id> --query "SecurityGroups[].IpPermissions"
aws budgets describe-budgets --account-id <cuenta>
```
