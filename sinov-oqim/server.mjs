import { createServer } from 'node:http'; import { readFileSync, appendFileSync } from 'node:fs';
const o = (f) => readFileSync(new URL(f, import.meta.url));
const sahifa = `<!doctype html><meta name="viewport" content="width=device-width"><body style="margin:0;background:#123"><video id="v" playsinline style="width:300px;height:300px;border-radius:50%"></video><script src="/oqim.js"></script><script src="/t.js"></script>`;
createServer((q, r) => {
  if (q.url === '/boshi') { r.setHeader('content-type', 'text/html; charset=utf-8'); return r.end(sahifa); }
  if (q.url === '/log') { let b = ''; q.on('data', (d) => { b += d; }); q.on('end', () => { appendFileSync(new URL('natija/natija.txt', import.meta.url), b + '\n'); r.end(); }); return; }
  if (q.url === '/oqim.js' || q.url === '/t.js') { r.setHeader('content-type', 'application/javascript'); return r.end(o('.' + q.url)); }
  if (q.url === '/v.mp4') { r.setHeader('content-type', 'video/mp4'); return r.end(o('./v.mp4')); }
  r.statusCode = 404; r.end();
}).listen(4177);
