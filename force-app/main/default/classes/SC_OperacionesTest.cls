@IsTest
private class SC_OperacionesTest {
    @TestSetup static void setup() {
        Profile minimal=[SELECT Id FROM Profile WHERE Name='Minimum Access - Salesforce' LIMIT 1];
        List<User> users=new List<User>();
        for (String key:new List<String>{'scops','sccmr','scdeny','scfld'}) users.add(new User(
            Alias=key,LastName=key,Email=key+'@example.invalid',Username=key+'.'+System.UUID.randomUUID().toString()+'@example.invalid',
            EmailEncodingKey='UTF-8',LanguageLocaleKey='es',LocaleSidKey='es_ES',TimeZoneSidKey='Europe/Madrid',ProfileId=minimal.Id));
        insert users;
        Map<String,Id> permissions=new Map<String,Id>();
        for (PermissionSet p:[SELECT Id,Name FROM PermissionSet WHERE Name IN ('SC_Operaciones','SC_Comercial')]) permissions.put(p.Name,p.Id);
        insert new List<PermissionSetAssignment>{
            new PermissionSetAssignment(AssigneeId=users[0].Id,PermissionSetId=permissions.get('SC_Operaciones')),
            new PermissionSetAssignment(AssigneeId=users[1].Id,PermissionSetId=permissions.get('SC_Comercial'))
        };
        PermissionSet noFields=new PermissionSet(Name='SC_TestSinCamposOps',Label='Prueba de Operaciones sin campos'); insert noFields;
        List<SetupEntityAccess> links=new List<SetupEntityAccess>();
        for (CustomPermission p:[SELECT Id FROM CustomPermission WHERE DeveloperName IN ('SC_ConsultarRecibos','SC_RecuperarEnvios')])
            links.add(new SetupEntityAccess(ParentId=noFields.Id,SetupEntityId=p.Id));
        insert links; insert new PermissionSetAssignment(AssigneeId=users[3].Id,PermissionSetId=noFields.Id);
    }
    private static User person(String alias) { return [SELECT Id FROM User WHERE LastName=:alias LIMIT 1]; }
    private static SC_Solicitud__c fixture(Integer sends) {
        Account a=new Account(Name='Cliente ficticio de recuperación',Phone='+34 900 000 002',OwnerId=person('scops').Id); insert a;
        SC_Solicitud__c op=new SC_Solicitud__c(Cuenta__c=a.Id,OperacionId__c=System.UUID.randomUUID().toString(),
            OrgId__c=String.valueOf((Id)UserInfo.getOrganizationId()),Version__c=1,Nombre__c=a.Name,Telefono__c=a.Phone,
            Estado__c='Desconocido',Envios__c=sends,Cupos__c=sends);
        op.Instantanea__c=JSON.serialize(new Map<String,Object>{'orgId'=>op.OrgId__c,'accountId'=>String.valueOf(a.Id),
            'version'=>1,'nombre'=>a.Name,'telefono'=>a.Phone}); insert op; return op;
    }
    private class Mock implements HttpCalloutMock {
        String mode, body, id;
        Mock(String mode,SC_Solicitud__c op) { this.mode=mode; body=op.Instantanea__c; id=op.OperacionId__c; }
        public HttpResponse respond(HttpRequest req) {
            System.assertEquals('callout:SC_Clientes/v1/operaciones/'+id,req.getEndpoint());
            if (mode=='timeout') throw new CalloutException('Simulado');
            HttpResponse response=new HttpResponse(); response.setStatusCode(200);
            if (req.getMethod()=='PUT') { System.assertEquals('missing',mode); System.assertEquals(body,req.getBody()); }
            else System.assertEquals('GET',req.getMethod());
            if (mode=='missing' && req.getMethod()=='GET') {
                response.setStatusCode(404); response.setBody('{"codigo":"OPERACION_NO_ENCONTRADA"}'); return response;
            }
            if (mode=='fake404') { response.setStatusCode(404); response.setBody('<html>404</html>'); return response; }
            if (mode=='unauthorized') { response.setStatusCode(401); response.setBody('{"codigo":"NO_AUTORIZADO"}'); return response; }
            Map<String,Object> value=(Map<String,Object>)JSON.deserializeUntyped(body);
            Map<String,Object> receipt=new Map<String,Object>{'operacionId'=>id,'orgId'=>value.get('orgId'),
                'accountId'=>value.get('accountId'),'version'=>value.get('version'),'estado'=>'aplicada','codigo'=>'APLICADA',
                'registradoEn'=>'2026-12-02T12:00:00.000Z'};
            if (mode=='rejected') { receipt.put('estado','rechazada'); receipt.put('codigo','VERSION_ANTIGUA'); }
            if (mode=='bad') receipt.put('version',2);
            if (mode=='case') receipt.put('orgId',String.valueOf(value.get('orgId')).toLowerCase());
            response.setBody(JSON.serialize(receipt)); return response;
        }
    }
    private static SC_Solicitud__c reload(Id id) {
        return [SELECT Estado__c,Codigo__c,Envios__c,Cupos__c,Activo__c,Recibo__c,Generacion__c,TrabajoId__c FROM SC_Solicitud__c WHERE Id=:id];
    }
    private static void scenario(String mode,Boolean recover,Integer sends,String state,Integer afterSends) {
        SC_Solicitud__c op=fixture(sends); Test.setMock(HttpCalloutMock.class,new Mock(mode,op));
        System.runAs(person('scops')) {
            Test.startTest();
            if (recover) SC_Operaciones.recuperar(op.Id); else SC_Operaciones.consultarRecibo(op.Id);
            Test.stopTest();
            SC_Solicitud__c finalOp=reload(op.Id);
            System.assertEquals(state,finalOp.Estado__c); System.assertEquals(afterSends,finalOp.Envios__c);
            System.assertEquals(false,finalOp.Activo__c);
            System.assertEquals(afterSends,finalOp.Cupos__c);
            SC_Operaciones.Detalle detail=SC_Operaciones.detalle(op.Id,null);
            System.assertEquals(recover && mode=='missing' ? 2 : 1,detail.historial.size());
        }
    }
    @IsTest static void getAppliedNoSecondPut() { scenario('ok',false,1,'Exito',1); }
    @IsTest static void getRejectedWithHttp200() { scenario('rejected',false,1,'Fallo',1); }
    @IsTest static void recoverFindsReceiptNoPut() { scenario('ok',true,1,'Exito',1); }
    @IsTest static void missingThenExactPut() { scenario('missing',true,1,'Exito',2); }
    @IsTest static void badGetNeverPuts() { scenario('bad',true,1,'Desconocido',1); }
    @IsTest static void wrongCaseNeverPuts() { scenario('case',true,1,'Desconocido',1); }
    @IsTest static void timeoutNeverPuts() { scenario('timeout',true,1,'Desconocido',1); }
    @IsTest static void unauthorizedNeverPuts() { scenario('unauthorized',true,1,'Desconocido',1); }
    @IsTest static void html404NeverPuts() { scenario('fake404',true,1,'Desconocido',1); }
    @IsTest static void queryAllowedAfterThree() { scenario('ok',false,3,'Exito',3); }
    @IsTest static void thirdSendIsLast() { scenario('missing',true,2,'Exito',3); }
    @IsTest static void rejectAndLimitDeny() {
        SC_Solicitud__c rejected=fixture(1); rejected.Estado__c='Fallo'; update rejected;
        SC_Solicitud__c exhausted=fixture(3);
        System.runAs(person('scops')) {
            for (Id id:new List<Id>{rejected.Id,exhausted.Id}) {
                Boolean denied=false; try { SC_Operaciones.recuperar(id); } catch (AuraHandledException e) { denied=true; }
                System.assert(denied);
            }
            System.assertEquals(0,Limits.getQueueableJobs());
        }
    }
    @IsTest static void doubleRecoverySingleReservation() {
        SC_Solicitud__c op=fixture(1); Test.setMock(HttpCalloutMock.class,new Mock('ok',op));
        System.runAs(person('scops')) {
            Test.startTest(); SC_Operaciones.recuperar(op.Id);
            Boolean denied=false; try { SC_Operaciones.recuperar(op.Id); } catch (AuraHandledException e) { denied=true; }
            System.assert(denied); System.assertEquals(1,Limits.getQueueableJobs()); Test.stopTest();
            System.assertEquals(1,reload(op.Id).Envios__c);
        }
    }
    @IsTest static void staleJobAndLateGeneration() {
        SC_Solicitud__c op=fixture(1);
        op.Activo__c=true; op.TrabajoId__c=null; op.Generacion__c='anterior'; update op;
        SC_Intento__c old=new SC_Intento__c(Solicitud__c=op.Id,Estado__c='Reservado',Tipo__c='Consulta',Generacion__c='anterior'); insert old;
        Test.setMock(HttpCalloutMock.class,new Mock('ok',op));
        System.runAs(person('scops')) {
            Test.startTest(); SC_Operaciones.consultarRecibo(op.Id); Test.stopTest();
            SC_Solicitud__c finalOp=reload(op.Id); System.assertEquals('Exito',finalOp.Estado__c);
            SC_Recibos.Resultado late=SC_Recibos.transporte();
            SC_Trabajo.finalizar(op.Id,'anterior','Consulta',old.Id,null,late,false);
            System.assertEquals('Exito',reload(op.Id).Estado__c);
            System.assertEquals('TRABAJO_SIN_SEGUIMIENTO',[SELECT Codigo__c FROM SC_Intento__c WHERE Id=:old.Id].Codigo__c);
        }
    }
    @IsTest static void legacyAttemptsPreserved() {
        SC_Solicitud__c op=fixture(0); op.Envios__c=null; op.Cupos__c=null; update op;
        insert new SC_Intento__c(Solicitud__c=op.Id,Estado__c='Desconocido',Fecha__c=System.now(),Codigo__c='TRANSPORTE_INCIERTO');
        Test.setMock(HttpCalloutMock.class,new Mock('ok',op));
        System.runAs(person('scops')) {
            System.assertEquals(1,SC_Operaciones.detalle(op.Id,null).solicitud.envios);
            Test.startTest(); SC_Operaciones.consultarRecibo(op.Id); Test.stopTest();
            System.assertEquals(1,reload(op.Id).Envios__c);
            System.assertEquals(2,[SELECT count() FROM SC_Intento__c WHERE Solicitud__c=:op.Id]);
        }
    }
    @IsTest static void historicalReceiptAfterNewVersion() {
        SC_Solicitud__c old=fixture(1);
        SC_Solicitud__c next=old.clone(false,true,false,false); next.Version__c=3;
        next.OperacionId__c='12345678-1234-4234-8234-123456789013'; next.Estado__c='Exito'; insert next;
        Test.setMock(HttpCalloutMock.class,new Mock('ok',old));
        System.runAs(person('scops')) { Test.startTest(); SC_Operaciones.consultarRecibo(old.Id); Test.stopTest(); }
        System.assertEquals('Exito',reload(old.Id).Estado__c); System.assertEquals('Exito',reload(next.Id).Estado__c);
    }
    @IsTest static void permissionsDirectInvocation() {
        SC_Solicitud__c op=fixture(1);
        for (String alias:new List<String>{'sccmr','scdeny','scfld'}) System.runAs(person(alias)) {
            Boolean denied=false; try { SC_Operaciones.consultarRecibo(op.Id); } catch (Exception e) { denied=true; }
            System.assert(denied);
            denied=false; try { SC_Operaciones.recuperar(op.Id); } catch (Exception e) { denied=true; } System.assert(denied);
            denied=false; try { SC_Operaciones.detalle(op.Id,null); } catch (Exception e) { denied=true; } System.assert(denied);
        }
        System.runAs(person('scops')) {
            System.assertEquals(false,FeatureManagement.checkPermission('SC_EnviarCliente'));
            Boolean denied=false; try { SC_Solicitudes.solicitar(op.Cuenta__c); } catch (Exception e) { denied=true; } System.assert(denied);
        }
    }
    @IsTest static void permissionWithdrawalStopsCallout() {
        SC_Solicitud__c op=fixture(1); String generation='prueba';
        op.Activo__c=true; op.Generacion__c=generation; op.Cupos__c=2; update op;
        SC_Intento__c attempt=new SC_Intento__c(Solicitud__c=op.Id,Tipo__c='Consulta',Estado__c='Reservado'); insert attempt;
        System.runAs(person('scdeny')) { SC_Trabajo.ejecutar(op.Id,generation,'Recuperacion',attempt.Id); }
        System.assertEquals(1,reload(op.Id).Envios__c); System.assertEquals(1,reload(op.Id).Cupos__c);
        System.assertEquals('ACCESO_RETIRADO',reload(op.Id).Codigo__c);
    }
    @IsTest static void paginationFiltersAndValidation() {
        SC_Solicitud__c seed=fixture(0); List<SC_Solicitud__c> others=new List<SC_Solicitud__c>();
        for (Integer n=0;n<21;n++) { SC_Solicitud__c row=seed.clone(false,true,false,false); row.OperacionId__c=String.valueOf(n); row.Version__c=n+2; others.add(row); } insert others;
        System.runAs(person('scops')) {
            SC_Operaciones.Pagina first=SC_Operaciones.listar('Desconocido',seed.Cuenta__c,null);
            System.assertEquals(20,first.filas.size()); System.assertNotEquals(null,first.siguiente);
            System.assertEquals(2,SC_Operaciones.listar(null,seed.Cuenta__c,(Id)first.siguiente).filas.size());
            Boolean denied=false; try { SC_Operaciones.listar('otro',null,null); } catch (AuraHandledException e) { denied=true; } System.assert(denied);
        }
    }
    @IsTest static void legacyQueueableDoesNotResend() {
        SC_Solicitud__c op=fixture(0); op.Estado__c='Pendiente'; op.Generacion__c=null; update op;
        Test.startTest(); System.enqueueJob(new SC_Envio(op.Id)); Test.stopTest();
        System.assertEquals('Desconocido',reload(op.Id).Estado__c);
    }

