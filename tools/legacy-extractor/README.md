# Legacy extractor template

Este directorio contiene una plantilla operativa para implementar la parte que falta fuera de BC SaaS: leer tablas custom de NAV legacy y publicar payloads normalizados en el staging de Business Central.

## Componentes recomendados

- `manifest.json`: definición por tabla origen/destino y mapeo de campos.
- `extract-nav-custom-to-bc.ps1`: script base para ejecutar la extracción desde una VM, agente DevOps o runbook.
- Secretos: deben venir de variables de entorno, Azure Key Vault o el gestor corporativo de secretos.

## Variables esperadas

- `BC_TENANT_ID`: tenant Entra ID.
- `BC_CLIENT_ID`: app registration usada por el extractor.
- `BC_CLIENT_SECRET`: secreto/certificado de la app registration.
- `BC_ENVIRONMENT`: entorno BC, por ejemplo `Production` o `Sandbox`.
- `BC_COMPANY_ID`: identificador de compañía BC.
- `NAV_SQL_CONNECTION_STRING`: cadena de conexión de solo lectura a SQL Server NAV o réplica de migración.

## Ejecución prevista

```powershell
./extract-nav-custom-to-bc.ps1 -ManifestPath ./manifest.json -WhatIfRun
./extract-nav-custom-to-bc.ps1 -ManifestPath ./manifest.json
```

La primera ejecución debe ser siempre en modo simulación para revisar conteos y payloads generados antes de publicar en SaaS.
