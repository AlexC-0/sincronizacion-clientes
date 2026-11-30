import pg from 'pg';
import { makeServer } from './server.js';
if (!process.env.DATABASE_URL) throw new Error('Falta DATABASE_URL');
const pool = new pg.Pool({ connectionString: process.env.DATABASE_URL, max: 10, connectionTimeoutMillis: 5000, statement_timeout: 10000 });
pool.on('error', () => process.stderr.write('Conexion PostgreSQL interrumpida\n'));
const server = makeServer(pool, process.env.API_TOKEN ?? '');
server.listen(Number(process.env.PORT ?? 3008), process.env.HOST ?? '127.0.0.1', () => console.log('API iniciada'));
for (const signal of ['SIGINT','SIGTERM'] as const) process.on(signal, () => { server.close(() => { void pool.end(); }); });
