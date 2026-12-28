import Foundation

let hz = 48000, bolak = 480
var xato = 0
func tek(_ nom: String, _ ok: Bool, _ x: String) {
  if !ok { xato += 1 }
  print("::\(ok ? "notice" : "error")::\(ok ? "OK" : "XATO") \(nom) \(x)")
}

func daraja(_ x: [Float]) -> Float {
  var m: Float = 0, joriy: Float = 0, e: Float = 0, n = 0
  for i in stride(from: 0, to: x.count - bolak + 1, by: bolak) {
    for k in i..<(i + bolak) { m = max(m, abs(x[k])) }
    n += 1
    if n % 10 == 0 { joriy = m; m /= 4 }
    e += pow(min(joriy / 32767, 1), 2)
  }
  return 10 * log10(e / Float(n) + 1e-12)
}

func gap(_ soniya: Int, _ d: Float) -> [Float] {
  let x = (0..<(soniya * hz)).map { i -> Float in
    let t = Double(i) / Double(hz)
    let bogin = max(0, sin(2 * Double.pi * 3.5 * t)), nafas = t.truncatingRemainder(dividingBy: 3) < 2.2 ? 1.0 : 0
    let ton = sin(2 * Double.pi * 140 * t) + 0.6 * sin(2 * Double.pi * 420 * t) + 0.4 * sin(2 * Double.pi * 1300 * t)
    return Float(ton * bogin * nafas * 8000)
  }
  let k = pow(10, (d - daraja(x)) / 20)
  return x.map { max(-32767, min(32767, $0 * k)) }
}

func yur(_ x: [Float], _ k: OvozKuch = OvozKuch(), hajm: Int = bolak) -> [Float] {
  var y = x
  y.withUnsafeMutableBufferPointer { b in
    for i in stride(from: 0, to: x.count - hajm + 1, by: hajm) { k.ishla(b.baseAddress! + i, hajm) }
  }
  return y
}
let oxiri = { (x: [Float]) in Array(x.suffix(10 * hz)) }
let choqqi = { (x: [Float]) in x.map { abs($0) }.max() ?? 0 }

for (d, eng) in [(Float(-14.2), Float(2)), (-20, 7), (-30, 10)] {
  let y = yur(gap(30, d)), n = daraja(oxiri(y))
  tek("past gap \(d) ko'tariladi", n - d >= eng && n < -5 && choqqi(y) <= 29200, "chiqish \(n)")
}
let baland = yur(gap(30, -6))
tek("baland gapga tegilmaydi", abs(daraja(oxiri(baland)) + 6) < 1 && choqqi(baland) <= 29200, "chiqish \(daraja(oxiri(baland)))")

let jim = yur([Float](repeating: 0, count: 5 * hz))
tek("jimlik jimligicha", choqqi(jim) == 0, "\(choqqi(jim))")

var g = SystemRandomNumberGenerator()
for d in [Float(-45), -30] {
  let a = 32768 * pow(10, d / 20) * 1.732
  let k = OvozKuch()
  _ = yur((0..<(20 * hz)).map { _ in Float.random(in: -a...a, using: &g) }, k)
  tek("shovqin \(d) ko'tarilmaydi", k.kuch < 4, "ko'tarish \(k.kuch)")
}

let k = OvozKuch()
let past = gap(20, -14.2)
_ = yur(past, k)
let oldin = k.kuch
_ = yur(past.map { $0 * 0.1 }.prefix(5 * hz).map { $0 }, k)
tek("sado (20 dB past) ko'tarishni tez oshirmaydi", k.kuch - oldin < 4, "\(oldin) → \(k.kuch)")

var birdan = gap(6, -25)
for i in (3 * hz)..<(4 * hz) { birdan[i] = max(-32767, min(32767, birdan[i] * 40)) }
tek("birdan baland ovoz bo'g'ilmaydi", choqqi(yur(birdan)) <= 32767 && choqqi(oxiri(yur(birdan))) <= 32767, "")
for h in [160, 320, 441, 480] { tek("bo'lak \(h)", choqqi(yur(gap(5, -14), hajm: h)) <= 29200, "") }

