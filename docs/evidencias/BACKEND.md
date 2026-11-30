# Comprobación del backend — 30/11/2026

## Entorno y comandos ejecutados

Node.js 24.13.0; npm 11.6.2; PostgreSQL 17.7 nativo desde binarios oficiales EDB. Descarga SHA-256: 2AACC055D9BAC49763AC0164759C13866BC0235123D7FFDBB6A6AAA20DC25D9A. Puerto local 55438, escucha 127.0.0.1.

Ejecutados: npm install para crear el lockfile, npm ci --ignore-scripts --no-audit --no-fund para comprobar la instalación fijada, scripts/setup-env.ps1, scripts/postgres-local.ps1, npm run build, npm run migrate, npm test, arranque mediante node --env-file=.env dist/src/main.js y npm run demo. Arranque nativo y migración repetidos correctamente.

Resultado de la suite final: **12 pruebas, 12 correctas, 0 fallidas, 0 omitidas**, duración aproximada 1,8 segundos. Se ejecutó sobre sincronizacion_test, separada de sincronizacion.

## Repetición y concurrencia

Dos PUT del mismo UUID quedan simultáneamente esperando en PostgreSQL, comprobados con pg_stat_activity antes de liberar el bloqueo de prueba. Ambos devuelven el mismo recibo. SQL confirma una fila, un recibo y un único evento de escritura del cliente. La repetición posterior mantiene xmin, ctid y actualizado_en.

Dos UUID para la misma versión producen un éxito y VERSION_OCUPADA. Dos versiones concurrentes de un cliente inexistente conservan la mayor; cada operación tiene su propio recibo.

## Orden

v1 aplicada, luego v3 y después primera llegada de v2: v2 devuelve VERSION_ANTIGUA. Repetir v1 devuelve su recibo APLICADA original y conserva exactamente la fila de v3.

## Respuesta perdida y atomicidad

Un proxy exclusivo del arnés recibe la respuesta de la API y lee el recibo desde otra conexión SQL antes de destruir la respuesta hacia el cliente. El cliente observa error de conexión. GET recupera el recibo; repetir PUT conserva la fila y su xmin/ctid. El contador SQL acredita un único efecto.

La misma prueba aplica después v3 y vuelve a recuperar/repetir v1; conserva v3. Otra prueba consulta una operación que nunca llegó: 404, seguido de un primer PUT correcto.

Un trigger exclusivo de pruebas provoca un error al insertar el recibo: HTTP 503, cero clientes y cero recibos. Al retirar el fallo, el mismo UUID se aplica. Una incidencia SQL no queda convertida en rechazo definitivo.

## Demo local conservada

Identidad ficticia: orgId 00D000000000001EAA; accountId 001692355862200AAA.

| UUID | Versión | Resultado |
| --- | --- | --- |
| 27126807-731d-4e3d-9aec-70421049ab74 | 1 | APLICADA |
| 80f970f1-1f4f-4862-a5af-5d15e3bd020f | 2 | APLICADA |

SQL confirma una fila para esa identidad, versión 2, telefono=null y operacion_id=80f970f1-1f4f-4862-a5af-5d15e3bd020f. Se conserva el recibo de v1 tras repetirlo. La salida completa ficticia está en DEMO-LOCAL.json.

## Límites

Los resultados anteriores corresponden a HTTP local y PostgreSQL real. No acreditan HTTPS externo, callout Salesforce, pruebas Apex ni interacción comercial.

La conversión sf project convert source --root-dir force-app --output-dir .local/metadata --json terminó con status=0 y sin advertencias. Es una conversión de formato, no compilación Apex.

Docker Desktop devolvió que no podía arrancar; WSL indicó servicio deshabilitado o sin dispositivos habilitados. Se conservó ese límite y se usó PostgreSQL nativo, sin modificar servicios globales.

## Revisión de archivos

Revisados los 63 archivos propios, incluidos .gitattributes, configuración, código, documentación, scripts y metadatos. Sin atribuciones de elaboración ni firmas añadidas. Token privado ausente de los archivos versionables; .env, .local, node_modules y dist excluidos. XML y scripts PowerShell parseados sin errores. Sin cambios en el índice Git.

Comprobación final del servicio reiniciado: 401 sin token y 404 OPERACION_NO_ENCONTRADA con token en loopback. Consulta SQL independiente: una fila de la identidad de demo en v2, teléfono null y dos recibos. La ejecución de la suite con TEST_DATABASE_URL apuntando a sincronizacion se rechazó antes de conectar; no se efectuó limpieza en esa base. Conversión final repetida a .local/metadata-final con status=0 y sin advertencias.
