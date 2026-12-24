import { createHash } from 'node:crypto';
import { bolaklar } from './asc.mjs';

export const OZGARADI = new Set(['PREPARE_FOR_SUBMISSION', 'DEVELOPER_REJECTED', 'REJECTED', 'METADATA_REJECTED', 'INVALID_BINARY']);
const YAROQSIZ = new Set(['AWAITING_UPLOAD', 'FAILED', 'ARCHIVED', 'REJECTED']);

export function guruhTop(ref, eni, boyi) {
  const mos = new Set(ref.imageSpecs.filter((s) => s.dimensions.minWidth <= eni && eni <= s.dimensions.maxWidth && s.dimensions.minHeight <= boyi && boyi <= s.dimensions.maxHeight
    && s.compatiblePlacementTypes.includes('APP_SCREENSHOT')).map((s) => s.specId));
  const g = (ref.placementTypes.find((x) => x.placementTypeId === 'APP_SCREENSHOT')?.specMappings || []).filter((m) => m.specs.some((x) => mos.has(x))).map((m) => m.placementGroupId);
  const iphone = new Set(ref.placementProfileGroups.filter((x) => x.platform === 'IPHONE_APP_STORE').map((x) => x.placementProfileGroupId));
  const n = g.filter((x) => iphone.has(x));
  return n.find((x) => x.includes('DYNAMIC_ISLAND')) || n[0] || null;
}

