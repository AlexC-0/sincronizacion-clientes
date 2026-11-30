import { after, before, test } from 'node:test';
import assert from 'node:assert/strict';
import { randomUUID } from 'node:crypto';
import { createServer, request, type Server } from 'node:http';
import { once } from 'node:events';
import type { AddressInfo } from 'node:net';
import pg from 'pg';
import { migrate } from '../scripts/migrate.js';
import { makeServer } from '../src/server.js';

const url = new URL(process.env.TEST_DATABASE_URL ?? '');
if (!['127.0.0.1','localhost','[::1]'].includes(url.hostname) || url.pathname !== '/sincronizacion_test') {
  throw new Error('Las pruebas solo admiten una base local llamada sincronizacion_test');
}
const pool = new pg.Pool({ connectionString: url.toString(), max: 12, application_name: 'sincronizacion-tests', statement_timeout: 10000 });
const token = randomUUID() + randomUUID();
const server = makeServer(pool, token);
let base: string;
const snapshot = (version = 1, accountId = '001000000000001AAA') =>
  ({ orgId: '00D000000000001EAA', accountId, version, nombre: 'Cliente ficticio', telefono: '+34 900 000 001' });
async function send(id: string, body?: unknown, credential: string | null = token, raw?: string) {
  const response = await fetch(base + '/v1/operaciones/' + id, {
    method: body === undefined && raw === undefined ? 'GET' : 'PUT',
    headers: { ...(credential === null ? {} : { Authorization: 'Bearer ' + credential }), 'Content-Type': 'application/json' },
    body: raw ?? (body === undefined ? undefined : JSON.stringify(body))
  });
  return { status: response.status, body: await response.json() as Record<string, unknown> };
}
async function reset() { await pool.query('TRUNCATE operaciones, clientes, test_client_writes'); }
async function rows() {
  return (await pool.query('SELECT org_id,account_id,version,nombre,telefono,operacion_id,actualizado_en,xmin::text,ctid::text FROM clientes ORDER BY account_id')).rows;
}
async function receipts() { return (await pool.query('SELECT operacion_id,recibo FROM operaciones ORDER BY operacion_id')).rows; }
async function listen(s: Server) { s.listen(0, '127.0.0.1'); await once(s, 'listening'); return 'http://127.0.0.1:' + (s.address() as AddressInfo).port; }
async function close(s: Server) { await new Promise<void>((resolve, reject) => s.close(e => e ? reject(e) : resolve())); }
async function simultaneous(namespace: number, key: string, actions: (() => ReturnType<typeof send>)[]) {
  const guard = await pool.connect();
  await guard.query('BEGIN');
  await guard.query('SELECT pg_advisory_xact_lock($1,hashtext($2))', [namespace, key]);
  const pending = actions.map(fn => fn());
  try {
    const deadline = Date.now() + 5000;
    let blocked = 0;
    while (Date.now() < deadline) {
      blocked = Number((await pool.query(`SELECT count(*) FROM pg_stat_activity
        WHERE application_name='sincronizacion-tests' AND wait_event='advisory'`)).rows[0].count);
      if (blocked >= 2) break;
      await new Promise(resolve => setTimeout(resolve, 20));
    }
    assert.ok(blocked >= 2, 'Dos peticiones HTTP deben esperar simultaneamente dentro de PostgreSQL');
  } finally { await guard.query('COMMIT'); guard.release(); }
  return Promise.all(pending);
}
before(async () => {
  assert.equal((await pool.query('SELECT current_database() AS name')).rows[0].name, 'sincronizacion_test');
  await migrate(pool);
  await pool.query(`CREATE TABLE IF NOT EXISTS test_client_writes (operacion_id uuid, version integer);
    CREATE OR REPLACE FUNCTION test_count_write() RETURNS trigger LANGUAGE plpgsql AS
    $$ BEGIN INSERT INTO test_client_writes VALUES (NEW.operacion_id, NEW.version); RETURN NEW; END $$;
    DROP TRIGGER IF EXISTS test_count_write ON clientes;
    CREATE TRIGGER test_count_write AFTER INSERT OR UPDATE ON clientes FOR EACH ROW EXECUTE FUNCTION test_count_write();`);
  base = await listen(server);
});
after(async () => { await close(server); await pool.end(); });

test('alta, actualizacion de identidad y vaciado explicito', async () => {
  await reset();
  assert.equal((await send(randomUUID(), snapshot())).status, 200);
  assert.equal((await send(randomUUID(), { ...snapshot(2), nombre: 'Cliente actualizado', telefono: '' })).status, 200);
  let result = await rows();
  assert.equal(result.length, 1); assert.equal(result[0].version, 2); assert.equal(result[0].telefono, null);
  assert.equal((await send(randomUUID(), { ...snapshot(3), telefono: null })).status, 200);
  result = await rows(); assert.equal(result.length, 1); assert.equal(result[0].telefono, null);
  assert.equal((await receipts()).length, 3);
});

