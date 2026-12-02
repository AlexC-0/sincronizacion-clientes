import { LightningElement, api } from 'lwc';
import hasCommercial from '@salesforce/customPermission/SC_EnviarCliente';
import solicitar from '@salesforce/apex/SC_Solicitudes.solicitar';
import consultar from '@salesforce/apex/SC_Solicitudes.consultar';
import { NavigationMixin } from 'lightning/navigation';
export default class ScEnviarCliente extends NavigationMixin(LightningElement) {
    @api recordId;
    result;
    busy = false;
    error;
    get disabled() { return this.busy || !this.recordId || !hasCommercial; }
    get unauthorized() { return !hasCommercial; }
    get stateLabel() {
        return { Pendiente: 'Pendiente', Exito: 'Éxito', Fallo: 'Fallo', Desconocido: 'Resultado desconocido' }[this.result?.estado];
    }
    async send() {
        if (this.disabled) return;
        this.busy = true; this.error = undefined;
        try { this.result = await solicitar({ cuentaId: this.recordId }); }
        catch (e) { this.error = e.body?.message || 'No se pudo confirmar la solicitud. Vuelva a abrir la acción para consultar o solicitar la misma instantánea.'; }
        finally { this.busy = false; }
    }
    async refresh() {
        if (this.busy || !this.result) return;
        this.busy = true; this.error = undefined;
        try { this.result = await consultar({ solicitudId: this.result.solicitudId }); }
        catch (e) { this.error = e.body?.message || 'No se pudo consultar el estado.'; }
        finally { this.busy = false; }
    }
    openRecord() {
        this[NavigationMixin.Navigate]({ type: 'standard__recordPage',
            attributes: { recordId: this.result.solicitudId, objectApiName: 'SC_Solicitud__c', actionName: 'view' } });
    }
}
