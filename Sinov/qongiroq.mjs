// Ovozli suhbat sinovi: kichik soxta server + haqiqiy Chrome (soxta mikrofon) + simulyatordagi ilova.
import { createServer } from 'node:http';
import { execFile, execFileSync } from 'node:child_process';
import { chromium } from 'playwright-core';
import { WebSocketServer } from 'ws';
import { readFileSync } from 'node:fs';

const { UDID, ISH = '/tmp/sinov' } = process.env;
const S = 'http://localhost:4100';
const tinch = (ms) => new Promise((r) => setTimeout(r, ms));
const matn = {
  chaqirilmoqda: 'Chaqirilmoqda…', telefon: 'Telefon uyg‘otilmoqda…', jiringlamoqda: 'Jiringlamoqda…', ulanmoqda: 'Ulanmoqda…', gaplashilmoqda: 'Gaplashilmoqda',
  tugadi: 'Qo‘ng‘iroq tugadi', javobsiz: 'Javob bermadi', rad: 'Rad etdi', band: 'Band', uzildi: 'Aloqa uzildi', tugagan: 'Tugagan', ulanmadi: 'Ulanib bo‘lmadi',
  ulanmadiIzoh: 'Qayta qo‘ng‘iroq qiling.', tiklanmoqda: 'Aloqa tiklanmoqda…', xato: 'Xato', mikJim: 'Mikrofoningiz jim', uzoqJim: 'Narigi tomon jim', mikrofon: 'Mikrofon yopiq',
  tugatish: 'Tugatish', qayta: 'Qayta qo‘ng‘iroq qilish', yopish: 'Yopish', karnay: 'Karnay', ovozsiz: 'Ovozsiz', suhbatga: 'Suhbatga qaytish', sozlama: 'Sozlamalar', narigi: 'Suhbatdoshingiz go‘shakni qo‘ydi.',
  kameraYoq: 'Kamerani yoqish', kameraOchir: 'Kamerani o‘chirish', kameraAlmash: 'Kamerani almashtirish', kameraXato: 'Kamera ochilmadi', videoYoq: 'Videoni yoqish',
  uzoqVideo: 'Suhbatdoshingiz videoni yoqdi. Sizning kamerangiz o‘chiq.', videoHozirmas: 'Video hozir ochilmadi', videoRuxsat: 'Video mumkin emas', videoEski: 'Ovozli davom etadi',
};
let ilova = null; let chrome = null; let id = 0; let uygondi = 0; let sahifa = 0; let sorov = 0; let kelgan = []; let olchov = []; let videoli = false; let kamera = null;
const ber = (w, x) => { if (w && w.readyState === 1) w.send(JSON.stringify(x)); };

const PAGE = `<meta charset="utf-8"><title>narigi tomon</title><script>
let ws, pc, id, chaqiruvchi, kut = [], v;
const y = (x) => ws.send(JSON.stringify(x));
async function yarat() {
  const m = await navigator.mediaDevices.getUserMedia({ audio: true, video: { width: 640, height: 480 } });
  v = m.getVideoTracks()[0];
  pc = new RTCPeerConnection(); pc.addTrack(m.getAudioTracks()[0], m);
  pc.onicecandidate = (e) => e.candidate && y({ tur: 'ice', id, ice: e.candidate.toJSON() });
  pc.ontrack = (e) => { if (e.track.kind === 'video') return; const a = new Audio(); a.srcObject = e.streams[0]; a.play(); };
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
window.yop = () => { pc.close(); ws.close(); };
</script>`;