typealias Ish = OvozNazorat.Ish
func nazorat(_ soniya: Int, _ n: inout OvozNazorat, boshi: Int = 0, _ s: (Int) -> OvozNazorat.Son, _ h: (Int) -> OvozNazorat.Holat = { _ in .init() }) -> [(Int, Ish)] {
  var r: [(Int, Ish)] = []
  for t in boshi..<(boshi + soniya) { for i in n.qadam(s(t), h(t)) { r.append((t, i)) } }
  return r
}
let soglom = { (t: Int) in OvozNazorat.Son(mik: 0.001 * Double(t + 1), mikVaqt: Double(t), keldi: 50 * t, kelVaqt: Double(t)) }
var n1 = OvozNazorat()
tek("sog'lom suhbatga tegilmaydi", nazorat(600, &n1, soglom).isEmpty, "")
n1 = OvozNazorat()
tek("jim o'tirgan odamga tegilmaydi", nazorat(600, &n1, { t in .init(mik: 0.002, mikVaqt: Double(t), keldi: 50 * t, kelVaqt: Double(t)) }).isEmpty, "")
n1 = OvozNazorat()
tek("o'zi ovozsiz qilganda tegilmaydi", nazorat(600, &n1, { t in .init(mik: 0, mikVaqt: 5, keldi: 50 * t, kelVaqt: Double(t)) }, { _ in .init(ovozsiz: true) }).isEmpty, "")
n1 = OvozNazorat()
let r1 = nazorat(5, &n1, { t in .init(mik: 0.01, mikVaqt: 7, keldi: 50 * t, kelVaqt: Double(t)) })
let r2 = nazorat(20, &n1, boshi: 5, soglom)
tek("mikrofon to'xtasa 3 soniyada bir marta tiklanadi", r1.count == 1 && r1[0].0 == 3 && r1[0].1 == .yangidan && r2.isEmpty, "\(r1) \(r2)")
n1 = OvozNazorat()
let r3 = nazorat(30, &n1, { t in .init(mik: 0.01, mikVaqt: 7, keldi: 50 * t, kelVaqt: Double(t)) })
tek("tiklanmasa to'xtovsiz urinmaydi va yoziladi", r3.filter { $0.1 == .yangidan }.count == 2 && r3.filter { $0.1 == .mikJim(true) }.count == 1, "\(r3)")
n1 = OvozNazorat()
let r4 = nazorat(5, &n1, { t in .init(mik: 0.001 * Double(t + 1), mikVaqt: Double(t), keldi: 50 * t, kelVaqt: 9) })
tek("chalinmay qolsa tiklanadi", r4.count == 1 && r4[0].1 == .yangidan, "\(r4)")
n1 = OvozNazorat()
let r5 = nazorat(30, &n1, { t in .init(mik: 0, mikVaqt: Double(t), keldi: 50 * t, kelVaqt: Double(t)) }, { t in .init(tashqida: t < 4) })
tek("tashqi mikrofon nol bersa avval telefonning o'ziga", r5.first?.1 == .telefonga && r5.filter { $0.1 == .yangidan }.count == 1 && r5.last?.1 == .mikJim(true), "\(r5)")
let r6 = nazorat(3, &n1, boshi: 30, soglom)
tek("ovoz qaytsa yozuv olinadi", r6.count == 1 && r6[0].1 == .mikJim(false), "\(r6)")
n1 = OvozNazorat()
let r7 = nazorat(12, &n1, { t in .init(mik: 0.001 * Double(t + 1), mikVaqt: Double(t), keldi: 400, kelVaqt: 8) })
tek("suhbatdoshdan 10 soniya hech narsa kelmasa yoziladi", r7.count == 1 && r7[0].1 == .uzoqJim(true), "\(r7)")
n1 = OvozNazorat()
tek("tizim ovozni olib qo'yganda tegilmaydi", nazorat(8, &n1, { _ in .init(mik: 0.01, mikVaqt: 7, keldi: 400, kelVaqt: 8) }, { _ in .init(ulangan: false, berilgan: false) }).isEmpty, "")
exit(xato == 0 ? 0 : 1)
