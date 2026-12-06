/**
 * Re-encrypt the demo database's encrypted fields with this server's FIELD_ENCRYPTION_KEY.
 *
 * The shipped demo database (database/collabiz-database.sql) was encrypted with the public development key (all zeros).
 * A server set up with its own key cannot read those values: demo administrators could not finish signing in (their
 * authenticator secrets failed to decrypt) and demo PAN, bank, message and GO EB5 fields could not be shown.
 *
 *   node dist/db/reencrypt-demo.js          # run by infra/pilot/setup.sh --demo right after loading the demo data
 *
 * Only values that decrypt with the development key are changed, so running it again changes nothing, and values written
 * with the server's own key are never touched. Audit tables are left alone so their hash chain stays intact.
 * (Development: node -r @swc-node/register src/db/reencrypt-demo.ts)
 */
import { createCipheriv, createDecipheriv, randomBytes } from 'node:crypto';
import { config } from '../config';
import { createPool } from './client';

const DEV_KEY = Buffer.alloc(32); // the development default in config.ts ('0' x 64)
const SHAPE = /^v1:[A-Za-z0-9+/=]+:[A-Za-z0-9+/=]+:[A-Za-z0-9+/=]*$/;

export function reencrypt(blob: string, from: Buffer, to: Buffer): string | null {
  if (!SHAPE.test(blob)) return null;
  const [, iv, tag, data] = blob.split(':');
  let plain: Buffer;
  try {
    const d = createDecipheriv('aes-256-gcm', from, Buffer.from(iv, 'base64'));
    d.setAuthTag(Buffer.from(tag, 'base64'));
    plain = Buffer.concat([d.update(Buffer.from(data, 'base64')), d.final()]);
  } catch { return null; } // not encrypted with `from` (for example already re-encrypted)
  const niv = randomBytes(12);
  const c = createCipheriv('aes-256-gcm', to, niv);
  const enc = Buffer.concat([c.update(plain), c.final()]);
  return `v1:${niv.toString('base64')}:${c.getAuthTag().toString('base64')}:${enc.toString('base64')}`;
}

const q = (id: string) => `"${id.replace(/"/g, '""')}"`;

export async function reencryptDemo(log: (m: string) => void = console.info) {
  const to = Buffer.from(config().FIELD_ENCRYPTION_KEY, 'hex');
  if (to.equals(DEV_KEY)) { log('This server uses the development key: nothing to re-encrypt.'); return 0; }
  const pool = createPool();
  const client = await pool.connect();
  let changed = 0;
  try {
    await client.query('begin');
    const { rows: cols } = await client.query<{ t: string; c: string }>(
      `select c.table_name as t, c.column_name as c from information_schema.columns c
         join information_schema.tables t on t.table_schema = c.table_schema and t.table_name = c.table_name
        where c.table_schema = 'public' and t.table_type = 'BASE TABLE' and c.data_type in ('text', 'character varying')
          and c.table_name not like 'audit%' order by 1, 2`);
    for (const { t, c } of cols) {
      const { rows } = await client.query<{ v: string }>(`select distinct ${q(c)} as v from ${q(t)} where ${q(c)} like 'v1:%:%:%'`);
      let n = 0;
      for (const { v } of rows) {
        const nv = reencrypt(v, DEV_KEY, to);
        if (!nv) continue;
        const r = await client.query(`update ${q(t)} set ${q(c)} = $1 where ${q(c)} = $2`, [nv, v]);
        n += r.rowCount ?? 0;
      }
      if (n) log(`  ${t}.${c}: ${n}`);
      changed += n;
    }
    await client.query('commit');
  } catch (e) {
    await client.query('rollback');
    throw e;
  } finally {
    client.release();
    await pool.end();
  }
  log(changed ? `Re-encrypted ${changed} demo values with this server's key.` : 'Nothing to re-encrypt.');
  return changed;
}

if (require.main === module) {
  reencryptDemo().catch((e) => { console.error(`Re-encryption stopped, nothing was changed: ${e.message}`); process.exit(1); });
}
