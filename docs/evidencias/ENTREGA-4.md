# Entrega 4 — Validación integral

Fecha: 02/12/2026. Referencia inicial 0edcfa3, main, árbol limpio, origin AlexC-0/sincronizacion-clientes. Proyecto independiente. Destino Developer Edition 00Dg700000R6f8zEAB. [Evidencia estructurada](ENTREGA-4.json), [matriz AC-01 a AC-07](../STATUS.md) y [demo V1](../ENTREGA-V1.md).

## Sesiones ordinarias y recorrido observado

Tres identidades ficticias nuevas con perfil existente Usuario de Platform estándar (00eg70000099BgnAAE), sin View All Data ni Modify All Data. Comercial recibió SC_Comercial + SC_Credencial; Operaciones, SC_Operaciones + SC_Credencial; sinpermiso, ningún conjunto SC. Se accedió con login ordinario y cambio inicial de contraseña en ventanas de prueba separadas. No se utilizó Login As ni una sesión administradora como prueba funcional. La sesión de navegador preexistente se conservó.

| Caso | Acciones de pantalla y resultado | Referencia |
| --- | --- | --- |
| Alta | Comercial: Nuevo, nombre/teléfono ficticios, Guardar y Enviar con Enter. Pendiente observado, referencia/UUID/v1, actualización hasta Éxito | SC-000004, [Pendiente](entrega4/comercial-pendiente.png), [resultado](entrega4/comercial-resultado-v1.png) |
| Actualización | Vaciar Teléfono y enviar: v2; repetir sin cambios conserva el segundo UUID. SQL: una fila, v2 y null, dos recibos | SC-000005, [repetición](entrega4/comercial-v2-repetida.png), [resultado confirmado](entrega4/detalle-v2-confirmada.png) |
| Histórico | Operaciones abre v1 y pulsa Consultar resultado con teclado. GET 200 APLICADA, sin recuperar ni modificar el cliente v2 | SC-000004, [detalle histórico](entrega4/operaciones-recibo-v1.png) |
| Rechazo | Teléfono correo@example.invalid permitido en Account; la API responde 422 DATOS_INVALIDOS, diagnóstico de telefono y cero filas cliente antes de corregir. GET del recibo devuelve HTTP 200 y conserva Fallo | SC-000006, [rechazo comercial](entrega4/comercial-rechazo.png), [historial](entrega4/detalle-rechazo.png) |
| Corrección | Comercial corrige a teléfono válido y envía: nuevo UUID/v2, Éxito y una fila cliente | SC-000007, [resultado corregido](entrega4/detalle-rechazo-corregido.png) |
| Pérdida tras commit | Enviar deja Resultado desconocido. Operaciones pulsa Consultar resultado: Éxito, un envío, GET 200. Un solo PUT al origen; xmin, ctid y actualizado_en iguales antes/después | SC-000008, [incertidumbre](entrega4/operaciones-resultado-desconocido.png), [recuperación](entrega4/detalle-perdida-recuperada.png) |
| Corte antes de llegar | Inicial sin cliente ni recibo; Consultar resultado muestra 404 OPERACION_NO_ENCONTRADA. Recuperar operación consulta otra vez y reenvía; mismo UUID/v1 y SHA-256 de cuerpo, dos envíos, una fila y un recibo | SC-000009, [historial final con ambos 404](entrega4/detalle-sin-llegada-recuperada.png) |
| Filtros | Estado Fallo muestra el rechazo. Seleccionar Account normal y Aplicar filtros muestra sus dos versiones; Anterior/Siguiente deshabilitados en una página | [Filtro de cuenta](entrega4/operaciones-filtro-cuenta.png) |
| Paginación | Doce versiones ficticias de otra cuenta desde Comercial; 22 referencias totales, primera página 20, segunda 2, sin repetición, Anterior restaura exactamente la primera | SC-000010 a SC-000021, [página 1](entrega4/operaciones-pagina-1.png), [página 2](entrega4/operaciones-pagina-2.png) |
| Separación de funciones | Operaciones consulta y recupera; Enviar de Account está deshabilitado e indica falta del permiso comercial. Seguimiento sin acciones de edición de negocio | [Acción comercial denegada](entrega4/operaciones-sin-accion-comercial.png), [solo lectura](entrega4/seguimiento-solo-lectura.png) |
| Sin autorización | La tercera sesión recibe advertencia de aplicación no accesible y no obtiene navegación SC | [Denegación](entrega4/sinpermiso-denegacion.png) |

