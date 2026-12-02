# Alcance y estado

Fecha: 02/12/2026. Entrega 4 sobre 0edcfa3, main, origin AlexC-0/sincronizacion-clientes. El estado inicial estaba limpio. Proyecto independiente sincronizacion-clientes. Sin cambios en P06/P07 ni staging, commits o push.

V1 cumple el alcance de demostración comprometido y queda preparada para cierre. Los siete criterios tienen evidencia; no queda un requisito obligatorio pendiente. La disponibilidad del túnel y la activación de identidades para otra sesión son preparación operativa, no disponibilidad productiva.

## Matriz final

| Criterio | Comprobación y resultado | Evidencia y límites |
| --- | --- | --- |
| AC-01 Alta | Comercial ordinario crea Account y envía desde la ficha; SC-000004, UUID y v1 visibles, resultado Éxito y una fila SQL | Nueva: [Entrega 4](evidencias/ENTREGA-4.md), ui.normalV1, clientes y detalles del JSON |
| AC-02 Actualización y protección del orden | Vaciar teléfono produce SC-000005/v2 sobre la misma fila. Consultar v1 conserva v2/null. La cuenta de paginación termina en v12; v3, v7 y v9 tardías se rechazan con VERSION_ANTIGUA | Nueva: recibos y SQL de entrega 4. Se conservan pruebas de orden v3/v2 y A → B → A de entregas anteriores |
| AC-03 Repetición sin duplicados ni reaplicación | Repetir sin cambios conserva UUID/v2 y dos solicitudes. GET de respuesta perdida conserva xmin, ctid y actualizado_en, sin segundo PUT | Nueva: UI, SQL y auditoría de entrega 4. Concurrencia HTTP/SQL acreditada por la suite; exclusión y respuesta tardía por Apex de entrega 3. No se reprodujeron dos clics simultáneos reales |
| AC-04 Rechazo comprensible | Teléfono correo@example.invalid guardado en Salesforce; rechazo persistido 422 DATOS_INVALIDOS, diagnóstico de telefono y cero clientes antes de corregir. Corrección genera v2 nueva y Éxito | Nueva: SC-000006/7, captura y rechazoAntes en evidencia. GET 200 del recibo rechazado conserva Fallo |
| AC-05 Recuperación controlada | Pérdida tras commit: consultar recupera Éxito con un envío, sin PUT adicional ni reescritura. Corte antes de llegar: GET 404 y recuperación con UUID, versión y bytes originales, dos envíos, una fila y un recibo | Nueva: SC-000008/9, hashes y SQL antes/después. Límite de tres, reservas y respuestas tardías: 38 pruebas Apex previas conservadas; no se repiten fixtures |
| AC-06 Permisos | Comercial envía; Operaciones consulta y recupera y tiene Enviar deshabilitado con motivo; sin permiso no accede a la aplicación. Seguimiento sin edición de negocio | Nueva: tres sesiones ordinarias y perfil Platform estándar. Métodos invocados desde UI; negativas de invocación directa, retirada y FLS conservadas en pruebas Apex previas. Account interno ReadWrite: sin atribuir denegación entre propietarios bajo Private |
| AC-07 Estados visibles | Pendiente, Éxito, Fallo y Resultado desconocido observados, con referencia, UUID, versión, diagnóstico y motivos. Filtros por estado/cuenta, actualización, páginas 20 + 2 sin duplicados y regreso a la primera | Nueva: capturas y DTO. Enter en Enviar y consulta; Tab desde Aplicar filtros a Actualizar estado. Etiquetas principales comprobadas; sin auditoría WCAG completa ni lector de pantalla |

## Comprobaciones nuevas y conservación

12/12 pruebas PostgreSQL correctas en base vacía aislada. Compilación, instalación de dependencias, migración, demo y reinicio ejecutados. Puerto de otro clúster rechazado antes de crear bases; .env existente conservado. Correcciones limitadas a cuatro scripts locales: parámetros de puertos, identidad del clúster, PORT de demo y huella de cuerpos del arnés. Sin cambios de contrato, Apex, LWC o dependencias.

Recuperación Metadata API satisfactoria y trece archivos de clases/LWC coincidentes tras normalizar saltos de línea y espacios de extremos. Sin validación, despliegue o suite Apex nuevos; se conserva el 38/38 de [entrega 3](evidencias/ENTREGA-3.md). No se realizó una instalación Salesforce en una org vacía.

Se conservan cinco cuentas nuevas, dieciocho solicitudes y veinticuatro actuaciones de entrega 4. PostgreSQL conserva cinco filas cliente y dieciocho recibos nuevos: catorce aplicaciones, un rechazo de datos y tres rechazos de versión antigua. Histórico SQL de entrega 3 contrastado sin diferencias, incluidos xmin, ctid y fecha. No se borraron cuentas ni recibos.

## Estado al terminar

Arnés retirado, API normal en loopback:3008, PostgreSQL principal en loopback:55438 y túnel temporal autorizado activo. Copia aislada detenida sin borrar su base. URL y parámetros privados excluidos de Git. Las tres identidades nuevas quedaron desactivadas y las licencias Platform volvieron a 3/6; la cuenta técnica conserva cero asignaciones SC. Sin cambios de perfiles, OWD ni políticas globales. La sesión de navegador preexistente se conserva.

[Evidencia técnica](evidencias/ENTREGA-4.json), [recorrido y capturas](evidencias/ENTREGA-4.md), [demo y material profesional](ENTREGA-V1.md).
