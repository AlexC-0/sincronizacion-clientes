public with sharing class SC_Operaciones {
    public class Vista {
        @AuraEnabled public Id id;
        @AuraEnabled public String referencia, cliente, cuentaId, operacionId, estado, codigo, diagnostico, trabajo;
        @AuraEnabled public Decimal version, envios, cupos;
        @AuraEnabled public Boolean puedeConsultar, puedeRecuperar;
        @AuraEnabled public String motivoConsulta, motivoRecuperacion;
        public Vista(SC_Solicitud__c op,String jobStatus) {
            SC_Control.normalizar(op);
            id=op.Id; referencia=op.Name; cliente=op.Cuenta__r.Name; cuentaId=String.valueOf(op.Cuenta__c);
            operacionId=op.OperacionId__c; version=op.Version__c; estado=op.Estado__c;
            codigo=op.Codigo__c; diagnostico=op.Diagnostico__c; envios=op.Envios__c; cupos=op.Cupos__c;
            trabajo=jobStatus == null ? 'Sin trabajo activo' : SC_Control.ejecutando(jobStatus) ?
                'En curso: '+op.TipoTrabajo__c : 'Trabajo '+jobStatus+'; seguimiento pendiente de conciliar';
            motivoConsulta=SC_Control.motivo(op,false,jobStatus);
            motivoRecuperacion=SC_Control.motivo(op,true,jobStatus);
            if (!SC_Acceso.permitido('Recuperacion')) motivoRecuperacion='No dispone del permiso de recuperación.';
            puedeConsultar=motivoConsulta == null; puedeRecuperar=motivoRecuperacion == null;
        }
    }
    public class Pagina {
        @AuraEnabled public List<Vista> filas=new List<Vista>();
        @AuraEnabled public String siguiente;
    }
    public class Detalle {
        @AuraEnabled public Vista solicitud;
        @AuraEnabled public List<SC_Intento__c> historial;
        @AuraEnabled public Boolean masHistorial;
        @AuraEnabled public Id siguienteHistorial;
    }
    private static String campos() {
        return 'Id,Name,Cuenta__c,Cuenta__r.Name,OperacionId__c,Version__c,Estado__c,Codigo__c,Diagnostico__c,'+
            'Envios__c,Cupos__c,Activo__c,Generacion__c,TipoTrabajo__c,TrabajoId__c';
    }
    @AuraEnabled
    public static Pagina listar(String estado,Id cuentaId,Id antesId) {
        SC_Acceso.exigir('Consulta');
        if (String.isBlank(estado)) estado=null;
        if (estado != null && !new Set<String>{'Pendiente','Exito','Fallo','Desconocido'}.contains(estado))
            throw new AuraHandledException('Estado no admitido.');
        if (cuentaId != null) SC_Acceso.cuenta(cuentaId);
        String query='SELECT '+campos()+' FROM SC_Solicitud__c WHERE Id != null';
        Map<String,Object> binds=new Map<String,Object>{'estado'=>estado,'cuenta'=>cuentaId,'antes'=>antesId};
        if (estado != null) query+=' AND Estado__c=:estado';
        if (cuentaId != null) query+=' AND Cuenta__c=:cuenta';
        if (antesId != null) query+=' AND Id<:antes';
        query+=' ORDER BY Id DESC LIMIT 21';
        List<SC_Solicitud__c> rows=Database.queryWithBinds(query,binds,AccessLevel.USER_MODE);
        Pagina page=new Pagina();
        if (rows.size()>20) { rows.remove(20); page.siguiente=String.valueOf(rows[19].Id); }
        Map<Id,String> statuses=new Map<Id,String>(); Set<Id> jobIds=new Set<Id>();
        for (SC_Solicitud__c op:rows) if (op.TrabajoId__c != null && (op.Activo__c || op.Generacion__c == null && op.Estado__c == 'Pendiente')) jobIds.add(op.TrabajoId__c);
        for (AsyncApexJob job:[SELECT Id,Status FROM AsyncApexJob WHERE Id IN :jobIds]) statuses.put(job.Id,job.Status);
        for (SC_Solicitud__c op:rows) page.filas.add(new Vista(op,
            op.Activo__c || op.Generacion__c == null && op.Estado__c == 'Pendiente' ?
                (statuses.containsKey(op.TrabajoId__c) ? statuses.get(op.TrabajoId__c) : 'No disponible') : null));
        return page;
    }
    @AuraEnabled
    public static Detalle detalle(Id solicitudId,Id antesIntentoId) {
        SC_Acceso.exigir('Consulta');
        SC_Solicitud__c op=SC_Control.cargar(solicitudId,false);
        // FLS adicional del DTO y del historial se aplica en modo usuario.
        op=(SC_Solicitud__c)Database.query('SELECT '+campos()+' FROM SC_Solicitud__c WHERE Id=:solicitudId WITH USER_MODE');
        Detalle result=new Detalle(); result.solicitud=new Vista(op,SC_Control.situacion(op));
        String query='SELECT Id,Name,Fecha__c,Tipo__c,Estado__c,Codigo__c,Diagnostico__c,HttpStatus__c,Enviado__c '+
            'FROM SC_Intento__c WHERE Solicitud__c=:solicitud';
        if (antesIntentoId != null) query+=' AND Id<:antes';
        query+=' ORDER BY Id DESC LIMIT 51';
        result.historial=Database.queryWithBinds(query,new Map<String,Object>{'solicitud'=>solicitudId,'antes'=>antesIntentoId},AccessLevel.USER_MODE);
        result.masHistorial=result.historial.size()>50;
        if (result.masHistorial) { result.historial.remove(50); result.siguienteHistorial=result.historial[49].Id; }
        return result;
    }
    @AuraEnabled
    public static Id consultarRecibo(Id solicitudId) { return SC_Control.reservar(solicitudId,'Consulta'); }
    @AuraEnabled
    public static Id recuperar(Id solicitudId) { return SC_Control.reservar(solicitudId,'Recuperacion'); }
}
