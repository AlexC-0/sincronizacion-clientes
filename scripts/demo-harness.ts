import { createServer } from 'node:http';
import { readFile, appendFile } from 'node:fs/promises';
import { timingSafeEqual, createHash } from 'node:crypto';
import pg from 'pg';
import { makeServer } from '../src/server.js';
type Fixture = { accountId: string; behavior: 'afterCommit' | 'beforeArrival'; };
if (!process.env.API_TOKEN || !process.env.DATABASE_URL) throw new Error('Falta configuración privada');
const pool = new pg.Pool({ connectionString: process.env.DATABASE_URL });
const upstream = makeServer(pool,process.env.API_TOKEN);
upstream.listen(3010,'127.0.0.1');
const seen = new Set<string>();
const expected = createHash('sha256').update('Bearer '+process.env.API_TOKEN).digest();
async function audit(value: Record<string,unknown>) {
    await appendFile('.local/harness-audit.ndjson',JSON.stringify({fecha:new Date().toISOString(),...value})+'\n');
}
const proxy = createServer(async (req,res) => {
    try {
        const chunks: Buffer[]=[]; let bytes=0;
        for await(const part of req) {
            bytes+=part.length; if(bytes>8192) { res.writeHead(413);res.end();return; }
            chunks.push(Buffer.from(part));
        }
        const body=Buffer.concat(chunks);
        const authenticated=timingSafeEqual(expected,createHash('sha256').update(req.headers.authorization??'').digest());
        const uuid=req.url?.match(/^\/v1\/operaciones\/([a-f0-9-]{36})$/)?.[1];
        let fixture: Fixture | undefined;
        if(authenticated && req.method==='PUT' && uuid) {
            let config: Fixture[]=[];
            try { config=JSON.parse(await readFile('.local/harness.json','utf8')) as Fixture[]; } catch { }
            try { const account=JSON.parse(body.toString()).accountId; fixture=config.find(f=>f.accountId===account); } catch { }
        }
        if(fixture && uuid && !seen.has(uuid)) {
            seen.add(uuid);
            if(fixture.behavior==='beforeArrival') {
                const count=await pool.query('SELECT count(*)::int AS n FROM operaciones WHERE operacion_id=$1',[uuid]);
                await audit({uuid,method:'PUT',action:'corte_antes_de_llegar',requestSha256:createHash('sha256').update(body).digest('hex'),recibos:count.rows[0].n});
                res.destroy(); return;
            }
        } else { fixture=undefined; }
        const response=await fetch('http://127.0.0.1:3010'+req.url,{method:req.method,
            headers:{Authorization:req.headers.authorization??'', 'Content-Type':req.headers['content-type']??'application/json'},
            body:req.method==='PUT'?body:undefined});
        const data=await response.text();
        if(authenticated && uuid) await audit({uuid,method:req.method,status:response.status,action:'respuesta_origen',requestSha256:req.method==='PUT'?createHash('sha256').update(body).digest('hex'):undefined});
        if(fixture?.behavior==='afterCommit' && uuid) {
            const count=await pool.query('SELECT recibo FROM operaciones WHERE operacion_id=$1',[uuid]);
            if(count.rowCount!==1) throw new Error('No se confirmó persistencia antes del corte');
            await audit({uuid,method:'PUT',action:'corte_despues_commit',requestSha256:createHash('sha256').update(body).digest('hex'),recibo:count.rows[0].recibo});
            res.destroy(); return;
        }
        res.writeHead(response.status,{'Content-Type':'application/json; charset=utf-8','Cache-Control':'no-store'});
        res.end(data);
    } catch { if(!res.headersSent)res.writeHead(502);res.end('{"codigo":"TRANSPORTE_INCIERTO"}'); }
});
proxy.listen(3008,'127.0.0.1',()=>console.log('Arnés local iniciado; configuración de fixtures solo desde .local/harness.json'));
for(const signal of ['SIGINT','SIGTERM'] as const)process.on(signal,()=>{proxy.close();upstream.close(()=>{void pool.end()});});
