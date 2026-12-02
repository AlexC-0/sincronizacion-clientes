# Instalación y comprobación Salesforce

Estado del 02/12/2026: componentes compilados e instalados en la Developer Edition verificada 00Dg700000R6f8zEAB. Validación 0Afg700000MD89bCAD y despliegue 0Afg700000MDZo6CAH satisfactorios, 30 componentes y 15/15 pruebas Apex en ambos. La API permanece local; no hay credencial de callout configurada ni habilitación comercial o demo real. Véase [evidencia](evidencias/CONTINUACION-20261202.md).

## Componentes

- SC_Solicitudes bloquea Account, relee Name y Phone, compara exactamente con la última solicitud y asigna la siguiente versión. Un cambio solo de mayúsculas cuenta. A → B → A produce versiones distintas. Sin cambios devuelve la misma solicitud y no encola otra.
- SC_Envio implementa Queueable y Database.AllowsCallouts. Envía Instantanea__c conservada y realiza el callout antes del DML del resultado.
- SC_Solicitud__c es detalle de Account; SC_Intento__c es detalle de solicitud. Ambos heredan el acceso al padre. No se conceden permisos de creación, edición ni borrado del seguimiento al comercial.
- SC_Comercial concede permiso de acción, acceso Apex y lectura. Comprueba permiso personalizado, CRUD/FLS de cuenta y lectura del seguimiento en servidor. Las consultas de resultados usan WITH USER_MODE; las clases usan with sharing.
- scEnviarCliente presenta la acción Account.SC_EnviarCliente, referencia, UUID, versión y estado, con actualización manual de estado y acceso al registro estándar.

La asignación normal de edición de Account es independiente de SC_Comercial. La acción captura datos accesibles y el servicio escribe internamente el seguimiento; no necesita conceder edición del seguimiento. La eliminación de Account tiene la semántica de cascada de sus detalles: las cuentas ficticias y sus solicitudes deben conservarse como evidencia. Los administradores conservan sus privilegios de administración.

Un trabajo conserva la instantánea original aunque cambie Account después de encolar. Si desaparecen el acceso a la cuenta o la visibilidad del registro, el trabajo no envía una cuenta inaccesible. Si se retira el permiso de acción pero el registro sigue visible, registra ACCESO_RETIRADO. La revisión del trabajo asíncrono permite identificar un fallo de plataforma que impida guardar el resultado.

## Destino y despliegue

Antes de ejecutar, identificar orgId, dominio y edición Developer/Sandbox de un destino autorizado para este proyecto. Si comparte org con otros proyectos, contrastar el inventario y delimitar los componentes SC; no sobrescribir layouts, perfiles ni credenciales ajenos.

~~~powershell
$Target = '<alias verificado para este proyecto>'
sf.cmd data query --target-org $Target --query "SELECT Id, Name, OrganizationType, IsSandbox FROM Organization"
sf.cmd project deploy validate --target-org $Target --manifest manifest/package.xml --test-level RunSpecifiedTests --tests SC_SolicitudesTest --wait 30
sf.cmd project deploy start --target-org $Target --manifest manifest/package.xml --test-level RunSpecifiedTests --tests SC_SolicitudesTest --wait 30
sf.cmd apex run test --target-org $Target --tests SC_SolicitudesTest --code-coverage --result-format human --wait 20
~~~

La continuación del 02/12 ejecutó la consulta de Organization, project deploy start --dry-run y project deploy start con RunSpecifiedTests. Las pruebas se ejecutaron dentro de esas dos operaciones; no se ejecutó por separado apex run test ni project deploy validate. Los comandos anteriores se conservan como procedimiento para una instalación futura. No repetir el despliegue existente por continuidad. El manifiesto contiene solo los componentes de esta integración. No incluye Named/External Credential porque su URL y autenticación deben permanecer fuera de Git.

Las 15 pruebas Apex ejecutadas en la org usan HttpCalloutMock y usuarios con perfil Minimum Access - Salesforce. Cubren éxito, rechazo, timeout, JSON ilegible, UUID/versión/tipo/HTTP incoherentes, doble solicitud, captura anterior a una edición, A → B → A, mayúsculas, teléfono nulo, permiso directo, falta de acceso a objeto/campos e ID inválido. Las 15 finalizaron correctamente: SC_Solicitudes 48/48 ubicaciones cubiertas y SC_Envio 55/56. Los mocks no acreditan conectividad ni sustituyen el recorrido comercial visual.

