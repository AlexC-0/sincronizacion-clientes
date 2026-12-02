# Instalación y comprobación Salesforce

Entrega 3 instalada en Developer Edition 00Dg700000R6f8zEAB el 02/12/2026. El manifiesto de producto contiene únicamente los componentes SC de sincronizacion-clientes. Los IDs y resultados de despliegue están en [la evidencia](evidencias/ENTREGA-3.md); se conservan las evidencias de las entregas anteriores.

## Instalación o evolución en otro destino autorizado

Identificar orgId, dominio y edición antes de escribir. No reutilizar un alias como prueba de identidad. Comparar los componentes existentes; conservar la configuración ajena a la integración.

~~~powershell
$Target = '<usuario o alias verificado del destino>'
sf.cmd data query --target-org $Target --query "SELECT Id, Name, OrganizationType, IsSandbox FROM Organization"
sf.cmd project deploy start --dry-run --target-org $Target --manifest manifest/package.xml --test-level RunSpecifiedTests --tests SC_SolicitudesTest --tests SC_OperacionesTest --wait 30
sf.cmd project deploy start --target-org $Target --manifest manifest/package.xml --test-level RunSpecifiedTests --tests SC_SolicitudesTest --tests SC_OperacionesTest --wait 30
~~~

El destino actual ya pasó validación y despliegue con 38 pruebas. No repetirlos sin cambios o necesidad de instalación en otro destino. Las modificaciones posteriores de ficha y permiso visual se desplegaron por separado con NoTestRun: no cambiaban Apex.

## Componentes y configuración de la aplicación

SC_Solicitudes conserva la acción comercial: Account bloqueada, instantánea completa, UUID v4, versión por cambio y reutilización sin segundo encolado. SC_Control reserva generación, cupo e historial. SC_Trabajo procesa envío inicial, consulta o recuperación. SC_Recibos interpreta el contrato de PUT y GET. SC_Envio conserva compatibilidad con los trabajos de la entrega anterior.

SC_Operaciones expone lista, detalle y actuaciones. scOperaciones implementa la pestaña operativa. La aplicación SC_Clientes incluye Cuentas, Operaciones de clientes y Solicitudes. SC_Cuenta es una ficha Account exclusiva de esa aplicación; incorpora scEnviarCliente junto al detalle estándar. No modifica layouts ni fichas globales. La Quick Action Account.SC_EnviarCliente sigue disponible para añadirla a un layout específico si se requiere otra aplicación.

Los objetos de seguimiento son detalles de Account y heredan su acceso. Los campos críticos tienen solo lectura para los conjuntos ordinarios. No hay Flow, integración adicional ni programación automática.

## Permisos

Asignar a cada identidad según su función:

| Función | Conjuntos |
| --- | --- |
| Comercial | SC_Comercial y SC_Credencial |
| Operaciones | SC_Operaciones y SC_Credencial |
| Ambas funciones, si se autoriza | Los tres conjuntos |

SC_Operaciones no concede SC_EnviarCliente. Los conjuntos no conceden View All ni Modify All y no modifican perfiles. La edición de Account depende de los permisos comerciales preexistentes; no se concede edición del seguimiento para operar la integración.

SC_Comercial y SC_Operaciones incluyen la visibilidad de SC_Clientes y de la pestaña Account, sin modificar perfiles. El acceso a la aplicación puede revisarse desde App Manager. Abrir **Sincronización de clientes** desde el iniciador o la navegación correspondiente. El administrador debe asignar los conjuntos a los usuarios de uso continuado: las asignaciones técnicas de la demo fueron temporales y están retiradas.

La org actual tiene Account interno ReadWrite. El aislamiento de registros respeta esa configuración existente. No se alteró OWD para fabricar un ensayo de denegación entre propietarios.

## Credencial privada y HTTPS

SC_Credencial referencia SC_ClientesExterna-Demo. La External Credential y la Named Credential deben existir antes de instalar ese conjunto. En el destino actual ya están creadas. Para otro destino, preparar primero esos dos componentes mediante Setup o la API privada de configuración y después desplegar el manifiesto.

- External Credential SC_ClientesExterna: Custom; principal nombrado Demo.
- Parámetro cifrado AuthorizationValue en el principal: valor completo Bearer seguido del token privado de API_TOKEN.
- Cabecera Authorization: {!$Credential.SC_ClientesExterna.AuthorizationValue}.
- Named Credential SC_Clientes: endpoint HTTPS privado de la API; External Credential anterior; fórmulas en cabecera habilitadas; generación automática de Authorization desactivada.

URL y token no se incluyen en el código ni en Git. El token no se utiliza en Anonymous Apex ni en argumentos de comandos. La carga privada empleó un archivo local temporal retirado después de guardarlo cifrado en Salesforce.

[HTTPS de demostración](HTTPS-DEMO.md) describe la ruta temporal. No desactivar la validación del certificado ni publicar PostgreSQL.

Referencia de configuración: [autenticación personalizada](https://help.salesforce.com/s/articleView?id=sf.nc_create_edit_custom_auth_ext_cred.htm&language=en_US&type=5), [Named Credential](https://help.salesforce.com/s/articleView?id=sf.nc_create_edit_named_credential.htm&language=en_US&type=5) y [acceso al principal](https://help.salesforce.com/s/articleView?id=sf.nc_enable_ext_cred_principal.htm&language=en_US&type=5).

## Comprobaciones

Las 38 pruebas ejecutadas con RunSpecifiedTests incluyen las 15 anteriores y 23 de Operaciones. Utilizan usuarios aislados y HttpCalloutMock; se separan de los callouts reales de la demo.

La sonda real puede repetirse únicamente con credencial y permisos autorizados:

~~~powershell
sf.cmd apex run --target-org $Target --file scripts/salesforce-probe.apex
~~~

Debe recibir 404 y el código OPERACION_NO_ENCONTRADA. La sonda no crea clientes.

Para la demo comercial ordinaria pendiente: crear o seleccionar una cuenta ficticia accesible en la aplicación SC, enviar, esperar al resultado, vaciar el teléfono y enviar otra vez. Repetir sin cambios debe conservar la segunda solicitud. Cotejar con la SQL de evidencia una sola fila y dos recibos.

La consola permite consultar un recibo perdido y recuperar una operación no recibida. Los estados, contadores y reglas se describen en [OPERACIONES.md](OPERACIONES.md). El arnés de fallos no debe estar activo para el uso normal.

## Evidencias y límites

El recorrido real de esta entrega se inició con Anonymous Apex en la cuenta técnica, pasó por Queueable, Named Credential, HTTPS y PostgreSQL. La consulta y recuperación usaron los mismos métodos de servidor que la pantalla; el navegador y la sesión comercial ordinaria no quedaron comprobados.

No presentar esas ejecuciones como prueba visual o como prueba de dos usuarios pulsando simultáneamente. Mantener los límites V1 de [STATUS.md](STATUS.md).
