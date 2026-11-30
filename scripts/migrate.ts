import { readFile } from 'node:fs/promises';
import pg from 'pg';
export async function migrate(pool: pg.Pool) {
  const sql = await readFile(new URL('../../migrations/001_initial.sql', import.meta.url), 'utf8');
  const client = await pool.connect();
  try { await client.query('BEGIN'); await client.query('SELECT pg_advisory_xact_lock(3, 1)'); await client.query(sql); await client.query('COMMIT'); }
  catch (e) { await client.query('ROLLBACK'); throw e; } finally { client.release(); }
}
if (process.argv[1]?.replaceAll('\\','/').endsWith('/scripts/migrate.js')) {
  if (!process.env.DATABASE_URL) throw new Error('Falta DATABASE_URL');
  const pool = new pg.Pool({ connectionString: process.env.DATABASE_URL });
  try { await migrate(pool); console.log('Migracion aplicada'); } finally { await pool.end(); }
}