Se observaron etiquetas de Estado, Cuenta y acciones. Enviar y Consultar resultado se activaron con Enter; Tab desde Aplicar filtros alcanzó Actualizar estado y Enter actualizó la pantalla. Los resultados definitivos muestran Recuperar deshabilitado y el motivo; Resultado desconocido permite consultar y recuperar según servidor. Pendiente y trabajo activo muestran su evolución mediante Actualizar estado. No se realizó una auditoría WCAG completa ni con lector de pantalla.

Las capturas de la cuenta repetida conservan el estado Pendiente de aquel momento; el detalle final acredita Éxito. Algunas capturas completas incluyen avisos propios de Salesforce o una transición de carga; el contraste de estados definitivos se apoya en los detalles estables, los DTO ordinarios y los recibos. Las imágenes de detalle son capturas directas de la región accesible Detalle de solicitud, sin composición o retoque.

## Contraste SQL y recibos

El JSON conserva las cinco identidades Account, sus UUID, dieciocho recibos, los seis detalles completos de los casos principales y la auditoría de las recuperaciones. Las consultas de contraste fueron de lectura:

~~~sql
SELECT org_id, account_id, version, telefono, operacion_id,
       actualizado_en, xmin::text, ctid::text
FROM clientes WHERE account_id = ANY($1::text[]);

SELECT operacion_id, http_status, recibo, contenido
FROM operaciones WHERE recibo->>'accountId' = ANY($1::text[]);
~~~

Se parametrizaron únicamente los IDs ficticios de esta entrega. De contenido se conserva solo SHA-256 en la evidencia publicable. Comparaciones automáticas con aserciones satisfactorias: cinco filas cliente, dieciocho operaciones, normal v2/null y dos recibos, rechazo inicial 422 sin cliente, pérdida sin segundo PUT ni reescritura y corte previo con dos cuerpos PUT idénticos. Los seis DTO de detalle coinciden en UUID, versión y código con PostgreSQL.

La cuenta de paginación conserva v12. Sus v3, v7 y v9 llegaron después de una versión posterior y recibieron VERSION_ANTIGUA. En total: catorce recibos aplicados y cuatro rechazados —uno de datos y tres de orden—. Es llegada fuera de orden observada en trabajos reales; no demuestra dos clics simultáneos de usuarios. El histórico de los tres clientes de entrega 3 conserva exactamente versión, operación, teléfono, fecha, xmin y ctid.

Se conservan cinco cuentas Salesforce nuevas, dieciocho solicitudes y veinticuatro actuaciones nuevas: diecinueve envíos registrados y cinco consultas, incluidas las dos de la recuperación sin recibo. No se borraron datos ficticios ni recibos.

## Defectos y correcciones

| Hallazgo | Cambio acotado | Comprobación |
| --- | --- | --- |
| Puertos fijos impedían seguir el arranque en una copia aislada junto a la demo | setup-env.ps1 admite DatabasePort/ApiPort; postgres-local.ps1 admite Port | Arranque nuevo en 55448/3018; valores por defecto conservados |
| Identificar solo el puerto podía dirigir la creación de bases al clúster de otra copia | SHOW data_directory contrastado con el .local/pgdata de esa copia antes de crear bases | Invocación de la copia sobre 55438 rechazada sin crear bases en la principal |
| demo.ts usaba 3008 aunque .env configurase otro PORT | Fallback basado en PORT, conservando API_URL explícita | Demo ejecutada en 3018; cero UUID de la copia en la base principal |
| La auditoría del arnés no permitía cotejar los bytes del PUT cortado antes de llegar | SHA-256 del cuerpo en auditoría de PUT autenticado, sin cabeceras ni cuerpo completo | Huella inicial y del reenvío iguales |

No se encontraron defectos nuevos de Apex/LWC que impidieran el recorrido. Sin cambios de contrato, dependencias, modelo o permisos de producto. No se añadieron pruebas que reproduzcan esos scripts: se ejercitaron con instalación, negativa de clúster ajeno, demo y reinicio reales.

## Instalación limpia y continuidad

Copia a partir de git archive de 0edcfa3 y los ajustes de scripts; sin .git, .env, .local ni node_modules previos. Directorio de ensayo y secretos exclusivamente en .local. PostgreSQL 17.7 nuevo y vacío en 55448, API 3018:

