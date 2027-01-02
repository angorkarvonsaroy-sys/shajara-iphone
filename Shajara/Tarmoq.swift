import Foundation
import WebRTC

struct Tarmoq {

  struct Video {
    var bit = 500_000
    var tomon = 640.0
    var kadr = 30
    var kichraytir: Double { max(1, 640 / max(1, tomon)) }
  }

  struct Namuna {
    var vaqt = ProcessInfo.processInfo.systemUptime
    var paket = 0, yoqoldi = 0, bayt = 0, videoBayt = 0, rtt = -1, yol = "", ozVideo = 0

    init(_ r: RTCStatisticsReport) {
      let s = r.statistics
      let son = { (x: RTCStatistics, k: String) -> Int in (x.values[k] as? NSNumber)?.intValue ?? 0 }
      for x in s.values {
        let video = (x.values["kind"] as? String) == "video"
        if x.type == "inbound-rtp" {
          let n = son(x, "packetsReceived"), b = son(x, "bytesReceived") + son(x, "headerBytesReceived") + 28 * n
          bayt += b
          if video { videoBayt = b } else { paket = n; yoqoldi = son(x, "packetsLost") }
        } else if x.type == "outbound-rtp", video { ozVideo = son(x, "bytesSent") }
      }
      guard let id = s.values.first(where: { $0.type == "transport" })?.values["selectedCandidatePairId"] as? String,
            let t = (s[id]?.values["currentRoundTripTime"] as? NSNumber)?.doubleValue, t > 0 else { return }
      rtt = Int((t * 1000).rounded())
      yol = id
    }
  }

  private(set) var daraja = 0
  private(set) var video = Video()

  private(set) var videosiz = false
  var taklifKerak = false
  private var oldingi: Namuna?
  private var yollar: [String] = []

  mutating func keldi(_ x: [String: Any]) {
    daraja = (x["daraja"] as? NSNumber)?.intValue ?? 0
    let v = x["video"] as? [String: Any]
    let son = { (k: String) -> NSNumber? in v?[k] as? NSNumber }
    video = Video()
    if let b = son("bit")?.intValue, b > 0 { video.bit = b }
    if let t = son("tomon")?.doubleValue, t > 0 { video.tomon = t }
    if let k = son("kadr")?.intValue, k > 0 { video.kadr = k }
    if (x["dam"] as? Bool) != true { videosiz = x["video"] is NSNull }
    taklifKerak = (x["taklif"] as? Bool) == true
  }

  mutating func olch(_ n: Namuna) -> [String: Any]? {
    let a = oldingi
    oldingi = n
    guard let a = a, n.vaqt > a.vaqt else { return nil }
    if !n.yol.isEmpty, !yollar.contains(n.yol) { yollar.append(n.yol) }
    let o = [Int(((n.vaqt - a.vaqt) * 1000).rounded()), n.paket - a.paket, n.yoqoldi - a.yoqoldi, n.bayt - a.bayt, n.videoBayt - a.videoBayt, n.rtt,
             yollar.firstIndex(of: n.yol) ?? -1, n.ozVideo > a.ozVideo ? 1 : 0]
    return ["d": daraja, "o": [o]]
  }
}