test('repeticion secuencial canonica devuelve recibo sin reescribir fila', async () => {
  await reset();
  const id = randomUUID(), body = snapshot();
  const first = await send(id, body), before = await rows();
  assert.deepEqual(await send(id, Object.fromEntries(Object.entries(body).reverse())), first);
  assert.deepEqual(await rows(), before);
  assert.equal((await receipts()).length, 1);
});

test('repeticion simultanea acreditada por dos esperas PostgreSQL', async () => {
  await reset();
  const id = randomUUID();
  const results = await simultaneous(1, id, [() => send(id, snapshot()), () => send(id, snapshot())]);
  assert.equal(results[0]!.status, 200); assert.deepEqual(results[1], results[0]);
  assert.equal((await rows()).length, 1); assert.equal((await receipts()).length, 1);
  const before = await rows();
  await send(id, snapshot());
  assert.deepEqual(await rows(), before);
  assert.equal((await pool.query('SELECT count(*)::int AS n FROM test_client_writes')).rows[0].n, 1);
  console.log('EVIDENCIA repeticion simultanea: 1 cliente, 1 recibo; xmin/ctid sin cambio al repetir');
});

test('UUID alterado conserva recibo y cliente originales', async () => {
  await reset();
  const id = randomUUID(); const first = await send(id, snapshot()), before = await rows();
  const conflict = await send(id, { ...snapshot(), nombre: 'Contenido diferente' });
  assert.equal(conflict.status, 409); assert.equal(conflict.body.codigo, 'OPERACION_REUTILIZADA');
  assert.deepEqual((await send(id)).body, first.body); assert.deepEqual(await rows(), before);
  assert.equal((await receipts()).length, 1);
});

test('v3 antes de v2 tardia y repeticion de v1 previamente aplicada', async () => {
  await reset();
  const oldId = randomUUID(), old = await send(oldId, snapshot());
  await send(randomUUID(), snapshot(3));
  const before = await rows(), lateId = randomUUID();
  const late = await send(lateId, snapshot(2));
  assert.equal(late.status, 409); assert.equal(late.body.codigo, 'VERSION_ANTIGUA');
  assert.deepEqual((await send(lateId)).body, late.body);
  assert.deepEqual(await send(oldId, snapshot()), old);
  assert.deepEqual(await rows(), before); assert.equal(before[0].version, 3);
  console.log('EVIDENCIA orden: version 3 conservada; v2=VERSION_ANTIGUA; repeticion v1=APLICADA original');
});

test('dos operaciones misma version sobre cliente inexistente', async () => {
  await reset();
  const body = snapshot();
  const results = await simultaneous(2, body.orgId + ':' + body.accountId,
    [() => send(randomUUID(), body), () => send(randomUUID(), body)]);
  assert.deepEqual(results.map(r => r.status).sort(), [200,409]);
  assert.equal(results.find(r => r.status === 409)!.body.codigo, 'VERSION_OCUPADA');
  assert.equal((await rows()).length, 1); assert.equal((await receipts()).length, 2);
});

test('versiones distintas concurrentes sobre cliente inexistente', async () => {
  await reset();
  const body = snapshot();
  const results = await simultaneous(2, body.orgId + ':' + body.accountId,
    [() => send(randomUUID(), snapshot(2)), () => send(randomUUID(), snapshot(3))]);
  assert.equal(results[1]!.status, 200);
  assert.ok([200,409].includes(results[0]!.status));
  if (results[0]!.status === 409) assert.equal(results[0]!.body.codigo, 'VERSION_ANTIGUA');
  const result = await rows();
  assert.equal(result.length, 1); assert.equal(result[0].version, 3); assert.equal((await receipts()).length, 2);
});

test('rechazos de negocio persistidos y consultables sin cliente', async () => {
  await reset();
  const bad = [
    { ...snapshot(), nombre: ' ' }, { ...snapshot(), nombre: 'a'.repeat(256) },
    { ...snapshot(), version: 0 }, { ...snapshot(), version: 1.5 }, { ...snapshot(), version: 2147483648 },
    { ...snapshot(), telefono: 'correo@example.invalid' }, { ...snapshot(), orgId: 'otro' },
    { ...snapshot(), accountId: 'otro' }, { ...snapshot(), orgId: '00D000000000001AAA' },
    { ...snapshot(), orgId: '\u0000' }, { ...snapshot(), nombre: '\ud800' }, { ...snapshot(), extra: true }
  ];
  for (const body of bad) {
    const id = randomUUID(), result = await send(id, body);
    assert.equal(result.status, 422); assert.equal(result.body.codigo, 'DATOS_INVALIDOS');
    assert.equal(typeof result.body.campo, 'string');
    assert.deepEqual((await send(id)).body, result.body);
    assert.deepEqual(await send(id, body), result);
  }
  assert.equal((await rows()).length, 0); assert.equal((await receipts()).length, bad.length);
});

