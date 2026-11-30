export const UUID = /^[0-9a-f]{8}-[0-9a-f]{4}-[1-8][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i;
export type Snapshot = { orgId: string; accountId: string; version: number; nombre: string; telefono: string | null };
export type Receipt = {
  operacionId: string; orgId: unknown; accountId: unknown; version: unknown;
  estado: 'aplicada' | 'rechazada'; codigo: string; campo?: string; registradoEn: string;
};
export type Result = { status: number; body: Receipt | { codigo: string } };
export function canonical(value: unknown): string {
  if (value === null || typeof value !== 'object') return JSON.stringify(value);
  if (Array.isArray(value)) return '[' + value.map(canonical).join(',') + ']';
  const obj = value as Record<string, unknown>;
  return '{' + Object.keys(obj).sort().map(key => JSON.stringify(key) + ':' + canonical(obj[key])).join(',') + '}';
}
export function validId(value: unknown, prefix: string): value is string {
  if (typeof value !== 'string' || value.length !== 18 || !value.startsWith(prefix) || !/^[a-zA-Z0-9]{15}[A-Z0-5]{3}$/.test(value)) return false;
  const alphabet = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ012345';
  let suffix = '';
  for (let group = 0; group < 3; group++) {
    let bits = 0;
    for (let bit = 0; bit < 5; bit++) {
      const char = value[group * 5 + bit]!;
      if (char >= 'A' && char <= 'Z') bits |= 1 << bit;
    }
    suffix += alphabet[bits];
  }
  return value.slice(15) === suffix;
}
export function validate(body: Record<string, unknown>): { campo: string } | Snapshot {
  const allowed = ['orgId', 'accountId', 'version', 'nombre', 'telefono'];
  if (Object.keys(body).some(k => !allowed.includes(k))) return { campo: 'cuerpo' };
  if (!validId(body.orgId, '00D')) return { campo: 'orgId' };
  if (!validId(body.accountId, '001')) return { campo: 'accountId' };
  if (!Number.isInteger(body.version) || Number(body.version) < 1 || Number(body.version) > 2147483647) return { campo: 'version' };
  if (typeof body.nombre !== 'string' || Buffer.from(body.nombre, 'utf8').toString('utf8') !== body.nombre || body.nombre.trim().length === 0 || body.nombre.length > 255 || /[\u0000-\u001f\u007f]/.test(body.nombre)) return { campo: 'nombre' };
  if (body.telefono !== undefined && body.telefono !== null &&
    (typeof body.telefono !== 'string' || body.telefono.length > 40 || /[^0-9+(). xX#-]/.test(body.telefono))) return { campo: 'telefono' };
  return { orgId: body.orgId, accountId: body.accountId, version: body.version as number,
    nombre: body.nombre, telefono: body.telefono === undefined || body.telefono === '' ? null : body.telefono as string | null };
}
