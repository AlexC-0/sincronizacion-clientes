# Continuación y comprobación — 02/12/2026

## Estado inicial y destino

Raíz C:\Users\kaosk\source\repos\sincronizacion-clientes, main, origin AlexC-0/sincronizacion-clientes. HEAD fb5d2dd. Backend y metadatos de la entrega anterior presentes y versionados. .forceignore y force-app/main/default/lwc/jsconfig.json presentes sin seguimiento; conservados.

Se verificó Organization por CLI: Id 00Dg700000R6f8zEAB, Name ALTM, OrganizationType Developer Edition e IsSandbox=false. El dominio coincide con la sesión visible de desarrollo. No se realizaron modificaciones en los componentes de otros proyectos.

## Backend ejecutado

Comandos realizados desde la raíz:

~~~powershell
npm.cmd ci --ignore-scripts --no-audit --no-fund
.\scripts\postgres-local.ps1
npm.cmd run build
npm.cmd run migrate
npm.cmd test
npm.cmd run demo
~~~

El servicio se inició en segundo plano con node --env-file=.env dist/src/main.js, con salida en .local y sin imprimir el token.

Resultado: 12 pruebas, 12 correctas, cero fallidas u omitidas, duración 1567,8774 ms. Dos peticiones simultáneas acreditadas mediante esperas SQL; un solo efecto y recibo para el mismo UUID. La v2 tardía devuelve VERSION_ANTIGUA, v3 se conserva y repetir v1 devuelve su éxito original. El arnés corta la respuesta después de leer el commit; GET y el PUT repetido conservan el recibo y xmin/ctid. Una versión posterior tampoco se sobrescribe durante la recuperación.

El arranque notificó estado previo de PostgreSQL y recuperación automática tras un cierre no limpio. Terminó disponible y las migraciones, pruebas y demo finalizaron correctamente. No se borró ni reinicializó el clúster.

## Demo HTTP y SQL

Datos ficticios conservados en la base de aplicación:

| UUID | Versión | Resultado |
| --- | --- | --- |
| 19977843-8b51-4831-a7f1-da3dd8497a39 | 1 | APLICADA |
| ebce3349-bce7-43f1-8604-0e1c405aa1d7 | 2 | APLICADA |

orgId 00D000000000001EAA; accountId 001532058855857AAA. Una fila, versión 2, teléfono null y operacion_id ebce3349-bce7-43f1-8604-0e1c405aa1d7; dos recibos. Repetir v1 conservó su recibo original. Salida de la demo: [DEMO-LOCAL-20261202.json](DEMO-LOCAL-20261202.json).

~~~sql
SELECT org_id, account_id, version, telefono, operacion_id
FROM clientes
WHERE org_id = '00D000000000001EAA' AND account_id = '001532058855857AAA';
SELECT operacion_id, http_status, recibo
FROM operaciones
WHERE operacion_id IN (
  '19977843-8b51-4831-a7f1-da3dd8497a39',
  'ebce3349-bce7-43f1-8604-0e1c405aa1d7'
) ORDER BY creado_en;
~~~

No es un recorrido originado en Salesforce.

## Salesforce ejecutado

El selector --target-org no admitió una URL como identidad de autorización y devolvió NamedOrgNotFoundError. Se consultó el inventario local y se utilizó el usuario técnico cuyo dominio y orgId coinciden con el destino verificado.

~~~powershell
$Target = 'alexcobian.000.0b6068796071@agentforce.com'
sf.cmd data query --target-org $Target --query "SELECT Id, Name, OrganizationType, IsSandbox FROM Organization" --json
sf.cmd project deploy start --dry-run --target-org $Target --manifest manifest/package.xml --test-level RunSpecifiedTests --tests SC_SolicitudesTest --wait 2 --json
sf.cmd project deploy start --target-org $Target --manifest manifest/package.xml --test-level RunSpecifiedTests --tests SC_SolicitudesTest --wait 2 --json
sf.cmd data query --target-org $Target --query "SELECT count() FROM SC_Solicitud__c" --json
sf.cmd data query --target-org $Target --query "SELECT count() FROM SC_Intento__c" --json
~~~

| Operación | ID | Resultado |
| --- | --- | --- |
| Validación, checkOnly=true | 0Afg700000MD89bCAD | Succeeded; 30 componentes; 15/15 pruebas |
| Instalación, checkOnly=false | 0Afg700000MDZo6CAH | Succeeded; 30 componentes; 15/15 pruebas |

El despliegue terminó a las 13:59:56 UTC. Cobertura: SC_Solicitudes 48/48 ubicaciones, SC_Envio 55/56. Cero errores de pruebas. Los 15 métodos ejecutados figuran en [SALESFORCE-20261202.json](SALESFORCE-20261202.json).

Los escenarios cubren éxito, rechazo, timeout, JSON ilegible, UUID/versión/tipo/HTTP incoherentes, doble solicitud sin otro encolado, cambios después de capturar la instantánea, A → B → A con cambio de mayúsculas, teléfono nulo, falta de permiso, acceso insuficiente a objeto/campos e ID inválido.

El inventario final obtuvo cero solicitudes y cero intentos. No se asignó SC_Comercial, no se configuró el principal de una credencial y no se modificó ningún layout de Account. No se creó una cuenta de demo persistente.

## Límites

La API se mantiene local. No se abrió un túnel ni se descargó cloudflared. No se verificó un certificado o petición HTTPS externa ni un callout real. Las comprobaciones Apex anteriores usan HttpCalloutMock.

El recorrido de navegador no pudo ejecutarse desde el conector disponible, aunque la pestaña mostraba el grupo de conexión activo. La instalación y las comprobaciones remotas se realizaron por CLI con destino explícito. No se extrajeron identificadores internos del proceso del navegador.

No se ejecutaron staging, commits ni push. La revisión editorial final se limita a los archivos propios y a los nuevos documentos de evidencia; se conservan licencias y créditos legítimos.

Comprobación final: HTTP local 401 NO_AUTORIZADO sin token y 404 OPERACION_NO_ENCONTRADA con token. SQL independiente confirma una fila en v2 con teléfono null y dos recibos para la identidad de demo de hoy. Revisados 68 archivos propios versionados o pendientes: token privado ausente y búsqueda editorial sin coincidencias en las fuentes y documentos. .env y .local están excluidos. El índice Git no contiene cambios preparados.
