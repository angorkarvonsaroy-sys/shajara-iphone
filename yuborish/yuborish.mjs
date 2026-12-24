import { createHash, createPrivateKey } from 'node:crypto';
import { appendFileSync } from 'node:fs';
import { fileURLToPath } from 'node:url';
import { ascMijoz, ipaYukla } from './asc.mjs';
import { avtoYubor } from './avto.mjs';
import { OZGARADI, sahifaToldir } from './sahifa.mjs';

const PAKET = 'uz.abrorxatib.shajara';
const SAYT = 'https://abrorxatib.uz';
const KUTISH = 40; // × 30 soniya
const IMZO_KUTISH = 36; // × 10 soniya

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
  if (!['Sahifa', 'Nusxa', 'Avto'].includes(env.AMAL)) return { ok: true, matn: "Kalit ishlayapti, ilova sahifasi topildi. Hech narsa o'zgarmadi" };

  const saytdan = async (yol, o = {}) => {
    const t = await olish(`${env.ACTIONS_ID_TOKEN_REQUEST_URL}&audience=${encodeURIComponent(SAYT)}`, { headers: { authorization: `bearer ${env.ACTIONS_ID_TOKEN_REQUEST_TOKEN}` } });
    if (!t.ok) throw new Error(`GitHub tokeni olinmadi: ${t.status}`);
    const { value } = await t.json();
    return olish(`${SAYT}${yol}`, { ...o, headers: { ...o.headers, authorization: `Bearer ${value}` }, redirect: 'error' });
  };

  if (env.AMAL === 'Sahifa') {
    const r = await saytdan('/ilova/dokon-sahifa');
    if (!r.ok) return { ok: false, matn: `Sayt matnlarni bermadi: ${r.status}` };
    const d = await r.json();
    try { return await sahifaToldir(asc, ilova.id, d, { olish, kut }); } catch (e) {
      const x = d.tekshiruvchi || {};
      return { ok: false, matn: yashir(e.message, [x.parol, x.telefon, x.pochta, x.login]) };
    }
  }
  const yukla = () => nusxaYukla(asc, ilova.id, saytdan, { olish, kut });
  if (env.AMAL === 'Avto') return avtoYubor(asc, ilova.id, saytdan, yukla, { olish, kut, yashir });
  const n = await yukla();
  if (!n.b) return n;
  const { versiya, build, b } = n;

  const v = (await asc.ol(`/v1/apps/${ilova.id}/appStoreVersions?filter[platform]=IOS&limit=20`)).data.find((x) => OZGARADI.has(x.attributes.appVersionState || x.attributes.appStoreState) && x.attributes.versionString === versiya);
  if (!v) return { ok: true, matn: `${versiya} (${build}) App Store Connect'ga yetdi, lekin tahrirlasa bo'ladigan ${versiya} sahifasi topilmadi — sahifaga qo'yilmadi` };
  await asc.ozgartir('appStoreVersions', v.id, { releaseType: 'MANUAL' }, { build: ['builds', b.id] });
  return { ok: true, matn: `${versiya} (${build}) App Store Connect'ga yetdi va sahifaga qo'yildi. Tasdiqdan keyin o'zi chiqib ketmaydi. Tekshiruvga topshirilmadi` };
}

