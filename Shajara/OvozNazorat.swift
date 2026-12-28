import Foundation

struct OvozNazorat {

  struct Son {
    var mik = -1.0
    var mikVaqt = -1.0
    var keldi = -1
    var kelVaqt = -1.0
  }

  struct Holat {
    var ulangan = true
    var ovozsiz = false
    var berilgan = true
    var tashqida = false
  }

  enum Ish: Equatable { case telefonga, yangidan, mikJim(Bool), uzoqJim(Bool) }

  static let engKopYangidan = 3

  private(set) var tuzat = 0
  private(set) var yangidanSoni = 0
  private(set) var mikXabar = false
  private(set) var uzoqXabar = false
  private var oldingi: Son?
  private var mikTox = 0
  private var karTox = 0
  private var mikNol = 0
  private var kelNol = 0

  mutating func qadam(_ s: Son, _ h: Holat) -> [Ish] {
    defer { oldingi = s }
    guard let a = oldingi else { return [] }
    var ish: [Ish] = []
    let toxtadi = { (x: Double, y: Double) in x >= 0 && y >= 0 && x == y }

    mikTox = !h.ovozsiz && toxtadi(a.mikVaqt, s.mikVaqt) ? mikTox + 1 : 0
    karTox = h.berilgan && s.keldi > a.keldi && a.keldi >= 0 && toxtadi(a.kelVaqt, s.kelVaqt) ? karTox + 1 : 0
    mikNol = !h.ovozsiz && s.mik == 0 ? mikNol + 1 : 0

    if h.berilgan {
      if mikNol == 3, h.tashqida, tuzat < 1 { tuzat = 1; ish.append(.telefonga) }
      let kerak = mikTox == 3 || mikTox == 8 || karTox == 3 || karTox == 8 || (mikNol == 6 && mikTox < 3)
      if kerak, yangidanSoni < OvozNazorat.engKopYangidan {
        yangidanSoni += 1
        tuzat = max(tuzat, 2)
        ish.append(.yangidan)
      }
    }

    let jim = mikNol >= 10 || mikTox >= 10
    if jim, !mikXabar { mikXabar = true; tuzat = 3; ish.append(.mikJim(true)) }
    else if mikXabar, mikNol == 0, mikTox == 0 { mikXabar = false; ish.append(.mikJim(false)) }

    if !h.ulangan { kelNol = 0 } else { kelNol = s.keldi > a.keldi ? 0 : kelNol + 1 }
    if kelNol >= 10, !uzoqXabar { uzoqXabar = true; ish.append(.uzoqJim(true)) }
    else if kelNol == 0, uzoqXabar, s.keldi > a.keldi { uzoqXabar = false; ish.append(.uzoqJim(false)) }
    return ish
  }
}
