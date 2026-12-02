import { randomUUID, randomInt } from 'node:crypto';
import { mkdir, writeFile } from 'node:fs/promises';
import assert from 'node:assert/strict';
import pg from 'pg';
const base = process.env.API_URL ?? ('http://127.0.0.1:' + (process.env.PORT ?? '3008'));
if (!process.env.API_TOKEN || !process.env.DATABASE_URL) throw new Error('Faltan API_TOKEN o DATABASE_URL');
const pool = new pg.Pool({ connectionString: process.env.DATABASE_URL });
const accountId = '001' + Array.from({length:12}, () => randomInt(10)).join('') + 'AAA';
const body = { orgId: '00D000000000001EAA', accountId, version: 1, nombre: 'Demo ficticia', telefono: '+34 900 000 001' };
async function send(id: string, value?: unknown) {
  const response = await fetch(base + '/v1/operaciones/' + id, { method: value ? 'PUT' : 'GET',
    headers: { Authorization: 'Bearer ' + process.env.API_TOKEN, 'Content-Type': 'application/json' },
    body: value ? JSON.stringify(value) : undefined });
  assert.equal(response.status, 200); return response.json();
}
try {
  const first = randomUUID(), second = randomUUID();
  const receipt1 = await send(first, body);
  const receipt2 = await send(second, { ...body, version: 2, telefono: null });
  assert.deepEqual(await send(first, body), receipt1);
  assert.deepEqual(await send(second), receipt2);
  const clients = await pool.query('SELECT org_id,account_id,version,telefono,operacion_id FROM clientes WHERE org_id=$1 AND account_id=$2', [body.orgId,accountId]);
  const operations = await pool.query('SELECT operacion_id,recibo FROM operaciones WHERE operacion_id=ANY($1::uuid[]) ORDER BY creado_en', [[first,second]]);
  assert.equal(clients.rowCount,1); assert.equal(clients.rows[0].version,2); assert.equal(clients.rows[0].telefono,null);
  assert.equal(operations.rowCount,2);
  const evidence = { recorrido:'HTTP local; no es una demo Salesforce', clientes:clients.rows, operaciones:operations.rows, repeticion:'recibo original conservado' };
  await mkdir('.local',{recursive:true}); await writeFile('.local/demo.json',JSON.stringify(evidence,null,2));
  console.log(JSON.stringify(evidence,null,2));
} finally { await pool.end(); }
