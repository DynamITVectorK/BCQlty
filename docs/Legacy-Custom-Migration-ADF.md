# Puente con Azure Data Factory para migrar tablas custom NAV legacy a BC SaaS

## Recomendación

Sí: Azure Data Factory encaja mejor como puente que un extractor propio cuando el objetivo es mover tablas custom desde NAV legacy a Business Central SaaS después de la migración estándar. ADF aporta conectores, orquestación, reintentos, trazabilidad de ejecuciones, Key Vault, Integration Runtime y capacidad de transformar datos sin meter conectividad legacy dentro de BC SaaS.

La arquitectura propuesta queda así:

```text
NAV legacy SQL / export / OData
        |
        |  Self-hosted Integration Runtime si el origen está on-premises
        v
Azure Data Factory
        |
        |  bronze: copia fiel del origen
        |  silver: normalización + mapeos + validaciones
        |  gold: payload listo para BC staging
        v
Azure SQL staging / ADLS Gen2 staging
        |
        |  llamada HTTP/OData/API a Business Central SaaS
        v
BC SaaS tabla de staging funcional
        |
        v
Revisión + proceso AL de promoción a tablas destino
```

## Principios de diseño

- **BC SaaS no lee NAV directamente**: ADF es el único puente técnico hacia el legacy.
- **Separar extracción de promoción**: ADF extrae, normaliza y carga staging; BC revisa y decide cuándo traspasar a destino.
- **Trabajar por manifiesto**: cada tabla custom se describe con origen, clave primaria, destino y reglas de mapeo.
- **Cargas idempotentes**: el identificador funcional debe ser `MigrationRunId + SourceCompany + SourceTableId + SourcePrimaryKey`.
- **Evidencia antes de promoción**: ADF debe dejar conteos, errores, hashes y payloads para auditoría.
- **No tocar tablas destino directamente desde ADF salvo excepción aprobada**: el traspaso final debe estar en BC para respetar validaciones y lógica de negocio.

## Componentes Azure

1. **Azure Data Factory**
   - Pipeline maestro por oleada.
   - Pipelines hijos por tabla o grupo funcional.
   - Datasets parametrizados para NAV SQL, staging y BC API.

2. **Self-hosted Integration Runtime**
   - Necesario si NAV SQL está on-premises o en red privada.
   - Debe ejecutarse cerca del origen para reducir latencia.
   - La cuenta usada contra SQL debe ser de solo lectura.

3. **Azure Key Vault**
   - Secretos de SQL legacy.
   - Client secret/certificado de la app registration para BC.
   - Connection strings de staging.

4. **Staging técnico Azure**
   - Opción preferida: Azure SQL si se quiere consultar/reconciliar fácilmente.
   - Opción alternativa: ADLS Gen2 si se quieren ficheros parquet/json y bajo coste.

5. **Business Central SaaS**
   - Tabla de staging funcional en una extensión BC.
   - API page o codeunit web service para recibir registros validados desde ADF.
   - Proceso AL de revisión/promoción.

## Zonas de datos

### Bronze

Copia técnica del origen con mínima transformación. Sirve para evidencia y repetición.

Campos mínimos recomendados:

- `MigrationRunId`
- `SourceCompany`
- `SourceTableId`
- `SourceTableName`
- `SourcePrimaryKey`
- `ExtractedAt`
- `RawPayload`
- `PayloadHash`

### Silver

Datos normalizados y validados contra reglas comunes.

Ejemplos:

- Fechas ISO.
- Decimales con punto.
- Booleanos normalizados.
- Opciones NAV convertidas a códigos funcionales.
- Textos recortados a longitudes máximas conocidas.

### Gold

Payload final que se enviará a BC SaaS.

Campos mínimos recomendados:

- `MigrationRunId`
- `BatchNo`
- `SourceCompany`
- `SourceTableId`
- `SourcePrimaryKey`
- `TargetTableId`
- `TargetTableName`
- `PayloadJson`
- `PayloadHash`
- `ValidationStatus`
- `ValidationMessage`

## Diseño de pipelines

> Nota de revisión: los JSON en `docs/adf` son plantillas de arranque, no ARM completo listo para desplegar. Hay que enlazarlos a datasets, linked services, data flows y Key Vault concretos del tenant antes de importarlos en ADF.

### Pipeline maestro: `pl_nav_custom_to_bc_master`

Responsabilidades:

1. Crear `MigrationRunId`.
2. Leer manifiesto de tablas a migrar.
3. Ejecutar pipeline hijo por cada tabla activa.
4. Consolidar conteos.
5. Detener carga a BC si hay errores bloqueantes.
6. Generar resumen de ejecución.

### Pipeline hijo: `pl_nav_custom_table_to_bc_staging`

Parámetros:

- `migrationRunId`
- `batchNo`
- `sourceCompany`
- `sourceTableId`
- `sourceTableName`
- `sourceQuery`
- `sourcePrimaryKeyColumns`
- `targetTableId`
- `targetTableName`
- `fieldMap`

Actividades:

