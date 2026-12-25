(function () {
  'use strict';
  var MS = window.ManagedMediaSource || window.MediaSource;
  if (window.shOqim || !MS || !window.URL || !URL.createObjectURL || !window.Uint8Array) return;

  var o4 = function (b, o) { if (!(o >= 0 && o + 4 <= b.length)) throw new Error('chegara'); return ((b[o] << 24) | (b[o + 1] << 16) | (b[o + 2] << 8) | b[o + 3]) >>> 0; };
  var nom = function (b, o) { return String.fromCharCode(b[o], b[o + 1], b[o + 2], b[o + 3]); };
  var u4 = function (n) { return [(n >>> 24) & 255, (n >>> 16) & 255, (n >>> 8) & 255, n & 255]; };
  var ula = function (ro) {
    var n = 0, o = 0, r;
    ro.forEach(function (x) { n += x.length; });
    r = new Uint8Array(n);
    ro.forEach(function (x) { r.set(x, o); o += x.length; });
    return r;
  };
  var quti = function (tur, ich) {
    var t = ula(ich);
    return ula([u4(t.length + 8), [tur.charCodeAt(0), tur.charCodeAt(1), tur.charCodeAt(2), tur.charCodeAt(3)], t]);
  };
  var ochir = function (b, dan, gacha) {
    var r = [], o = dan;
    while (o + 8 <= gacha) {
      var h = o4(b, o);
      if (h < 8 || o + h > gacha) throw new Error('quti');
      r.push({ tur: nom(b, o + 4), bosh: o, ich: o + 8, oxir: o + h });
      o += h;
    }
    return r;
  };
  var top = function (ro, tur) { for (var i = 0; i < ro.length; i += 1) if (ro[i].tur === tur) return ro[i]; return null; };
  var shart = function (x) { if (!x) throw new Error('mos emas'); return x; };
  var oltilik = function (n) { return ('0' + n.toString(16)).slice(-2); };

  var kodek = function (b, stsd) {
    var q = ochir(b, stsd.ich + 8, stsd.oxir)[0], ich, x;
    if (q.tur === 'avc1' || q.tur === 'avc3') {
      ich = shart(top(ochir(b, q.ich + 78, q.oxir), 'avcC'));
      return q.tur + '.' + oltilik(b[ich.ich + 1]) + oltilik(b[ich.ich + 2]) + oltilik(b[ich.ich + 3]);
    }
    if (q.tur === 'hvc1' || q.tur === 'hev1') {
      ich = shart(top(ochir(b, q.ich + 78, q.oxir), 'hvcC'));
      var p = b[ich.ich + 1], mos = o4(b, ich.ich + 2), aks = 0, i;
      for (i = 0; i < 32; i += 1) if (mos & (1 << i)) aks |= 1 << (31 - i);
      x = q.tur + '.' + ['', 'A', 'B', 'C'][p >> 6] + (p & 31) + '.' + (aks >>> 0).toString(16).toUpperCase() + '.' + ((p >> 5) & 1 ? 'H' : 'L') + b[ich.ich + 12];
      var oxiri = 11;
      while (oxiri >= 6 && !b[ich.ich + oxiri]) oxiri -= 1;
      for (i = 6; i <= oxiri; i += 1) x += '.' + b[ich.ich + i].toString(16).toUpperCase();
      return x;
    }
    if (q.tur === 'mp4a') {
      ich = top(ochir(b, q.ich + 28, q.oxir), 'esds');
      var aot = 2;
      for (i = ich ? ich.ich + 4 : 0; ich && i + 2 < ich.oxir; i += 1) {
        if (b[i] !== 5) continue;
        var k = i + 1;
        while (k < ich.oxir && b[k] & 128) k += 1;
        if (b[k] >= 2 && b[k] < 32 && k + b[k] < ich.oxir) { aot = b[k + 1] >> 3 || 2; break; }
      }
      return 'mp4a.40.' + aot;
    }
    return q.tur === 'Opus' ? 'opus' : null;
  };

  var oqi = function (b, moov) {
    var mq = ochir(b, moov.ich, moov.oxir), mvhd = shart(top(mq, 'mvhd'));
    var olchov = function (q) { return o4(b, q.ich + (b[q.ich] === 1 ? 20 : 12)); };
    var film = olchov(mvhd), kodeklar = [], toplam = [], traklar = [], trexlar = [], uzun = 0;
    mq.forEach(function (tr) {
      if (tr.tur !== 'trak') return;
      var tq = ochir(b, tr.ich, tr.oxir), tkhd = shart(top(tq, 'tkhd')), mdia = shart(top(tq, 'mdia')), edts = top(tq, 'edts');
      var dq = ochir(b, mdia.ich, mdia.oxir), mdhd = shart(top(dq, 'mdhd')), minf = shart(top(dq, 'minf'));
      var iq = ochir(b, minf.ich, minf.oxir), stbl = shart(top(iq, 'stbl')), sq = ochir(b, stbl.ich, stbl.oxir), stsd = shart(top(sq, 'stsd'));
      var id = o4(b, tkhd.ich + (b[tkhd.ich] === 1 ? 20 : 12)), ol = olchov(mdhd), kech = 0;
      kodeklar.push(shart(kodek(b, stsd)));
      if (edts) {
        var elst = shart(top(ochir(b, edts.ich, edts.oxir), 'elst'));
        if (o4(b, elst.ich + 4) !== 2 || o4(b, elst.ich + 12) !== 0xffffffff || o4(b, elst.ich + 24)) throw new Error('edts');
        kech = Math.round(o4(b, elst.ich + 8) / film * ol);
      }
      var juft = function (tur) {
        var q = top(sq, tur), r = [];
        if (!q) return null;
        for (var i = 0, n = o4(b, q.ich + 4); i < n; i += 1) for (var j = o4(b, q.ich + 8 + i * 8), v = o4(b, q.ich + 12 + i * 8); j > 0; j -= 1) r.push(v);
        return r;
      };
      var ro = function (tur, en) { var q = shart(top(sq, tur)), r = []; for (var i = 0, n = o4(b, q.ich + 4) * en; i < n; i += 1) r.push(o4(b, q.ich + 8 + i * 4)); return r; };
      var stts = shart(juft('stts')), ctts = juft('ctts'), stsc = ro('stsc', 3), stco = ro('stco', 1), stsz = shart(top(sq, 'stsz')), tayanch = null;
      if (o4(b, stsz.ich + 4)) throw new Error('stsz');
      if (top(sq, 'stss')) { tayanch = {}; ro('stss', 1).forEach(function (n) { tayanch[n - 1] = true; }); }
      var kadr = 0, vaqt = kech, s = 0;
      stco.forEach(function (joy, c) {
        while (s + 3 < stsc.length && stsc[s + 3] <= c + 1) s += 3;
        var soni = stsc[s + 1], qator = [], hajm = 0, bosh = vaqt;
        for (var i = 0; i < soni; i += 1, kadr += 1) {
          var h = o4(b, stsz.ich + 12 + kadr * 4);
          qator.push(u4(stts[kadr]), u4(h), u4(!tayanch || tayanch[kadr] ? 0x02000000 : 0x01010000));
          if (ctts) qator.push(u4(ctts[kadr]));
          hajm += h; vaqt += stts[kadr];
        }
        toplam.push({ joy: joy, oxir: joy + hajm, tugash: vaqt / ol, yasa: function (baytlar, n) {
          var bola = function (ichki) {
            return quti('moof', [quti('mfhd', [u4(0), u4(n)]), quti('traf', [
              quti('tfhd', [u4(0x020000), u4(id)]),
              quti('tfdt', [u4(0x01000000), u4(Math.floor(bosh / 4294967296)), u4(bosh >>> 0)]),
              quti('trun', [u4(0x01000000 | 0x701 | (ctts ? 0x800 : 0)), u4(soni), u4(ichki)].concat(qator)),
            ])]);
          };
          return ula([bola(bola(0).length + 8), u4(hajm + 8), [109, 100, 97, 116], baytlar]);
        } });
      });
      uzun = Math.max(uzun, vaqt / ol);
      var bosh = u4(0), jadval = [quti('stts', [bosh, bosh]), quti('stsc', [bosh, bosh]), quti('stsz', [bosh, bosh, bosh]), quti('stco', [bosh, bosh])];
      traklar.push(quti('trak', [b.subarray(tkhd.bosh, tkhd.oxir), quti('mdia', dq.map(function (q) {
        return q !== minf ? b.subarray(q.bosh, q.oxir) : quti('minf', iq.map(function (w) {
          return w !== stbl ? b.subarray(w.bosh, w.oxir) : quti('stbl', [b.subarray(stsd.bosh, stsd.oxir)].concat(jadval));
        }));
      }))]));
      trexlar.push(quti('trex', [u4(0), u4(id), u4(1), u4(0), u4(0), u4(0)]));
    });
    if (!toplam.length) throw new Error('bo\'sh');
    toplam.sort(function (a, c) { return a.joy - c.joy; });
    return {
      tur: 'video/mp4; codecs="' + kodeklar.join(',') + '"', uzun: uzun, toplam: toplam,
      bosh: quti('moov', [b.subarray(mvhd.bosh, mvhd.oxir)].concat(traklar, [quti('mvex', trexlar)])),
    };
  };
  var boshi = function (manba) {
    var bor = manba.boshi(), b, h, m;
    if (bor < 16) return null;
    b = manba.kesim(0, 16);
    if (nom(b, 4) !== 'ftyp') throw new Error('mp4 emas');
    h = o4(b, 0);
    if (h < 8 || h > 4096) throw new Error('ftyp');
    if (bor < h + 8) return null;
    b = manba.kesim(0, h + 8);
    if (nom(b, h + 4) !== 'moov') throw new Error('moov boshida emas');
    m = o4(b, h);
    if (m < 8 || m > 4 * 1024 * 1024) throw new Error('moov');
    if (bor < h + m) return null;
    b = manba.kesim(0, h + m);
    var r = oqi(b, { ich: h + 8, oxir: h + m });
    r.bosh = ula([b.subarray(0, h), r.bosh]);
    return r;
  };

  window.shOqim = {
    boshi: boshi,
    ulan: function (v, manba, kim) {
      var ms = new MS(), sb = null, r = null, navbat = [], keyingi = 0, qosildi = 0, berildi = 0, tirik = true, tugadi = false;
      var manzil = URL.createObjectURL(ms);
      var yiqil = function () { if (!tirik) return; tirik = false; kim.yiqildi(); };
      var yig = function () {
        if (!tirik) return;
        try {
          if (!r) { r = boshi(manba); if (!r) return; if (MS.isTypeSupported && !MS.isTypeSupported(r.tur)) throw new Error('tur'); }
          var bor = manba.boshi();
          while (keyingi < r.toplam.length && r.toplam[keyingi].oxir <= bor) {
            var t = r.toplam[keyingi];
            keyingi += 1;
            navbat.push({ bayt: t.yasa(manba.kesim(t.joy, t.oxir), keyingi), tugash: t.tugash });
          }
        } catch (e) { yiqil(); }
      };
      var ber = function () {
        if (!tirik || ms.readyState !== 'open' || !r || (sb && sb.updating)) return;
        try {
          if (!sb) {
            sb = ms.addSourceBuffer(r.tur);
            sb.addEventListener('updateend', function () { berildi = Math.max(berildi, qosildi); if (tirik) { ber(); kim.qoshildi(); } });
            sb.addEventListener('error', yiqil);
            sb.appendBuffer(r.bosh);
            return;
          }
          if (navbat.length) {
            var ro = [], hajm = 0;
            while (navbat.length && hajm < 512 * 1024) { var x = navbat.shift(); ro.push(x.bayt); hajm += x.bayt.length; qosildi = Math.max(qosildi, x.tugash); }
            sb.appendBuffer(ula(ro));
          } else if (keyingi >= r.toplam.length && !tugadi) { tugadi = true; ms.endOfStream(); }
        } catch (e) { yiqil(); }
      };
      ms.addEventListener('sourceopen', function () { if (!tirik) return; yig(); ber(); });
      var jim = 0, soat = setInterval(function () {
        if (!tirik || berildi) { clearInterval(soat); return; }
        if (document.visibilityState !== 'hidden' && navbat.length + keyingi) jim += 500;
        if (jim >= 4000) { clearInterval(soat); yiqil(); }
      }, 500);
      if (window.ManagedMediaSource) v.disableRemotePlayback = true;
      v.src = manzil;
      yig();
      return {
        siljidi: function () { yig(); ber(); },
        tayyor: function () { return berildi; },
        toliq: function () { return tugadi || Boolean(r && keyingi >= r.toplam.length && !navbat.length && !(sb && sb.updating)); },
        uzun: function () { return r ? r.uzun : 0; },
        tashla: function () { tirik = false; navbat = []; URL.revokeObjectURL(manzil); },
      };
    },
  };
})();
