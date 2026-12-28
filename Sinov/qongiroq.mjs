import { createServer } from 'node:http';
import { execFileSync, spawn } from 'node:child_process';
import { chromium } from 'playwright-core';
import { WebSocketServer } from 'ws';

const { UDID, ISH = '/tmp/sinov' } = process.env;
const S = 'http://localhost:4100';
const tinch = (ms) => new Promise((r) => setTimeout(r, ms));
const matn = {
  chaqirilmoqda: 'Chaqirilmoqda…', telefon: 'Telefon uyg‘otilmoqda…', jiringlamoqda: 'Jiringlamoqda…', ulanmoqda: 'Ulanmoqda…', gaplashilmoqda: 'Gaplashilmoqda',
  tugadi: 'Qo‘ng‘iroq tugadi', javobsiz: 'Javob bermadi', rad: 'Rad etdi', band: 'Band', uzildi: 'Aloqa uzildi', tugagan: 'Tugagan', ulanmadi: 'Ulanib bo‘lmadi',
  ulanmadiIzoh: 'Qayta qo‘ng‘iroq qiling.', tiklanmoqda: 'Aloqa tiklanmoqda…', xato: 'Xato', mikJim: 'Mikrofoningiz jim', uzoqJim: 'Narigi tomon jim', mikrofon: 'Mikrofon yopiq',
  tugatish: 'Tugatish', qayta: 'Qayta qo‘ng‘iroq qilish', yopish: 'Yopish', karnay: 'Karnay', ovozsiz: 'Ovozsiz', suhbatga: 'Suhbatga qaytish', sozlama: 'Sozlamalar', narigi: 'Suhbatdoshingiz go‘shakni qo‘ydi.',
  kameraYoq: 'Kamerani yoqish', kameraOchir: 'Kamerani o‘chirish', kameraAlmash: 'Kamerani almashtirish', kameraXato: 'Kamera ochilmadi', videoYoq: 'Videoni yoqish',
  uzoqVideo: 'Suhbatdoshingiz videoni yoqdi. Sizning kamerangiz o‘chiq.', videoHozirmas: 'Video hozir ochilmadi', videoRuxsat: 'Video mumkin emas', videoEski: 'Ovozli davom etadi', zoom: 'Yaqinlashtirish',
  telefondan: 'Telefonning o‘zidan gaplashish', xatYoz: 'Xat yozish', ovozXabar: 'Ovozli xabar',
};
let ilova = null; let chrome = null; let id = 0; let uygondi = 0; let sahifa = 0; let sorov = 0; let kelgan = []; let olchov = []; let videoli = false; let kamera = null; const natija = {};
const ber = (w, x) => { if (w && w.readyState === 1) w.send(JSON.stringify(x)); };

