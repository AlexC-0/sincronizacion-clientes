@IsTest
private class SC_SolicitudesTest {
    @TestSetup
    static void users() {
        Profile minimal = [SELECT Id FROM Profile WHERE Name = 'Minimum Access - Salesforce' LIMIT 1];
        List<User> people = new List<User>();
        for (String key : new List<String>{'scgood','scnone','scfls'}) {
            people.add(new User(Alias=key, Email=key+'@example.invalid',
                EmailEncodingKey='UTF-8', LastName=key, LanguageLocaleKey='es',
                LocaleSidKey='es_ES', TimeZoneSidKey='Europe/Madrid',
                ProfileId=minimal.Id,
                Username=key+'.'+System.UUID.randomUUID().toString()+'@example.invalid'));
        }
        insert people;
        PermissionSet commercial = [SELECT Id FROM PermissionSet WHERE Name='SC_Comercial' LIMIT 1];
        insert new PermissionSetAssignment(AssigneeId=people[0].Id, PermissionSetId=commercial.Id);
        PermissionSet actionOnly = new PermissionSet(Name='SC_TestSoloAccion', Label='Prueba de acceso sin campos');
        insert actionOnly;
        CustomPermission permission = [SELECT Id FROM CustomPermission WHERE DeveloperName='SC_EnviarCliente' LIMIT 1];
        insert new SetupEntityAccess(ParentId=actionOnly.Id, SetupEntityId=permission.Id);
        insert new PermissionSetAssignment(AssigneeId=people[2].Id, PermissionSetId=actionOnly.Id);
    }
    private static User person(String key) { return [SELECT Id FROM User WHERE LastName=:key LIMIT 1]; }
    private static Account account() {
        Account a = new Account(Name='Cliente ficticio inicial', Phone='+34 900 000 001');
        insert a;
        return a;
    }
    private class Reply implements HttpCalloutMock {
        private String mode;
        private String expectedName;
        Reply(String mode) { this.mode=mode; }
        Reply(String mode, String expectedName) { this.mode=mode; this.expectedName=expectedName; }
        public HttpResponse respond(HttpRequest request) {
            System.assertEquals('PUT', request.getMethod());
            System.assert(request.getEndpoint().startsWith('callout:SC_Clientes/v1/operaciones/'));
            Map<String,Object> body = (Map<String,Object>)JSON.deserializeUntyped(request.getBody());
            if (expectedName != null) System.assertEquals(expectedName, body.get('nombre'));
            if (mode=='timeout') throw new CalloutException('Timeout simulado');
            String uuid = request.getEndpoint().substringAfterLast('/');
            Map<String,Object> receipt = new Map<String,Object>{
                'operacionId'=>uuid, 'orgId'=>body.get('orgId'), 'accountId'=>body.get('accountId'),
                'version'=>body.get('version'), 'estado'=>'aplicada', 'codigo'=>'APLICADA',
                'registradoEn'=>'2026-11-30T12:00:00.000Z'
            };
            Integer status=200;
            if (mode=='reject') {
                receipt.put('estado','rechazada'); receipt.put('codigo','DATOS_INVALIDOS'); receipt.put('campo','nombre'); status=422;
            }
            if (mode=='uuid') receipt.put('operacionId',System.UUID.randomUUID().toString());
            if (mode=='version') receipt.put('version',999);
            if (mode=='type') receipt.put('version','1');
            if (mode=='http') status=201;
            HttpResponse response = new HttpResponse(); response.setStatusCode(status);
            response.setHeader('Content-Type','application/json');
            response.setBody(mode=='broken' ? '<html>Error</html>' : JSON.serialize(receipt));
            return response;
        }
    }
    private static void outcome(String mode, String expectedState, String code) {
        System.runAs(person('scgood')) {
            Account a = account();
            Test.setMock(HttpCalloutMock.class,new Reply(mode));
            Test.startTest();
            SC_Solicitudes.Resultado result = SC_Solicitudes.solicitar(a.Id);
            System.assertEquals('Pendiente',result.estado);
            Test.stopTest();
            SC_Solicitudes.Resultado finalResult=SC_Solicitudes.consultar(result.solicitudId);
            System.assertEquals(expectedState,finalResult.estado);
            System.assertEquals(code,finalResult.codigo);
            SC_Intento__c attempt=[SELECT Estado__c,Codigo__c,Fecha__c FROM SC_Intento__c WHERE Solicitud__c=:result.solicitudId];
            System.assertEquals(expectedState,attempt.Estado__c); System.assertNotEquals(null,attempt.Fecha__c);
        }
    }
    @IsTest static void success() { outcome('ok','Exito','APLICADA'); }
    @IsTest static void rejection() { outcome('reject','Fallo','DATOS_INVALIDOS'); }
    @IsTest static void timeout() { outcome('timeout','Desconocido','TRANSPORTE_INCIERTO'); }
    @IsTest static void wrongUuid() { outcome('uuid','Desconocido','RESPUESTA_INCOHERENTE'); }
    @IsTest static void wrongVersion() { outcome('version','Desconocido','RESPUESTA_INCOHERENTE'); }
    @IsTest static void wrongVersionType() { outcome('type','Desconocido','RESPUESTA_INCOHERENTE'); }
    @IsTest static void invalidJson() { outcome('broken','Desconocido','RESPUESTA_INCOHERENTE'); }
    @IsTest static void unexpectedSuccessStatus() { outcome('http','Desconocido','RESPUESTA_INCOHERENTE'); }

