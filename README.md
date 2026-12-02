# Sincronización de clientes

API de demostración para enviar instantáneas de Account a PostgreSQL y recuperar el recibo de cada operación. Incluye componentes Salesforce preparados para solicitar y enviar esas instantáneas.

Entrega 3 del 02/12/2026: **consola de Operaciones y recuperación instaladas, 38/38 pruebas Apex y 12/12 pruebas PostgreSQL correctas**. Sonda HTTPS y ambos casos de recuperación comprobados con callouts reales; la demo normal actualiza una sola fila. Pendientes el recorrido visual y la sesión comercial ordinaria. Véanse [estado](docs/STATUS.md), [operación](docs/OPERACIONES.md), [contrato](docs/API.md), [instalación](docs/SALESFORCE.md) y [evidencia de entrega 3](docs/evidencias/ENTREGA-3.md).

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

## Salesforce y HTTPS de demostración

La aplicación Sincronización de clientes incluye la acción comercial en su ficha Account y la pantalla de Operaciones. [OPERACIONES.md](docs/OPERACIONES.md) explica permisos, consulta de recibos, recuperación y máximo de tres cupos de envío.

La API tiene una ruta HTTPS temporal de Cloudflare comprobada desde Salesforce mediante Named/External Credential. URL y token permanecen fuera del repositorio. El túnel depende de su proceso y del equipo encendido; véase [HTTPS-DEMO.md](docs/HTTPS-DEMO.md). PostgreSQL sigue en loopback.

La demo real de esta entrega fue iniciada por métodos Apex en la cuenta técnica. Sus permisos temporales se retiraron. La comprobación visual y las sesiones ordinarias continúan pendientes; no equivalen a los callouts y pruebas ya realizados.
