import { createDecipheriv, createCipheriv, randomBytes } from 'node:crypto';
import { reencrypt } from './reencrypt-demo';

const enc = (plain: string, key: Buffer) => {
  const iv = randomBytes(12);
  const c = createCipheriv('aes-256-gcm', key, iv);
  const e = Buffer.concat([c.update(plain, 'utf8'), c.final()]);
  return `v1:${iv.toString('base64')}:${c.getAuthTag().toString('base64')}:${e.toString('base64')}`;
};
const dec = (blob: string, key: Buffer) => {
  const [, iv, tag, data] = blob.split(':');
  const d = createDecipheriv('aes-256-gcm', key, Buffer.from(iv, 'base64'));
  d.setAuthTag(Buffer.from(tag, 'base64'));
  return Buffer.concat([d.update(Buffer.from(data, 'base64')), d.final()]).toString('utf8');
};

describe('demo re-encryption', () => {
  const dev = Buffer.alloc(32);
  const server = randomBytes(32);
  it('moves a value from the development key to the server key', () => {
    const out = reencrypt(enc('ABCDE1234F', dev), dev, server)!;
    expect(out).toMatch(/^v1:/);
    expect(dec(out, server)).toBe('ABCDE1234F');
    expect(() => dec(out, dev)).toThrow();
  });
  it('leaves values it cannot decrypt alone, so running it again changes nothing', () => {
    const once = reencrypt(enc('JBSWY3DPEHPK3PXP', dev), dev, server)!;
    expect(reencrypt(once, dev, server)).toBeNull();
    expect(reencrypt(enc('x', randomBytes(32)), dev, server)).toBeNull();
  });
  it('ignores text that only looks like ciphertext', () => {
    expect(reencrypt('v1: not really', dev, server)).toBeNull();
    expect(reencrypt('plain text', dev, server)).toBeNull();
  });
});
