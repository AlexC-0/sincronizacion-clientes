# Sincronización de clientes

API de demostración para enviar instantáneas de Account a PostgreSQL y recuperar el recibo de cada operación. Incluye componentes Salesforce preparados para solicitar y enviar esas instantáneas.

Estado del 02/12/2026: **API local verificada, 12/12 pruebas con PostgreSQL real**. Salesforce instalado: 30 componentes y 15/15 pruebas Apex correctas en validación y despliegue. La demo HTTP conserva una fila actualizada y dos recibos. La API permanece local; HTTPS externo, credenciales de callout, habilitación comercial y demo desde Account pendientes. Véanse [estado](docs/STATUS.md), [contrato](docs/API.md), [instalación Salesforce](docs/SALESFORCE.md) y [evidencia actual](docs/evidencias/CONTINUACION-20261202.md).

## Arranque en Windows

Requisitos comprobados: Node.js 24.13.0, npm 11.6.2 y PowerShell. Las dependencias exactas están en package-lock.json. No se requieren instalaciones npm globales.

Desde la raíz del repositorio:

~~~powershell
npm.cmd ci --ignore-scripts --no-audit --no-fund
.\scripts\setup-env.ps1
.\scripts\postgres-local.ps1
npm.cmd run build
npm.cmd run migrate
npm.cmd test
npm.cmd start
~~~

El script de entorno crea .env con un token aleatorio de 32 bytes; se niega a sobrescribir un archivo existente. El token no se imprime y .env está excluido de Git. Nunca pegarlo en archivos versionados.

La vía nativa descarga PostgreSQL 17.7 desde EDB, contrasta la huella fijada, extrae binarios en .local e inicializa un clúster exclusivo. Crea sincronizacion y sincronizacion_test, escucha únicamente en 127.0.0.1:55438 y usa una contraseña local de demostración. No instala un servicio, no cambia PATH y no borra una base al repetir el arranque. .local queda excluido de Git.

La API escucha por defecto en http://127.0.0.1:3008. En otra terminal:

~~~powershell
npm.cmd run demo
~~~

La demo genera una identidad ficticia nueva en cada ejecución, aplica v1, aplica v2 con teléfono nulo, repite v1 y consulta v2. Verifica una fila por identidad y dos recibos. Conserva datos y escribe el resultado en .local/demo.json. Las operaciones de la demo local no proceden de Salesforce.

Para detener la API: Ctrl+C en su terminal. Para detener PostgreSQL sin borrar datos:

~~~powershell
.\scripts\postgres-local.ps1 -Action Stop
~~~

Si la API se inició en segundo plano, .local/api.pid conserva su PID de esta sesión. Comprobar que corresponde a esta API antes de detenerlo.

## Alternativa con Docker

~~~powershell
docker compose up -d --wait
~~~

Usa el mismo puerto y credenciales locales que la vía nativa; elegir una sola vía. El volumen se conserva y el SQL inicial crea la base de pruebas al inicializar un volumen vacío. Esta alternativa está preparada, pero no se ejecutó: Docker Desktop no arrancó y WSL no estaba disponible. No ejecutar docker compose down -v para una parada normal.

## Pruebas y datos

npm test exige TEST_DATABASE_URL a localhost y una base cuyo nombre sea exactamente sincronizacion_test, contrastado también con current_database(). Solo esa base se limpia. Nunca utilizar ese nombre para datos que deban conservarse.

Las pruebas hacen peticiones HTTP y consultas SQL. Un contador SQL exclusivo de pruebas comprueba los efectos; xmin y ctid detectan reescrituras. La concurrencia se acredita observando dos esperas de bloqueo en pg_stat_activity. La pérdida de respuesta se simula con un proxy de pruebas que lee el recibo persistido antes de cortar la conexión. No existe un interruptor público de fallos.

Las migraciones son transaccionales y repetibles. La migración inicial conserva tablas existentes. La base de demo no se trunca durante las pruebas.

## Recorridos pendientes

Para exponer la API hace falta una ruta HTTPS autorizada con certificado válido y sin pantalla intermedia. El servicio exige Bearer incluso en GET. PostgreSQL permanece en loopback. No hay URL, túnel ni credencial externa configurados en este repositorio.

Los componentes Salesforce usan la Named Credential SC_Clientes; URL y autenticación se configuran privadamente. Las pruebas Apex ya se ejecutaron en la org con HttpCalloutMock. La consulta y el envío comerciales y la demo desde Account requieren configurar la conectividad y los permisos descritos en docs/SALESFORCE.md.

No hay reintentos automáticos ni consola de Operaciones. La entrega siguiente deberá consultar recibos y retransmitir exactamente la solicitud conservada.
