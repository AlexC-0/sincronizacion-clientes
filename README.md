# Sincronización de clientes

Comercial solicita el alta o la actualización de un cliente desde una cuenta de Salesforce. El envío se procesa de forma asíncrona mediante Queueable y una API TypeScript guarda la instantánea en PostgreSQL junto con su recibo. Operaciones consulta ese recibo y puede recuperar un resultado incierto con el UUID y la instantánea originales, sin duplicar el cliente ni sobrescribir una versión posterior.

La validación del 02/12/2026 acreditó AC-01 a AC-07 y dejó **V1 preparada para cierre**: sesiones ordinarias de Comercial, Operaciones y una identidad sin permisos; instalación local limpia y reinicio comprobados. Sus 12 pruebas HTTP/PostgreSQL se distinguen de las 38 pruebas Apex históricas con mocks y de las llamadas reales iniciadas técnicamente. [Matriz de aceptación](docs/STATUS.md), [demostración V1](docs/DEMO-V1.md), [índice de evidencias](docs/evidencias/README.md), [contrato](docs/API.md), [operación](docs/OPERACIONES.md) e [instalación Salesforce](docs/SALESFORCE.md).

La [validación local del 08/12/2026](docs/evidencias/VALIDACION-LOCAL.md) documenta por separado las comprobaciones actuales de contratos, compilación, pruebas e integridad histórica. Docker, instalación en una org vacía, dos clics reales simultáneos y auditoría completa de accesibilidad conservan sus límites documentados.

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

La demostración del 02/12/2026 utilizó una ruta HTTPS temporal de Cloudflare comprobada desde Salesforce mediante Named/External Credential. URL y token permanecen fuera del repositorio. El túnel depende de su proceso y del equipo encendido; véase [HTTPS-DEMO.md](docs/HTTPS-DEMO.md). PostgreSQL sigue en loopback.

La validación de pantallas utilizó sesiones ordinarias separadas: Comercial creó cuentas desde la aplicación y solicitó los envíos; Operaciones consultó y recuperó desde la pantalla. Las tres identidades ficticias temporales quedaron desactivadas al terminar. Para otra demostración se necesita una identidad autorizada activa con los conjuntos de su función.

## Instalación aislada y reinicio

Para ensayar en una copia limpia sin ocupar los puertos de la demo principal, ejecutar desde esa copia:

~~~powershell
npm.cmd ci --ignore-scripts --no-audit --no-fund
.\scripts\setup-env.ps1 -DatabasePort 55448 -ApiPort 3018
.\scripts\postgres-local.ps1 -Port 55448
npm.cmd run build
npm.cmd run migrate
npm.cmd test
npm.cmd start
~~~

Ejecutar npm.cmd run demo desde otra terminal situada en la misma copia. La demo utiliza PORT de su .env; API_URL permite una sustitución explícita. PostgreSQL contrasta SHOW data_directory antes de crear bases: se niega a operar si el puerto pertenece al clúster de otra copia. Los parámetros no cambian los puertos de un clúster ya inicializado; conservar su configuración y su .env existentes.

Para reiniciar, detener la API de esa copia, detener PostgreSQL con -Action Stop -Port 55448 y arrancar de nuevo PostgreSQL, migración y API con los mismos valores. La migración no borra el cliente ni sus recibos. Para la demo principal usar los valores por defecto 55438 y 3008. Después recuperar el túnel y actualizar privadamente SC_Clientes siguiendo [HTTPS-DEMO.md](docs/HTTPS-DEMO.md).

El ensayo ejecutado partió de archivos versionados y los ajustes de arranque, sin .env, .local ni node_modules anteriores. Creó una base vacía, instaló dependencias, compiló, migró, pasó 12/12 pruebas y ejecutó la demo. Se comprobó conservación tras reinicio y se detuvo la copia sin eliminar sus datos. Es una reproducción local; no representa una instalación nueva de Salesforce.
