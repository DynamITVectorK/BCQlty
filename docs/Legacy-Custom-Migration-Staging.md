# Legacy custom table migration staging framework

## Objetivo

Este diseño cubre una migración complementaria para datos custom de NAV legacy hacia Business Central SaaS cuando la migración estándar de Microsoft ya ha terminado. El flujo no intenta reabrir la migración estándar: extrae datos custom desde el sistema origen, los normaliza en una tabla de staging de BC SaaS, permite revisión funcional y ejecuta una promoción controlada hacia las tablas destino.

## Arquitectura propuesta

1. **Extracción fuera de BC SaaS**: un proceso externo lee NAV legacy mediante SQL, OData, web services o exportaciones planas. En SaaS no se debe depender de Automation, ADO ni acceso SQL directo desde AL.
2. **Carga a staging**: el extractor llama a una API/page/codeunit expuesta en BC o genera un paquete que se importa. Cada fila se almacena con metadatos de origen, destino y un payload JSON con el registro normalizado.
3. **Revisión**: usuarios clave validan las filas en la página `BQL Legacy Migr. Staging`, marcan filas como aceptadas o rechazadas y documentan observaciones.
4. **Promoción**: el codeunit `BQL Legacy Migration Mgt.` recorre únicamente filas aceptadas y publica el evento `OnPromoteStagingEntry`. Extensiones específicas de cada tabla se suscriben al evento, transforman el JSON y escriben en las tablas destino.
5. **Trazabilidad**: las filas conservan clave primaria de origen, tabla origen, tabla destino, estado, usuario/fecha de importación y usuario/fecha de promoción.

## Objetos incluidos

- Tabla `90100 BQL Legacy Migr. Batch`: cabecera de lote de migración.
- Tabla `90101 BQL Legacy Migr. Staging`: líneas de staging con payload JSON y estado de revisión/promoción.
- Página `90100 BQL Legacy Migr. Batches`: administración de lotes.
- Página `90101 BQL Legacy Migr. Staging`: revisión operativa de registros importados.
- Codeunit `90100 BQL Legacy Migration Mgt.`: API interna para crear lotes, insertar payloads, aceptar/rechazar y promover registros aceptados.

## Contrato de integración

El payload JSON debe contener nombres funcionales estables, no nombres técnicos dependientes de la tabla legacy. Recomendación:

```json
{
  "sourceCompany": "CRONUS NAV",
  "sourceTableId": 50000,
  "sourcePrimaryKey": "EXP-0001",
  "fields": {
    "legacyNo": "EXP-0001",
    "customerNo": "10000",
    "postingDate": "2026-07-12",
    "amount": 1250.75
  }
}
```

## Promoción a tablas destino

La promoción se debe implementar por tabla destino mediante suscriptores al evento `OnPromoteStagingEntry`. El suscriptor debe:

- Comprobar `Target Table ID` o `Target Table Name`.
- Parsear el payload JSON.
- Validar datos maestros ya migrados por el flujo estándar.
- Usar `Validate` en campos con lógica de negocio.
- Devolver `Promoted := true` solo cuando la escritura destino haya terminado correctamente.
- Escribir errores funcionales en la fila de staging si se añade una capa de validación específica.

## Estados recomendados

- `New`: registro importado pendiente de validación.
- `Validated`: validado por reglas automáticas.
- `Accepted`: aprobado para promoción.
- `Rejected`: descartado por revisión funcional.
- `Promoted`: traspasado a la tabla destino.
- `Error`: bloqueado por error técnico o funcional.

## Consideraciones SaaS

- No usar SQL directo desde AL en SaaS.
- Mantener la extracción en un componente externo o en APIs publicadas.
- Diseñar cargas idempotentes usando `Source Table ID` + `Source Primary Key` + `Batch No.`.
- Promover por lotes pequeños y auditables.
- Separar staging genérico de transformaciones específicas por tabla para evitar acoplar todos los legados custom en un único proceso.
