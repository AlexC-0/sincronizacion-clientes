public with sharing class SC_Envio implements Queueable, Database.AllowsCallouts {
    private Id requestId;
    public SC_Envio(Id requestId) { this.requestId = requestId; }
    public void execute(QueueableContext context) {
        List<SC_Solicitud__c> rows = [
            SELECT Id, Cuenta__c, OperacionId__c, OrgId__c, Version__c, Instantanea__c, Estado__c
            FROM SC_Solicitud__c WHERE Id = :requestId
        ];
        if (rows.isEmpty() || rows[0].Estado__c != 'Pendiente') return;
        SC_Solicitud__c operation = rows[0];
        String state = 'Desconocido', code = 'TRANSPORTE_INCIERTO', detail = 'No se ha podido confirmar el resultado.';
        String confirmedReceipt;
        Integer httpStatus;
        Datetime attemptedAt = System.now();
        if (!SC_Solicitudes.autorizado()) {
            state = 'Fallo'; code = 'ACCESO_RETIRADO'; detail = 'No se envió: la autorización ya no está disponible.';
        } else {
            try {
                HttpRequest req = new HttpRequest();
                req.setEndpoint('callout:SC_Clientes/v1/operaciones/' + operation.OperacionId__c);
                req.setMethod('PUT'); req.setHeader('Content-Type', 'application/json'); req.setTimeout(20000);
                req.setBody(operation.Instantanea__c);
                HttpResponse response = new Http().send(req);
                httpStatus = response.getStatusCode();
                code = 'RESPUESTA_INCOHERENTE';
                detail = 'La respuesta no confirma esta operación y versión.';
                if (response.getBody() != null && response.getBody().length() <= 8192) {
                    Map<String,Object> receipt = (Map<String,Object>) JSON.deserializeUntyped(response.getBody());
                    Boolean matches = receipt.get('operacionId') == operation.OperacionId__c &&
                        receipt.get('orgId') == operation.OrgId__c &&
                        receipt.get('accountId') == String.valueOf(operation.Cuenta__c) &&
                        (receipt.get('version') instanceof Integer || receipt.get('version') instanceof Long || receipt.get('version') instanceof Decimal) &&
                        Decimal.valueOf(String.valueOf(receipt.get('version'))) == operation.Version__c &&
                        receipt.get('registradoEn') instanceof String &&
                        !String.isBlank((String) receipt.get('registradoEn'));
                    String receiptCode = (String) receipt.get('codigo');
                    if (matches && httpStatus == 200 && receipt.get('estado') == 'aplicada' && receiptCode == 'APLICADA') {
                        state = 'Exito'; code = receiptCode; detail = 'Recibo de aplicación confirmado.';
                        confirmedReceipt = response.getBody();
                    } else if (matches && receipt.get('estado') == 'rechazada' &&
                        ((httpStatus == 409 && new Set<String>{'VERSION_ANTIGUA','VERSION_OCUPADA'}.contains(receiptCode)) ||
                        (httpStatus == 422 && receiptCode == 'DATOS_INVALIDOS'))) {
                        state = 'Fallo'; code = receiptCode;
                        detail = receiptCode == 'VERSION_ANTIGUA' ? 'Existe una versión posterior del cliente.' :
                            receiptCode == 'VERSION_OCUPADA' ? 'Otra operación ocupa esta versión.' : 'La instantánea no cumple el contrato.';
                        if (receiptCode == 'DATOS_INVALIDOS') {
                            String field = (String) receipt.get('campo');
                            if (new Set<String>{'orgId','accountId','version','nombre','telefono','cuerpo'}.contains(field))
                                detail += ' Campo: ' + field + '.';
                        }
                        confirmedReceipt = response.getBody();
                    }
                }
            } catch (CalloutException e) {
                code = 'TRANSPORTE_INCIERTO'; detail = 'No se recibió un resultado fiable; conservar la solicitud para consultar el recibo.';
            } catch (Exception e) {
                code = 'RESPUESTA_INCOHERENTE'; detail = 'La respuesta no se puede interpretar como recibo de esta operación.';
            }
        }
        // Primer DML de esta transaccion: solo despues del callout (o de decidir no enviarlo).
        SC_Solicitud__c current = [SELECT Id, Estado__c FROM SC_Solicitud__c WHERE Id = :requestId FOR UPDATE];
        insert new SC_Intento__c(Solicitud__c = requestId, Fecha__c = attemptedAt, Estado__c = state,
            HttpStatus__c = httpStatus, Codigo__c = code, Diagnostico__c = detail);
        if (current.Estado__c == 'Pendiente') {
            current.Estado__c = state; current.Codigo__c = code; current.Diagnostico__c = detail;
            current.Recibo__c = confirmedReceipt;
            update current;
        }
    }
}
