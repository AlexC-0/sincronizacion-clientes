# Entrega 3 — 02/12/2026

## Implementación e instalación

Referencia inicial 36aae00, main, árbol limpio, origin AlexC-0/sincronizacion-clientes. Se conservó el backend y se ampliaron SC_Solicitudes y el seguimiento existente.

Se implementaron el intérprete compartido SC_Recibos, el control transaccional SC_Control, Queueable SC_Trabajo, la API SC_Operaciones, la pantalla scOperaciones, los conjuntos y permisos específicos, la aplicación SC_Clientes y su ficha Account. SC_Envio conserva la compatibilidad con trabajos anteriores.

| Operación | ID | Resultado |
| --- | --- | --- |
| Validación de recuperación y credencial | 0Afg700000ME3uDCAT | Succeeded, 38/38 pruebas |
| Despliegue principal | 0Afg700000MDX1XCAX | Succeeded, 51 componentes, 38/38 pruebas |
| Validación de ficha Account | 0Afg700000ME79pCAD | Succeeded, 3 componentes, NoTestRun |
| Despliegue de ficha Account | 0Afg700000MDle0CAD | Succeeded, 3 componentes, NoTestRun |
| Permiso visual comercial | 0Afg700000ME8x7CAD | Succeeded, 1 bundle, NoTestRun |
| Visibilidad de aplicación en los conjuntos SC | 0Afg700000MEBYRCA5 | Succeeded, 2 conjuntos, NoTestRun |

Los componentes instalados de la fase anterior solo se volvieron a desplegar cuando formaban parte del manifiesto ampliado o de los cambios necesarios. Las comprobaciones posteriores de ficha no repitieron pruebas Apex sin cambios.

## Pruebas ejecutadas

npm run build y npm test: 12/12 pruebas HTTP/PostgreSQL correctas, ninguna omitida; duración aproximada 1,33 s. La suite mantuvo su base aislada sincronizacion_test. No se cambió el contrato de producción de la API.

38 pruebas Apex correctas en la validación e instalación finales del núcleo: las 15 comerciales y 23 de Operaciones. Cubren GET aplicado y rechazado con HTTP 200, consulta sin PUT, GET desconocido y reenvío exacto, transporte/HTML/401/recibo incoherente, tres cupos, consulta al agotarlos, recibo histórico, reserva duplicada, trabajo terminado/obsoleto, generación tardía, compatibilidad histórica y permisos.

La exclusión fue probada mediante lógica transaccional y consultas de estado de AsyncApexJob. No se capturaron dos acciones reales simultáneas en el navegador. La prueba de doble reserva conserva un único trabajo; la respuesta de otra generación no sustituye un resultado definitivo.

Account interno es ReadWrite y externo Private en la configuración existente. Los ensayos de cuenta inaccesible cubren ausencia de permisos de objeto/campos; no una denegación entre propietarios bajo un OWD privado inexistente para usuarios internos. No se cambiaron OWD ni perfiles.

## HTTPS y sonda reales

cloudflared 2026.11.2 abrió un Quick Tunnel autorizado hacia loopback:3008. API con Bearer y PostgreSQL en loopback:55438. Se comprobaron certificado válido, 401 sin token y 404 específico con token por HTTPS desde el equipo.

External Credential SC_ClientesExterna, principal Demo y Named Credential SC_Clientes configurados privadamente. Token cifrado y URL fuera de Git; archivo privado de carga del token retirado. SC_Credencial concede únicamente acceso a ese principal.

scripts/salesforce-probe.apex obtuvo realmente 404 OPERACION_NO_ENCONTRADA desde Developer Edition 00Dg700000R6f8zEAB. Ese callout acredita el recorrido externo desde Salesforce.

## Demo real y SQL

Se crearon tres cuentas ficticias y se utilizaron los métodos comerciales y de Operaciones desde Anonymous Apex en la cuenta técnica. Los trabajos asíncronos hicieron callouts reales mediante la credencial. No se ejecutó una sesión comercial ordinaria ni el recorrido visual LWC.

| Caso | Cuenta ficticia | UUID | Resultado |
| --- | --- | --- | --- |
| Alta normal v1 | 001g700001PnaD8AAJ | a38ee8de-74a7-4386-b370-68d86c00203f | APLICADA |
| Actualización normal v2 | misma cuenta | 58ce448c-18ad-4a95-b0d9-ef27c6e1f3a9 | APLICADA, teléfono null |
| Respuesta perdida | 001g700001PnaD9AAJ | 11a32d71-2c6e-4933-b628-4e4e0534c63a | GET recuperó APLICADA sin otro PUT |
| Petición no recibida | 001g700001PnaDAAAZ | aea4fdad-3ea6-4971-94a5-02869d459cb3 | GET 404, reenvío con el mismo UUID y cuerpo, APLICADA |

