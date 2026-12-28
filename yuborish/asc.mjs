import { sign } from 'node:crypto';

export const ASC = 'https://api.appstoreconnect.apple.com';
const b64 = (x) => Buffer.from(typeof x === 'string' ? x : JSON.stringify(x)).toString('base64url');

export function ascToken({ kid, iss, pem }, now = Date.now()) {
  const hozir = Math.floor(now / 1000);
  const tana = `${b64({ alg: 'ES256', kid, typ: 'JWT' })}.${b64({ iss, iat: hozir - 30, exp: hozir + 900, aud: 'appstoreconnect-v1' })}`;
  return `${tana}.${sign('sha256', Buffer.from(tana), { key: pem, dsaEncoding: 'ieee-p1363' }).toString('base64url')}`;
}

export class AscXato extends Error {
  constructor(status, xatolar, yol) {
    super(`${yol}: ${status} ${xatolar.map((x) => [x.code, x.detail || x.title].filter(Boolean).join(' — ')).join('; ')}`.slice(0, 900));
    this.status = status;
    this.xatolar = xatolar;
  }
}

export function ascMijoz(kalit, { olish = fetch, kut = (ms) => new Promise((h) => { setTimeout(h, ms); }) } = {}) {
  const sora = async (usul, yol, tana, urinish = 0) => {
    const r = await olish(yol.startsWith('http') ? yol : ASC + yol, {
      method: usul, signal: AbortSignal.timeout(60_000),
      headers: { authorization: `Bearer ${ascToken(kalit)}`, ...(tana ? { 'content-type': 'application/json' } : {}) },
      ...(tana ? { body: JSON.stringify(tana) } : {}),
    });
    const matn = await r.text();
    let j = null;
    try { j = matn ? JSON.parse(matn) : null; } catch { j = null; }
    if (r.ok) return j;
    if ((r.status === 429 || r.status >= 500 || (r.status === 401 && usul === 'GET')) && urinish < 4) {
      await kut(5000 * 2 ** urinish);
      return sora(usul, yol, tana, urinish + 1);
    }
    throw new AscXato(r.status, (j && j.errors) || [{ detail: matn.slice(0, 200) }], `${usul} ${yol.split('?')[0]}`);
  };
  return {
    ol: (yol) => sora('GET', yol),
    qoy: (tur, attributes, relationships) => sora('POST', `/v1/${tur}`, { data: { type: tur, ...(attributes ? { attributes } : {}), ...(relationships ? { relationships: boglar(relationships) } : {}) } }),
    ozgartir: (tur, id, attributes, relationships) => sora('PATCH', `/v1/${tur}/${id}`, { data: { type: tur, id, ...(attributes ? { attributes } : {}), ...(relationships ? { relationships: boglar(relationships) } : {}) } }),
    bogla: (yol, tur, idlar) => sora('POST', yol, { data: idlar.map((id) => ({ type: tur, id })) }),
  };
}

const boglar = (r) => Object.fromEntries(Object.entries(r).map(([nom, [type, id]]) => [nom, { data: Array.isArray(id) ? id.map((x) => ({ type, id: x })) : { type, id } }]));

export async function bolaklar(amallar, bayt, olish = fetch) {
  for (const op of amallar) {
    const r = await olish(op.url, {
      method: op.method, body: bayt.subarray(op.offset, op.offset + op.length), signal: AbortSignal.timeout(300_000),
      headers: Object.fromEntries((op.requestHeaders || []).map((h) => [h.name, h.value])),
    });
    if (!r.ok) throw new Error(`bo'lak yuklanmadi: ${r.status}`);
  }
}

export async function ipaYukla(asc, { appId, versiya, build, nom, bayt, olish = fetch }) {
  const yuk = await asc.qoy('buildUploads', { cfBundleShortVersionString: versiya, cfBundleVersion: String(build), platform: 'IOS' }, { app: ['apps', appId] });
  const f = await asc.qoy('buildUploadFiles', { assetType: 'ASSET', fileName: nom, fileSize: bayt.length, uti: 'com.apple.ipa' }, { buildUpload: ['buildUploads', yuk.data.id] });
  await bolaklar(f.data.attributes.uploadOperations, bayt, olish);
  await asc.ozgartir('buildUploadFiles', f.data.id, { uploaded: true });
  return yuk.data.id;
}