    private class EmptyJob implements Queueable { public void execute(QueueableContext context) { } }
    @IsTest static void completedJobCanBeConciliated() {
        SC_Solicitud__c op=fixture(1);
        Test.startTest(); Id jobId=System.enqueueJob(new EmptyJob()); Test.stopTest();
        op.Activo__c=true; op.TrabajoId__c=jobId; op.Generacion__c='terminado'; update op;
        System.runAs(person('scops')) {
            SC_Operaciones.Detalle detail=SC_Operaciones.detalle(op.Id,null);
            System.assertEquals(true,detail.solicitud.puedeConsultar);
            System.assert(detail.solicitud.trabajo.contains('Completed'));
            SC_Operaciones.consultarRecibo(op.Id);
            System.assertEquals(true,reload(op.Id).Activo__c);
            System.assertNotEquals('terminado',reload(op.Id).Generacion__c);
        }
    }
    @IsTest static void completedResultIsNeverDowngraded() {
        SC_Solicitud__c op=fixture(1); op.Estado__c='Exito'; update op;
        Test.setMock(HttpCalloutMock.class,new Mock('timeout',op));
        System.runAs(person('scops')) { Test.startTest(); SC_Operaciones.consultarRecibo(op.Id); Test.stopTest(); }
        System.assertEquals('Exito',reload(op.Id).Estado__c);
        System.assertEquals(false,reload(op.Id).Activo__c);
    }
    @IsTest static void inaccessibleAccountAndDirectDetailDenied() {
        SC_Solicitud__c op=fixture(1);
        System.runAs(person('scfld')) {
            Boolean denied=false; try { SC_Operaciones.listar(null,op.Cuenta__c,null); } catch (Exception e) { denied=true; }
            System.assert(denied); denied=false;
            try { SC_Control.cargar(op.Id,true); } catch (Exception e) { denied=true; }
            System.assert(denied);
        }
    }

}