1. `Copy_Bronze_From_NAV`: copia desde NAV SQL/OData hacia bronze.
2. `DataFlow_Normalize_To_Silver`: normaliza tipos y nombres funcionales.
3. `DataFlow_Build_Gold_Payload`: genera `PayloadJson` y `PayloadHash`.
4. `Validate_Gold`: separa válidos y errores.
5. `Lookup_Gold_Valid_Rows`: lee solo los registros `Gold` válidos que se van a publicar.
6. `ForEach_Post_Valid_Row` / `Post_To_BC_Staging`: envía cada payload válido a BC SaaS por API con control de paralelismo.
7. `Write_Run_Audit`: registra conteos y errores.

## Manifiesto de tablas

El manifiesto debería vivir versionado y parametrizar el pipeline:

```json
{
  "batchNo": "NAVCUSTOM-001",
  "sourceCompany": "CRONUS España S.A.",
  "tables": [
    {
      "enabled": true,
      "sourceTableId": 50000,
      "sourceTableName": "Expedientes",
      "sourceQuery": "select [No_], [Customer No_], [Posting Date], [Amount] from [CRONUS España S_A_$Expedientes]",
      "sourcePrimaryKeyColumns": ["No_"],
      "targetTableId": 50100,
      "targetTableName": "Customer Case",
      "fieldMap": {
        "No_": "legacyNo",
        "Customer No_": "customerNo",
        "Posting Date": "postingDate",
        "Amount": "amount"
      }
    }
  ]
}
```

## Publicación a Business Central

ADF debe publicar únicamente registros `Gold` con `ValidationStatus = Valid`.

Opciones:

1. **API page de staging en BC**: recomendada para ADF porque el Web activity puede hacer `POST` con OAuth2.
2. **Azure Function intermedia**: recomendada si el payload supera límites cómodos de OData/API, si se necesitan reintentos avanzados o si BC exige lógica de empaquetado.
3. **Fichero en Blob + importación BC**: alternativa para cargas masivas donde se prefiera operación manual/controlada.

Para empezar, la recomendación es **ADF -> API page staging BC**. Si aparecen límites de tamaño o throttling, introducir una Azure Function entre ADF y BC sin cambiar la lógica de extracción.

En la revisión de la plantilla se evita publicar directamente `output` de un data flow completo: ADF debe materializar `Gold`, leer filas válidas y publicar cada payload con `ForEach` o con un sink REST equivalente. También se evita construir la URL con referencias a `linkedService()` dentro del body del Web activity; los datos del endpoint de BC se pasan como parámetros del pipeline o se resuelven desde Key Vault/linked services antes de llamar a BC.

## Idempotencia y reintentos

- ADF debe calcular `PayloadHash` por registro.
- Antes de publicar, consultar si ya existe la combinación `BatchNo + SourceTableId + SourcePrimaryKey`.
- Si existe y el hash es igual, marcar como `Skipped`.
- Si existe y está `Promoted`, no actualizar.
- Si existe y está pendiente, permitir actualización solo con decisión configurada.
- Reintentos HTTP deben usar backoff exponencial para evitar throttling en BC.

## Validaciones recomendadas en ADF antes de enviar a BC

- Clave primaria origen no vacía.
- Campos obligatorios del destino informados.
- Fechas convertibles a ISO.
- Decimales convertibles.
- Longitud máxima de códigos/textos.
- Catálogos básicos ya migrados: clientes, proveedores, productos, dimensiones.
- Duplicados dentro del mismo lote.

## Auditoría mínima

Crear una tabla o fichero de auditoría con:

- `MigrationRunId`
- `PipelineRunId`
- `BatchNo`
- `SourceTableId`
- `ReadCount`
- `ValidCount`
- `InvalidCount`
- `PostedCount`
- `SkippedCount`
- `ErrorCount`
- `StartedAt`
- `FinishedAt`
- `Status`
- `ErrorSummary`

## Plan de implementación por fases

### Fase 1: Prueba de concepto

- Elegir una tabla custom pequeña.
- Crear Self-hosted Integration Runtime.
- Copiar a bronze.
- Generar gold JSON.
- Publicar a una tabla staging de BC en sandbox.
- Reconciliar conteos NAV vs ADF vs BC.

### Fase 2: Industrialización

- Manifiesto versionado para varias tablas.
- Auditoría centralizada.
- Reintentos y control de throttling.
- Validaciones funcionales comunes.
- Dashboard de ejecución.

### Fase 3: Operación de oleada real

- Congelar ventana de extracción.
- Ejecutar pipeline maestro.
- Revisar errores.
- Cargar staging final.
- Validar funcionalmente en BC.
- Promover a destino desde BC.

## Decisión pendiente

Antes de implementar objetos definitivos en BC hay que decidir el formato de entrada:

- Un registro de staging por fila legacy con `PayloadJson`.
- Tablas de staging específicas por entidad funcional.
- Modelo híbrido: staging técnico genérico en Azure SQL y staging funcional específico en BC.

Mi recomendación es el **modelo híbrido**: ADF deja todo trazable en Azure SQL/ADLS y solo envía a BC lo que negocio necesita revisar/promover.
