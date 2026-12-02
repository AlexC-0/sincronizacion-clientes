# Alcance y estado

Fecha: 02/12/2026. Entrega 3 sobre 36aae00, repositorio independiente sincronizacion-clientes, main y origin AlexC-0/sincronizacion-clientes. El estado inicial estaba limpio. No se modificaron componentes de otros proyectos.

## Resultado de la entrega 3

| Recorrido | Estado y evidencia |
| --- | --- |
| API Node/TypeScript/PostgreSQL | Conservada; 12/12 pruebas correctas tras añadir el arnés privado |
| Consola de Operaciones | Implementada e instalada: lista paginada, filtros, detalle, historial y acciones |
| Consulta y recuperación | GET/PUT asíncronos, intérprete común, reserva transaccional y máximo de tres cupos |
| Pruebas Apex | 38/38 correctas en validación e instalación |
| Despliegue principal | 0Afg700000MDX1XCAX, Succeeded, 51 componentes |
| Ficha Account de la aplicación | 0Afg700000MDle0CAD, Succeeded, 3 componentes; preserva fichas y layouts de otras aplicaciones |
| Permiso visual de la acción comercial | 0Afg700000ME8x7CAD, Succeeded, 1 bundle, NoTestRun |
| Acceso a la aplicación desde los conjuntos SC | 0Afg700000MEBYRCA5, Succeeded, 2 conjuntos, NoTestRun |
| HTTPS externo | Cloudflare Quick Tunnel; certificado y 401/404 comprobados |
| Sonda desde Salesforce | GET real por SC_Clientes: 404 OPERACION_NO_ENCONTRADA |
| Alta y actualización | Callouts reales iniciados por métodos Apex: misma fila en v2, teléfono null, dos recibos |
| Respuesta perdida tras commit | GET recupera éxito; un PUT registrado; xmin, ctid y fecha SQL conservados |
| Petición que no llegó | GET 404, recuperación con UUID e instantánea originales; segundo PUT aplicado |
| Consola: métodos de servidor | Lista, detalle, historial y acciones calculadas comprobados con datos reales de demo |
| Navegador y sesión comercial ordinaria | Recorrido visual no completado |
| Concurrencia real en la interfaz | No reproducida; exclusión y respuesta tardía probadas en lógica Apex |
| Permisos temporales | Retirados de la cuenta técnica al terminar; asignaciones preexistentes conservadas |

Destino verificado: Developer Edition 00Dg700000R6f8zEAB. Los cambios pertenecen al manifiesto SC. No se cambiaron perfiles, OWD ni credenciales de otros proyectos.

[Operación y límites](OPERACIONES.md), [instalación Salesforce](SALESFORCE.md), [HTTPS temporal](HTTPS-DEMO.md), [evidencia de entrega 3](evidencias/ENTREGA-3.md) y [resultado estructurado](evidencias/ENTREGA-3.json).

## Criterios V1

| Criterio | Evidencia disponible | Pendiente |
| --- | --- | --- |
| Alta | API real, Apex en org y fila SQL desde callout real | Recorrido visual como comercial ordinario |
| Actualización y orden | Una fila v2 y dos recibos reales; consulta de v1 conserva v2; pruebas v3/v2 y A → B → A | Recorrido visual ordinario |
| Repetición | SQL y HTTP concurrentes; Apex sin segundo encolado; solicitud real sin cambios conserva UUID/v2 | Dos acciones simultáneas reales de interfaz |
| Rechazo de datos | Rechazo HTTP persistido y GET; GET de rechazo con 200 y rechazo de PUT probados en org | Rechazo real presentado en sesión ordinaria |
| Recuperación | Ambos casos con HTTPS real, arnés y SQL; tope de tres y consulta posterior probados en org | Ejecutarlos pulsando las acciones de la pantalla |
| Permisos | Comercial, Operaciones y sin permiso probados con usuarios aislados; campos protegidos; permisos técnicos restaurados | Sesiones ordinarias; la org tiene Account interno ReadWrite, sin denegación entre propietarios bajo Private |
| Estados visibles | LWC compilados e instalados; DTO y reglas de acciones comprobados con datos reales | Verificación visual y accesibilidad funcional del recorrido |

V1 permanece abierta por los límites funcionales y visuales indicados. Una ejecución desde Anonymous Apex como cuenta técnica no equivale a una sesión comercial ordinaria.

## Continuidad

La API normal está restaurada en loopback:3008; PostgreSQL permanece en loopback:55438. El arnés de fallos está retirado. El túnel autorizado conserva su proceso temporal hacia la API normal; deja de funcionar al detenerlo o reiniciar el equipo. La URL y los parámetros privados de SC_Clientes no se versionan.

SC_ClientesExterna, su principal Demo y SC_Clientes están configurados privadamente. SC_Credencial y la aplicación están instalados; es necesario asignar los conjuntos adecuados a las identidades que deban utilizar la aplicación. La cuenta técnica ya no conserva las tres asignaciones temporales de demo.

Se conservan tres cuentas ficticias de Salesforce, cuatro solicitudes, nueve actuaciones y los datos PostgreSQL, además del histórico anterior. No se ejecutó staging, commit ni push. La evolución posterior no requiere reinstalar esta entrega por continuidad.
