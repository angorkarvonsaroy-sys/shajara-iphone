import { createServer } from 'node:http';
import { execFileSync, spawn } from 'node:child_process';
import { readFileSync } from 'node:fs';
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
let ilova = null; let chrome = null; let id = 0; let uygondi = 0; let sahifa = 0; let sorov = 0; let kelgan = []; let olchov = []; let videoli = false; let kamera = null; let erta = false; let davom = false; let ertaSoni = 0; let javob = 0; let ulandiMs = null; let qotish = 0; let sekin = 0; const natija = {};
const ber = (w, x) => { if (w && w.readyState === 1) w.send(JSON.stringify(x)); };

const PAGE = `<meta charset="utf-8"><title>narigi tomon</title><script>
let ws, pc, id, chaqiruvchi, kut = [], v, ek, m, j, old = false, javobBerildi = false;
const y = (x) => ws.send(JSON.stringify(x));
async function yarat() {
  m = m || await navigator.mediaDevices.getUserMedia({ audio: true, video: { width: 640, height: 480 } });
  v = m.getVideoTracks()[0];
  const p = pc = new RTCPeerConnection(); j = pc.addTrack(m.getAudioTracks()[0], m);
  pc.onicecandidate = (e) => e.candidate && p === pc && y({ tur: 'ice', id, ice: e.candidate.toJSON() });
  pc.ontrack = (e) => { if (e.track.kind === 'video') { ek = document.createElement('video'); ek.muted = true; ek.srcObject = new MediaStream([e.track]); ek.play(); return; } const a = new Audio(); a.srcObject = e.streams[0]; a.play(); };
}
const taklif = async () => { await pc.setLocalDescription(await pc.createOffer()); y({ tur: 'sdp', id, sdp: pc.localDescription.toJSON() }); };
window.boshla = async (c) => { chaqiruvchi = c; await yarat(); ws = new WebSocket('ws://localhost:4100/qongiroq/ws?chrome=1');
  ws.onmessage = async (e) => { const x = JSON.parse(e.data); id = x.id || id;
    if (x.tur === 'oldindan') { old = true; await j.replaceTrack(null); if (chaqiruvchi) await taklif(); return; }
    if (x.tur === 'qabul') { javobBerildi = true; if (old && x.oldindan) { await j.replaceTrack(m.getAudioTracks()[0]); return; } if (old) { old = false; pc.close(); kut = []; await yarat(); } }
    if (x.tur === 'qabul' && chaqiruvchi) { if (x.video) { pc.addTransceiver(v, { direction: 'sendrecv' }); y({ tur: 'kamera', id, yoniq: true }); } await taklif(); }
    if (x.tur === 'sdp') { await pc.setRemoteDescription(x.sdp); for (const c of kut) await pc.addIceCandidate(c); kut = [];
      if (x.sdp.type === 'offer') { const t = pc.getTransceivers().find((q) => q.receiver.track.kind === 'video'); if (t && !t.sender.track) { t.direction = 'sendrecv'; await t.sender.replaceTrack(v); y({ tur: 'kamera', id, yoniq: true }); } await pc.setLocalDescription(await pc.createAnswer()); y({ tur: 'sdp', id, sdp: pc.localDescription.toJSON() }); } }
    if (x.tur === 'ice') { if (pc.remoteDescription) await pc.addIceCandidate(x.ice); else kut.push(x.ice); }
  }; await new Promise((r) => { ws.onopen = r; }); };
window.olcha = async () => { const r = { ulanish: pc.connectionState, javobBerildi, keldi: 0, ketdi: 0, kuch: 0, kadr: 0, eni: 0 };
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
const XAT = `<!doctype html><meta charset="utf-8"><meta name="viewport" content="width=device-width"><style>html,body{margin:0;background:#f6f3ea;font:20px serif}#o{position:fixed;left:0;right:0;top:0;display:flex;flex-direction:column}#r{flex:1;overflow:auto;padding:16px}textarea{font-size:20px;height:56px;border:1px solid;box-sizing:border-box}</style>
<div id="o"><div id="r"><p>Yop</p>${'<p>Assalomu alaykum</p>'.repeat(20)}</div><textarea placeholder="Xat yozing"></textarea></div><script>
const o = document.getElementById('o'), k = document.querySelector('textarea'), vv = visualViewport, u = new URLSearchParams(location.search).get('u'); let n = 0;
const qoy = () => { o.style.height = vv.height + 'px'; o.style.top = vv.offsetTop + 'px'; if (pageYOffset) scrollTo(0, 0); };
vv.addEventListener('resize', qoy); vv.addEventListener('scroll', qoy); qoy();
const yoz = (nom) => { const t = performance.now(), q = []; let kadr = 0, eng = 0, old = t; const f = (h) => { kadr += 1; eng = Math.max(eng, h - old); old = h; const x = [innerHeight, Math.round(vv.height), Math.round(k.getBoundingClientRect().bottom), Math.round(vv.offsetTop)]; if (!q.length || String(q.at(-1).slice(1)) !== String(x)) q.push([Math.round(h - t), ...x]);
  if (h - t < 1300) requestAnimationFrame(f); else fetch('/natija?k=' + u + nom + n + '&v=' + encodeURIComponent(JSON.stringify({ kadr, engUzunKadr: Math.round(eng), q })), { method: 'POST' }); }; requestAnimationFrame(f); };
k.addEventListener('focus', () => { n += 1; yoz('ochildi'); }); k.addEventListener('blur', () => yoz('yopildi')); document.querySelector('p').addEventListener('click', () => k.blur());
</script>`;
const TEZ = (n, eski) => `<!doctype html><meta charset="utf-8"><meta name="viewport" content="width=device-width"><body style="background:#f6f3ea"><h1>${n}</h1><script>
${eski ? "for (const x of ['qobiq=ios', 'qobiqg=1', 'qobiqa=1']) document.cookie = x + '; path=/; max-age=31536000; samesite=lax';" : ''}
addEventListener('load', () => setTimeout(() => { if (${n} < 10) location.href = '/tez?n=${n + 1}${eski ? '&eski=1' : ''}'; else fetch('/natija?k=tez&v=1', { method: 'POST' }); }, 500));</script>`;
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
  if (u.pathname === '/xat') { res.setHeader('content-type', 'text/html; charset=utf-8'); res.end(XAT); return; }
  if (u.pathname === '/tez') { res.setHeader('content-type', 'text/html; charset=utf-8'); res.end(TEZ(Number(u.searchParams.get('n')), u.searchParams.has('eski'))); return; }
  if (u.pathname === '/qotish') qotish += 1;
  if (u.pathname === '/sekin') { res.setHeader('content-type', 'text/html; charset=utf-8'); res.write(`<!doctype html><meta charset="utf-8"><meta name="viewport" content="width=device-width"><body style="background:#f6f3ea"><h1>Boshi keldi</h1><p>${'Matn '.repeat(400)}</p>`); sekin = 1; setTimeout(() => { sekin = 2; res.end('<p>Oxiri</p>'); }, 7000); return; }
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
    if (x.tur === 'oldindan') { if (erta) { ertaSoni += 1; ber(c ? ilova : chrome, { tur: 'oldindan', id }); } return; }
    if (x.tur === 'ulandi' && !c) { ulandiMs = Date.now() - javob; return; }
    if (x.tur === 'chaqir') { id += 1; ber(w, { tur: 'chaqirildi', id, onlayn: true, telefon: false }); return; }
    if (x.tur === 'qabul') { javob = Date.now(); const q = { tur: 'qabul', id, ...(erta && davom && x.old ? { oldindan: true } : {}), ...(videoli && x.video ? { video: true } : {}) }; ber(chrome, q); ber(ilova, q); return; }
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
const jurnal = () => { try { return readFileSync('/tmp/ilova.log', 'utf8'); } catch { return ''; } };
const soni = (s) => jurnal().split(s).length - 1;
const suhbat = async (nom, chaqiruvchi, boshla, video = false, tiklash = false) => {
  videoli = video; ertaSoni = 0; ulandiMs = null; kamera = null; kelgan = []; olchov = []; ilova = null;
  await narigi();
  if (chaqiruvchi) id += 1;
  await p.evaluate((c) => window.boshla(c), chaqiruvchi);
  await boshla();
  await kut(() => kelgan.length > 0, 90);
  const ulandi = await kut(async () => (await p.evaluate(() => window.olcha())).ulanish === 'connected', 60);
  tek(`${nom}: ulandi`, ulandi, kelgan.join(' '));
  if (!ulandi) { rasm(`${nom}-ulanmadi`); return; }
  if (erta && chaqiruvchi) { // telefon hali jiringlayapti: ulangan, lekin hech qanday ovoz yo'q
    await tinch(1200); const j = await p.evaluate(() => window.olcha());
    tek(`${nom}: jiringlayotganda ulandi, ilovadan ovoz yo'q`, ertaSoni === 1 && !kelgan.includes('qabul') && !j.javobBerildi && j.keldi === 0 && !kelgan.includes('ulandi'), { ...j, kelgan: kelgan.join(' ') });
  }
  if (chaqiruvchi) await kut(() => kelgan.includes('qabul'), 60);
  await kut(() => ulandiMs !== null, 20);
  console.log(`::notice::${nom}: javobdan ulanguncha ${ulandiMs} ms (${erta ? davom ? 'oldindan' : 'oldindan, keyin yangidan' : 'avvalgidek'})`);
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
  erta = true; davom = false; videoli = false; kelgan = []; ilova = null; ertaSoni = 0; ulandiMs = null;
  await narigi(); id += 1; await p.evaluate(() => window.boshla(true)); och('-sinov-qongiroq', String(id));
  await kut(() => kelgan.includes('qabul'), 90); await kut(() => ulandiMs !== null, 30); await tinch(3000);
  const yq = await p.evaluate(() => window.olcha()); tek('oldindan tashlansa yangidan ulanadi va ovoz keladi', ertaSoni === 1 && ulandiMs !== null && yq.keldi > 60, { ulandiMs, ...yq });
  ber(ilova, { tur: 'tugadi', id, sabab: 'tugatildi' }); await tinch(1500); await p.evaluate(() => window.yop());
  davom = true; kelgan = []; ilova = null; await narigi(); id += 1; await p.evaluate(() => window.boshla(true)); och('-sinov-qongiroq', String(id), '-sinov-javobsiz');
  const jb = await kut(async () => (await p.evaluate(() => window.olcha())).ulanish === 'connected', 90); await tinch(3000);
  const jx = await p.evaluate(() => window.olcha()); ber(ilova, { tur: 'tugadi', id, sabab: 'javobsiz' }); await tinch(1500);
  tek('javobsiz qo\'ng\'iroqda ovoz ketmaydi, ulanish yopiladi', jb && jx.keldi === 0 && !kelgan.includes('qabul') && soni('tayyorlangan ulanish yopildi') === 1, { jx, kelgan: kelgan.join(' ') });
  await p.evaluate(() => window.yop());
  await suhbat('kelgan', true, async () => { och('-sinov-qongiroq', String(id)); });
  tek('kelgan: uyg‘ondim va olmoqda', uygondi > 0 && kelgan.includes('olmoqda'), { uygondi });
  kelgan = []; ilova = null; await narigi(); await p.evaluate(() => window.boshla(false)); och('-ochish', `${S}/qongiroq/2`, '-sinov-ochiq-ovoz');
  await kut(() => kelgan.includes('chaqir'), 90); await tinch(500); ber(chrome, { tur: 'oldindan', id }); ber(ilova, { tur: 'oldindan', id });
  const yb = await kut(async () => (await p.evaluate(() => window.olcha())).ulanish === 'connected', 30); await tinch(3000);
  const yj = await p.evaluate(() => window.olcha()); ber(ilova, { tur: 'tugadi', id, sabab: 'rad' }); await tinch(1500);
  tek('ketgan, rad etildi: mikrofon yo\'li yopiq, faqat jimlik', yb && yj.keldi > 60 && yj.kuch < 1e-6 && !kelgan.includes('ulandi'), { ...yj, kelgan: kelgan.join(' ') });
  await p.evaluate(() => window.yop());
  await suhbat('ketgan', false, async () => {
    och('-ochish', `${S}/qongiroq/2`, '-sinov-video', '14', '-sinov-almash', '40');
    await kut(() => kelgan.includes('chaqir'), 40);
    ertaSoni += 1; ber(chrome, { tur: 'oldindan', id }); ber(ilova, { tur: 'oldindan', id });
    const bor = await kut(async () => (await p.evaluate(() => window.olcha())).ulanish === 'connected', 30);
    await tinch(3000); rasm('ketgan-jiringlamoqda'); const jr = await p.evaluate(() => window.olcha());
    tek('ketgan: jiringlayotganda ulandi, ilovadan ovoz ketmaydi, «ulandi» deyilmaydi', bor && jr.keldi === 0 && !kelgan.includes('ulandi'), { ...jr, kelgan: kelgan.join(' ') });
    javob = Date.now(); ber(chrome, { tur: 'qabul', id, oldindan: true }); ber(ilova, { tur: 'qabul', id, oldindan: true });
  });
  erta = false;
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
  const s0 = soni('birinchi ekran ketdi'); och('-ochish', `${S}/sekin`); await kut(() => sekin === 1, 40); await tinch(4500);
  tek('birinchi ekran sahifa oxirini kutmaydi', sekin === 1 && soni('birinchi ekran ketdi') === s0 + 1, { sekin, oxirgi: jurnal().split('\n').filter((l) => l.includes('birinchi ekran ketdi')).slice(-1).join('').slice(-60) });
  await kut(() => sekin === 2, 10);
  const tez = {};
  for (const e of ['', '&eski=1']) { natija.tez = ''; const a = [soni("cookie o'zgardi"), soni('cookie tekshirildi')]; och('-ochish', `${S}/tez?n=1${e}`); await kut(() => natija.tez, 60); await tinch(2000);
    tez[e ? 'eski' : 'yangi'] = { ozgardi: soni("cookie o'zgardi") - a[0], tekshirildi: soni('cookie tekshirildi') - a[1] }; }
  tek('sahifa almashganda ortiqcha tekshiruv yo\'q', tez.yangi.ozgardi < 12 && tez.yangi.tekshirildi <= 12 && tez.eski.tekshirildi > tez.yangi.tekshirildi, tez);
  och('-ochish', `${S}/qotish`, '-sinov-yiqil'); await kut(() => qotish > 0, 40); await tinch(3000);
  sim('launch', UDID, 'com.apple.Preferences'); await tinch(6000); const orqada = qotish; const t1 = Date.now();
  sim('launch', UDID, 'uz.abrorxatib.shajara'); const qaytdi = await kut(() => qotish > orqada, 20);
  tek('orqada to\'xtagan sahifa qaytishda ochiladi', orqada === 1 && qaytdi && soni("orqada to'xtatildi") === 1, { orqada, ms: Date.now() - t1 }); await tinch(1500); rasm('qaytish');
  const sinov = async (nom, env) => {
    let chiq = ''; let kod = null;
    const x = spawn('xcodebuild', ['test-without-building', '-project', 'Shajara.xcodeproj', '-scheme', 'Shajara', '-destination', `id=${UDID}`, '-derivedDataPath', 'build', `-only-testing:ShajaraSinov/${nom}`], { env: { ...process.env, ...env, TEST_RUNNER_ISH: ISH } });
    for (const o of [x.stdout, x.stderr]) o.on('data', (d) => { chiq += d; }); x.on('close', (k) => { kod = k; });
    await kut(() => kod !== null, 300); if (kod === null) x.kill();
    if (kod !== 0) console.log(chiq.split('\n').filter((l) => /error:|failed|Test Case/.test(l)).slice(0, 20).join('\n').slice(0, 3000));
    return kod;
  };
  for (const u of ['yangi', 'eski', 'yangi2', 'eski2']) {
    const kod = await sinov('KlaviaturaSinov', { TEST_RUNNER_KLAV: u });
    tek(`klaviatura ${u}: ochilishda chiqmaydi, yozish joyi ustida turadi, joyiga qaytadi`, kod === 0, { kod });
    for (const k of Object.keys(natija).filter((n) => n.startsWith(`${u}ochildi`))) console.log(`::notice::klaviatura ${k} ${natija[k].slice(0, 300)}`);
    console.log(`::notice::klaviatura ${u} ochilish: ${jurnal().split('\n').filter((l) => /tezlik: (klaviatura tayyor|birinchi ekran)/.test(l)).slice(-2).map((l) => l.split('tezlik: ')[1]).join(' · ')}`);
  }
  console.log(jurnal().split('\n').filter((l) => /klaviatura tayyorlandi/.test(l)).slice(-3).join('\n'));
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