const PAGE = `<meta charset="utf-8"><title>narigi tomon</title><script>
let ws, pc, id, chaqiruvchi, kut = [], v, ek;
const y = (x) => ws.send(JSON.stringify(x));
async function yarat() {
  const m = await navigator.mediaDevices.getUserMedia({ audio: true, video: { width: 640, height: 480 } });
  v = m.getVideoTracks()[0];
  pc = new RTCPeerConnection(); pc.addTrack(m.getAudioTracks()[0], m);
  pc.onicecandidate = (e) => e.candidate && y({ tur: 'ice', id, ice: e.candidate.toJSON() });
  pc.ontrack = (e) => { if (e.track.kind === 'video') { ek = document.createElement('video'); ek.muted = true; ek.srcObject = new MediaStream([e.track]); ek.play(); return; } const a = new Audio(); a.srcObject = e.streams[0]; a.play(); };
}
window.boshla = async (c) => { chaqiruvchi = c; await yarat(); ws = new WebSocket('ws://localhost:4100/qongiroq/ws?chrome=1');
  ws.onmessage = async (e) => { const x = JSON.parse(e.data); id = x.id || id;
    if (x.tur === 'qabul' && chaqiruvchi) { if (x.video) { pc.addTransceiver(v, { direction: 'sendrecv' }); y({ tur: 'kamera', id, yoniq: true }); } await pc.setLocalDescription(await pc.createOffer()); y({ tur: 'sdp', id, sdp: pc.localDescription.toJSON() }); }
    if (x.tur === 'sdp') { await pc.setRemoteDescription(x.sdp); for (const c of kut) await pc.addIceCandidate(c); kut = [];
      if (x.sdp.type === 'offer') { const t = pc.getTransceivers().find((q) => q.receiver.track.kind === 'video'); if (t && !t.sender.track) { t.direction = 'sendrecv'; await t.sender.replaceTrack(v); y({ tur: 'kamera', id, yoniq: true }); } await pc.setLocalDescription(await pc.createAnswer()); y({ tur: 'sdp', id, sdp: pc.localDescription.toJSON() }); } }
    if (x.tur === 'ice') { if (pc.remoteDescription) await pc.addIceCandidate(x.ice); else kut.push(x.ice); }
  }; await new Promise((r) => { ws.onopen = r; }); };
window.olcha = async () => { const r = { ulanish: pc.connectionState, keldi: 0, ketdi: 0, kuch: 0, kadr: 0, eni: 0 };
  (await pc.getStats()).forEach((x) => { if (x.kind === 'video') { if (x.type === 'inbound-rtp') { r.kadr = x.framesDecoded; r.eni = x.frameWidth + 'x' + x.frameHeight; } return; } if (x.type === 'inbound-rtp') { r.keldi = x.packetsReceived; r.kuch = x.totalAudioEnergy; } if (x.type === 'outbound-rtp') r.ketdi = x.packetsSent; }); return r; };
window.oq = () => { if (!ek || !ek.videoWidth) return 0; const c = document.createElement('canvas'); c.width = 240; c.height = 320; const g = c.getContext('2d');
  g.drawImage(ek, 0, 0, 240, 320); const d = g.getImageData(0, 160, 240, 1).data; let n = 0; for (let i = 0; i < d.length; i += 4) if (d[i] > 190 && d[i + 1] > 190 && d[i + 2] > 190) n += 1; return n / 24; };
window.yop = () => { pc.close(); ws.close(); };
</script>`;

const KOPRIK = `<!doctype html><meta charset="utf-8"><meta name="viewport" content="width=device-width"><body style="background:#10231c;color:#eee;font:20px serif;padding:40px 24px"><h1>Ko'priklar</h1><script>
const y = (k, v) => fetch('/natija?k=' + k + '&v=' + encodeURIComponent(v), { method: 'POST' });
window.shajaraGalereyaNatija = (ok, s) => y('galereya', ok + ':' + s);
window.shajaraJiringNatija = (id, x) => y('jiringla', id + ':' + x);
addEventListener('load', () => { y('titra', String(navigator.vibrate && navigator.vibrate(10))); y('harf', getComputedStyle(document.documentElement).webkitTextSizeAdjust + ' ' + document.querySelector('h1').getBoundingClientRect().height);
  ShajaraOhang.jiringla(77); y('xat', String(ShajaraOhang.xat())); setTimeout(() => ShajaraGalereya.saqla('/rasm.png?yuklab=1'), 1500); });
</script>`;
const RASM = Buffer.from('iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==', 'base64');

