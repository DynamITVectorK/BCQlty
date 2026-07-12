# Extracción fuera de BC SaaS para tablas custom NAV legacy

## Decisión de arquitectura

Business Central SaaS no debe conectarse directamente a SQL Server legacy ni ejecutar componentes COM/ADO. La extracción debe vivir fuera de BC SaaS en un componente controlado por el proyecto, normalmente una de estas opciones:

1. **Job temporal en una VM/on-premises**: recomendado para proyectos de migración puntuales. Lee SQL Server de NAV legacy y empuja JSON a BC SaaS.
2. **Azure Function / Container App**: recomendado si hay varias oleadas, reintentos programados o conectividad privada con VPN/ExpressRoute.
3. **Integration Runtime / ETL**: recomendado si ya existe Azure Data Factory, SSIS o una herramienta corporativa de integración.
4. **Exportación plana firmada**: alternativa cuando no se permite conexión directa desde el extractor; NAV/SQL genera CSV/JSON y el extractor solo valida y publica en BC.

El patrón recomendado para este repositorio es **extractor externo + staging SaaS**: el extractor transforma cada registro custom legacy a un payload JSON funcional y lo publica en una tabla de staging de BC. La extensión BC solo almacena, revisa y promueve; no conoce cómo conectarse al origen.

## Flujo operativo

1. Crear un lote en BC SaaS (`BQL Legacy Migr. Batch`).
2. Ejecutar el extractor contra una lista cerrada de tablas custom NAV.
3. Para cada tabla:
   - Leer por clave primaria en orden estable.
   - Convertir tipos NAV/SQL a tipos JSON neutros.
   - Resolver nombres de campos legacy a nombres funcionales.
   - Añadir metadatos: compañía origen, tabla origen, clave primaria, tabla destino.
   - Publicar una línea de staging en BC SaaS.
4. Revisar las líneas en BC SaaS.
5. Promover solo líneas aceptadas con suscriptores AL por tabla destino.

## Estrategias de lectura del origen

### SQL Server NAV on-premises

Usar esta opción cuando el equipo de migración tiene acceso de solo lectura a la base de datos NAV. El extractor debe:

- Usar una cuenta SQL o Windows con permisos `SELECT` limitados a las tablas necesarias.
- Leer por lotes (`TOP`/paginación por clave) para no bloquear producción.
- Evitar `NOLOCK` si la consistencia es más importante que la velocidad.
- Registrar el último checkpoint por tabla y clave primaria.
- Ejecutarse preferiblemente contra una copia restaurada o réplica de migración.

### OData / SOAP NAV

Usar esta opción cuando SQL directo no está permitido. Es más lento, pero mantiene la lógica de publicación NAV y permisos de aplicación.

- Publicar pages/query objects temporales en NAV legacy para las tablas custom.
- Consumir OData con paginación.
- Mapear campos publicados a payload JSON funcional.

### Exportación plana

Usar esta opción cuando no se puede conectar desde el extractor al legacy.

- Exportar CSV/JSON desde NAV o SQL.
- Calcular hash del fichero y guardarlo como evidencia.
- Validar encoding, separadores y conteos antes de publicar en BC.

## Contrato de configuración del extractor

El extractor debe trabajar con un manifiesto por tabla para no codificar reglas dentro del script:

```json
{
  "batchNo": "NAVCUSTOM-001",
  "sourceSystem": "NAV2016-SQL",
  "sourceCompany": "CRONUS España S.A.",
  "tables": [
    {
      "sourceTableId": 50000,
      "sourceSqlName": "CRONUS España S_A_$Expedientes",
      "sourcePrimaryKey": ["No_"],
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

## Publicación hacia BC SaaS

El extractor puede publicar de dos formas:

1. **API page/OData en BC**: opción preferida cuando se quiere una carga trazable y sencilla de operar desde fuera.
2. **Codeunit expuesto como SOAP/OData action**: opción válida si se necesita encapsular lógica de creación de lote y líneas.

La autenticación debe hacerse con OAuth2/Entra ID usando una app registration, nunca con usuario interactivo para procesos desatendidos.

## Reglas de idempotencia

Para poder relanzar una extracción sin duplicar datos:

- La clave natural de una línea debe ser `Batch No.` + `Source Table ID` + `Source Primary Key`.
- El extractor debe poder comparar si la línea ya existe antes de insertarla.
- Si se permite recarga, solo debe actualizar líneas en estado `New`, `Validated` o `Error`; nunca sobrescribir líneas `Accepted` o `Promoted` sin decisión funcional.
- Guardar un hash del payload ayuda a detectar cambios entre ejecuciones.

## Validaciones previas a la publicación

El extractor debe validar antes de llamar a BC:

- Campos obligatorios de origen presentes.
- Clave primaria no vacía.
- Fechas en formato ISO `yyyy-MM-dd`.
- Decimales usando punto como separador.
- Códigos recortados a longitudes de BC destino cuando se conozcan.
- Referencias a maestros ya migrados cuando sea posible comprobarlo.

## Seguridad y auditoría

- Ejecutar con credenciales de solo lectura en NAV/SQL.
- Guardar logs con lote, tabla, clave origen, resultado y correlation id de BC.
- No escribir secretos en logs.
- Mantener manifiestos de extracción versionados.
- Conservar evidencias de conteo: registros leídos, publicados, rechazados y errores.