const OVOZ = `<!doctype html><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>ovoz</title><style>body{margin:0;font:17px -apple-system;background:#f6f3ea;height:100vh;overflow:hidden}#t{position:fixed;right:16px;bottom:16px;width:42px;height:42px;border-radius:50%;border:0;background:#2f5d4b;color:#fff;touch-action:none;-webkit-user-select:none;-webkit-touch-callout:none}</style><p>ovoz sinovi</p><button id="t" aria-label="mikrofon">M</button><script>
const log=(...a)=>fetch('/log',{method:'POST',body:a.map(x=>typeof x==='string'?x:JSON.stringify(x)).join(' ')});
const T=(ms)=>new Promise(r=>setTimeout(r,ms));
let ozi=null;
const chal=(src,tur)=>new Promise(async(hal)=>{const a=document.createElement('audio');a.preload='none';document.body.appendChild(a);let u=src;if(tur==='blob'){u=URL.createObjectURL(await (await fetch(src)).blob());}
 const h={};const t0=performance.now();const b=(n)=>{if(!(n in h))h[n]=Math.round(performance.now()-t0);};
 for(const n of ['loadstart','loadedmetadata','canplay','canplaythrough','playing','waiting','stalled','suspend','error'])a.addEventListener(n,()=>b(n));
 a.src=u;a.play().then(()=>b('play'),(e)=>{h.rad=e.name;});
 let otgan=0;while(performance.now()-t0<20000){if(a.currentTime>0.05){b('ovoz');break;}if(a.error)break;await T(15);}
 await T(900);otgan=+a.currentTime.toFixed(2);h.t=otgan;h.uz=isFinite(a.duration)?+a.duration.toFixed(1):String(a.duration);if(a.error)h.xato=a.error.code+' '+a.error.message;a.pause();a.removeAttribute('src');a.load();a.remove();hal(h);});
const yoz=async(ms)=>{const s=await navigator.mediaDevices.getUserMedia({audio:{echoCancellation:false,noiseSuppression:true,autoGainControl:false}});const m=new MediaRecorder(s,{mimeType:'audio/mp4;codecs=mp4a.40.2'});const k=[];m.ondataavailable=e=>e.data.size&&k.push(e.data);m.start(1000);await T(ms);await new Promise(r=>{m.onstop=r;m.stop();});s.getTracks().forEach(q=>q.stop());const b=new Blob(k,{type:'audio/mp4'});await fetch('/ozi',{method:'POST',body:b});ozi='/f/ozi.mp4';return b.size;};
const qator=async(nom)=>{for(const f of ['a.mp4','a.webm','b.mp4'].concat(ozi?['ozi.mp4']:[]))for(const k of ['tarmoq','sekin','blob']){const r=await chal('/f/'+f+(k==='sekin'?'?sekin=1':'?q='+Math.random()),k);await log('NATIJA',nom,f,k,r);}};
let ishda=0;
const tekshir=async()=>{if(ishda)return;const j=await (await fetch('/navbat')).json().catch(()=>({}));if(!j.nom)return;ishda=1;try{if(j.yoz){const n=await yoz(3000);await log('yozildi',n);}await qator(j.nom);}catch(e){await log('XATO',e.name,e.message);}await fetch('/tugadi',{method:'POST'});ishda=0;};
setInterval(tekshir,500);
const t=document.getElementById('t');let q=null;
t.addEventListener('touchstart',e=>e.preventDefault(),{passive:false});
t.addEventListener('pointerdown',e=>{try{t.setPointerCapture(e.pointerId);}catch(x){}q={x:e.clientX,y:e.clientY,b:performance.now(),n:0,m:[]};});
t.addEventListener('pointermove',e=>{if(!q)return;q.n++;const d=Math.round(q.y-e.clientY);q.d=d;for(const c of [22,60])if(d>=c&&!q['o'+c])q['o'+c]=Math.round(performance.now()-q.b);});
for(const k of ['pointerup','pointercancel'])t.addEventListener(k,()=>{if(q)log('BARMOQ',k,'ms',String(Math.round(performance.now()-q.b)),{harakat:q.n,tepaga:q.d||0,px22:q.o22,px60:q.o60});q=null;});
log('sahifa ochildi',document.visibilityState);
</script>`;
let navbat = null; let bajarildi = 0; let ozi = null;
const FAYL = (n) => (n === 'ozi.mp4' ? ozi : readFileSync('/tmp/qs/' + n));
const http = createServer((req, res) => {
  const u = new URL(req.url, S);
  if (u.pathname !== '/narigi') sorov += 1;
  const json = (k, x) => { res.writeHead(k, { 'content-type': 'application/json' }); res.end(JSON.stringify(x)); };
  if (u.pathname === '/narigi') { res.setHeader('content-type', 'text/html; charset=utf-8'); res.end(PAGE); return; }
  if (u.pathname === '/qongiroq/uygondi') { uygondi += 1; json(200, { ok: true, jiringla: { tur: 'jiringla', id, ...(videoli ? { video: true } : {}), kimdan: { id: 2, nom: 'Sherzod Sinovov' } } }); return; }
  if (u.pathname === '/qongiroq/nativ/2') { json(200, { ok: true, video: videoli, vm: true, nom: 'Sherzod Sinovov', harf: 'S', rasm: null, matn, iceServers: [] }); return; }
  if (u.pathname.startsWith('/qongiroq/nativ/')) { json(403, { ok: false }); return; }
  if (u.pathname === '/qongiroq/3') sahifa += 1;
  if (u.pathname === '/navbat') { const n = navbat; navbat = null; json(200, n || {}); return; }
  if (u.pathname === '/tugadi') { bajarildi += 1; json(200, {}); return; }
  if (u.pathname === '/log' || u.pathname === '/ozi') { const k = []; req.on('data', (x) => k.push(x)); req.on('end', () => { const t = Buffer.concat(k); if (u.pathname === '/ozi') ozi = t; else console.log(`::notice::${t.toString().slice(0, 500)}`); json(200, {}); }); return; }
  if (u.pathname.startsWith('/f/')) {
    const f = FAYL(u.pathname.slice(3)); const tur = u.pathname.endsWith('webm') ? 'audio/webm' : 'audio/mp4'; const r = /^bytes=(\d+)-(\d*)$/.exec(req.headers.range || '');
    const a = r ? Number(r[1]) : 0, z = r && r[2] ? Math.min(Number(r[2]), f.length - 1) : f.length - 1; const b = f.subarray(a, z + 1);
    res.writeHead(r ? 206 : 200, { 'content-type': tur, 'content-length': b.length, 'accept-ranges': 'bytes', 'cache-control': 'private, no-store', ...(r ? { 'content-range': `bytes ${a}-${z}/${f.length}` } : {}) });
    if (!u.searchParams.has('sekin')) { res.end(b); return; }
    let j = 0; const q = Math.ceil(f.length / 20); const s = setInterval(() => { if (j >= b.length || res.destroyed) { clearInterval(s); res.end(); return; } res.write(b.subarray(j, j + q)); j += q; }, 100); return; // butun fayl ~2 soniyada
  }
  if (req.method === 'POST') { json(200, { ok: true }); return; }
  res.setHeader('content-type', 'text/html; charset=utf-8'); res.end(OVOZ);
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
const suhbat = async (nom, chaqiruvchi, boshla, video = false) => {
  videoli = video; kamera = null; kelgan = []; olchov = []; ilova = null;
  await p.goto(`${S}/narigi`);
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
  tek(`${nom}: ilovadan ovoz keladi`, o.keldi - a.keldi > 300, o);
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
  rasm(`${nom}-keyin`);
  await p.evaluate(() => window.yop());
};
try {
  sim('privacy', UDID, 'grant', 'microphone', 'uz.abrorxatib.shajara');
  sim('privacy', UDID, 'grant', 'camera', 'uz.abrorxatib.shajara');
  // Simulyator birinchi ochilishda juda sekin — avval ilova bir marta ochilib, server bilan gaplashsin
  och(); console.log('ilova ochildi', await kut(() => sorov > 0, 240), sorov); await tinch(4000);
  const qator = async (nom, yoz) => { const n = bajarildi; navbat = { nom, yoz }; console.log(`::notice::${nom}: ${await kut(() => bajarildi > n, 200) ? 'tugadi' : 'TUGAMADI'}`); };
  await qator('yangi ochilgan');
  await qator('yozishdan keyin', true);
  const x = await new Promise((r) => { execFile('xcodebuild', ['-project', 'Shajara.xcodeproj', '-scheme', 'Shajara', '-destination', `id=${UDID}`, '-derivedDataPath', 'build', 'test-without-building', '-only-testing:ShajaraSinov/BarmoqSinov'], { maxBuffer: 1e9 }, (e, o) => r((e ? 'XATO ' : 'OK ') + (o.match(/Test Case .*(passed|failed).*|error: .*/g) || []).join(' | ').slice(0, 500))); });
  console.log(`::notice::barmoq ${x}`);
  await suhbat('kelgan', true, async () => { och('-sinov-qongiroq', String(id)); });
  await qator('suhbatdan keyin');
  await qator('suhbatdan keyin yozib', true);
  await suhbat('kelgan video', true, async () => { och('-sinov-qongiroq', String(id)); }, true);
  await qator('videodan keyin');
} catch (e) { tek('sinov to‘xtadi', false, String(e.stack).slice(0, 600)); }
await b.close();
process.exit(xato ? 1 : 0);
