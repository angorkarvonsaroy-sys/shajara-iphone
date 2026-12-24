import { createHash, createPrivateKey } from 'node:crypto';
import { appendFileSync } from 'node:fs';
import { fileURLToPath } from 'node:url';
import { ascMijoz, ipaYukla } from './asc.mjs';
import { sahifaToldir } from './sahifa.mjs';

const PAKET = 'uz.abrorxatib.shajara';
const SAYT = 'https://abrorxatib.uz';
const KUTISH = 40;

export function kalitOqi(matn) {
  const ich = String(matn || '').replace(/-----[^-]+-----/g, '').replace(/\\n|\s/g, '');
  if (!/^[A-Za-z0-9+/=]{100,}$/.test(ich)) return null;
  const k = `-----${'BEGIN'} PRIVATE KEY-----\n${ich.replace(/(.{64})/g, '$1\n').trim()}\n-----END PRIVATE KEY-----\n`;
  try { return createPrivateKey(k).asymmetricKeyDetails?.namedCurve === 'prime256v1' ? k : null; } catch { return null; }
}

export const yashir = (s, sirlar = []) => sirlar.filter(Boolean).reduce((m, x) => m.split(x).join('***'), String(s))
  .replace(/\b[A-Z0-9]{10}\b/g, '***').replace(/[A-Za-z0-9+/_-]{41,}/g, '***').slice(0, 900);

export async function yuborish(env, { olish = fetch, kut = (ms) => new Promise((h) => { setTimeout(h, ms); }) } = {}) {
  const kid = String(env.APPLE_KEY_ID || '').trim(); const iss = String(env.APPLE_ISSUER_ID || '').trim();
  const yoq = [['APPLE_KEY', env.APPLE_KEY], ['APPLE_KEY_ID', kid], ['APPLE_ISSUER_ID', iss]].filter(([, x]) => !x).map(([n]) => n);
  if (yoq.length) return { ok: false, matn: `Sir qo'yilmagan: ${yoq.join(', ')}` };
  const pem = kalitOqi(env.APPLE_KEY);
  if (!pem) return { ok: false, matn: "APPLE_KEY to'liq ko'chirilmagan: faylning hamma qatori kerak" };
  const asc = ascMijoz({ kid, iss, pem }, { olish, kut });
  const ilova = (await asc.ol(`/v1/apps?filter[bundleId]=${PAKET}&limit=50`)).data.find((x) => x.attributes.bundleId === PAKET);
  if (!ilova) return { ok: false, matn: "Kalit ishlayapti, lekin App Store Connect'da ilova sahifasi hali ochilmagan" };
  if (!['Sahifa', 'Nusxa'].includes(env.AMAL)) return { ok: true, matn: "Kalit ishlayapti, ilova sahifasi topildi. Hech narsa o'zgarmadi" };

  const t = await olish(`${env.ACTIONS_ID_TOKEN_REQUEST_URL}&audience=${encodeURIComponent(SAYT)}`, { headers: { authorization: `bearer ${env.ACTIONS_ID_TOKEN_REQUEST_TOKEN}` } });
  if (!t.ok) return { ok: false, matn: `GitHub tokeni olinmadi: ${t.status}` };
  const { value } = await t.json();
  const saytdan = (yol) => olish(`${SAYT}${yol}`, { headers: { authorization: `Bearer ${value}` }, redirect: 'error' });

  if (env.AMAL === 'Sahifa') {
    const r = await saytdan('/ilova/dokon-sahifa');
    if (!r.ok) return { ok: false, matn: `Sayt matnlarni bermadi: ${r.status}` };
    const d = await r.json();
    try { return await sahifaToldir(asc, ilova.id, d, { olish, kut }); } catch (e) {
      const x = d.tekshiruvchi || {};
      return { ok: false, matn: yashir(e.message, [x.parol, x.telefon, x.pochta, x.login]) };
    }
  }
  const r = await saytdan('/ilova/dokon-nusxa');
  if (!r.ok) return { ok: false, matn: r.status === 404 ? "Imzolangan App Store nusxasi hali tayyor emas" : `Sayt nusxani bermadi: ${r.status}` };
  const bayt = Buffer.from(await r.arrayBuffer());
  const versiya = r.headers.get('x-versiya'); const build = r.headers.get('x-build');
  if (!versiya || !build || createHash('sha256').update(bayt).digest('hex') !== r.headers.get('x-sha256')) return { ok: false, matn: 'Nusxa butun kelmadi' };

  const id = await ipaYukla(asc, { appId: ilova.id, versiya, build, nom: 'Shajara.ipa', bayt, olish });
  for (let i = 0; i < KUTISH; i += 1) {
    const s = (await asc.ol(`/v1/buildUploads/${id}`)).data.attributes.state || {};
    if (s.state === 'COMPLETE') return { ok: true, matn: `${versiya} (${build}) App Store Connect'ga yetdi` };
    if (s.state === 'FAILED') return { ok: false, matn: `Apple qabul qilmadi: ${(s.errors || []).map((x) => x.description || x.code).join('; ') || 'sababini yozmadi'}` };
    await kut(30_000);
  }
  return { ok: true, matn: `${versiya} (${build}) yuklandi, Apple hali tekshiryapti` };
}

if (process.argv[1] === fileURLToPath(import.meta.url)) {
  const { env } = process;
  const n = await yuborish(env).catch((e) => ({ ok: false, matn: e.message }));
  const [ha, yoq] = { Sahifa: ['SAHIFA TAYYOR', "SAHIFA TO'LMADI"], Nusxa: ['YUBORILDI', 'YUBORILMADI'] }[env.AMAL] || ['TEKSHIRUV YAXSHI', "TEKSHIRUV O'TMADI"];
  const sarlavha = n.ok ? ha : yoq;
  const matn = yashir(n.matn, [env.APPLE_KEY_ID, env.APPLE_ISSUER_ID]).replace(/[\r\n]+/g, ' ');
  console.log(`::${n.ok ? 'notice' : 'warning'} title=${sarlavha}::${matn}`);
  if (env.GITHUB_STEP_SUMMARY) appendFileSync(env.GITHUB_STEP_SUMMARY, `## ${sarlavha}\n\n${matn}\n`);
}
