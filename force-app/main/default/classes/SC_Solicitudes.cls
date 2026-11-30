public with sharing class SC_Solicitudes {
    public class Resultado {
        @AuraEnabled public Id solicitudId;
        @AuraEnabled public String referencia;
        @AuraEnabled public String operacionId;
        @AuraEnabled public Decimal version;
        @AuraEnabled public String estado;
        @AuraEnabled public String codigo;
        @AuraEnabled public String diagnostico;
        public Resultado(SC_Solicitud__c row) {
            solicitudId = row.Id; referencia = row.Name; operacionId = row.OperacionId__c;
            version = row.Version__c; estado = row.Estado__c; codigo = row.Codigo__c; diagnostico = row.Diagnostico__c;
        }
    }
    public static Boolean autorizado() {
        return FeatureManagement.checkPermission('SC_EnviarCliente') &&
            Account.SObjectType.getDescribe().isAccessible() &&
            Account.Name.getDescribe().isAccessible() && Account.Phone.getDescribe().isAccessible() &&
            SC_Solicitud__c.SObjectType.getDescribe().isAccessible();
    }
    private static String newUuid() {
        String value = System.UUID.randomUUID().toString().replace('-', '').toLowerCase();
        return value.substring(0,8) + '-' + value.substring(8,12) + '-' + value.substring(12,16) + '-' + value.substring(16,20) + '-' + value.substring(20);
    }
    private static Boolean samePhone(String a, String b) { return a == null ? b == null : a.equals(b); }
    private static void exigirAcceso() {
        if (!autorizado()) throw new AuraHandledException('No dispone de autorización para sincronizar clientes.');
    }
    @AuraEnabled
    public static Resultado solicitar(Id cuentaId) {
        exigirAcceso();
        if (cuentaId == null || cuentaId.getSObjectType() != Account.SObjectType)
            throw new AuraHandledException('Seleccione una cuenta accesible.');
        // Bloqueo de la cuenta primero; releer la instantanea una vez adquirido.
        List<Account> locked = [SELECT Id FROM Account WHERE Id = :cuentaId FOR UPDATE];
        if (locked.isEmpty()) throw new AuraHandledException('Cuenta no disponible.');
        Account account = [SELECT Id, Name, Phone FROM Account WHERE Id = :cuentaId WITH USER_MODE];
        List<SC_Solicitud__c> previous = [
            SELECT Id, Name, OperacionId__c, Version__c, Nombre__c, Telefono__c, Estado__c, Codigo__c, Diagnostico__c
            FROM SC_Solicitud__c WHERE Cuenta__c = :cuentaId ORDER BY Version__c DESC LIMIT 1
        ];
        String phone = String.isBlank(account.Phone) ? null : account.Phone;
        if (!previous.isEmpty() && previous[0].Nombre__c.equals(account.Name) && samePhone(previous[0].Telefono__c, phone))
            return cargar(previous[0].Id);
        Decimal version = previous.isEmpty() ? 1 : previous[0].Version__c + 1;
        if (version > 2147483647) throw new AuraHandledException('Se ha alcanzado el límite de versiones.');
        Id orgId = (Id) UserInfo.getOrganizationId();
        SC_Solicitud__c operation = new SC_Solicitud__c(
            Cuenta__c = cuentaId, OperacionId__c = newUuid(),
            OrgId__c = String.valueOf(orgId), Version__c = version,
            Nombre__c = account.Name, Telefono__c = phone, Estado__c = 'Pendiente'
        );
        operation.Instantanea__c = JSON.serialize(new Map<String,Object>{
            'orgId' => operation.OrgId__c, 'accountId' => String.valueOf(cuentaId), 'version' => version,
            'nombre' => account.Name, 'telefono' => phone
        });
        // Permiso de escritura interno: la persona tiene solo lectura del seguimiento.
        insert operation;
        operation.TrabajoId__c = System.enqueueJob(new SC_Envio(operation.Id));
        update operation;
        return cargar(operation.Id);
    }
    @AuraEnabled
    public static Resultado consultar(Id solicitudId) {
        exigirAcceso();
        return cargar(solicitudId);
    }
    private static Resultado cargar(Id requestId) {
        List<SC_Solicitud__c> rows = [
            SELECT Id, Name, OperacionId__c, Version__c, Estado__c, Codigo__c, Diagnostico__c
            FROM SC_Solicitud__c WHERE Id = :requestId WITH USER_MODE LIMIT 1
        ];
        if (rows.isEmpty()) throw new AuraHandledException('Solicitud no disponible.');
        return new Resultado(rows[0]);
    }
}
