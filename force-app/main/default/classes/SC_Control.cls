public with sharing class SC_Control {
    public static final Integer MAX_ENVIOS=3;
    public static SC_Solicitud__c cargar(Id id, Boolean bloquear) {
        if (id == null || id.getSObjectType() != SC_Solicitud__c.SObjectType) throw new AuraHandledException('Solicitud no disponible.');
        String query='SELECT Id,Name,Cuenta__c,Cuenta__r.Name,OperacionId__c,OrgId__c,Version__c,Instantanea__c,Estado__c,'+
            'Codigo__c,Diagnostico__c,Recibo__c,Envios__c,Cupos__c,Activo__c,Generacion__c,TipoTrabajo__c,TrabajoId__c '+
            'FROM SC_Solicitud__c WHERE Id=:id'+(bloquear ? ' FOR UPDATE' : '');
        List<SC_Solicitud__c> rows=Database.query(query);
        if (rows.isEmpty()) throw new AuraHandledException('Solicitud no disponible.');
        SC_Acceso.cuenta(rows[0].Cuenta__c);
        return rows[0];
    }
    public static void normalizar(SC_Solicitud__c op) {
        if (op.Envios__c == null) {
            Integer count=[SELECT count() FROM SC_Intento__c WHERE Solicitud__c=:op.Id AND (Tipo__c=null OR Enviado__c=true)];
            op.Envios__c=count;
        }
        if (op.Cupos__c == null) {
            op.Cupos__c=op.Envios__c;
            // Una solicitud antigua con trabajo reservado puede haber salido sin seguimiento.
            if (op.Cupos__c == 0 && op.TrabajoId__c != null) op.Cupos__c=1;
        }
    }
    public static String situacion(SC_Solicitud__c op) {
        if (!op.Activo__c && !(op.Generacion__c == null && op.Estado__c == 'Pendiente' && op.TrabajoId__c != null)) return null;
        if (op.TrabajoId__c == null) return 'Sin seguimiento';
        List<AsyncApexJob> jobs=[SELECT Status FROM AsyncApexJob WHERE Id=:op.TrabajoId__c];
        if (jobs.isEmpty()) return 'No disponible';
        return jobs[0].Status;
    }
    public static Boolean ejecutando(String status) {
        return new Set<String>{'Queued','Holding','Preparing','Processing'}.contains(status);
    }
    public static String motivo(SC_Solicitud__c op, Boolean recovery, String status) {
        if (ejecutando(status)) return 'Hay un trabajo activo. Actualice el estado antes de continuar.';
        if (recovery && (op.Estado__c == 'Exito' || op.Estado__c == 'Fallo')) return 'El resultado es definitivo; una corrección requiere una nueva modificación comercial.';
        if (recovery && op.Cupos__c >= MAX_ENVIOS) return 'Límite de tres envíos alcanzado. Todavía puede consultar el recibo.';
        return null;
    }
    public static Id reservar(Id id, String modo) {
        SC_Acceso.exigir(modo);
        SC_Solicitud__c op=cargar(id,true); normalizar(op);
        String status=situacion(op), reason=motivo(op,modo != 'Consulta',status);
        if (reason != null) throw new AuraHandledException(reason);
        if (status != null) {
            // Solo se retira la reserva obsoleta tras consultar el estado real de AsyncApexJob.
            for (SC_Intento__c orphan : [SELECT Id,Estado__c FROM SC_Intento__c WHERE Solicitud__c=:id AND Estado__c='Reservado']) {
                orphan.Estado__c='Desconocido'; orphan.Codigo__c='TRABAJO_SIN_SEGUIMIENTO';
                orphan.Diagnostico__c='El trabajo anterior terminó sin confirmar su seguimiento; se conserva el cupo por precaución.';
                update orphan;
            }
            if (op.Estado__c != 'Exito' && op.Estado__c != 'Fallo') op.Estado__c='Desconocido';
        }
        op.Generacion__c=System.UUID.randomUUID().toString();
        op.Activo__c=true; op.TipoTrabajo__c=modo;
        if (modo != 'Consulta') op.Cupos__c++;
        SC_Intento__c attempt=new SC_Intento__c(Solicitud__c=id,Fecha__c=System.now(),
            Tipo__c=modo == 'Inicial' ? 'Envio' : 'Consulta',Estado__c='Reservado',Generacion__c=op.Generacion__c,
            Codigo__c='TRABAJO_RESERVADO',Diagnostico__c='Trabajo reservado para procesamiento.');
        insert attempt;
        op.TrabajoId__c=System.enqueueJob(new SC_Trabajo(id,op.Generacion__c,modo,attempt.Id));
        update op;
        return op.Id;
    }
}