test('contrato ilegible, limites y autenticacion en ambas rutas no escriben', async () => {
  await reset();
  for (const credential of [null, 'incorrecto']) {
    assert.equal((await send(randomUUID(), snapshot(), credential)).status, 401);
    assert.equal((await send(randomUUID(), undefined, credential)).status, 401);
  }
  assert.equal((await send(randomUUID(), undefined, token, '{')).status, 400);
  assert.equal((await send(randomUUID(), [])).status, 400);
  assert.equal((await send('no-es-uuid', snapshot())).status, 400);
  assert.equal((await send(randomUUID(), undefined, token, ' '.repeat(8193))).status, 413);
  const wrongType = await fetch(base + '/v1/operaciones/' + randomUUID(),
    { method: 'PUT', headers: { Authorization: 'Bearer ' + token }, body: '{}' });
  assert.equal(wrongType.status, 415); await wrongType.text();
  const missing = await send(randomUUID());
  assert.equal(missing.status, 404); assert.equal(missing.body.codigo, 'OPERACION_NO_ENCONTRADA');
  assert.equal((await rows()).length, 0); assert.equal((await receipts()).length, 0);
});

test('fallo de recibo revierte cliente y no se convierte en rechazo definitivo', async () => {
  await reset();
  await pool.query(`CREATE OR REPLACE FUNCTION test_receipt_failure() RETURNS trigger LANGUAGE plpgsql AS
    $$ BEGIN RAISE EXCEPTION 'fallo temporal de prueba'; END $$;
    CREATE TRIGGER test_receipt_failure BEFORE INSERT ON operaciones FOR EACH ROW EXECUTE FUNCTION test_receipt_failure();`);
  const id = randomUUID();
  try {
    assert.equal((await send(id, snapshot())).status, 503);
    assert.equal((await rows()).length, 0); assert.equal((await receipts()).length, 0);
  } finally {
    await pool.query('DROP TRIGGER test_receipt_failure ON operaciones; DROP FUNCTION test_receipt_failure()');
  }
  assert.equal((await send(id, snapshot())).status, 200);
});

test('respuesta perdida despues del commit: recuperacion y retransmision sin reescritura', async () => {
  await reset();
  const id = randomUUID(), body = snapshot();
  let observed: unknown; let deliveries = 0; let proxyError: unknown;
  const proxy = createServer(async (req, res) => {
    try {
      deliveries++;
      const chunks: Buffer[] = [];
      for await (const c of req) chunks.push(Buffer.from(c));
      const upstream = await fetch(base + req.url, { method: 'PUT',
        headers: { Authorization: 'Bearer ' + token, 'Content-Type': 'application/json' }, body: Buffer.concat(chunks) });
      const receipt = await upstream.json();
      assert.equal(upstream.status, 200);
      // Lectura independiente despues de la respuesta interna y ANTES del corte al cliente.
      observed = (await pool.query('SELECT recibo FROM operaciones WHERE operacion_id=$1', [id])).rows[0].recibo;
      assert.deepEqual(observed, receipt);
      res.destroy();
    } catch (e) { proxyError = e; res.destroy(); }
  });
  const proxyUrl = await listen(proxy);
  try {
    await assert.rejects(new Promise((resolve, reject) => {
      const req = request(proxyUrl + '/v1/operaciones/' + id,
        { method: 'PUT', headers: { 'Content-Type': 'application/json' } }, resolve);
      req.on('error', reject); req.end(JSON.stringify(body));
    }));
    assert.equal(proxyError, undefined); assert.equal(deliveries, 1); assert.ok(observed);
    const before = await rows();
    assert.deepEqual((await send(id)).body, observed);
    assert.deepEqual((await send(id, body)).body, observed);
    assert.deepEqual(await rows(), before);
    assert.equal(before.length, 1); assert.equal((await receipts()).length, 1);
    assert.equal((await pool.query('SELECT count(*)::int AS n FROM test_client_writes')).rows[0].n, 1);
    await send(randomUUID(), snapshot(3));
    const newer = await rows();
    assert.deepEqual((await send(id)).body, observed);
    assert.deepEqual((await send(id, body)).body, observed);
    assert.deepEqual(await rows(), newer);
    assert.equal(newer[0].version, 3);
    console.log('EVIDENCIA respuesta perdida: commit leido antes del corte; 1 efecto/1 recibo; GET y PUT original coinciden; xmin/ctid intactos');
  } finally { await close(proxy); }
});

test('operacion que no llego: GET 404 seguido de primer PUT correcto', async () => {
  await reset();
  const id = randomUUID();
  assert.equal((await send(id)).status, 404);
  assert.equal((await send(id, snapshot())).status, 200);
  assert.equal((await rows()).length, 1); assert.equal((await receipts()).length, 1);
});
