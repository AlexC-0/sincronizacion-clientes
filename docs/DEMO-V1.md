# Demostración de V1

V1 cumple el alcance de demostración: alta y sincronización de clientes desde Salesforce, recibos persistentes y recuperación controlada. Validación final del 02/12/2026 sobre 0edcfa3 y los ajustes locales de arranque publicados en 61156ad. [Matriz de aceptación](STATUS.md) y [evidencia](evidencias/VALIDACION-DE-PANTALLAS.md).

## Demostración breve

Preparación: Node y PostgreSQL activos, API normal, endpoint HTTPS vigente en SC_Clientes y usuarios ordinarios activos autorizados con los conjuntos correspondientes. Las identidades de la validación quedaron desactivadas; no representan una sesión funcional permanente. Para repetir pérdidas preparar cuentas nuevas y el arnés privado según [OPERACIONES.md](OPERACIONES.md); retirarlo al terminar.

1. Como Comercial, abrir Sincronización de clientes y crear una cuenta ficticia con nombre y teléfono válido. Pulsar Enviar; mostrar referencia, UUID y v1, actualizar hasta Éxito.
2. Vaciar Teléfono y enviar otra vez. Mostrar v2; repetir sin cambios y comprobar el mismo UUID. Cotejar una fila SQL, v2/null y dos recibos.
3. Como Operaciones, filtrar esa cuenta, abrir v1 y consultar su recibo. Mostrar Éxito histórico y que la fila externa sigue en v2. Revisar historial y motivos de los botones.
4. Mostrar las evidencias del rechazo de datos y de los dos fallos de transporte: GET tras commit recupera sin PUT; antes de llegar, GET 404 y PUT con los bytes originales. Las capturas permiten explicarlos sin provocar fallos sobre cuentas existentes.
5. Mostrar las pantallas de permisos y la matriz. Explicar Account interno ReadWrite, máximo de tres cupos y disponibilidad temporal del túnel.

Duración orientativa: cinco minutos, con estados asíncronos ya estabilizados o las capturas conservadas. Una repetición en vivo puede tardar según la cola y la red; no reenviar porque todavía no haya llegado una respuesta.

## Ficha de evidencia profesional

Problema: una respuesta perdida no permite saber si el sistema externo aplicó un cambio; reenviar con otra identidad podría duplicarlo y un trabajo retrasado podría sobrescribir un dato nuevo.

Solución: API Node/TypeScript/PostgreSQL que identifica cada operación por UUID, persiste su recibo y aplica versiones por cliente. Salesforce conserva la instantánea, envía mediante Queueable y Named Credential y ofrece una consola para consultar y recuperar sin modificar la operación original.

Decisiones: instantáneas completas y teléfono null explícito; unicidad de cliente y operación; recibo transaccional; versión monotónica; GET antes de reenviar; tres cupos con reserva y generación; interpretación común de recibos; permisos separados; base local y HTTPS temporal autenticado para la demo. No hay un control público que provoque fallos.

Resultados históricos del 02/12/2026: 12 pruebas HTTP/SQL correctas en instalación limpia; 38 pruebas Apex previas conservadas; sesiones ordinarias de tres roles; cinco clientes y dieciocho recibos nuevos; versión más reciente protegida incluso con llegada fuera de orden; recuperación tras commit sin reescritura y recuperación antes de llegada con los mismos bytes. Instalación local y reinicio reproducidos; trece fuentes Salesforce recuperadas coincidentes.

Límites: Docker no se ejecutó por indisponibilidad de Docker Desktop/WSL; proyecto con datos ficticios; sin garantía de servicio productivo ni alojamiento permanente. No se ensayó Salesforce en una org vacía, dos clics simultáneos reales ni una auditoría completa de accesibilidad. La política Account ReadWrite permite acceso interno entre propietarios conforme a los permisos existentes. Estos límites no dejan un requisito obligatorio de esta V1 sin comprobar.

## Texto de portfolio

Integración de clientes entre Salesforce y una API TypeScript con PostgreSQL. El sistema conserva recibos por operación, evita duplicados y protege la versión más reciente frente a mensajes fuera de orden. Incluye envío asíncrono, permisos de Comercial y Operaciones y una consola para consultar y recuperar resultados inciertos. Validado con sesiones ordinarias, fallos de transporte controlados, comprobaciones SQL y una instalación local limpia.

## Puntos de entrevista

- Por qué un timeout representa incertidumbre y exige consultar el recibo antes de decidir un reenvío.
- Diferencia entre repetir el mismo UUID y crear una modificación comercial nueva; preservación de la instantánea.
- Cómo se conserva el cliente nuevo cuando una versión antigua llega después; evidencia de VERSION_ANTIGUA y v12.
- Cómo reservas, generación y máximo de tres cupos protegen la coordinación asíncrona sin mantener un bloqueo durante el callout.
- Cómo xmin, ctid y la fecha SQL distinguen devolver un recibo de reescribir una fila.
- Qué demuestran por separado las pruebas aisladas, los callouts reales y las sesiones ordinarias; límites de la compartición ReadWrite y del túnel temporal.
