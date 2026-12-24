import { OZGARADI, sahifaToldir } from './sahifa.mjs';

const CHIQQAN = new Set(['READY_FOR_DISTRIBUTION', 'READY_FOR_SALE']);
const RAD = new Set(['REJECTED', 'METADATA_REJECTED', 'INVALID_BINARY']);
const holati = (v) => v.attributes.appVersionState || v.attributes.appStoreState;
export const kattami = (a, b) => {
  const [x, y] = [a, b].map((v) => String(v).split('.').map(Number));
  for (let i = 0; i < Math.max(x.length, y.length); i += 1) if ((x[i] || 0) !== (y[i] || 0)) return (x[i] || 0) > (y[i] || 0);
  return false;
};

export async function avtoYubor(asc, appId, saytdan, yukla, { olish, kut, yashir }) {
  const versiyalar = async () => (await asc.ol(`/v1/apps/${appId}/appStoreVersions?filter[platform]=IOS&limit=50`)).data;
  const bor = await versiyalar();
  const chiqqan = bor.filter((v) => CHIQQAN.has(holati(v))).map((v) => v.attributes.versionString);
  if (!chiqqan.length) return { ok: false, matn: "Birinchi versiya App Store'da hali chiqmagan, avtomatik yo'l kutadi" };

  let r = await saytdan('/ilova/dokon-reliz');
  for (let i = 0; r.status === 202 && i < 60; i += 1) { await kut(10_000); r = await saytdan('/ilova/dokon-reliz'); }
  if (!r.ok || r.status === 202) return { ok: false, matn: r.status === 202 ? 'Server yangi nusxani hali imzolamadi' : `Server ruxsat bermadi: ${(await r.json().catch(() => ({}))).sabab || r.status}` };
  const reliz = await r.json();
  if (!chiqqan.every((v) => kattami(reliz.versiya, v))) return { ok: false, matn: `${reliz.versiya} yangi versiya emas, hech narsa yuborilmadi` };

  const tugat = async (n) => {
    await saytdan('/ilova/dokon-natija', { method: 'POST', headers: { 'content-type': 'application/json' }, body: JSON.stringify({ ok: n.ok, versiya: reliz.versiya, sabab: n.ok ? '' : yashir(n.matn) }) }).catch(() => null);
    return n;
  };
  const band = bor.find((v) => !CHIQQAN.has(holati(v)) && !OZGARADI.has(holati(v)) && holati(v) !== 'REPLACED_WITH_NEW_VERSION');
  if (band) return tugat({ ok: false, matn: `Oldingi ${band.attributes.versionString} versiyaning Apple'dagi ishi tugamagan (${holati(band)})` });
  const rad = bor.find((v) => RAD.has(holati(v)));
  if (rad) return tugat({ ok: false, matn: `Oldingi ${rad.attributes.versionString} versiyani Apple rad etgan, avval sababi ko'rib chiqiladi` });

  let d = {};
  try {
    const n = await yukla();
    if (!n.b) return await tugat({ ok: false, matn: n.hali ? `${reliz.versiya} yuklandi, lekin Apple uni hali qayta ishlayapti` : n.matn });
    if (n.versiya !== reliz.versiya || String(n.build) !== String(reliz.build)) return await tugat({ ok: false, matn: `Nusxa almashib qolgan: ${n.versiya} (${n.build})` });

    if (!bor.some((v) => OZGARADI.has(holati(v)))) await asc.qoy('appStoreVersions', { platform: 'IOS', versionString: reliz.versiya, releaseType: 'AFTER_APPROVAL' }, { app: ['apps', appId] });
    const s = await saytdan('/ilova/dokon-sahifa');
    if (!s.ok) return await tugat({ ok: false, matn: `Sayt matnlarni bermadi: ${s.status}` });
    d = await s.json();
    const toldi = await sahifaToldir(asc, appId, { ...d, yangi: reliz.yangi, chiqarish: 'AFTER_APPROVAL' }, { olish, kut });
    if (!toldi.ok) return await tugat(toldi);
    const v = (await versiyalar()).find((x) => OZGARADI.has(holati(x)) && x.attributes.versionString === reliz.versiya);
    if (!v) return await tugat({ ok: false, matn: `${reliz.versiya} sahifasi topilmadi` });
    await asc.ozgartir('appStoreVersions', v.id, null, { build: ['builds', n.b.id] });

    const qoralama = (await asc.ol(`/v1/reviewSubmissions?filter[app]=${appId}&filter[platform]=IOS&filter[state]=READY_FOR_REVIEW&limit=5`)).data[0]
      || (await asc.qoy('reviewSubmissions', { platform: 'IOS' }, { app: ['apps', appId] })).data;
    const ichida = (await asc.ol(`/v1/reviewSubmissions/${qoralama.id}/items?include=appStoreVersion&limit=50`)).data.map((x) => x.relationships?.appStoreVersion?.data?.id);
    if (ichida.some((x) => x !== v.id)) return await tugat({ ok: false, matn: "Topshirish qoralamasida boshqa narsa ham bor, topshirilmadi" });
    if (!ichida.length) await asc.qoy('reviewSubmissionItems', null, { reviewSubmission: ['reviewSubmissions', qoralama.id], appStoreVersion: ['appStoreVersions', v.id] });
    await asc.ozgartir('reviewSubmissions', qoralama.id, { submitted: true });
    return await tugat({ ok: true, matn: `${n.versiya} (${n.build}) Apple tekshiruviga topshirildi. Tasdiqlansa, App Store'da o'zi chiqadi` });
  } catch (e) {
    const x = d.tekshiruvchi || {};
    return tugat({ ok: false, matn: yashir(e.message, [x.parol, x.telefon, x.pochta, x.login]) });
  }
}
