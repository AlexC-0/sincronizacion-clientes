public class SC_Recibos {
    public class Resultado {
        public String estado = 'Desconocido', codigo = 'RESPUESTA_INCOHERENTE';
        public String diagnostico = 'La respuesta no confirma la operación conservada.';
        public Boolean definitivo = false, ausente = false;
        public String recibo;
        public Integer http;
    }
    private static Boolean igual(Object value, String expected) {
        return value instanceof String && expected != null && expected.equals((String)value);
    }
    public static Resultado interpretar(SC_Solicitud__c op, HttpResponse response, String method) {
        Resultado result = new Resultado();
        result.http = response.getStatusCode();
        String body = response.getBody();
        if (body == null || body.length() > 8192) return result;
        try {
            Map<String,Object> receipt = (Map<String,Object>)JSON.deserializeUntyped(body);
            if (method == 'GET' && result.http == 404 && receipt.size() == 1 &&
                igual(receipt.get('codigo'),'OPERACION_NO_ENCONTRADA')) {
                result.ausente = true; result.codigo = 'OPERACION_NO_ENCONTRADA';
                result.diagnostico = 'No se encontró el recibo; cualquier reenvío conservará UUID, versión e instantánea.';
                return result;
            }
            if (!igual(receipt.get('operacionId'),op.OperacionId__c) ||
                !igual(receipt.get('orgId'),op.OrgId__c) ||
                !igual(receipt.get('accountId'),String.valueOf(op.Cuenta__c)) ||
                !(receipt.get('version') instanceof Integer || receipt.get('version') instanceof Long ||
                  receipt.get('version') instanceof Decimal) ||
                Decimal.valueOf(String.valueOf(receipt.get('version'))) != op.Version__c ||
                !(receipt.get('registradoEn') instanceof String) ||
                !Pattern.matches('^[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}:[0-9]{2}(\\.[0-9]{3})?Z$', (String)receipt.get('registradoEn'))) return result;
            if (igual(receipt.get('estado'),'aplicada') && igual(receipt.get('codigo'),'APLICADA') && result.http == 200) {
                result.estado='Exito'; result.codigo='APLICADA'; result.diagnostico='Recibo de aplicación confirmado.';
                result.definitivo=true; result.recibo=body;
            } else {
                String code = (String)receipt.get('codigo');
                Boolean rejected = new Set<String>{'VERSION_ANTIGUA','VERSION_OCUPADA','DATOS_INVALIDOS'}.contains(code);
                Boolean validHttp = method == 'GET' ? result.http == 200 :
                    (code == 'DATOS_INVALIDOS' ? result.http == 422 : result.http == 409);
                if (igual(receipt.get('estado'),'rechazada') && rejected && validHttp) {
                    result.estado='Fallo'; result.codigo=code; result.definitivo=true; result.recibo=body;
                    result.diagnostico=code == 'VERSION_ANTIGUA' ? 'Existe una versión posterior del cliente.' :
                        code == 'VERSION_OCUPADA' ? 'Otra operación ocupa esta versión.' : 'La instantánea no cumple el contrato.';
                    String field=(String)receipt.get('campo');
                    if (code == 'DATOS_INVALIDOS' && new Set<String>{'orgId','accountId','version','nombre','telefono','cuerpo'}.contains(field))
                        result.diagnostico += ' Campo: ' + field + '.';
                }
            }
        } catch (Exception e) { }
        if (!result.definitivo && !result.ausente && result.http == 401) {
            result.codigo='CREDENCIAL_NO_AUTORIZADA'; result.diagnostico='El servicio no admite la credencial; revisar su configuración.';
        }
        return result;
    }
    public static Resultado transporte() {
        Resultado result=new Resultado(); result.codigo='TRANSPORTE_INCIERTO';
        result.diagnostico='No se recibió un resultado fiable; consultar el recibo antes de reenviar.';
        return result;
    }
}
