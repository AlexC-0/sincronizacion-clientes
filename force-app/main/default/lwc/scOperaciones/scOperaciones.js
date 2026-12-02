import { LightningElement } from 'lwc';
import listar from '@salesforce/apex/SC_Operaciones.listar';
import detalle from '@salesforce/apex/SC_Operaciones.detalle';
import consultarRecibo from '@salesforce/apex/SC_Operaciones.consultarRecibo';
import recuperar from '@salesforce/apex/SC_Operaciones.recuperar';
const labels = { Pendiente: 'Pendiente', Exito: 'Éxito', Fallo: 'Fallo', Desconocido: 'Resultado desconocido' };
export default class ScOperaciones extends LightningElement {
    estado = ''; cuentaId; filas = []; siguiente; cursor; anteriores = [];
    selected; historial = []; siguienteHistorial; busy = false; error; message;
    columns = [
        { label: 'Referencia', fieldName: 'referencia', type: 'button', typeAttributes: { label: { fieldName: 'referencia' }, name: 'abrir' } },
        { label: 'Cliente', fieldName: 'cliente' }, { label: 'Versión', fieldName: 'version', type: 'number' },
        { label: 'Estado', fieldName: 'etiqueta' }, { label: 'Último resultado', fieldName: 'codigo' },
        { label: 'Envíos registrados', fieldName: 'envios', type: 'number' },
        { label: 'Cupos utilizados / 3', fieldName: 'cupos', type: 'number' }
    ];
    historyColumns = [
        { label: 'Fecha', fieldName: 'Fecha__c', type: 'date', typeAttributes: { year: 'numeric', month: '2-digit', day: '2-digit', hour: '2-digit', minute: '2-digit', second: '2-digit' } },
        { label: 'Actuación', fieldName: 'tipoLabel' }, { label: 'Resultado', fieldName: 'estadoLabel' },
        { label: 'HTTP', fieldName: 'HttpStatus__c', type: 'number', typeAttributes: { useGrouping: false } },
        { label: 'Código', fieldName: 'Codigo__c' }, { label: 'Diagnóstico', fieldName: 'Diagnostico__c' }
    ];
    get estados() { return [{ label: 'Todos', value: '' }, ...Object.entries(labels).map(([value,label]) => ({label,value}))]; }
    get noPrevious() { return this.busy || this.anteriores.length === 0; }
    get noNext() { return this.busy || !this.siguiente; }
    get noQuery() { return this.busy || !this.selected?.puedeConsultar; }
    get noRecover() { return this.busy || !this.selected?.puedeRecuperar; }
    get empty() { return !this.filas.length && !this.busy; }
    connectedCallback() { this.refresh(); }
    async run(fn) {
        if (this.busy) return;
        this.busy = true; this.error = undefined;
        try { await fn(); } catch (e) { this.error = e.body?.message || 'No se pudo completar la acción. Actualice el estado antes de repetirla.'; }
        finally { this.busy = false; }
    }
    async load() {
        const page = await listar({ estado: this.estado || null, cuentaId: this.cuentaId || null, antesId: this.cursor || null });
        this.filas = page.filas.map(row => ({...row, etiqueta: labels[row.estado] || row.estado }));
        this.siguiente = page.siguiente;
    }
    async loadDetail(id, more = false) {
        const data = await detalle({ solicitudId: id, antesIntentoId: more ? this.siguienteHistorial : null });
        this.selected = {...data.solicitud, etiqueta: labels[data.solicitud.estado] || data.solicitud.estado};
        const rows = data.historial.map(row => ({...row, tipoLabel: row.Tipo__c === 'Consulta' ? 'Consulta de recibo' : 'Envío',
            estadoLabel: labels[row.Estado__c] || row.Estado__c }));
        this.historial = more ? [...this.historial,...rows] : rows;
        this.siguienteHistorial = data.siguienteHistorial;
    }
    refresh() { return this.run(async () => { await this.load(); if (this.selected) await this.loadDetail(this.selected.id); }); }
    filterState(e) { this.estado = e.detail.value; }
    filterAccount(e) { this.cuentaId = e.detail.recordId; }
    applyFilters() { this.cursor = undefined; this.anteriores = []; this.selected = undefined; this.message = undefined; this.refresh(); }
    next() {
        if (this.noNext) return;
        this.anteriores = [...this.anteriores,this.cursor || null]; this.cursor = this.siguiente; this.refresh();
    }
    previous() {
        if (this.noPrevious) return;
        const stack = [...this.anteriores]; this.cursor = stack.pop(); this.anteriores = stack; this.refresh();
    }
    open(e) { this.message = undefined; this.run(() => this.loadDetail(e.detail.row.id)); }
    query() { this.action(false); }
    recover() { this.action(true); }
    action(retry) {
        if ((retry && this.noRecover) || (!retry && this.noQuery)) return;
        this.run(async () => {
            const id = this.selected.id;
            await (retry ? recuperar({ solicitudId: id }) : consultarRecibo({ solicitudId: id }));
            this.message = retry ? 'Recuperación reservada. Se consultará primero el recibo. Actualice el estado para ver el resultado.' :
                'Consulta reservada. No consume un envío. Actualice el estado para ver el resultado.';
            await this.loadDetail(id); await this.load();
        });
    }
    moreHistory() { if (this.siguienteHistorial) this.run(() => this.loadDetail(this.selected.id, true)); }
}
