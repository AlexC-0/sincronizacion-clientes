# Índice de evidencias

La [matriz AC-01 a AC-07](../STATUS.md) conserva el dictamen de V1 preparada para cierre. Cada comprobación acredita únicamente su fecha, entorno y alcance.

| Comprobación | Fecha | Qué acredita |
| --- | --- | --- |
| [Backend HTTP y SQL](BACKEND.md) | 30/11/2026 | 12 pruebas con PostgreSQL real, repetición, orden, concurrencia, atomicidad y demo HTTP local |
| [Instalación inicial de Salesforce](INSTALACION-SALESFORCE-20261202.md) | 02/12/2026 | Validación e instalación con 15 pruebas Apex mediante HttpCalloutMock; sin callout real ni sesión comercial |
| [Envío y recuperación mediante llamadas reales](ENVIO-Y-RECUPERACION.md) | 02/12/2026 | 38 pruebas Apex con mocks (15 comerciales y 23 de Operaciones); llamadas reales iniciadas técnicamente por Anonymous Apex; sin sesión ordinaria LWC |
| [Pantallas de Comercial y Operaciones](VALIDACION-DE-PANTALLAS.md) | 02/12/2026 | Tres sesiones ordinarias, incluida la identidad sin permisos; capturas, recibos y SQL; 12 pruebas HTTP/PostgreSQL en instalación limpia y reinicio; conserva las 38 Apex previas |
| [Validación local de contratos e integridad](VALIDACION-LOCAL.md) | 08/12/2026 | Comprobaciones actuales separadas de las evidencias Salesforce históricas |

## Fuentes históricas inmutables

Los cinco JSON y las 25 capturas PNG conservan sus rutas y los bytes locales previos a esta revisión. Se contrastaron con la base publicada `61156adbb8e172bf6f35254092d300da61285630`: los PNG y tres JSON coinciden byte a byte; los otros dos JSON tienen la conversión CRLF de Windows ya presente y generan el mismo objeto Git que la base, sin modificarlos. El [detalle de integridad](VALIDACION-LOCAL.md#integridad-y-navegación) identifica esos archivos. Sus nombres históricos permiten cotejar los originales. Las cuentas e identidades ficticias visibles se preservan tal como se observaron; los títulos y pies actuales describen su función.

| Fuente | Contenido |
| --- | --- |
| [Demo HTTP local inicial](DEMO-LOCAL.json) | Una fila cliente en v2/null y dos recibos; 30/11/2026 |
| [Demo HTTP local posterior](DEMO-LOCAL-20261202.json) | Otra identidad ficticia, v2/null y dos recibos; 02/12/2026 |
| [Instalación y pruebas Apex iniciales](SALESFORCE-20261202.json) | 15 pruebas Apex con mocks; 02/12/2026 |
| [Llamadas reales y recuperación](ENTREGA-3.json) | 38 pruebas Apex y recorrido técnico real; 02/12/2026 |
| [Sesiones ordinarias y huellas de capturas](ENTREGA-4.json) | Recorrido visual, SQL y SHA-256 de los 25 PNG; 02/12/2026 |

## Capturas por función

Cada enlace conserva la imagen original. El pie indica el caso observado, sin modificar los textos históricos de la captura.

| Captura | Qué muestra |
| --- | --- |
| [Cuenta comercial](entrega4/comercial-cuenta.png) | Ficha Account desde la sesión comercial |
| [Envío pendiente](entrega4/comercial-pendiente.png) | Solicitud asíncrona pendiente |
| [Alta confirmada](entrega4/comercial-resultado-v1.png) | Resultado de la primera versión |
| [Repetición comercial](entrega4/comercial-v2-repetida.png) | Misma solicitud v2; estado observado en ese instante |
| [Rechazo comercial](entrega4/comercial-rechazo.png) | Teléfono rechazado y diagnóstico |
| [Lista de operaciones](entrega4/operaciones-lista.png) | Solicitudes accesibles |
| [Filtro por cuenta](entrega4/operaciones-filtro-cuenta.png) | Versiones de la cuenta seleccionada |
| [Primera página](entrega4/operaciones-pagina-1.png) | Primeras 20 solicitudes |
| [Segunda página](entrega4/operaciones-pagina-2.png) | Dos solicitudes restantes |
| [Recibo histórico](entrega4/operaciones-recibo-v1.png) | Consulta de v1 después de v2 |
| [Actualización confirmada](entrega4/operaciones-v2-confirmada.png) | Resultado de v2 |
| [Detalle de actualización](entrega4/detalle-v2-confirmada.png) | Confirmación estable de v2 |
| [Rechazo en Operaciones](entrega4/operaciones-rechazo.png) | Solicitud rechazada |
| [Detalle de rechazo](entrega4/detalle-rechazo.png) | Rechazo persistido y diagnóstico |
| [Corrección confirmada](entrega4/operaciones-rechazo-corregido.png) | Nueva operación tras corregir datos |
| [Detalle de corrección](entrega4/detalle-rechazo-corregido.png) | Resultado definitivo de la corrección |
| [Resultado incierto](entrega4/operaciones-resultado-desconocido.png) | Respuesta perdida tras commit |
| [Respuesta perdida recuperada](entrega4/operaciones-perdida-recuperada.png) | Consulta del recibo sin otro PUT |
| [Detalle de respuesta recuperada](entrega4/detalle-perdida-recuperada.png) | Un envío registrado e historial de consulta |
| [Operación sin recibo](entrega4/operaciones-sin-recibo.png) | GET con OPERACION_NO_ENCONTRADA |
| [Envío no recibido recuperado](entrega4/operaciones-sin-llegada-recuperada.png) | Recuperación de la instantánea original |
| [Detalle de envío recuperado](entrega4/detalle-sin-llegada-recuperada.png) | Dos GET 404 y reenvío con el mismo UUID |
| [Separación de funciones](entrega4/operaciones-sin-accion-comercial.png) | Acción comercial deshabilitada para Operaciones |
| [Seguimiento de solo lectura](entrega4/seguimiento-solo-lectura.png) | Registros sin edición de negocio |
| [Identidad sin permisos](entrega4/sinpermiso-denegacion.png) | Acceso a la aplicación denegado |

## Localización de las guías originales

Las guías editables usan rutas funcionales. Las versiones anteriores siguen localizables en el commit base:

| Guía actual | Fuente en la base publicada |
| --- | --- |
| [Demostración V1](../DEMO-V1.md) | [Guía original](https://github.com/AlexC-0/sincronizacion-clientes/blob/61156adbb8e172bf6f35254092d300da61285630/docs/ENTREGA-V1.md) |
| [Instalación Salesforce](INSTALACION-SALESFORCE-20261202.md) | [Registro original](https://github.com/AlexC-0/sincronizacion-clientes/blob/61156adbb8e172bf6f35254092d300da61285630/docs/evidencias/CONTINUACION-20261202.md) |
| [Envío y recuperación](ENVIO-Y-RECUPERACION.md) | [Registro original de llamadas](https://github.com/AlexC-0/sincronizacion-clientes/blob/61156adbb8e172bf6f35254092d300da61285630/docs/evidencias/ENTREGA-3.md) |
| [Validación de pantallas](VALIDACION-DE-PANTALLAS.md) | [Registro visual original](https://github.com/AlexC-0/sincronizacion-clientes/blob/61156adbb8e172bf6f35254092d300da61285630/docs/evidencias/ENTREGA-4.md) |

También puede consultarse cualquier fuente sin red mediante `git show 61156adbb8e172bf6f35254092d300da61285630:ruta/del/archivo`.
