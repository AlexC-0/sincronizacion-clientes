# Alcance y estado

Fecha: 30/11/2026. Proyecto independiente, repositorio sincronizacion-clientes. Estado inicial: main con .gitattributes y directorios vacíos; sin backend anterior en la carpeta alternativa. No se modificaron los proyectos anteriores.

## Resultado disponible

| Recorrido | Estado |
| --- | --- |
| Instalación npm y compilación TypeScript | Ejecutadas correctamente |
| PostgreSQL 17.7 nativo, clúster local exclusivo | Arrancado; bases de aplicación y pruebas separadas |
| Migraciones | Ejecutadas y repetidas sin pérdida de datos |
| Pruebas HTTP + PostgreSQL | 12/12 correctas; ninguna omitida |
| Demo HTTP local | Una identidad, dos operaciones aplicadas, una fila en v2 y teléfono null |
| HTTPS desde fuera del equipo | No ejecutado: falta ruta autorizada |
| Metadatos Salesforce | Preparados y convertidos localmente |
| Compilación y pruebas Apex | No ejecutadas; 15 pruebas preparadas |
| Despliegue Salesforce | No realizado |
| Callout real y demo desde Account | No realizados |
| Consola de Operaciones y recuperación manual | Pendientes para entrega 3 |

Docker Desktop no pudo iniciar y WSL no estaba disponible; la vía nativa sí permitió las comprobaciones reales. Node 24.13.0, npm 11.6.2 y Salesforce CLI 2.158.7 comprobados. No se actualizaron herramientas globales.

## Criterios V1

| Criterio | Evidencia disponible | Pendiente |
| --- | --- | --- |
| Alta | HTTP y SQL reales | Inicio desde la acción comercial |
| Actualización y orden | Una fila, v3 prevalece, tardía rechazada; Apex preparado A → B → A | Ejecución Apex y demo desde Account |
| Repetición | UUID único, concurrencia con dos esperas SQL, un efecto; recibo original | Doble solicitud comercial real |
| Rechazo de datos | 422 persistido y consultable; sin cliente indebido | Rechazo mostrado desde Salesforce |
| Recuperación | Corte tras commit, GET y retransmisión conservan recibo y versiones posteriores | Pantalla y recuperación manual de entrega 3 |
| Permisos | Bearer probado en ambas rutas; permisos/compartición Salesforce preparados | Pruebas Apex y acceso efectivo de usuarios en org |
| Estados visibles | Acción mínima y seguimiento preparados | Recorrido visual real y consola de Operaciones |

V1 permanece abierta. No se declara conectividad externa por la existencia de un navegador conectado, documentación o HttpCalloutMock.

## Continuidad

El primer recorrido externo pendiente requiere indicar una URL HTTPS o un túnel autorizado para la API. Después se requiere confirmar el destino Salesforce, verificar su identidad y configurar privadamente Named/External Credential y acceso al principal. La organización visible en el navegador es compartida con proyectos anteriores; su sesión no se ha utilizado para desplegar ni crear datos.

La API conserva las operaciones históricas; la demo local conserva sus dos recibos. Las pruebas limpian únicamente sincronizacion_test. No hay staging, commits, push ni remoto nuevo. La documentación de instalación no constituye por sí sola una ejecución.

Antes de aceptar Salesforce: compilar, ejecutar SC_SolicitudesTest, revisar cobertura y permisos, desplegar solo el manifiesto de este proyecto y registrar UUID, versiones y SQL del recorrido comercial.