export async function sahifaToldir(asc, appId, d, { olish, kut }) {
  const qildi = [];
  const v = (await asc.ol(`/v1/apps/${appId}/appStoreVersions?filter[platform]=IOS&limit=20`)).data.find((x) => OZGARADI.has(x.attributes.appVersionState || x.attributes.appStoreState));
  if (!v) return { ok: false, matn: "Tahrirlasa bo'ladigan versiya topilmadi (sahifa tekshiruvda bo'lishi mumkin)" };

  await asc.ozgartir('appStoreVersions', v.id, { versionString: d.versiya, copyright: d.copyright, releaseType: d.chiqarish || 'MANUAL' });
  qildi.push(`versiya ${d.versiya}`);

  const til = new Map((await asc.ol(`/v1/appStoreVersions/${v.id}/appStoreVersionLocalizations?limit=50`)).data.map((x) => [x.attributes.locale, x.id]));
  for (const m of d.matnlar) {
    const q = { description: m.tavsif, keywords: m.kalit, promotionalText: m.qisqa, supportUrl: d.supportUrl, ...(d.yangi?.[m.til] ? { whatsNew: d.yangi[m.til] } : {}) };
    if (til.has(m.til)) await asc.ozgartir('appStoreVersionLocalizations', til.get(m.til), q);
    else til.set(m.til, (await asc.qoy('appStoreVersionLocalizations', { locale: m.til, ...q }, { appStoreVersion: ['appStoreVersions', v.id] })).data.id);
  }
  const info = (await asc.ol(`/v1/apps/${appId}/appInfos?limit=10`)).data.find((x) => OZGARADI.has(x.attributes.state || x.attributes.appStoreState));
  if (info) {
    const nomlar = new Map((await asc.ol(`/v1/appInfos/${info.id}/appInfoLocalizations?limit=50`)).data.map((x) => [x.attributes.locale, x.id]));
    for (const m of d.matnlar) {
      const q = { name: m.nom, subtitle: m.tagline, privacyPolicyUrl: d.privacyUrl };
      if (nomlar.has(m.til)) await asc.ozgartir('appInfoLocalizations', nomlar.get(m.til), q);
      else await asc.qoy('appInfoLocalizations', { locale: m.til, ...q }, { appInfo: ['appInfos', info.id] });
    }
    await asc.ozgartir('appInfos', info.id, null, { primaryCategory: ['appCategories', d.toifa], secondaryCategory: ['appCategories', d.toifa2] });
  }
  qildi.push(`matnlar: ${d.matnlar.map((m) => m.til).join(', ')}`);

  const ref = (await asc.ol('/v1/appAssetLibraryRefData?fields[appAssetLibraryRefData]=imageSpecs,placementTypes,placementProfileGroups')).data[0].attributes;
  const kutubxona = (await asc.ol(`/v1/apps/${appId}/assetLibrary`)).data.id;
  const borlar = new Map((await asc.ol(`/v1/appAssetLibraries/${kutubxona}/images?filter[category]=APP_SCREENSHOTS_AND_PREVIEWS&limit=200`)).data
    .filter((x) => !YAROQSIZ.has(x.attributes.state)).map((x) => [x.attributes.referenceName, x.id]));
  const guruhlar = new Map();
  for (const r of d.rasmlar) {
    const g = guruhTop(ref, r.eni, r.boyi);
    if (!g) throw new Error(`Apple ${r.eni}×${r.boyi} o'lchamni ro'yxatida ko'rsatmadi`);
    const bayt = Buffer.from(r.b64, 'base64');
    const belgi = `shajara ${r.nom} ${createHash('sha256').update(bayt).digest('hex').slice(0, 10)}`;
    let id = borlar.get(belgi);
    if (!id) {
      const y = (await asc.qoy('appAssetLibraryImages', { fileName: r.nom, fileSize: bayt.length, category: 'APP_SCREENSHOTS_AND_PREVIEWS', referenceName: belgi }, { assetLibrary: ['appAssetLibraries', kutubxona] })).data;
      await bolaklar(y.attributes.uploadOperations, bayt, olish);
      await asc.ozgartir('appAssetLibraryImages', y.id, { uploaded: true });
      id = y.id;
    }
    guruhlar.set(g, [...(guruhlar.get(g) || []), id]);
  }
  for (const id of new Set([...guruhlar.values()].flat())) {
    for (let i = 0; ; i += 1) {
      const a = (await asc.ol(`/v1/appAssetLibraryImages/${id}`)).data.attributes;
      if (a.state === 'FAILED') throw new Error(`Apple rasmni qabul qilmadi: ${(a.stateDetails || []).map((x) => x.description || x.code).join('; ') || a.fileName}`);
      if (!['AWAITING_UPLOAD', 'UPLOAD_COMPLETE'].includes(a.state)) break;
      if (i >= 60) throw new Error("Apple rasmlarni hali qayta ishlayapti — birozdan keyin shu ishni yana boshlang, borlari qayta yuklanmaydi");
      await kut(5000);
    }
  }
  for (const m of d.matnlar) for (const [g, idlar] of guruhlar) {
    const joy = til.get(m.til);
    const hozir = await asc.ol(`/v1/appStoreVersionLocalizations/${joy}/placements?filter[placementType]=APP_SCREENSHOT&filter[placementGroup]=${g}&sort=placementGroupPosition&include=image&limit=50`);
    const joyda = new Map(hozir.data.map((x) => [x.relationships?.image?.data?.id, x.id]));
    const tartib = [];
    for (const id of idlar) {
      tartib.push(joyda.get(id) || (await asc.qoy('appAssetLibraryPlacements', { placementType: 'APP_SCREENSHOT', placementGroup: g },
        { image: ['appAssetLibraryImages', id], appStoreVersionLocalization: ['appStoreVersionLocalizations', joy] })).data.id);
    }
    const qolgani = hozir.data.map((x) => x.id).filter((x) => !tartib.includes(x));
    await asc.qoy('appAssetLibraryPlacementOrderingRequests', { placementGroup: g },
      { orderedPlacements: ['appAssetLibraryPlacements', [...tartib, ...qolgani]], appStoreVersionLocalization: ['appStoreVersionLocalizations', joy] });
  }
  qildi.push(`rasmlar: ${[...guruhlar.values()].map((x) => x.length).join(' + ')}`);

  const t = d.tekshiruvchi;
  const izoh = { notes: d.izoh, ...(t ? {
    contactFirstName: t.ism, contactLastName: t.familiya, contactPhone: t.telefon, contactEmail: t.pochta,
    demoAccountRequired: true, demoAccountName: t.login, demoAccountPassword: t.parol,
  } : {}) };
  const bor = (await asc.ol(`/v1/appStoreVersions/${v.id}/appStoreReviewDetail`).catch(() => null))?.data;
  try {
    if (bor) await asc.ozgartir('appStoreReviewDetails', bor.id, izoh);
    else await asc.qoy('appStoreReviewDetails', izoh, { appStoreVersion: ['appStoreVersions', v.id] });
    qildi.push(t ? "tekshiruvchiga izoh va kirish" : "tekshiruvchiga izoh (kirish ma'lumoti hali yo'q)");
  } catch (e) {
    if (t) throw e;
    qildi.push(`tekshiruvchiga izoh KEYIN (aloqa ma'lumoti hali yo'q; Apple: ${String(e.message).slice(0, 200)})`);
  }
  return { ok: true, matn: `Joylandi — ${qildi.join('; ')}. Tekshiruvga topshirilmadi` };
}