const http = createServer((req, res) => {
  const u = new URL(req.url, S);
  if (u.pathname !== '/narigi') sorov += 1;
  const json = (k, x) => { res.writeHead(k, { 'content-type': 'application/json' }); res.end(JSON.stringify(x)); };
  if (u.pathname === '/narigi') { res.setHeader('content-type', 'text/html; charset=utf-8'); res.end(PAGE); return; }
  if (u.pathname === '/qongiroq/uygondi') { uygondi += 1; json(200, { ok: true, jiringla: { tur: 'jiringla', id, ...(videoli ? { video: true } : {}), kimdan: { id: 2, nom: 'Sherzod Sinovov' } } }); return; }
  if (u.pathname === '/qongiroq/nativ/2') { json(200, { ok: true, video: videoli, vm: true, nom: 'Sherzod Sinovov', harf: 'S', rasm: null, matn, iceServers: [] }); return; }
  if (u.pathname.startsWith('/qongiroq/nativ/')) { json(403, { ok: false }); return; }
  if (u.pathname === '/qongiroq/3') sahifa += 1;
  if (u.pathname === '/natija') natija[u.searchParams.get('k')] = u.searchParams.get('v');
  if (u.pathname === '/xatlar/2') natija.xatlar = 'ochildi';
  if (u.pathname === '/koprik') { res.setHeader('content-type', 'text/html; charset=utf-8'); res.end(KOPRIK); return; }
  if (u.pathname === '/rasm.png') { res.writeHead(200, { 'content-type': 'image/png', 'content-disposition': 'attachment; filename="rasm.png"' }); res.end(RASM); return; }
  if (req.method === 'POST') { json(200, { ok: true }); return; }
  res.setHeader('content-type', 'text/html; charset=utf-8');
  res.end('<!doctype html><meta charset="utf-8"><meta name="viewport" content="width=device-width"><body style="background:#f6f3ea;font:22px serif;padding:40px 24px"><h1>Sinov sahifasi</h1><p><a href="/qongiroq/2">Qo‘ng‘iroq qilish</a></p>');
});
const wss = new WebSocketServer({ server: http });
wss.on('connection', (w, req) => {
  const c = req.url.includes('chrome=1');
  if (c) chrome = w; else ilova = w;
  w.on('message', (d) => {
    const x = JSON.parse(d);
    if (x.tur === 'ping') { ber(w, { tur: 'pong' }); return; }
    if (!c) kelgan.push(x.tur);
    if (x.tur === 'tashxis') { if (x.ovoz) olchov.push(x.ovoz); console.log('ilova o‘lchovi', JSON.stringify(x)); return; }
    if (x.tur === 'chaqir') { id += 1; ber(w, { tur: 'chaqirildi', id, onlayn: true, telefon: false }); return; }
    if (x.tur === 'qabul') { const q = { tur: 'qabul', id, ...(videoli && x.video ? { video: true } : {}) }; ber(chrome, q); ber(ilova, q); return; }
    if (x.tur === 'videoga') { for (const q of [ilova, chrome]) ber(q, { tur: 'videoga', id, video: true }); return; }
    if (x.tur === 'kamera') { if (!c) kamera = x.yoniq; ber(c ? ilova : chrome, x); return; }
    if (x.tur === 'tugat') { ber(c ? ilova : chrome, { tur: 'tugadi', id, sabab: 'tugatildi' }); return; }
    if (['sdp', 'ice'].includes(x.tur)) ber(c ? ilova : chrome, x);
  });
});
await new Promise((r) => { http.listen(4100, r); });

