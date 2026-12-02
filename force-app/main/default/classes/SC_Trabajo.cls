public with sharing class SC_Trabajo implements Queueable, Database.AllowsCallouts {
    private Id requestId, attemptId;
    private String generation, mode;
    public SC_Trabajo(Id requestId,String generation,String mode,Id attemptId) {
        this.requestId=requestId; this.generation=generation; this.mode=mode; this.attemptId=attemptId;
    }
    public void execute(QueueableContext context) { ejecutar(requestId,generation,mode,attemptId); }
    private static SC_Recibos.Resultado call(SC_Solicitud__c op,String method) {
        try {
            HttpRequest req=new HttpRequest();
            req.setEndpoint('callout:SC_Clientes/v1/operaciones/'+op.OperacionId__c);
            req.setMethod(method); req.setTimeout(20000);
            if (method == 'PUT') { req.setHeader('Content-Type','application/json'); req.setBody(op.Instantanea__c); }
            return SC_Recibos.interpretar(op,new Http().send(req),method);
        } catch (Exception e) { return SC_Recibos.transporte(); }
    }
    public static void ejecutar(Id requestId,String generation,String mode,Id attemptId) {
        // Sin bloqueo durante el callout; la reserva ya esta confirmada en otra transaccion.
        List<SC_Solicitud__c> rows=[SELECT Id,Cuenta__c,OperacionId__c,OrgId__c,Version__c,Instantanea__c,
            Estado__c,Generacion__c,Activo__c,Cupos__c FROM SC_Solicitud__c WHERE Id=:requestId];
        if (rows.isEmpty()) return;
        SC_Solicitud__c op=rows[0];
        if (generation == null || op.Generacion__c != generation || !op.Activo__c ||
            op.Estado__c == 'Exito' && mode != 'Consulta' || op.Estado__c == 'Fallo' && mode != 'Consulta') return;
        Boolean allowed=SC_Acceso.permitido(mode);
        try { SC_Acceso.cuenta(op.Cuenta__c); } catch (Exception e) { allowed=false; }
        SC_Recibos.Resultado queried, result;
        Boolean sent=false;
        if (!allowed) {
            result=SC_Recibos.transporte(); result.codigo='ACCESO_RETIRADO';
            result.diagnostico='No se hizo el callout: faltan permisos o acceso a la cuenta.';
        } else if (mode == 'Inicial') {
            sent=true; result=call(op,'PUT');
        } else {
            queried=call(op,'GET'); result=queried;
            // Unicamente este 404 autenticado habilita el reenvio de la instantanea exacta.
            if (mode == 'Recuperacion' && queried.ausente && SC_Acceso.permitido(mode)) {
                sent=true; result=call(op,'PUT');
            }
        }
        finalizar(requestId,generation,mode,attemptId,queried,result,sent);
    }
    @TestVisible
    private static void finalizar(Id requestId,String generation,String mode,Id attemptId,
        SC_Recibos.Resultado queried,SC_Recibos.Resultado result,Boolean sent) {
        SC_Solicitud__c current=[SELECT Id,Generacion__c,Estado__c,Envios__c,Cupos__c FROM SC_Solicitud__c WHERE Id=:requestId FOR UPDATE];
        // Un resultado tardio nunca modifica el estado ni el historial de otra generacion.
        if (current.Generacion__c != generation) return;
        SC_Recibos.Resultado first=queried == null ? result : queried;
        update new SC_Intento__c(Id=attemptId,Estado__c=first.estado,Codigo__c=first.codigo,
            Diagnostico__c=first.diagnostico,HttpStatus__c=first.http,Enviado__c=mode == 'Inicial' && sent);
        if (mode != 'Inicial' && sent) insert new SC_Intento__c(Solicitud__c=requestId,Fecha__c=System.now(),
            Tipo__c='Envio',Generacion__c=generation,Estado__c=result.estado,Codigo__c=result.codigo,
            Diagnostico__c=result.diagnostico,HttpStatus__c=result.http,Enviado__c=true);
        if (current.Envios__c == null) current.Envios__c=0;
        if (sent) current.Envios__c++;
        else if (mode != 'Consulta') current.Cupos__c=Math.max(0,current.Cupos__c-1);
        Boolean wasFinal=current.Estado__c == 'Exito' || current.Estado__c == 'Fallo';
        if (!wasFinal) {
            current.Estado__c=result.estado; current.Codigo__c=result.codigo;
            current.Diagnostico__c=result.diagnostico; current.Recibo__c=result.recibo;
        }
        current.Activo__c=false;
        update current;
    }
}
