# Alcance y estado

Fecha: 02/12/2026. Repositorio independiente sincronizacion-clientes, rama main. Referencia inicial de esta continuación: fb5d2dd. Se conservan .forceignore y force-app/main/default/lwc/jsconfig.json, presentes sin seguimiento al iniciar. Los componentes de los proyectos anteriores no forman parte del manifiesto ejecutado.

## Resultado disponible

| Recorrido | Estado |
| --- | --- |
| Instalación npm, compilación TypeScript y migraciones | Repetidas correctamente el 02/12 |
| PostgreSQL 17.7 nativo, clúster local exclusivo | Arrancado tras el reinicio; aplicación y pruebas separadas |
| Pruebas HTTP + PostgreSQL | 12/12 correctas, ninguna omitida |
| Demo HTTP local | Nueva identidad ficticia: una fila en v2, teléfono null y dos recibos |
| HTTPS externo | No habilitado; la API se mantiene local |
| Validación Salesforce sin instalación | Succeeded, 30 componentes, 15/15 pruebas |
| Despliegue Salesforce | Succeeded, 30 componentes, 15/15 pruebas |
| Cobertura Apex | SC_Solicitudes 48/48; SC_Envio 55/56 |
| Inventario de los objetos instalados | Cero solicitudes y cero intentos de negocio |
| Named/External Credential y acceso al principal | Sin configurar |
| Asignación comercial y acción en layout Account | Pendientes de habilitación |
| Callout real, recorrido visual y demo desde Account | No ejecutados |
| Consola de Operaciones y recuperación manual | Pendientes para entrega 3 |

Destino verificado mediante consulta Organization: 00Dg700000R6f8zEAB, Developer Edition, dominio orgfarm-99d133ad56-dev-ed. Las pruebas Apex se ejecutaron realmente en esta org mediante RunSpecifiedTests en la validación y el despliegue; sus callouts usan HttpCalloutMock.

Validación: 0Afg700000MD89bCAD. Despliegue: 0Afg700000MDZo6CAH. Resultado y comandos en [evidencia de continuación](evidencias/CONTINUACION-20261202.md) y [resultado estructurado](evidencias/SALESFORCE-20261202.json). Se conserva la [evidencia anterior](evidencias/BACKEND.md).

## Criterios V1

| Criterio | Evidencia disponible | Pendiente |
| --- | --- | --- |
| Alta | HTTP/SQL reales; solicitud Apex probada en org | Inicio desde la acción comercial real |
| Actualización y orden | SQL conserva v3; Apex A → B → A y teléfono nulo correctos | Recorrido real Account → API |
| Repetición | Dos esperas SQL concurrentes, un efecto; Apex sin segundo encolado | Doble solicitud comercial real |
| Rechazo de datos | 422 persistido y consultable; rechazo Apex con mock | Rechazo real presentado en Salesforce |
| Recuperación | Corte tras commit, GET y retransmisión conservan recibo y versiones posteriores | Pantalla y recuperación manual de entrega 3 |
| Permisos | Bearer probado; denegaciones de permiso y objeto/campos probadas en org | Acceso efectivo y aislamiento entre cuentas en el recorrido comercial |
| Estados visibles | Clasificación Apex probada; LWC compilado e instalado | Recorrido visual comercial y consola de Operaciones |

V1 permanece abierta. No se atribuye al mock la conectividad HTTPS ni una demo de usuario.

## Continuidad

La API permanece en http://127.0.0.1:3008; PostgreSQL escucha en 127.0.0.1:55438. No hay túnel, endpoint externo ni credencial de callout configurados. Mantener el servicio local impide el callout directo desde Salesforce.

Para avanzar al primer recorrido externo se necesita habilitar una ruta HTTPS autorizada; después, configurar privadamente SC_Clientes y su External Credential, asignar acceso al principal y SC_Comercial, y añadir la acción a la ficha de Account. El manifiesto de producto ya está instalado y no requiere repetirse por continuidad.

No se crearon cuentas ficticias persistentes en Salesforce en esta continuación. La demo HTTP sí conserva su nueva identidad y sus dos recibos en PostgreSQL. Las pruebas limpian exclusivamente sincronizacion_test. No se ejecutó staging, commit ni push.
