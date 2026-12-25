import { createServer } from 'node:http';

const SAHIFA = `<!doctype html><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1,viewport-fit=cover"><title>sinov</title>
<style>body{margin:0;font:17px -apple-system;background:#f6f3ea;overflow:hidden}#o{position:fixed;inset:60px 0 120px;overflow-y:auto;padding:0 12px}
.p{max-width:78%;margin:8px 0;padding:10px;border-radius:14px;background:#fff;touch-action:pan-y;-webkit-user-select:none;user-select:none;-webkit-touch-callout:none;transition:transform .2s}
.m{margin-left:auto;background:#2f5d4b;color:#fff}#t{position:fixed;right:20px;bottom:40px;width:64px;height:64px;border-radius:50%;border:0;background:#2f5d4b;color:#fff;touch-action:none;-webkit-user-select:none;user-select:none;-webkit-touch-callout:none}
#menyu{position:fixed;left:80px;top:330px;background:#fff;padding:18px;border-radius:12px;box-shadow:0 4px 20px #0005}</style>
<div id="o"></div><button id="t" aria-label="mikrofon">M</button><script>
const log=(...a)=>fetch('/log',{method:'POST',body:a.map(x=>typeof x==='string'?x:JSON.stringify(x)).join(' ')});
const o=document.getElementById('o'),t=document.getElementById('t');
const M=['Assalomu alaykum','Yaxshimisiz, uydagilar tinchmi?','Rahmat','Juma kuni kelasizlarmi?'];
for(let i=1;i<=30;i++){const d=document.createElement('div');d.className='p'+(i%2?'':' m');d.innerHTML=i===27?'<a href="/boshqa"><img alt="rasm27" width="180" height="90" src="data:image/svg+xml,%3Csvg xmlns=%22http://www.w3.org/2000/svg%22 width=%22180%22 height=%2290%22%3E%3Crect width=%22180%22 height=%2290%22 fill=%22%23c93%22/%3E%3C/svg%3E"></a>':'<span>'+i+'-xat '+M[i%4]+'</span>';o.appendChild(d);}
o.scrollTop=o.scrollHeight;
log('eslangan',localStorage.getItem('tezlik'),'ua',/ShajaraIOS[^ ]*/.exec(navigator.userAgent)?.[0]);
let s=null,n=0,menyu=null,yut=0;
const yop=()=>{if(menyu)menyu.remove();menyu=null;};
document.addEventListener('click',e=>{const y=Date.now()-yut<600&&!(menyu&&menyu.contains(e.target));log('click',e.target.id||e.target.tagName,y?'yutildi':'');if(y){e.preventDefault();e.stopPropagation();return;}if(menyu&&!menyu.contains(e.target))yop();},true);
document.addEventListener('selectionchange',()=>log('selectionchange',String(getSelection()).slice(0,20)));
document.addEventListener('contextmenu',()=>log('contextmenu'));
o.addEventListener('touchstart',e=>{const x=e.target.closest('.p');if(!x||e.touches.length!==1)return;const q=e.touches[0];n=0;s={x,x0:q.clientX,y0:q.clientY,b:Date.now()};log('touchstart',Math.round(q.clientX),Math.round(q.clientY),x.innerText.slice(0,8));s.u=setTimeout(()=>{s=null;menyu=document.createElement('button');menyu.id='menyu';menyu.textContent='Javob berish';menyu.onclick=()=>{log('menyu bosildi');yop();};document.body.appendChild(menyu);yut=Date.now();log('menyu ochildi');},480);},{passive:true});
o.addEventListener('touchmove',e=>{n++;if(!s)return;const q=e.touches[0],dx=q.clientX-s.x0,dy=q.clientY-s.y0;if(Math.abs(dx)>8||Math.abs(dy)>8)clearTimeout(s.u);if(!s.f){if(Math.abs(dy)>10&&Math.abs(dy)>=Math.abs(dx)){s=null;return;}if(Math.abs(dx)<12)return;s.f=1;}s.dx=dx;s.x.style.transform='translate3d('+Math.max(-78,Math.min(78,dx*.75))+'px,0,0)';},{passive:true});
for(const k of ['touchend','touchcancel'])o.addEventListener(k,()=>{if(menyu)yut=Date.now();if(s){clearTimeout(s.u);s.x.style.transform='';}log(k,'harakat',n,'dx',s&&s.dx?Math.round(s.dx):0,'surildi',o.scrollTop|0);s=null;},{passive:true});
let y=null;
const och=async()=>{const b=performance.now();const r={bol:[],k:[]};y=r;try{
 r.s=await navigator.mediaDevices.getUserMedia({audio:{echoCancellation:false,noiseSuppression:true,autoGainControl:false}});
 r.ms=Math.round(performance.now()-b);r.y=new MediaRecorder(r.s,{mimeType:'audio/mp4;codecs=mp4a.40.2'});r.y.ondataavailable=e=>{if(e.data.size)r.bol.push(e.data);};
 r.y.onstop=()=>tugadi(r);r.y.start(1000);r.bosh=performance.now();
 r.c=new AudioContext();const a=r.c.createAnalyser();a.fftSize=2048;r.c.createMediaStreamSource(r.s).connect(a);r.h=r.c.state;if(r.c.state==='suspended')r.c.resume();
 const f=new Float32Array(2048);r.t=setInterval(()=>{a.getFloatTimeDomainData(f);let e=0;for(const v of f)if(Math.abs(v)>e)e=Math.abs(v);r.k.push(+e.toFixed(3));},50);
 if(r.kerak)r.y.stop();}catch(e){log('yozish xatosi',e.name,e.message);}};
const cho=(b)=>new Promise((h,x)=>{const c=new OfflineAudioContext(1,1,8000);c.decodeAudioData(b,h,x);});
const tugadi=async(r)=>{clearInterval(r.t);const hol=r.c.state;await r.c.close();r.s.getTracks().forEach(q=>q.stop());const b=new Blob(r.bol,{type:'audio/mp4'});
 log('yozildi',{ochildi_ms:r.ms,ctx:[r.h,hol],olchov:r.k.length,kuch:r.k.filter((_,i)=>i%5===0).slice(0,16),eng:Math.max(...r.k),bayt:b.size,soniya:+((performance.now()-r.bosh)/1000).toFixed(1)});
 try{const d=await cho(await b.arrayBuffer());const m=d.getChannelData(0);let e=0;for(const v of m)if(Math.abs(v)>e)e=Math.abs(v);log('ochildi',{uzun:+d.duration.toFixed(2),eng:+e.toFixed(3)});}catch(e){log('ochilmadi',e.name,e.message);}
 const u=URL.createObjectURL(b);const a1=new Audio(u),a2=new Audio(u);const tez=2;for(const a of [a1,a2]){a.defaultPlaybackRate=tez;a.playbackRate=tez;}
 a1.onended=()=>{log('birinchisi tugadi');a2.play().then(()=>log('keyingisi o‘zi boshlandi'),e=>log('keyingisi boshlanmadi',e.name));};a2.onended=()=>log('keyingisi tugadi');
 await new Promise(q=>setTimeout(q,300));const t0=performance.now();a1.play().then(()=>setTimeout(()=>log('tezlik',{sozlangan:a1.playbackRate,haqiqiy:+(a1.currentTime/((performance.now()-t0)/1000)).toFixed(2)}),900),e=>log('chalinmadi',e.name));
 localStorage.setItem('tezlik','2');};
let q0=0;
t.addEventListener('touchstart',e=>e.preventDefault(),{passive:false});
t.addEventListener('pointerdown',e=>{e.preventDefault();try{t.setPointerCapture(e.pointerId);}catch(x){}q0=e.clientY;log('pointerdown',y&&y.q?'qulfda':'');if(y&&y.q){y.y.stop();y=null;return;}och();});
t.addEventListener('pointermove',e=>{if(y&&!y.q&&q0-e.clientY>60){y.q=1;log('qulflandi',Math.round(q0-e.clientY));}});
for(const k of ['pointerup','pointercancel'])t.addEventListener(k,()=>{log(k);if(!y||y.q)return;if(y.y&&y.y.state==='recording')y.y.stop();else y.kerak=1;y=null;});
</script>`;
let id = 0;
createServer((q, r) => {
  if (q.url === '/log') { let b = ''; q.on('data', (x) => { b += x; }); q.on('end', () => { id += 1; console.log(`XAT ${id} ${b}`.slice(0, 600)); r.end('ok'); }); return; }
  if (q.method === 'POST') { r.setHeader('content-type', 'application/json'); r.end('{"ok":true}'); return; }
  r.setHeader('content-type', 'text/html; charset=utf-8'); r.end(q.url === '/boshqa' ? '<h1>boshqa sahifa</h1>' : SAHIFA);
}).listen(4100, () => console.log('XAT tayyor'));
