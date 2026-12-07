# =====================================================================
# MediSalud Integral - Avance Final - E1
# 04_exportar.ps1 : exportacion de MongoDB (Atlas) a CSV con mongoexport
#
# Requiere MongoDB Database Tools (mongoexport) en el PATH.
# La cadena de conexion de Atlas NO se guarda en el repositorio: se pasa al ejecutar.
# Uso:
#   .\04_exportar.ps1 -Uri "mongodb+srv://USUARIO@CLUSTER.mongodb.net" `
#                     -MarcaTelemedicina "1900-01-01T00:00:00.000Z" -Carpeta ..\..\datos\export
# (mongoexport pide la contrasena si no va en la URI)
# La marca de agua se lee en RDS:
#   SELECT marca_agua FROM ingesta.control_ingesta WHERE fuente = 'mongo.historiales_telemedicina';
# Alternativa sin consola: en MongoDB Compass, Export Collection -> CSV, con el
# mismo filtro y los mismos campos.
# =====================================================================
param(
    [Parameter(Mandatory = $true)] [string] $Uri,
    [Parameter(Mandatory = $true)] [string] $MarcaTelemedicina,
    [string] $Carpeta = ".",
    [string] $Base = "medisalud_u3_semana2"
)

New-Item -ItemType Directory -Force $Carpeta | Out-Null

# INCREMENTAL: solo documentos registrados despues de la marca de agua.
# Si no hay documentos nuevos, el CSV queda solo con el encabezado.
$filtro = '{ "fecha_registro": { "$gt": { "$date": "' + $MarcaTelemedicina + '" } } }'
mongoexport --uri=$Uri --db=$Base --collection=historiales_telemedicina `
    --type=csv `
    --fields="_id,id_consulta,id_paciente,modalidad,especialidad,clinica,costo_bs,fecha_registro" `
    --query=$filtro `
    --sort='{ "fecha_registro": 1 }' `
    --out="$Carpeta\mongo_historiales_telemedicina.csv"

# FULL: la coleccion completa (su campo fecha es un dia escrito como texto, no sirve de marca).
mongoexport --uri=$Uri --db=$Base --collection=resultados_laboratorio `
    --type=csv `
    --fields="_id,id_paciente,id_historia,categoria,nombre,fecha" `
    --sort='{ "_id": 1 }' `
    --out="$Carpeta\mongo_resultados_laboratorio.csv"