const sim = (...a) => execFileSync('xcrun', ['simctl', ...a], { stdio: ['ignore', 'pipe', 'pipe'] }).toString();
const rasm = (n) => { try { sim('io', UDID, 'screenshot', `${ISH}/${n}.png`); } catch { /* */ } };
const och = (...a) => { try { sim('terminate', UDID, 'uz.abrorxatib.shajara'); } catch { /* */ } sim('launch', UDID, 'uz.abrorxatib.shajara', '-server', S, '-kirish', 'sinov', ...a); };
let xato = 0;
const tek = (nom, ok, x) => { if (!ok) xato += 1; console.log(`::${ok ? 'notice' : 'error'}::${ok ? 'OK' : 'XATO'} ${nom} ${JSON.stringify(x)}`); };
const kut = async (f, s) => { for (let i = 0; i < s * 4; i += 1) { if (await f()) return true; await tinch(250); } return false; };
const b = await chromium.launch({ channel: 'chrome', headless: true, args: ['--use-fake-device-for-media-stream', '--use-fake-ui-for-media-stream', '--autoplay-policy=no-user-gesture-required', '--disable-features=WebRtcHideLocalIpsWithMdns'] });
const p = await (await b.newContext()).newPage();
const narigi = async (n = 3) => { try { await p.goto(`${S}/narigi`, { timeout: 60_000 }); } catch (e) { if (n < 2) throw e; await narigi(n - 1); } };
const suhbat = async (nom, chaqiruvchi, boshla, video = false, tiklash = false) => {
  videoli = video; kamera = null; kelgan = []; olchov = []; ilova = null;
  await narigi();
  if (chaqiruvchi) id += 1;
  await p.evaluate((c) => window.boshla(c), chaqiruvchi);
  await boshla();
  await kut(() => kelgan.length > 0, 90);
  const ulandi = await kut(async () => (await p.evaluate(() => window.olcha())).ulanish === 'connected', 60);
  tek(`${nom}: ulandi`, ulandi, kelgan.join(' '));
  if (!ulandi) { rasm(`${nom}-ulanmadi`); return; }
  const boshi = Date.now();
  await tinch(2000);
  const a = await p.evaluate(() => window.olcha());
  await tinch(11000);
  const o = await p.evaluate(() => window.olcha());
  rasm(`${nom}-suhbat`);
  if (!tiklash) tek(`${nom}: ilovadan ovoz keladi`, o.keldi - a.keldi > 300, o);
  if (tiklash) { // ovoz qurilmasi 3-soniyada bilinmasdan to'xtatilgan
    const x = await p.evaluate(() => window.olcha()); await tinch(3000);
    const y = await p.evaluate(() => window.olcha()); const oz = olchov.at(-1) || {};
    tek(`${nom}: to'xtagan ovoz o'zi tiklanadi`, y.keldi - x.keldi > 100 && oz.yt === 1 && oz.tuzat === 2, { oldin: a, x, y, oz });
    ber(ilova, { tur: 'tugadi', id, sabab: 'tugatildi', narigi: true }); await tinch(3000);
    await p.evaluate(() => window.yop());
    return;
  }
  const i = olchov.at(-1) || {};
  console.log(`::notice::${nom}: mikrofon ${i.mik > 0 ? 'ISHLAYAPTI' : 'jim'} ${i.mik}`);
  tek(`${nom}: past ovoz ko'tariladi`, i.il?.[5] > 4 && i.il[6] < 60, i.il || null);
  tek(`${nom}: ilovaga ovoz boradi va eshitiladi`, i.kel > 200 && i.kelE > 0, i);
  if (video || nom === 'ketgan') { // ketgan suhbatda ilovaning o'zi 14 soniyadan keyin «Videoni yoqish»ni bosadi
    const bor = await kut(async () => (await p.evaluate(() => window.olcha())).kadr > 20 && (olchov.at(-1)?.vk || 0) > 20, 45);
    tek(`${nom}: video ikki tomonga`, bor && kamera === true, { ...(await p.evaluate(() => window.olcha())), kamera, ilova: olchov.at(-1) });
    rasm(`${nom}-video`);
    if (nom === 'ketgan') { // 40-soniyadan ilova kamerani 7 soniya davomida qayta-qayta almashtiradi (old ↔ orqa, o'chiq, yoniq)
      await tinch(Math.max(0, boshi + 52000 - Date.now()));
      const x = (await p.evaluate(() => window.olcha())).kadr; await tinch(3000);
      const y = (await p.evaluate(() => window.olcha())).kadr;
      tek(`${nom}: kamera qayta-qayta almashsa ham ilova yopilmaydi, video ketaveradi`, y - x > 8 && kamera === true, { x, y, kamera });
      rasm(`${nom}-almash`);
    }
    await tinch(1500);
    const x = await p.evaluate(() => window.olcha()); await tinch(2000);
    tek(`${nom}: videoda ovoz uzilmaydi`, (await p.evaluate(() => window.olcha())).keldi - x.keldi > 60, x);
  }
  ber(ilova, { tur: 'tugadi', id, sabab: 'tugatildi', narigi: true });
  await tinch(1200); rasm(`${nom}-tugadi`);
  await tinch(2500); rasm(`${nom}-keyin`);
  await p.evaluate(() => window.yop());
};
try {
  sim('privacy', UDID, 'grant', 'microphone', 'uz.abrorxatib.shajara');
  sim('privacy', UDID, 'grant', 'camera', 'uz.abrorxatib.shajara');
  och(); console.log('ilova ochildi', await kut(() => sorov > 0, 240), sorov); await tinch(4000);
  await suhbat('kelgan', true, async () => { och('-sinov-qongiroq', String(id)); });
  tek('kelgan: uyg‘ondim va olmoqda', uygondi > 0 && kelgan.includes('olmoqda'), { uygondi });
  await suhbat('ketgan', false, async () => {
    och('-ochish', `${S}/qongiroq/2`, '-sinov-video', '14', '-sinov-almash', '40');
    await kut(() => kelgan.includes('chaqir'), 40);
    await tinch(3000); rasm('ketgan-jiringlamoqda');
    ber(chrome, { tur: 'qabul', id }); ber(ilova, { tur: 'qabul', id });
  });
  await suhbat('kelgan video', true, async () => { och('-sinov-qongiroq', String(id)); }, true);
  await suhbat('tiklash', true, async () => { och('-sinov-qongiroq', String(id), '-sinov-jim', '3'); }, false, true);
  videoli = false; kelgan = []; och('-ochish', `${S}/qongiroq/2`);
  if (await kut(() => kelgan.includes('chaqir'), 60)) { await tinch(1500); ber(ilova, { tur: 'tugadi', id, sabab: 'javobsiz' }); await tinch(4000); rasm('javobsiz-tanlov'); }
  sim('privacy', UDID, 'grant', 'photos-add', 'uz.abrorxatib.shajara');
  och('-ochish', `${S}/koprik`); await tinch(700); rasm('birinchi-ekran');
  await kut(() => natija.galereya && natija.jiringla && natija.titra, 40); rasm('koprik');
  tek('ko\'priklar javob beradi', natija.galereya === 'true:' && natija.jiringla === '77:yoq' && natija.titra === 'true', natija);
  const oddiy = Number(String(natija.harf || '').split(' ')[1]); natija.harf = '';
  och('-ochish', `${S}/koprik`, '-UIPreferredContentSizeCategoryName', 'UICTContentSizeCategoryAccessibilityM');
  await kut(() => natija.harf, 40); await tinch(1500); rasm('katta-yozuv');
  tek('telefonning katta yozuvi sahifaga o\'tadi', Number(String(natija.harf).split(' ')[1]) > oddiy * 1.2, { oddiy, katta: natija.harf });
  videoli = true; kelgan = []; id += 1;
  await narigi(); await p.evaluate(() => window.boshla(true));
  let chiq = ''; let kod = null; const oq = [];
  const x = spawn('xcodebuild', ['test-without-building', '-project', 'Shajara.xcodeproj', '-scheme', 'Shajara', '-destination', `id=${UDID}`, '-derivedDataPath', 'build', '-only-testing:ShajaraSinov/ZoomSinov'],
    { env: { ...process.env, TEST_RUNNER_ZOOM: String(id), TEST_RUNNER_ISH: ISH } });
  for (const o of [x.stdout, x.stderr]) o.on('data', (d) => { chiq += d; });
  x.on('close', (k) => { kod = k; });
  await kut(async () => { const n = Math.round(10 * await p.evaluate(() => window.oq())) / 10; if (n && n !== oq.at(-1)) oq.push(n); return kod !== null; }, 420);
  if (kod === null) x.kill();
  if (kod !== 0) console.log(chiq.split('\n').filter((l) => /error:|failed|Test Case/.test(l)).slice(0, 20).join('\n').slice(0, 3000));
  tek('yaqinlashtirish: tugma va ikki barmoq', kod === 0, { kod });
  tek('yaqinlashtirish: narigi tomonda tasvir kattalashadi va joyiga qaytadi', [1, 2, 3].every((n) => oq.some((y) => Math.abs(y - n) < 0.25)), oq.slice(0, 60));
  await p.evaluate(() => window.yop());
  och('-ochish', `${S}/qongiroq/3`);
  tek('server rad etsa — sahifaning o‘zi ochiladi', await kut(() => sahifa > 0, 30), { sahifa });
} catch (e) { tek('sinov to‘xtadi', false, String(e.stack).slice(0, 600)); }
await b.close();
process.exit(xato ? 1 : 0);
