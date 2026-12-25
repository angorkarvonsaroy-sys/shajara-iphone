import Foundation

final class OvozKuch {
  private static let maqsad: Float = -14, engKop: Float = 12, boshi: Float = 4
  private static let chegara: Float = 0.89 * 32768

  private(set) var kuch: Float = OvozKuch.boshi
  private(set) var gap: Float = -99
  var yangidan = false

  private var shovqin: Float = -60
  private var gapSoni = 0
  private var oxirgi: Float = 0
  private var siqish: Float = 1

  init() { boshla() }

  private func boshla() {
    kuch = OvozKuch.boshi
    gap = -99
    shovqin = -60
    gapSoni = 0
    oxirgi = pow(10, OvozKuch.boshi / 20)
    siqish = 1
  }

  func ishla(_ b: UnsafeMutablePointer<Float>, _ n: Int) {
    if yangidan { yangidan = false; boshla() }
    let q = n / 10
    guard q > 0 else { return }
    var jami: Float = 0
    for i in 0..<n { jami += b[i] * b[i] }
    olcha(10 * log10(jami / Float(n) / (32768 * 32768) + 1e-12))

    let yangi = pow(10, kuch / 20), eski = oxirgi
    let eng = max(yangi, eski), qadam = (yangi - eski) / Float(n)
    var p = siqish, buKerak = kerak(b, 0, q, eng)
    if buKerak < p { p = buKerak }
    for k in 0..<10 {
      let oxir = k == 9 ? n : (k + 1) * q
      let keyingi = k == 9 ? 1 : kerak(b, oxir, k == 8 ? n : oxir + q, eng)
      var t = min(buKerak, keyingi)
      if t > p { t = p + (t - p) * 0.02 }
      let bosh = k * q, siljish = (t - p) / Float(oxir - bosh)
      for i in bosh..<oxir {
        let y = b[i] * (eski + qadam * Float(i)) * (p + siljish * Float(i - bosh))
        b[i] = max(-32767, min(32767, y))
      }
      p = t
      buKerak = keyingi
    }
    siqish = p
    oxirgi = yangi
  }

  private func olcha(_ l: Float) {
    shovqin = max(-80, min(-30, l < shovqin ? l : min(shovqin + 0.02, l)))
    let shift = max(0, min(OvozKuch.engKop, -42 - shovqin))
    if l > max(shovqin + 12, -50) {
      gapSoni += 1
      if gap < -98 { gap = l }
      gap += (l > gap ? 0.05 : l > gap - 12 ? 0.003 : 0.0005) * (l - gap)
      if gapSoni >= 20 {
        let kerakli = max(0, min(shift, OvozKuch.maqsad - gap))
        kuch += max(-0.2, min(0.06, kerakli - kuch))
        return
      }
    }
    if kuch > shift { kuch = max(shift, kuch - 0.06) }
  }

  private func kerak(_ b: UnsafeMutablePointer<Float>, _ a: Int, _ z: Int, _ eng: Float) -> Float {
    var c: Float = 0
    for i in a..<z { c = max(c, abs(b[i])) }
    return min(1, OvozKuch.chegara / (c * eng + 1))
  }
}
