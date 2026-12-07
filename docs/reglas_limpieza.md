# Perfilado y reglas de limpieza — MediSalud Integral

Las consultas de perfilado están en [sql/03_perfilado.sql](../sql/03_perfilado.sql) y la implementación en [sql/04_limpieza.sql](../sql/04_limpieza.sql).

**Principio:** se **corrige** lo que tiene una sola interpretación posible (formato, mayúsculas, alias conocidos). Se **rechaza** lo que obligaría a inventar un dato (un costo negativo, un médico vacío, una clínica que no es de la red). Cada fila rechazada lleva **un solo motivo**: el primero que se cumple en el orden de prioridad de abajo.

## 1. Hallazgos del perfilado (datos de prueba, lotes 1 y 2)

| Fuente | Filas | Hallazgo |
|---|---|---|
| Pacientes | 15 | 1 nombre con espacios extra y en minúsculas (`"  maria   lopez  "`); 1 fecha de nacimiento en el futuro (2030) |
| Historias clínicas | 40 | 1 REF colgante (paciente 99 borrado → `id_paciente` nulo); 1 `Fecha_historia` nula; 1 consulta agendada para 2027 (todavía no atendida); 1 sin médico; 1 con `Hora_fin` anterior al inicio; 1 médico con espacios y minúsculas; 1 de un paciente inválido. Las tres primeras sin médico, sin fecha o con hora inválida se cargaron fuera de `PKG_GESTION_CONSULTAS`, que las habría impedido. |
| historiales_telemedicina | 40 | 1 consulta con 2 documentos (duplicado); costo con coma decimal (`"150,50"`); alias de clínica (`"cbba centro"`); especialidad en mayúsculas; costo negativo; clínica fuera de la red (`"La Paz Sur"`); modalidad no válida (`"domicilio"`); documento de una consulta que no existe en Oracle (1099) |
| resultados_laboratorio | 11 | categoría en minúsculas (`"imagenologia"`); resultado de una historia inexistente (1099) |
| Entre fuentes | — | la consulta 1022 no tiene ningún documento de atención en MongoDB |

## 2. Reglas por fuente

### Pacientes (Oracle)
| Tipo | Regla |
|---|---|
| Corrige | Nombre: quitar espacios extra y poner mayúscula inicial (`"  maria   lopez  "` → `Maria Lopez`). Grupo sanguíneo en mayúsculas. |
| Rechaza (en orden) | `ID_INVALIDO` → `NOMBRE_NULO` → `FECHA_NACIMIENTO_INVALIDA` → `FECHA_NACIMIENTO_FUERA_DE_RANGO` (futura o anterior a 1900) → `GRUPO_SANGUINEO_INVALIDO` |

### Historias clínicas (Oracle) — la consulta
| Tipo | Regla |
|---|---|
| Corrige | Médico sin espacios extra y con mayúscula inicial (`"  dra. elena  paz "` → `Dra. Elena Paz`). Espacios extra en el motivo. |
| Calcula | `duracion_min = Hora_fin − Fecha_historia` en minutos. |
| Rechaza (en orden) | `ID_INVALIDO` → `PACIENTE_INEXISTENTE` (REF colgante) → `FECHA_NULA` → `FECHA_FORMATO_INVALIDO` → `CONSULTA_FUTURA` (agendada, todavía no atendida) → `FECHA_FUERA_DE_RANGO` (antes de 2020) → `MEDICO_NULO` → `DURACION_INVALIDA` (sin `Hora_fin`, fin ≤ inicio o fuera de 5 a 240 min) → `PACIENTE_RECHAZADO` |

`CONSULTA_FUTURA` no es un error de la fuente: es una consulta agendada con `agendar`. Queda fuera de la curada hasta que pase su fecha y tenga atención registrada. Como la limpieza se recalcula sobre toda la zona de ingesta, entrará sola en una ejecución posterior.

### historiales_telemedicina (MongoDB) — la atención
| Tipo | Regla |
|---|---|
| Corrige | Costo con coma decimal → número (`"150,50"` → `150.50`). Alias de clínica → nombre oficial según `limpieza.clinicas_alias` (`"cbba centro"` → `Cochabamba Centro`). Especialidad con mayúscula inicial (`"MEDICINA GENERAL"` → `Medicina General`). Modalidad en minúsculas. |
| Rechaza (en orden) | `ID_CONSULTA_INVALIDO` → `CONSULTA_INEXISTENTE` (no existe en Oracle) → `DUPLICADO` (se conserva el documento con `fecha_registro` más reciente, que es la última corrección) → `ESPECIALIDAD_NULA` → `CLINICA_DESCONOCIDA` → `MODALIDAD_INVALIDA` → `COSTO_INVALIDO` (no numérico, ≤ 0 o > 5000 Bs) |

### resultados_laboratorio (MongoDB)
| Tipo | Regla |
|---|---|
| Corrige | Categoría con otras mayúsculas → valor oficial (`"imagenologia"` → `Imagenologia`). |
| Rechaza (en orden) | `HISTORIA_NULA` → `HISTORIA_INEXISTENTE` → `CATEGORIA_INVALIDA` |

### Nivel consulta (al integrar en la tabla de etapa)
| Motivo | Cuándo |
|---|---|
| Motivo de la historia | La historia ya se rechazó en la limpieza de Oracle (se copia su motivo). |
| `SIN_ATENCION_VALIDA` | La historia está limpia, pero no tiene un documento de atención válido en MongoDB. Sin clínica ni costo no puede entrar a la curada. El detalle dice qué documento se rechazó y por qué, o que no existe ninguno. |

## 3. Resultado (prueba local, lotes 1 + 2)

| Nivel | Origen | Limpias / curadas | Rechazadas |
|---|---|---|---|
| **Consultas (reconciliación principal)** | **40** | **30** | **10** |
| Pacientes | 15 | 14 | 1 |
| Historias | 40 | 34 | 6 |
| Telemedicina | 40 | 35 | 5 |
| Laboratorio | 11 | 10 | 1 |

`40 = 30 + 10` ✔ — salida completa de la ejecución real en [evidencias/rds/](evidencias/rds/) (reconciliación en `E2_06_reconciliacion.txt`).