## Credencial privada

Configurar solo después de disponer de HTTPS autorizado y certificado válido:

1. External Credential SC_ClientesExterna, protocolo Custom, principal nombrado de demostración.
2. En ese principal, guardar el parámetro de autenticación AuthorizationValue con el valor completo Bearer seguido del token privado de la API.
3. Crear una cabecera personalizada Authorization con referencia al parámetro: {!$Credential.SC_ClientesExterna.AuthorizationValue}.
4. Named Credential SC_Clientes con la URL base HTTPS privada y esa External Credential. Habilitar callouts y fórmulas en cabeceras; desactivar la generación automática de Authorization para evitar sustituir la cabecera propia.
5. Conceder acceso al principal a los usuarios comerciales autorizados mediante un conjunto específico de credencial. Comprobar los permisos de User External Credentials necesarios para su licencia/perfil. Asignar SC_Comercial.
6. Añadir la acción Account.SC_EnviarCliente al layout o a las acciones dinámicas de la ficha aplicable, preservando las demás acciones. Asignar los layouts de seguimiento si procede.

Referencia: [credenciales con autenticación personalizada](https://help.salesforce.com/s/articleView?id=sf.nc_create_edit_custom_auth_ext_cred.htm&language=en_US&type=5), [Named Credential](https://help.salesforce.com/s/articleView?id=sf.nc_create_edit_named_credential.htm&language=en_US&type=5), [acceso al principal](https://help.salesforce.com/s/articleView?id=sf.nc_enable_ext_cred_principal.htm&language=en_US&type=5).

No incluir tokens en Apex, Anonymous Apex, logs, Git o capturas. Nunca desactivar la validación del certificado.

## Estados

| Estado | Condición |
| --- | --- |
| Pendiente | Solicitud guardada y trabajo encolado |
| Éxito | HTTP 200 y recibo APLICADA con UUID, org, cuenta y versión concordantes |
| Fallo | Rechazo de negocio concordante 409/422 o retirada de autorización antes del envío |
| Resultado desconocido | Timeout, transporte, respuesta ilegible, 2xx incoherente o respuesta sin recibo concordante |

HTTP 2xx por sí solo no significa éxito. No se guarda como diagnóstico el cuerpo arbitrario de una respuesta ni el texto interno de una excepción. Los recibos concordantes se conservan en el registro protegido.

No hay botón de reintento ni consola global en esta entrega. Volver a solicitar sin cambios devuelve la misma solicitud, incluso si está fallida o desconocida. La recuperación de la entrega 3 debe consultar primero el UUID y conservar la instantánea al retransmitir.

## Sonda y demo real pendientes

Con la API en ejecución detrás de HTTPS, probar desde una máquina externa el GET con un UUID nuevo: sin credencial, 401 NO_AUTORIZADO; con credencial, 404 OPERACION_NO_ENCONTRADA. Un HTML de proxy o una llamada local no sirve como evidencia externa.

La sonda scripts/salesforce-probe.apex usa SC_Clientes y verifica ese 404 específico. Ejecutarla solo con destino autorizado y credencial configurada:

~~~powershell
sf.cmd apex run --target-org $Target --file scripts/salesforce-probe.apex
~~~

Después, como comercial autorizado:

1. Crear Account ficticia con nombre y teléfono; pulsar Enviar al sistema externo y conservar referencia/UUID/v1.
2. Actualizar el estado hasta obtener el resultado. Cotejar recibo API y fila SQL.
3. Vaciar el teléfono, enviar de nuevo y conservar el segundo UUID/v2.
4. Comprobar una sola fila con teléfono null y dos recibos aplicados.
5. Solicitar de nuevo sin cambios: misma segunda referencia y dos recibos totales.
6. Como usuario sin permiso, comprobar la denegación de método y acción; contrastar que una cuenta inaccesible no expone sus solicitudes.

Para SQL, sustituir solo por los identificadores ficticios obtenidos:

~~~sql
SELECT org_id, account_id, version, telefono, operacion_id
FROM clientes WHERE org_id = '<orgId18>' AND account_id = '<accountId18>';
SELECT operacion_id, http_status, recibo
FROM operaciones
WHERE recibo->>'orgId' = '<orgId18>' AND recibo->>'accountId' = '<accountId18>'
ORDER BY creado_en;
~~~

No ejecutar estos pasos sobre cuentas reales ni considerar la prueba de administrador una prueba comercial.
