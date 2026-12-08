# Operaciones y recuperación

La aplicación **Sincronización de clientes** incluye Cuentas, Operaciones de clientes y Solicitudes. La ficha Account de esta aplicación incorpora el componente comercial; no sustituye los layouts o las fichas de otras aplicaciones.

## Permisos

- SC_Comercial: solicitar nuevas instantáneas y consultar su seguimiento comercial.
- SC_Operaciones: listar solicitudes accesibles, consultar recibos y recuperar; no concede SC_EnviarCliente.
- SC_Credencial: acceso al principal Demo de SC_ClientesExterna. Es necesario para los callouts reales y se asigna solo a las identidades autorizadas.

Los conjuntos no conceden View All, Modify All ni edición de solicitudes o intentos. El acceso a estos registros depende de Account por relaciones maestro-detalle. Apex revalida permiso personalizado, acceso a objetos/campos y cuenta al reservar y al ejecutar; las consultas de la pantalla usan modo usuario. La acción comercial aparece deshabilitada sin su permiso. Un usuario de Operaciones no puede crear modificaciones comerciales por invocación directa.

La org de demostración tiene Account interno ReadWrite. Por ello, sus usuarios internos con lectura de Account pueden ver cuentas de otros propietarios según esa configuración preexistente. No se cambió la compartición global para esta validación. Las pruebas de cuenta inaccesible ejercitan ausencia de acceso a objetos/campos; no demuestran una denegación entre dos propietarios bajo OWD Private.

## Uso de la pantalla

Filtrar por estado y, si procede, seleccionar Account. Aplicar filtros y abrir una referencia. La lista muestra 20 solicitudes por página; el historial muestra 50 actuaciones por página y permite cargar las anteriores. Ambas paginaciones usan Id, sin OFFSET.

El detalle presenta estado funcional, trabajo activo, diagnóstico, envíos registrados y cupos utilizados. Actualizar estado lee Salesforce. Consultar resultado reserva un GET al servicio. Recuperar operación reserva un GET y solo reenvía si obtiene exactamente el 404 OPERACION_NO_ENCONTRADA. Los botones se calculan también en servidor y muestran el motivo de deshabilitación.

| Resultado del GET | Comportamiento |
| --- | --- |
| 200 con recibo APLICADA concordante | Éxito, sin PUT |
| 200 con recibo rechazado concordante | Fallo definitivo, sin PUT |
| 404 con código OPERACION_NO_ENCONTRADA | Incertidumbre; en una recuperación permitida, PUT de la solicitud original |
| 401, HTML, timeout, JSON incoherente u otro resultado | Mantiene incertidumbre; no habilita PUT |

Un recibo debe coincidir exactamente con UUID, org, cuenta y versión y tener estado/código y HTTP admitidos. GET 200 puede contener un rechazo; no se exige su HTTP original de PUT. El intérprete SC_Recibos centraliza esas reglas. Un error posterior de consulta no degrada un resultado definitivo ya confirmado.

Reenviar conserva UUID, versión y Instantanea__c byte por byte; no vuelve a leer los valores actuales de Account. Una modificación nueva utiliza la acción comercial. Una solicitud histórica puede recuperar su recibo aunque el cliente ya esté en otra versión.

## Tres envíos y diagnóstico de trabajos

El máximo es **tres cupos de envío por operación, incluido el inicial**. Una consulta no consume un envío. La recuperación reserva un cupo antes de encolar, y lo libera si el GET confirma un recibo o falla sin llegar al PUT. Los rechazos definitivos y el éxito impiden recuperar. Las consultas siguen disponibles al agotar los cupos.

Envios__c cuenta las invocaciones PUT cuyo seguimiento pudo registrarse, incluidos timeout y errores de transporte. Cupos__c añade reservas pendientes o inciertas. Si un trabajo termina sin guardar seguimiento, puede ser imposible saber si envió: se conserva su cupo por precaución, sin inventar un envío confirmado. La interfaz distingue ambos contadores; no repone automáticamente esos cupos.

SC_Control bloquea la solicitud, comprueba AsyncApexJob y reserva generación, cupo e historial antes de encolar. El trabajo no depende de mantener ese bloqueo durante el callout. SC_Trabajo hace GET/PUT antes del DML final y comprueba la generación bajo bloqueo al guardar. Una respuesta de otra generación se descarta.

Si AsyncApexJob sigue Queued, Holding, Preparing o Processing, no se permite otra actuación. Si terminó, falló, fue abortado o ya no está disponible, se permite una consulta conciliadora; la reserva anterior se marca TRABAJO_SIN_SEGUIMIENTO. Una consulta puede liberar el indicador obsoleto sin reenviar. Un resultado definitivo nunca se sustituye por incertidumbre. No se abortan trabajos activos desde esta pantalla.

Los registros anteriores se adaptan al usarlos: los intentos sin Tipo__c cuentan como envíos históricos. Se conservan sus registros y recibos. Los antiguos trabajos SC_Envio pendientes dejan la solicitud desconocida para que se consulte su recibo; no se duplican automáticamente.

