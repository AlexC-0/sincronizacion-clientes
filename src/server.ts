import { createServer, type ServerResponse } from 'node:http';
import { timingSafeEqual, createHash } from 'node:crypto';
import type { Pool } from 'pg';
import { UUID, type Result } from './contract.js';
import { putOperation, readOperation } from './store.js';
function reply(res: ServerResponse, result: Result) {
  res.writeHead(result.status, { 'Content-Type': 'application/json; charset=utf-8', 'Cache-Control': 'no-store',
    'X-Content-Type-Options': 'nosniff' });
  res.end(JSON.stringify(result.body));
}
export function makeServer(pool: Pool, token: string) {
  if (token.length < 32) throw new Error('API_TOKEN debe contener al menos 32 caracteres');
  const expected = createHash('sha256').update('Bearer ' + token).digest();
  const server = createServer(async (req, res) => {
    const actual = createHash('sha256').update(req.headers.authorization ?? '').digest();
    if (!timingSafeEqual(expected, actual)) { reply(res, { status: 401, body: { codigo: 'NO_AUTORIZADO' } }); req.resume(); return; }
    const path = req.url?.match(/^\/v1\/operaciones\/([^/?]+)$/);
    if (!path) { reply(res, { status: 404, body: { codigo: 'RUTA_NO_ENCONTRADA' } }); req.resume(); return; }
    const id = path[1]!.toLowerCase();
    if (!UUID.test(id)) { reply(res, { status: 400, body: { codigo: 'UUID_INVALIDO' } }); req.resume(); return; }
    try {
      if (req.method === 'GET') { reply(res, await readOperation(pool, id)); req.resume(); return; }
      if (req.method !== 'PUT') { reply(res, { status: 405, body: { codigo: 'METODO_NO_PERMITIDO' } }); req.resume(); return; }
      if (!/^application\/json(?:\s*;\s*charset=utf-8)?$/i.test(req.headers['content-type'] ?? '')) {
        reply(res, { status: 415, body: { codigo: 'TIPO_NO_ADMITIDO' } }); req.resume(); return;
      }
      const chunks: Buffer[] = [];
      let bytes = 0;
      for await (const chunk of req) {
        bytes += chunk.length;
        if (bytes > 8192) { reply(res, { status: 413, body: { codigo: 'CUERPO_EXCESIVO' } }); req.resume(); return; }
        chunks.push(Buffer.from(chunk));
      }
      let body: unknown;
      try { body = JSON.parse(new TextDecoder('utf-8', { fatal: true }).decode(Buffer.concat(chunks))); }
      catch { reply(res, { status: 400, body: { codigo: 'JSON_ILEGIBLE' } }); return; }
      if (!body || typeof body !== 'object' || Array.isArray(body)) {
        reply(res, { status: 400, body: { codigo: 'SOBRE_INVALIDO' } }); return;
      }
      reply(res, await putOperation(pool, id, body as Record<string, unknown>));
    } catch {
      if (!res.headersSent) reply(res, { status: 503, body: { codigo: 'RESULTADO_DESCONOCIDO' } });
      else res.destroy();
    }
  });
  server.requestTimeout = 15000;
  server.headersTimeout = 10000;
  return server;
}