async function nusxaYukla(asc, appId, saytdan, { olish, kut }) {
  const izoh = await profilBer(asc, saytdan);
  let r = await saytdan('/ilova/dokon-nusxa');
  for (let i = 0; r.status === 202 && i < IMZO_KUTISH; i += 1) { await kut(10_000); r = await saytdan('/ilova/dokon-nusxa'); }
  if (!r.ok || r.status === 202) return { ok: false, matn: `${{ 202: 'Server nusxani hali imzolayapti', 404: 'Imzolangan App Store nusxasi hali tayyor emas', 500: 'Server nusxani imzolay olmadi' }[r.status] || `Sayt nusxani bermadi: ${r.status}`}${izoh ? `. ${izoh}` : ''}` };
  const bayt = Buffer.from(await r.arrayBuffer());
  const versiya = r.headers.get('x-versiya'); const build = r.headers.get('x-build');
  if (!versiya || !build || createHash('sha256').update(bayt).digest('hex') !== r.headers.get('x-sha256')) return { ok: false, matn: 'Nusxa butun kelmadi' };

  const topildi = async () => (await asc.ol(`/v1/builds?filter[app]=${appId}&filter[version]=${build}&filter[preReleaseVersion.version]=${versiya}&limit=5`)).data[0];
  let b = await topildi();
  if (!b) {
    const id = await ipaYukla(asc, { appId, versiya, build, nom: 'Shajara.ipa', bayt, olish });
    for (let i = 0; i < KUTISH; i += 1) {
      const s = (await asc.ol(`/v1/buildUploads/${id}`)).data.attributes.state || {};
      if (s.state === 'COMPLETE') break;
      if (s.state === 'FAILED') return { ok: false, matn: `Apple qabul qilmadi: ${(s.errors || []).map((x) => x.description || x.code).join('; ') || 'sababini yozmadi'}` };
      await kut(30_000);
    }
  }
  for (let i = 0; i < KUTISH; i += 1) {
    b = await topildi();
    if (b && b.attributes.processingState !== 'PROCESSING') break;
    await kut(30_000);
  }
  if (!b || b.attributes.processingState === 'PROCESSING') return { ok: true, hali: true, matn: `${versiya} (${build}) yuklandi, Apple hali tekshiryapti. Birozdan keyin «Nusxa»ni yana bir marta boshlang — qayta yuklanmaydi, faqat sahifaga qo'yiladi` };
  if (b.attributes.processingState !== 'VALID') return { ok: false, matn: `Apple nusxani yaroqsiz dedi: ${b.attributes.processingState}` };

  return { versiya, build, b };
}

async function profilBer(asc, saytdan) {
  let j;
  try { j = await asc.ol('/v1/profiles?filter[profileType]=IOS_APP_STORE&filter[profileState]=ACTIVE&include=bundleId&limit=200'); } catch (e) { return `Ruxsat fayli Apple'dan olinmadi: ${e.status || ''} ${e.xatolar?.[0]?.code || e.message}`; }
  const bizniki = new Set((j.included || []).filter((x) => x.type === 'bundleIds' && x.attributes.identifier === PAKET).map((x) => x.id));
  const p = j.data.filter((x) => bizniki.has(x.relationships?.bundleId?.data?.id)).sort((a, b) => String(b.attributes.expirationDate).localeCompare(String(a.attributes.expirationDate)))[0];
  if (!p) return "Apple'da App Store ruxsat fayli topilmadi";
  const r = await saytdan('/ilova/dokon-profil', { method: 'POST', headers: { 'content-type': 'application/json' }, body: JSON.stringify({ profil: p.attributes.profileContent }) });
  return r.ok ? '' : `Server ruxsat faylini olmadi: ${r.status}`;
}

if (process.argv[1] === fileURLToPath(import.meta.url)) {
  const { env } = process;
  const n = await yuborish(env).catch((e) => ({ ok: false, matn: e.message }));
  const [ha, yoq] = { Sahifa: ['SAHIFA TAYYOR', "SAHIFA TO'LMADI"], Nusxa: ['YUBORILDI', 'YUBORILMADI'], Avto: ['TOPSHIRILDI', 'TOPSHIRILMADI'] }[env.AMAL] || ['TEKSHIRUV YAXSHI', "TEKSHIRUV O'TMADI"];
  const sarlavha = n.ok ? ha : yoq;
  const matn = yashir(n.matn, [env.APPLE_KEY_ID, env.APPLE_ISSUER_ID]).replace(/[\r\n]+/g, ' ');
  console.log(`::${n.ok ? 'notice' : 'warning'} title=${sarlavha}::${matn}`);
  if (env.GITHUB_STEP_SUMMARY) appendFileSync(env.GITHUB_STEP_SUMMARY, `## ${sarlavha}\n\n${matn}\n`);
}
