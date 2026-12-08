public with sharing class SC_Envio implements Queueable, Database.AllowsCallouts {
    private Id requestId;
    public SC_Envio(Id requestId) { this.requestId=requestId; }
    public void execute(QueueableContext context) {
        // Compatibilidad con trabajos ya encolados sin generacion: conservan su solicitud.
        // No se repite un envio antiguo sin consultar primero su recibo desde Operaciones.
        List<SC_Solicitud__c> rows=[SELECT Id,Generacion__c,Estado__c FROM SC_Solicitud__c WHERE Id=:requestId];
        if (!rows.isEmpty() && rows[0].Generacion__c == null && rows[0].Estado__c == 'Pendiente') {
            SC_Solicitud__c op=rows[0]; op.Estado__c='Desconocido'; op.Codigo__c='TRABAJO_ANTERIOR';
            op.Diagnostico__c='Trabajo anterior conservado. Consulte su recibo desde Operaciones antes de recuperar.';
            update op;
        }
    }
}
