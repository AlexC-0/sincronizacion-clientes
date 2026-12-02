public with sharing class SC_Acceso {
    public static Boolean permitido(String modo) {
        Boolean permission = modo == 'Inicial' ? FeatureManagement.checkPermission('SC_EnviarCliente') :
            modo == 'Recuperacion' ? FeatureManagement.checkPermission('SC_RecuperarEnvios') &&
                FeatureManagement.checkPermission('SC_ConsultarRecibos') : FeatureManagement.checkPermission('SC_ConsultarRecibos');
        if (!permission || !Account.SObjectType.getDescribe().isAccessible() ||
            !Account.Name.getDescribe().isAccessible() || !Account.Phone.getDescribe().isAccessible() ||
            !SC_Solicitud__c.SObjectType.getDescribe().isAccessible() ||
            !SC_Intento__c.SObjectType.getDescribe().isAccessible()) return false;
        for (String objectName : new List<String>{'SC_Solicitud__c','SC_Intento__c'}) {
            Map<String,Schema.SObjectField> fields = Schema.getGlobalDescribe().get(objectName).getDescribe().fields.getMap();
            for (String fieldName : fields.keySet()) {
                if ((fieldName.endsWith('__c') || fieldName == 'Name') && !fields.get(fieldName).getDescribe().isAccessible()) return false;
            }
        }
        return true;
    }
    public static void exigir(String modo) {
        if (!permitido(modo)) throw new AuraHandledException('No dispone de permisos para esta operación o sus campos.');
    }
    public static void cuenta(Id id) {
        List<Account> rows = [SELECT Id,Name,Phone FROM Account WHERE Id=:id WITH USER_MODE];
        if (rows.isEmpty()) throw new AuraHandledException('Cuenta no disponible.');
    }
}
