import type { Pool } from 'pg';
import { canonical, validate, validId, type Receipt, type Result } from './contract.js';
export async function readOperation(pool: Pool, id: string): Promise<Result> {
  const result = await pool.query('SELECT recibo FROM operaciones WHERE operacion_id=$1', [id]);
  return result.rowCount ? { status: 200, body: result.rows[0].recibo } :
    { status: 404, body: { codigo: 'OPERACION_NO_ENCONTRADA' } };
}
export async function putOperation(pool: Pool, id: string, body: Record<string, unknown>): Promise<Result> {
  const content = canonical(body);
  const connection = await pool.connect();
  try {
    await connection.query('BEGIN');
    // Dos espacios de bloqueo: UUID primero, identidad del cliente despues.
    await connection.query('SELECT pg_advisory_xact_lock(1, hashtext($1))', [id]);
    const known = await connection.query('SELECT contenido, http_status, recibo FROM operaciones WHERE operacion_id=$1', [id]);
    if (known.rowCount) {
      await connection.query('COMMIT');
      const previous = known.rows[0];
      return previous.contenido === content ? { status: previous.http_status, body: previous.recibo } :
        { status: 409, body: { codigo: 'OPERACION_REUTILIZADA' } };
    }
    const checked = validate(body);
    const receipt: Receipt = { operacionId: id, orgId: validId(body.orgId, '00D') ? body.orgId : null,
      accountId: validId(body.accountId, '001') ? body.accountId : null,
      version: Number.isInteger(body.version) && Number(body.version) > 0 && Number(body.version) <= 2147483647 ? body.version : null,
      estado: 'rechazada', codigo: 'DATOS_INVALIDOS', registradoEn: new Date().toISOString() };
    let status = 422;
    if ('campo' in checked) {
      receipt.campo = checked.campo;
    } else {
      // Funciona incluso antes del primer INSERT; una colision hash solo serializa mas.
      await connection.query('SELECT pg_advisory_xact_lock(2, hashtext($1))', [checked.orgId + ':' + checked.accountId]);
      const current = await connection.query('SELECT version FROM clientes WHERE org_id=$1 AND account_id=$2',
        [checked.orgId, checked.accountId]);
      const version = current.rows[0]?.version as number | undefined;
      if (version !== undefined && checked.version <= version) {
        status = 409;
        receipt.codigo = checked.version === version ? 'VERSION_OCUPADA' : 'VERSION_ANTIGUA';
      } else {
        const updated = await connection.query(`INSERT INTO clientes (org_id, account_id, version, nombre, telefono, operacion_id)
          VALUES ($1,$2,$3,$4,$5,$6)
          ON CONFLICT (org_id, account_id) DO UPDATE SET version=EXCLUDED.version, nombre=EXCLUDED.nombre,
          telefono=EXCLUDED.telefono, operacion_id=EXCLUDED.operacion_id, actualizado_en=clock_timestamp()
          WHERE clientes.version < EXCLUDED.version RETURNING version`,
          [checked.orgId, checked.accountId, checked.version, checked.nombre, checked.telefono, id]);
        if (updated.rowCount !== 1) throw new Error('INVARIANTE_VERSION');
        status = 200;
        receipt.estado = 'aplicada';
        receipt.codigo = 'APLICADA';
      }
    }
    await connection.query('INSERT INTO operaciones (operacion_id, contenido, http_status, recibo) VALUES ($1,$2,$3,$4)',
      [id, content, status, receipt]);
    await connection.query('COMMIT');
    return { status, body: receipt };
  } catch (error) {
    await connection.query('ROLLBACK').catch(() => undefined);
    throw error;
  } finally { connection.release(); }
}
