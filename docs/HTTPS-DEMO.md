# HTTPS de demostración

Se utiliza Cloudflare Quick Tunnel para el contrato autenticado de esta API. No requiere crear una cuenta externa ni publicar PostgreSQL. Es una ruta temporal de desarrollo: [documentación del proveedor](https://developers.cloudflare.com/tunnel/get-started/quick-tunnels/).

La instalación local utilizada fue cloudflared 2026.11.2. El binario y la URL se conservan exclusivamente en .local. La Named Credential SC_Clientes apunta a esa URL; el token se guarda cifrado en el principal Demo de SC_ClientesExterna. No aparecen URL ni token en el código o en Git.

## Arranque y comprobación

Con API local y PostgreSQL activos:

~~~powershell
.\.local\cloudflared.exe tunnel --url http://127.0.0.1:3008 --no-autoupdate
~~~

El proceso muestra una URL HTTPS temporal. Configurar privadamente esa URL en SC_Clientes cuando cambie. La API sigue escuchando en loopback. Mantener el token Bearer, validar el certificado y no usar pantallas de login intermedias.

Para crear o cambiar la credencial, utilizar Named/External Credentials de Setup o su API de configuración. No almacenar tokens en Anonymous Apex ni pasarlos como argumentos visibles. Las entradas privadas de configuración se mantienen fuera del control de versiones; el archivo temporal utilizado para cargar el token se retiró.

Se ha comprobado el certificado y las respuestas 401/404 por el endpoint público desde este equipo. Además, scripts/salesforce-probe.apex recibió realmente el 404 específico desde la Developer Edition mediante la Named Credential. La segunda comprobación acredita el recorrido externo desde Salesforce.

Para detener el túnel iniciado en una consola, Ctrl+C. Si fue iniciado en segundo plano, comprobar el ejecutable y el PID registrado en .local/tunnel.pid antes de detener ese proceso. La URL deja de servir cuando termina el túnel. La configuración de Salesforce puede permanecer instalada para una futura URL autorizada.

## Permisos y continuidad

SC_Credencial concede únicamente acceso al principal de esta integración. Asignarlo a las identidades autorizadas junto a SC_Comercial o SC_Operaciones según su función; no concede por sí mismo permisos de negocio.

Las asignaciones de la cuenta técnica usadas para esta demo fueron temporales y deben quedar retiradas al cerrar. Las cuentas ficticias, solicitudes, intentos y recibos se conservan. Una credencial configurada no equivale a habilitación permanente de una identidad comercial.

El túnel temporal no acredita aptitud productiva ni disponibilidad tras reiniciar Windows. La comprobación visual, las sesiones ordinarias y el aislamiento efectivo según la política de Account requieren sus propias evidencias.
