# Validación local de contratos e integridad

Fecha: 08/12/2026. Repositorio AlexC-0/sincronizacion-clientes, rama main. Base contrastada: `61156adbb8e172bf6f35254092d300da61285630`.

## Compilación y pruebas ejecutadas

Copia nueva de las fuentes de trabajo bajo `.local`, sin `.env`, dependencias ni datos de la demostración. Versiones ejecutadas: Node.js 24.13.0, npm 11.6.2 y PostgreSQL 17.7.

Desde la copia:

~~~powershell
npm.cmd ci --ignore-scripts --no-audit --no-fund
npm.cmd run build
npm.cmd test
~~~

Instalación correcta: 18 paquetes. Compilación TypeScript correcta. Suite: **12 pruebas HTTP/PostgreSQL correctas, 0 fallidas, 0 omitidas**, duración 1766,0568 ms.

Se creó un clúster en un directorio nuevo, con puerto libre `58145` y escucha exclusiva en `127.0.0.1`. Antes de crear la base se contrastó `SHOW data_directory` con el directorio de esa copia. Se creó únicamente `sincronizacion_test`; el `.env` exclusivo de la copia contenía su `TEST_DATABASE_URL`. La suite migró esa base, arrancó su propio servidor en loopback y truncó únicamente sus tablas de pruebas. El clúster se detuvo al terminar.

Las pruebas acreditan alta y actualización, teléfono vacío/nulo, repetición sin reescritura, dos esperas SQL simultáneas, UUID reutilizado, versiones fuera de orden, operaciones concurrentes, rechazos consultables, autenticación y límites, reversión transaccional si falla el recibo, respuesta perdida tras commit y operación no recibida. No equivalen a dos clics reales simultáneos en Salesforce.

## Contratos contrastados

| Contrato | Fuentes contrastadas y resultado |
| --- | --- |
| PUT y GET `/v1/operaciones/{operacionId}`, Bearer, UUID e identidad `(orgId, accountId)` | [API](../API.md), [servidor](../../src/server.ts), [validación](../../src/contract.ts) y [solicitud Apex](../../force-app/main/default/classes/SC_Solicitudes.cls) concordantes |
| Instantánea, versión y teléfono | Entero positivo hasta 2147483647; teléfono omitido, vacío o nulo vacía el dato en la API. Apex conserva su instantánea con teléfono nulo cuando está en blanco |
| Cambio y recibo transaccionales; protección de versiones | [Persistencia](../../src/store.ts) y [SQL](../../migrations/001_initial.sql): bloqueo de UUID e identidad, UPSERT condicionado y COMMIT conjunto; reversión y orden comprobados por la suite |
| Recuperación por recibo | [Operaciones](../OPERACIONES.md), [trabajo Apex](../../force-app/main/default/classes/SC_Trabajo.cls) e [intérprete](../../force-app/main/default/classes/SC_Recibos.cls): GET primero; 200 aplicado o rechazado, sin PUT; solo 404 OPERACION_NO_ENCONTRADA permite el PUT con UUID, versión y bytes originales |
| Tres cupos, incluido el inicial, y permisos separados | [Control](../../force-app/main/default/classes/SC_Control.cls), [acceso](../../force-app/main/default/classes/SC_Acceso.cls) y conjuntos SC_Comercial/SC_Operaciones concordantes; revisión local sin ejecución Apex nueva |

El código ejecutable no cambió. En `SC_Envio.cls` solo se reformuló el comentario de compatibilidad con los trabajos ya encolados sin generación. Las etiquetas LWC, los ejemplos y el generador de cuentas ya describían su función y se conservaron. Los nombres API instalados, la Named Credential `SC_Clientes` y el marcador `SC_DEMO_CUENTAS` permanecen intactos.

## Integridad y navegación

- Cinco JSON históricos: parseo correcto y mismos bytes que la copia inicial, con las mismas rutas. Tres coinciden byte a byte con el commit base. `ENTREGA-3.json` y `SALESFORCE-20261202.json` ya tenían CRLF en Windows frente a LF en el objeto Git: el contenido normalizado y su identificador de objeto con los filtros de Git coinciden con la base. Se conservaron también esos bytes locales, sin reescribir los JSON.
- Veinticinco PNG históricos: bytes idénticos al commit base; las 25 huellas SHA-256 coinciden con el manifiesto histórico de capturas.
- Enlaces locales, anclas y rutas históricas de las guías renombradas comprobados. Las fuentes antiguas son localizables con `git show` y mediante enlaces al commit en el [índice de evidencias](README.md#localización-de-las-guías-originales). No se comprobó disponibilidad de enlaces externos por red.
- `git diff --check` correcto. `.env`, `.local/demo.json` y los cambios previos de `.vscode/` conservados; índice Git sin modificaciones.

## Alcance conservado

Las **38 pruebas Apex históricas con mocks**, las **llamadas reales iniciadas técnicamente** y las **sesiones ordinarias de Comercial, Operaciones y la identidad sin permisos** corresponden al 02/12/2026. Las 12 pruebas HTTP/PostgreSQL de esa fecha siguen siendo evidencia histórica; las 12 descritas aquí se ejecutaron el 08/12/2026.

Esta validación fue local: sin acceder a Salesforce, desplegar componentes, reactivar identidades ni abrir el túnel HTTPS. La base y el `.env` de demostración se conservaron. Docker Desktop/WSL, instalación Salesforce en una org vacía, dos clics reales simultáneos y auditoría completa de accesibilidad mantienen sus límites históricos. La [matriz AC-01 a AC-07](../STATUS.md) conserva V1 preparada para cierre dentro del alcance de demostración.