## Comprobaciones y límites

El 02/12/2026 se comprobaron la reserva repetida y la respuesta tardía en Apex. Esas pruebas acreditan la lógica transaccional, no una captura de dos clics reales simultáneos. La [comprobación de envío y recuperación](evidencias/ENVIO-Y-RECUPERACION.md) acreditó callouts reales con la cuenta técnica; sus permisos temporales se retiraron. La validación de pantallas completó las sesiones ordinarias de Comercial, Operaciones y la identidad sin permisos de negocio: [recorridos y capturas](evidencias/VALIDACION-DE-PANTALLAS.md).

El arnés scripts/demo-harness.ts se usa únicamente con fixtures ficticios declarados en .local/harness.json. Publica el mismo contrato autenticado en loopback:3008 y mantiene la API interna en loopback:3010. No añade rutas, cabeceras ni parámetros públicos de provocación de fallos. Para cada UUID de las cuentas declaradas, corta una sola respuesta después del commit o una sola petición antes de llegar. La auditoría privada no guarda Authorization ni cuerpos completos. Registra SHA-256 del cuerpo de cada PUT autenticado para cotejar que una recuperación conserva los bytes originales.

Al terminar las comprobaciones se retira el arnés y se restaura src/main en 3008. No repetir estos fixtures por continuidad ni provocar fallos sobre cuentas ajenas a la demo.

## Repetición acotada de una demo autorizada

Utilizar únicamente cuentas ficticias nuevas y conservar las anteriores. Con la identidad comercial y de Operaciones autorizada, scripts/demo-crear-cuentas.apex crea tres cuentas nuevas y devuelve sus IDs; no inicia envíos. Puede ejecutarse con sf apex run --target-org $Target --file scripts/demo-crear-cuentas.apex.

Para ensayar las pérdidas, detener solo el proceso de la API normal de este proyecto y preparar .local/harness.json con los IDs ficticios recién creados:

~~~json
[
  { "accountId": "<id18 de la cuenta ficticia de respuesta perdida>", "behavior": "afterCommit" },
  { "accountId": "<id18 de la cuenta ficticia sin llegada>", "behavior": "beforeArrival" }
]
~~~

~~~powershell
npm.cmd run build
node --env-file=.env dist/scripts/demo-harness.js
~~~

Mantener el túnel apuntando a loopback:3008. Desde la aplicación, enviar una primera instantánea por cada cuenta y actualizar el estado hasta terminar el trabajo. En la cuenta normal, vaciar el teléfono y enviar v2; repetir sin cambios debe conservar la misma segunda solicitud. En la cuenta de respuesta perdida, consultar desde Operaciones; debe aparecer Éxito con un envío registrado y sin otra escritura SQL. En la cuenta sin llegada, consultar el UUID y verificar OPERACION_NO_ENCONTRADA; recuperar debe conservar UUID y versión y acabar con dos invocaciones de envío, una fila y un recibo.

Consultar también el recibo de v1 normal tras v2 y comprobar que la fila mantiene v2. Usar las consultas SQL de la evidencia con los IDs nuevos. El arnés escribe auditoría en .local/harness-audit.ndjson y consume cada fallo una sola vez por UUID durante ese proceso. No reutilizar el proceso o los fixtures para otra operación comercial.

Al finalizar, detener el arnés, arrancar npm start en su lugar y retirar los permisos que fueran temporales. Conservar los datos ficticios y los recibos. La ejecución visual de estas instrucciones quedó comprobada en la validación de pantallas con cuentas nuevas y sesiones ordinarias. Sus datos se conservaron y el arnés se retiró al cerrar aquella sesión.

## Validación desde Comercial y Operaciones

Comercial creó cinco cuentas ficticias desde Nuevo. En la cuenta normal se observaron Pendiente y Éxito, el borrado del teléfono en v2 y la repetición sin operación nueva. Un teléfono no admitido por el contrato mostró Fallo con el campo indicado; la corrección produjo otra solicitud. Operaciones consultó el recibo histórico, filtró por estado y cuenta, revisó detalle/historial y recuperó ambos fallos de transporte mediante los botones.

Para ejercitar Siguiente y Anterior se conservaron doce versiones ficticias de una cuenta dedicada. La lista tuvo 20 y 2 filas, 22 referencias distintas y retorno exacto a la primera página. Tres versiones llegaron después de una posterior y fueron rechazadas como VERSION_ANTIGUA; el cliente conserva v12. Esto evidencia orden fuera de secuencia, sin acreditar dos clics simultáneos.

La ficha de seguimiento no ofrece edición de sus registros de negocio. Operaciones ve Enviar deshabilitado con el motivo de falta de permiso comercial. La identidad sin conjuntos SC recibe la advertencia de aplicación inaccesible. Se verificaron etiquetas, foco y Enter/Tab de las acciones principales. Los tres usuarios eran ordinarios con perfil Platform estándar; quedaron desactivados al terminar.