~~~powershell
npm.cmd ci --ignore-scripts --no-audit --no-fund
.\scripts\setup-env.ps1 -DatabasePort 55448 -ApiPort 3018
.\scripts\postgres-local.ps1 -Port 55448
npm.cmd run build
npm.cmd run migrate
npm.cmd test
npm.cmd start
# En otra terminal situada en la misma copia:
npm.cmd run demo
~~~

Dependencias instaladas, compilación y migración correctas. Suite HTTP/PostgreSQL: 12/12 correctas, ninguna omitida, 1690,753 ms. Demo local: v1, v2/null, repetición de v1 y consulta de v2; una fila y dos recibos. No son operaciones originadas en Salesforce. Segundo setup conserva .env por rechazo explícito. Parada y arranque de la base y API, migración repetida y conservación comprobada. Compilación final de la copia correcta tras incorporar la huella del arnés. Al terminar se detuvieron solo la API y el clúster de esa copia, sin borrar datos.

Salesforce: recuperación Metadata API satisfactoria, trece archivos de clases/LWC coincidentes tras normalizar saltos de línea y extremos. No se reinstaló, desplegó ni ejecutó una suite Apex nueva. Se conserva el 38/38 previo de [entrega 3](ENTREGA-3.md), incluidas negativas de invocación directa, permisos retirados, objetos/campos, tres cupos, reservas y respuestas tardías. Se contrastó el procedimiento de manifiesto, credenciales privadas previas, asignaciones y aplicación instalada. No se ensayó una org vacía.

Reinicio de la ruta temporal: trabajos SC_Trabajo activos = 0 antes del cambio. Primer intento de Cloudflare rechazado con HTTP 429; un reintento posterior obtuvo ruta nueva. Se actualizó privadamente solo el endpoint SC_Clientes, conservando token y principal. Certificado, 401 sin Bearer y 404 específico con Bearer comprobados; después se ejecutaron los dos recorridos ordinarios reales de recuperación por esa ruta.

Cierre operativo: arnés retirado, API normal en 127.0.0.1:3008, base principal en 127.0.0.1:55438. Puertos 3010, 3018 y 55448 sin escucha. Certificado y 401/404 reconfirmados en la API normal por loopback y HTTPS. Túnel temporal activo, sin garantía de continuidad tras apagar el equipo.

## Permisos, incidencias de entorno y límites

Account interno ReadWrite conservado. Las funciones respetan esa política real; no se atribuye una denegación entre propietarios bajo Private. Sin cambios de perfiles, OWD, políticas globales o proyectos ajenos.

La primera creación de usuarios se revirtió por el valor de una licencia de Content no disponible; la creación válida fijó UserPermissionsSFContentUser=false. Una consulta diagnóstica de campos SC con la cuenta técnica falló por sus permisos; no se le reasignaron conjuntos para suplirlo y se utilizó AsyncApexJob para comprobar trabajos. Los fallos no se presentan como éxitos. La conexión anterior de la extensión no se reutilizó forzando su protocolo; los recorridos se ejecutaron en ventanas de prueba propias, manteniendo la sesión preexistente.

Las tres identidades nuevas quedaron IsActive=false; Salesforce Platform vuelve a tres licencias usadas de seis. La cuenta técnica mantiene cero asignaciones SC. Las sesiones de prueba se cerraron y los archivos temporales de contraseñas se retiraron; los datos funcionales y los recibos permanecen. La evidencia JSON contiene la verificación final de usuarios, licencias y sondas.

Sin reproducción de dos clics simultáneos reales, sin auditoría completa de accesibilidad y sin instalación Salesforce nueva; límites explícitos y no ampliados como requisitos de esta entrega. El túnel de desarrollo no acredita disponibilidad o aptitud productiva.

## Revisión editorial y dictamen

Revisión de los archivos propios publicables: código, scripts, documentación, manifiesto, plantillas accesibles y veinticinco capturas. Revisión contextual de imágenes y búsqueda textual de atribuciones; contraste con los tokens, URLs privadas y contraseñas temporales de esta sesión, sin coincidencias. Dependencias, licencias y créditos legítimos de terceros se conservan; no se reescribió historial ni se modificaron publicaciones externas. Se revisaron también los textos propuestos de Summary y Description.

AC-01 a AC-07 comprobados dentro del alcance de demostración, sin pendientes obligatorios identificados. V1 preparada para cierre con los límites anteriores. [Guía y ficha profesional](../ENTREGA-V1.md). No se ejecutó staging, commit ni push.
