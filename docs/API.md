# Contrato HTTP v1

## Identidad y autenticación

PUT /v1/operaciones/{operacionId} y GET /v1/operaciones/{operacionId} exigen Authorization: Bearer seguido de API_TOKEN. Se exige un token de al menos 32 caracteres. Los errores de autenticación se responden antes de consultar la base. Las respuestas son JSON, sin caché. No se registran tokens, cabeceras ni instantáneas.

La conexión remota debe usar HTTPS y validar el certificado. HTTP en loopback solo sirve para el proceso local detrás de la terminación TLS autorizada.

operacionId es un UUID con guiones y variante RFC, versiones 1 a 8; se normaliza a minúsculas. Salesforce genera UUID v4. orgId y accountId son identificadores de 18 caracteres con prefijos 00D y 001 respectivamente; se valida su formato alfanumérico y el checksum de tres caracteres de la representación canónica, no su existencia en una org. La identidad SQL es la pareja completa, sin convertir mayúsculas.

## Petición

~~~http
PUT /v1/operaciones/12542097-7f9a-4e24-8db7-719060388ea7
Authorization: Bearer <valor privado>
Content-Type: application/json

{
  "orgId": "00D000000000001EAA",
  "accountId": "001000000000001AAA",
  "version": 1,
  "nombre": "Cliente ficticio",
  "telefono": "+34 900 000 001"
}
~~~

Solo se admiten esos cinco campos. orgId, accountId, version y nombre son obligatorios. version es un entero entre 1 y 2147483647; acepta saltos. nombre tiene de 1 a 255 unidades UTF-16, no puede contener solo espacios, caracteres de control ni secuencias Unicode incompletas. Se conserva su texto, incluidas mayúsculas y espacios.

telefono es opcional, admite hasta 40 caracteres y solo dígitos, espacios, +, -, puntos, paréntesis, x, X y #. Omitido, null o cadena vacía vacían el teléfono almacenado: la petición siempre representa una instantánea completa. Cuerpo máximo: 8192 bytes UTF-8; Content-Type application/json con charset=utf-8 opcional. JSON mal formado, UTF-8 ilegible, arrays y valores escalares no forman un sobre interpretable.

La comparación de contenido ordena recursivamente las propiedades del JSON interpretado; ignora el orden original y el espaciado del documento. No normaliza nombres ni equivalencias entre teléfono omitido, vacío y nulo: esos sobres son distintos aunque su efecto sea el mismo. Una retransmisión debe conservar todos los valores y campos. Las propiedades JSON repetidas siguen la interpretación de JSON.parse (último valor); no deben generarse en origen.

## Recibo aplicado

PUT devuelve 200 para un alta o actualización:

~~~json
{
  "operacionId": "12542097-7f9a-4e24-8db7-719060388ea7",
  "orgId": "00D000000000001EAA",
  "accountId": "001000000000001AAA",
  "version": 1,
  "estado": "aplicada",
  "codigo": "APLICADA",
  "registradoEn": "2026-11-30T12:00:00.000Z"
}
~~~

GET devuelve 200 y ese recibo persistido, incluso después de que el cliente alcance otra versión. No devuelve la fila actual del cliente. Si el recibo representa un rechazo, GET también usa 200: se ha encontrado el recibo; su estado y código describen el resultado de negocio.

Repetir PUT con el mismo UUID y contenido devuelve el recibo y el estado HTTP originales, sin UPDATE adicional. Reutilizar el UUID con contenido diferente devuelve 409 y {"codigo":"OPERACION_REUTILIZADA"}; no reemplaza el recibo.

## Rechazos consultables

Un UUID válido y un objeto JSON interpretable bastan para registrar un rechazo de negocio. Por ejemplo, nombre vacío:

~~~json
{
  "operacionId": "12542097-7f9a-4e24-8db7-719060388ea7",
  "orgId": "00D000000000001EAA",
  "accountId": "001000000000001AAA",
  "version": 1,
  "estado": "rechazada",
  "codigo": "DATOS_INVALIDOS",
  "campo": "nombre",
  "registradoEn": "2026-11-30T12:00:00.000Z"
}
~~~

PUT responde 422; el rechazo queda recuperable mediante GET. Si la identidad o versión no tiene el tipo, formato o rango esperado, el recibo utiliza null en ese campo. Un campo no admitido se identifica como campo=cuerpo.

| HTTP de PUT | Código | Persistencia |
| --- | --- | --- |
| 200 | APLICADA | Cliente y recibo, en una transacción |
| 409 | VERSION_ANTIGUA | Recibo rechazado; cliente intacto |
| 409 | VERSION_OCUPADA | Otra operación ya ocupa la versión vigente; recibo rechazado |
| 409 | OPERACION_REUTILIZADA | UUID existente con otro contenido; conserva el recibo anterior |
| 422 | DATOS_INVALIDOS | Recibo rechazado con campo |
| 503 | RESULTADO_DESCONOCIDO | No crea un rechazo definitivo; consultar antes de retransmitir |

Una versión inferior a la actual es VERSION_ANTIGUA, aunque coincida con alguna versión histórica. VERSION_OCUPADA se refiere a la versión vigente. El lookup de UUID siempre precede a la comparación de versiones.

| HTTP | Error de contrato o acceso | Recibo nuevo |
| --- | --- | --- |
| 400 | UUID_INVALIDO, JSON_ILEGIBLE, SOBRE_INVALIDO | No |
| 401 | NO_AUTORIZADO | No |
| 404 | OPERACION_NO_ENCONTRADA (GET) o RUTA_NO_ENCONTRADA | No |
| 405 | METODO_NO_PERMITIDO | No |
| 413 | CUERPO_EXCESIVO | No |
| 415 | TIPO_NO_ADMITIDO | No |

## Orden, repetición y recuperación

Una modificación nueva recibe otro UUID y una versión superior. Ejemplo: U1/v1 con teléfono X, U2/v2 con teléfono null. Repetir U1/v1 devuelve su éxito original y conserva v2. Enviar por primera vez U3/v1 cuando v2 ya existe devuelve VERSION_ANTIGUA.

Ante una respuesta perdida no se sabe si se aplicó el cambio. Consultar primero GET con el mismo UUID. Un GET 200 acredita el resultado persistido, aplicado o rechazado, sin PUT adicional. Solo HTTP 404 con código OPERACION_NO_ENCONTRADA permite retransmitir el mismo PUT con UUID, versión e instantánea originales; otro 404, un 401, un timeout o una respuesta incoherente no lo permiten. Ese GET 404 no garantiza que una petición en vuelo no vaya a confirmar inmediatamente después; la retransmisión es segura por la serialización del UUID. No crear UUID ni versión nuevos por un problema de transporte. Salesforce limita cada operación a tres cupos de envío, incluido el inicial; véase [Operaciones y recuperación](OPERACIONES.md#tres-envíos-y-diagnóstico-de-trabajos).

Un rechazo confirmado es un resultado definitivo: reenviar el mismo contenido devuelve ese rechazo. Corregir datos es una nueva modificación con nuevo UUID y versión.

## Integridad SQL

La clave primaria de clientes es (org_id, account_id); operaciones tiene UUID único. Cada PUT bloquea su UUID y después la identidad de cliente mediante pg_advisory_xact_lock, también cuando la fila no existe. Una colisión hash solo añade serialización. El UPSERT exige version mayor de forma atómica. Cambio y recibo confirman juntos; si falla el INSERT del recibo, se revierte el cliente. La aplicación debe ser la única ruta de escritura del esquema.