    @IsTest static void duplicateDoesNotEnqueueTwice() {
        System.runAs(person('scgood')) {
            Account a=account();
            Test.setMock(HttpCalloutMock.class,new Reply('ok'));
            Test.startTest();
            SC_Solicitudes.Resultado first=SC_Solicitudes.solicitar(a.Id);
            SC_Solicitudes.Resultado second=SC_Solicitudes.solicitar(a.Id);
            System.assert(Pattern.matches('^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',first.operacionId));
            System.assertEquals(first.solicitudId,second.solicitudId);
            System.assertEquals(1,Limits.getQueueableJobs());
            System.assertEquals(1,[SELECT count() FROM SC_Solicitud__c WHERE Cuenta__c=:a.Id]);
            Test.stopTest();
        }
    }
    @IsTest static void capturedSnapshotSurvivesAccountEdit() {
        System.runAs(person('scgood')) {
            Account a=account();
            Test.setMock(HttpCalloutMock.class,new Reply('ok',a.Name));
            Test.startTest();
            SC_Solicitudes.Resultado result=SC_Solicitudes.solicitar(a.Id);
            a.Name='Nombre posterior al encolado'; a.Phone=null; update a;
            Test.stopTest();
            System.assertEquals('Exito',SC_Solicitudes.consultar(result.solicitudId).estado);
            SC_Solicitud__c saved=[SELECT Nombre__c,Telefono__c FROM SC_Solicitud__c WHERE Id=:result.solicitudId];
            System.assertEquals('Cliente ficticio inicial',saved.Nombre__c);
            System.assertEquals('+34 900 000 001',saved.Telefono__c);
        }
    }
    @IsTest static void sequenceABAAndCaseChange() {
        System.runAs(person('scgood')) {
            Account a=account();
            Test.setMock(HttpCalloutMock.class,new Reply('ok'));
            Test.startTest();
            SC_Solicitudes.Resultado first=SC_Solicitudes.solicitar(a.Id);
            a.Name='Cliente B'; update a;
            SC_Solicitudes.Resultado second=SC_Solicitudes.solicitar(a.Id);
            a.Name='Cliente ficticio inicial'; update a;
            SC_Solicitudes.Resultado third=SC_Solicitudes.solicitar(a.Id);
            a.Name='cliente ficticio inicial'; update a;
            SC_Solicitudes.Resultado fourth=SC_Solicitudes.solicitar(a.Id);
            System.assertEquals(1,first.version); System.assertEquals(2,second.version);
            System.assertEquals(3,third.version); System.assertEquals(4,fourth.version);
            System.assertNotEquals(first.operacionId,third.operacionId);
            Test.stopTest();
        }
    }
    @IsTest static void phoneClearIsNewSnapshot() {
        System.runAs(person('scgood')) {
            Account a=account(); Test.setMock(HttpCalloutMock.class,new Reply('ok'));
            Test.startTest();
            SC_Solicitudes.solicitar(a.Id);
            a.Phone=null; update a;
            SC_Solicitudes.Resultado second=SC_Solicitudes.solicitar(a.Id);
            System.assertEquals(2,second.version);
            SC_Solicitud__c saved=[SELECT Instantanea__c FROM SC_Solicitud__c WHERE Id=:second.solicitudId];
            System.assertEquals(null,((Map<String,Object>)JSON.deserializeUntyped(saved.Instantanea__c)).get('telefono'));
            Test.stopTest();
        }
    }
    @IsTest static void directMethodDeniedWithoutPermission() {
        Account a=account();
        System.runAs(person('scnone')) {
            Boolean denied=false;
            try { SC_Solicitudes.solicitar(a.Id); } catch (AuraHandledException e) { denied=true; }
            System.assert(denied);
            System.assertEquals(0,Limits.getQueueableJobs());
            try { SC_Solicitudes.consultar(a.Id); System.assert(false); } catch (AuraHandledException e) { }
        }
        System.assertEquals(0,[SELECT count() FROM SC_Solicitud__c]);
    }
    @IsTest static void actionPermissionDoesNotReplaceObjectAndFieldAccess() {
        Account a=account();
        System.runAs(person('scfls')) {
            System.assert(FeatureManagement.checkPermission('SC_EnviarCliente'));
            System.assertEquals(false,SC_Solicitudes.autorizado());
            Boolean denied=false;
            try { SC_Solicitudes.solicitar(a.Id); } catch (AuraHandledException e) { denied=true; }
            System.assert(denied); System.assertEquals(0,Limits.getQueueableJobs());
        }
        System.assertEquals(0,[SELECT count() FROM SC_Solicitud__c]);
    }
    @IsTest static void invalidAccountIdDoesNotCreateRequest() {
        System.runAs(person('scgood')) {
            Boolean denied=false;
            try { SC_Solicitudes.solicitar(null); } catch (AuraHandledException e) { denied=true; }
            System.assert(denied);
            System.assertEquals(0,[SELECT count() FROM SC_Solicitud__c]);
        }
    }
}