Resultado final: **tres filas cliente, cuatro recibos, cuatro solicitudes y nueve actuaciones**. Las solicitudes quedaron Exito, sin trabajo activo.

El arnés privado leyó el recibo persistido antes de cortar la respuesta de la operación perdida. Salesforce quedó Desconocido y después consultó su recibo: Envios__c=1. SQL mantuvo xmin=980, ctid=(0,6), actualizado_en y todos los valores de la fila. Auditoría: un PUT al origen y un GET posterior.

En la operación que no llegó, el arnés acreditó cero recibos antes del corte. El primer GET específico devolvió 404. Recuperar volvió a consultar y reenvió la misma operación; Envios__c=2, Cupos__c=2, una fila cliente y un recibo. Se contrastó el contenido canónico persistido con Instantanea__c y el recibo PostgreSQL con Recibo__c en las cuatro operaciones.

En la cuenta normal, modificar el teléfono creó v2 y una nueva operación. Solicitar otra vez sin cambios devolvió esa misma segunda solicitud, sin una tercera operación. Consultar el recibo de v1 después de v2 conservó el cliente en v2.

Los métodos reales de lista y detalle comprobaron cuatro solicitudes finales, historial presente, consultas permitidas y recuperación deshabilitada por resultado definitivo. Los datos estructurados y comprobaciones están en [ENTREGA-3.json](ENTREGA-3.json).

~~~sql
SELECT org_id, account_id, version, telefono, operacion_id, actualizado_en, xmin, ctid
FROM clientes
WHERE org_id = '00Dg700000R6f8zEAB'
  AND account_id IN ('001g700001PnaD8AAJ','001g700001PnaD9AAJ','001g700001PnaDAAAZ');
SELECT operacion_id, http_status, recibo
FROM operaciones
WHERE recibo->>'orgId' = '00Dg700000R6f8zEAB'
  AND recibo->>'accountId' IN ('001g700001PnaD8AAJ','001g700001PnaD9AAJ','001g700001PnaDAAAZ')
ORDER BY creado_en;
~~~

## Fallos conservados y correcciones

La primera validación, 0Afg700000MDTSYCA5, falló por UUID duplicado en un fixture. Se corrigió el generador del fixture; las validaciones posteriores pasaron. No fue un defecto de repetición de la API.

Dos validaciones de la ficha fallaron por nombres incorrectos del componente estándar: 0Afg700000MDvv5CAD y 0Afg700000ME5OACA1. Se corrigió a force:detailPanel según la Metadata API; la validación e instalación de ficha posteriores fueron correctas.

Un sondeo de doble reserva dentro de Anonymous Apex se revirtió: AuraHandledException no puede lanzarse en ese contexto. No se presenta ese sondeo como una ejecución de doble clic real. La prueba aislada de doble reserva sí pasó; la recuperación real se ejecutó posteriormente sin ese sondeo y conservó el UUID.

La captura local de resultados tuvo ajustes de lectura de archivos compartidos y de JSON UTF-16 de PowerShell; el cotejo final pasó tras corregirlos. No requirió cambios en las solicitudes persistidas.

## Cierre operativo

El arnés se retiró y la API normal quedó restaurada en loopback:3008. El túnel de desarrollo apunta a esa API normal. No hay rutas públicas de provocación de fallos.

Se retiraron de la cuenta técnica solo las asignaciones SC_Comercial, SC_Operaciones y SC_Credencial creadas temporalmente para esta demo, comparando con el inventario previo. Se conservan los conjuntos y credenciales, las cuentas ficticias y todas las evidencias. No hubo cambios en el índice Git, commits o push.

La revisión editorial abarca código, metadatos, scripts, documentación y plantillas propias afectados. Las evidencias exportadas no contienen tokens, URL privada del túnel ni cabeceras de autorización. V1 conserva los siete criterios y sus límites en STATUS.md.

Comprobación de cierre: inventarios previo y posterior de la cuenta técnica con cero asignaciones SC; tres asignaciones temporales retiradas. El control local de restauración se ajustó para interpretar arrays JSON y comparar los inventarios sin ambigüedad; la comprobación independiente final coincidió. SC_Comercial y SC_Operaciones no tenían asignados al completar su visibilidad de aplicación. API normal y túnel activos; arnés terminado. HTTP 401/404 vuelto a comprobar por la ruta pública. Revisión final de 104 archivos versionables: token y URL privada ausentes; búsqueda editorial sin coincidencias.
