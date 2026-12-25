(async function () {
  var zanjir = Promise.resolve();
  var yoz = function (m) { zanjir = zanjir.then(function () { return fetch('/log', { method: 'POST', body: typeof m === 'string' ? m : JSON.stringify(m) }); }); return zanjir; };
  window.onerror = function (m) { yoz('XATO ' + m); };
  var kut = function (ms) { return new Promise(function (r) { setTimeout(r, ms); }); };
  await yoz([navigator.userAgent, 'MMS ' + Boolean(window.ManagedMediaSource), 'MS ' + Boolean(window.MediaSource), 'shOqim ' + Boolean(window.shOqim)]);
  var b = new Uint8Array(await (await fetch('/v.mp4')).arrayBuffer());
  var v = document.getElementById('v');
  var sinov = async function (nom, qadamlar, tezlik) {
    var bor = 0, yiq = 0, kadr = 0, tosildi = 0, xato = '', t0 = performance.now(), birinchi = 0, sakradi = 0, oldin = 0;
    v.onerror = function () { xato = v.error ? v.error.code + ' ' + v.error.message : '?'; };
    var kadrBor = function () { kadr += 1; if (!birinchi) birinchi = Math.round(performance.now() - t0); if (v.requestVideoFrameCallback) v.requestVideoFrameCallback(kadrBor); };
    if (v.requestVideoFrameCallback) v.requestVideoFrameCallback(kadrBor);
    var o = window.shOqim.ulan(v, { boshi: function () { return bor; }, kesim: function (a, c) { return b.slice(a, c); } }, { qoshildi: function () {}, yiqildi: function () { yiq += 1; } });
    v.load(); v.defaultPlaybackRate = v.playbackRate = tezlik || 1;
    var i = 0, tugadi = false, kerak = true, voq = [];
    v.onended = function () { tugadi = true; };
    var ber = setInterval(function () { if (i < qadamlar.length && performance.now() - t0 > qadamlar[i][0]) { bor = Math.round(b.length * qadamlar[i][1]); i += 1; o.siljidi(); } }, 50);
    while (!tugadi && performance.now() - t0 < 25000) {
      if (v.currentTime < oldin - 0.05) sakradi += 1;
      oldin = v.currentTime;
      var old = o.tayyor() - v.currentTime;
      if (kerak && (o.toliq() || old > 1.2)) { kerak = false; voq.push('yur ' + Math.round(performance.now() - t0) + '@' + v.currentTime.toFixed(2)); v.play().catch(function (e) { voq.push('rad ' + e.name); }); }
      else if (!kerak && !v.paused && !o.toliq() && old < 0.15) { v.pause(); kerak = true; tosildi += 1; voq.push('tosiq ' + Math.round(performance.now() - t0) + '@' + v.currentTime.toFixed(2)); }
      await kut(30);
    }
    clearInterval(ber);
    await yoz({ nom: nom, tugadi: tugadi, vaqt: v.currentTime, uzun: v.duration, birinchiKadr: birinchi, kadr: kadr, tosildi: tosildi, sakradi: sakradi, yiqildi: yiq, xato: xato, bufer: v.buffered.length ? [v.buffered.start(0), v.buffered.end(v.buffered.length - 1), v.buffered.length] : [], rs: v.readyState, voq: voq });
    o.tashla();
  };
  await sinov('hammasi birdan', [[0, 1]]);
  await yoz('RASM');
  await sinov('30% keyin qolgani', [[0, 0.3], [5000, 0.6], [9000, 1]]);
  await sinov('kech keladi', [[3000, 0.4], [4000, 0.7], [5000, 1]]);
  await sinov('2x', [[0, 0.5], [1000, 1]], 2);
  v.src = URL.createObjectURL(new Blob([b], { type: 'video/mp4' })); v.playbackRate = v.defaultPlaybackRate = 1;
  await v.play().catch(function (e) { yoz('blob rad ' + e.name); });
  await kut(1500);
  await yoz({ nom: 'nusxaga otdi', vaqt: v.currentTime, paused: v.paused });
  await yoz('TUGADI');
})();
