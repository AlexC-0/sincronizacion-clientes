# Alcance y estado

Validación histórica del 02/12/2026 en AlexC-0/sincronizacion-clientes: pantallas ordinarias sobre 0edcfa3 y ajustes de arranque publicados en 61156adbb8e172bf6f35254092d300da61285630. La [validación local del 08/12/2026](evidencias/VALIDACION-LOCAL.md) se documenta por separado; no representa otra sesión Salesforce.

V1 cumple el alcance de demostración comprometido y queda preparada para cierre. Los siete criterios tienen evidencia; no queda un requisito obligatorio pendiente. La disponibilidad del túnel y la activación de identidades para otra sesión son preparación operativa, no disponibilidad productiva.

## Matriz final

| Criterio | Comprobación y resultado | Evidencia y límites |
| --- | --- | --- |
| AC-01 Alta | Comercial ordinario crea Account y envía desde la ficha; SC-000004, UUID y v1 visibles, resultado Éxito y una fila SQL | Histórica: [Validación de pantallas](evidencias/VALIDACION-DE-PANTALLAS.md), ui.normalV1, clientes y detalles del JSON |
| AC-02 Actualización y protección del orden | Vaciar teléfono produce SC-000005/v2 sobre la misma fila. Consultar v1 conserva v2/null. La cuenta de paginación termina en v12; v3, v7 y v9 tardías se rechazan con VERSION_ANTIGUA | Histórica: recibos y SQL de la validación de pantallas. Se conservan pruebas de orden v3/v2 y A → B → A de las comprobaciones previas |
| AC-03 Repetición sin duplicados ni reaplicación | Repetir sin cambios conserva UUID/v2 y dos solicitudes. GET de respuesta perdida conserva xmin, ctid y actualizado_en, sin segundo PUT | Histórica: UI, SQL y auditoría de la validación de pantallas. Concurrencia HTTP/SQL acreditada por la suite; exclusión y respuesta tardía por Apex de envío y recuperación. No se reprodujeron dos clics simultáneos reales |
| AC-04 Rechazo comprensible | Teléfono correo@example.invalid guardado en Salesforce; rechazo persistido 422 DATOS_INVALIDOS, diagnóstico de telefono y cero clientes antes de corregir. Corrección genera v2 nueva y Éxito | Histórica: SC-000006/7, captura y rechazoAntes en evidencia. GET 200 del recibo rechazado conserva Fallo |
| AC-05 Recuperación controlada | Pérdida tras commit: consultar recupera Éxito con un envío, sin PUT adicional ni reescritura. Corte antes de llegar: GET 404 y recuperación con UUID, versión y bytes originales, dos envíos, una fila y un recibo | Histórica: SC-000008/9, hashes y SQL antes/después. Límite de tres, reservas y respuestas tardías: 38 pruebas Apex previas conservadas; no se repiten fixtures |
| AC-06 Permisos | Comercial envía; Operaciones consulta y recupera y tiene Enviar deshabilitado con motivo; sin permiso no accede a la aplicación. Seguimiento sin edición de negocio | Histórica: tres sesiones ordinarias y perfil Platform estándar. Métodos invocados desde UI; negativas de invocación directa, retirada y FLS conservadas en pruebas Apex previas. Account interno ReadWrite: sin atribuir denegación entre propietarios bajo Private |
| AC-07 Estados visibles | Pendiente, Éxito, Fallo y Resultado desconocido observados, con referencia, UUID, versión, diagnóstico y motivos. Filtros por estado/cuenta, actualización, páginas 20 + 2 sin duplicados y regreso a la primera | Histórica: capturas y DTO. Enter en Enviar y consulta; Tab desde Aplicar filtros a Actualizar estado. Etiquetas principales comprobadas; sin auditoría WCAG completa ni lector de pantalla |

## Comprobaciones del 02/12/2026 y conservación

12/12 pruebas PostgreSQL correctas en base vacía aislada. Compilación, instalación de dependencias, migración, demo y reinicio ejecutados. Puerto de otro clúster rechazado antes de crear bases; .env existente conservado. Correcciones limitadas a cuatro scripts locales: parámetros de puertos, identidad del clúster, PORT de demo y huella de cuerpos del arnés. Sin cambios de contrato, Apex, LWC o dependencias.

Recuperación Metadata API satisfactoria y trece archivos de clases/LWC coincidentes tras normalizar saltos de línea y espacios de extremos. Sin validación, despliegue o suite Apex nuevos; se conserva el 38/38 de [Envío y recuperación](evidencias/ENVIO-Y-RECUPERACION.md). No se realizó una instalación Salesforce en una org vacía.

Se conservan cinco cuentas nuevas, dieciocho solicitudes y veinticuatro actuaciones de la validación de pantallas. PostgreSQL conserva cinco filas cliente y dieciocho recibos nuevos: catorce aplicaciones, un rechazo de datos y tres rechazos de versión antigua. Histórico SQL de envío y recuperación contrastado sin diferencias, incluidos xmin, ctid y fecha. No se borraron cuentas ni recibos.

## Estado al terminar la sesión del 02/12/2026

El arnés se retiró y quedaron la API normal en loopback:3008, PostgreSQL principal en loopback:55438 y el túnel temporal autorizado activo. La copia aislada se detuvo sin borrar su base. Ese estado describe el cierre histórico; no acredita disponibilidad actual del túnel. URL y parámetros privados excluidos de Git. Las tres identidades nuevas quedaron desactivadas y las licencias Platform volvieron a 3/6; la cuenta técnica quedó sin asignaciones SC. Sin cambios de perfiles, OWD ni políticas globales.

## Límites conservados

Docker Desktop no pudo arrancar y WSL no estaba disponible; se utilizó PostgreSQL nativo. No se ensayó la instalación Salesforce en una org vacía ni dos clics reales simultáneos. Las comprobaciones de etiquetas, foco y Enter/Tab no equivalen a una auditoría WCAG completa o con lector de pantalla. Estos límites no cambian el dictamen de V1 preparada para cierre dentro del alcance de demostración.

[Evidencia técnica](evidencias/ENTREGA-4.json), [recorrido y capturas](evidencias/VALIDACION-DE-PANTALLAS.md), [demo y material profesional](DEMO-V1.md).
