import UIKit

enum Eslab {
  private static let d = UserDefaults.standard

  static var fon: UIColor? {
    get {
      guard let n = d.object(forKey: "fon") as? Int else { return nil }
      return UIColor(red: CGFloat((n >> 16) & 0xff) / 255, green: CGFloat((n >> 8) & 0xff) / 255, blue: CGFloat(n & 0xff) / 255, alpha: 1)
    }
    set {
      var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
      guard let x = newValue, x.getRed(&r, green: &g, blue: &b, alpha: &a) else { return }
      let son = Int((r * 255).rounded()) << 16 | Int((g * 255).rounded()) << 8 | Int((b * 255).rounded())
      if d.object(forKey: "fon") as? Int != son { d.set(son, forKey: "fon") }
    }
  }

  static var yozuv: String {
    get { d.string(forKey: "yozuv") ?? "lotin" }
    set { if newValue != yozuv { d.set(newValue, forKey: "yozuv") } }
  }
}

final class Ochilish: UIView {
  init(fon: UIColor?) {
    super.init(frame: .zero)
    backgroundColor = fon ?? UIColor(named: "Fon")
    let belgi = UIImageView(image: UIImage(named: "Belgi"))
    let yozuv = UILabel()
    yozuv.text = Matn.yuklanmoqda
    yozuv.font = .preferredFont(forTextStyle: .body)
    yozuv.adjustsFontForContentSizeCategory = true
    yozuv.textColor = backgroundColor?.resolvedColor(with: traitCollection).yorugmi == false ? UIColor(white: 1, alpha: 0.75) : UIColor(white: 0, alpha: 0.6)
    let u = UIStackView(arrangedSubviews: [belgi, yozuv])
    u.axis = .vertical
    u.alignment = .center
    u.spacing = 18
    u.translatesAutoresizingMaskIntoConstraints = false
    addSubview(u)
    NSLayoutConstraint.activate([
      belgi.widthAnchor.constraint(equalToConstant: 112), belgi.heightAnchor.constraint(equalToConstant: 112),
      u.centerXAnchor.constraint(equalTo: centerXAnchor), u.centerYAnchor.constraint(equalTo: centerYAnchor),
    ])
  }

  required init?(coder: NSCoder) { fatalError("init(coder:) ishlatilmaydi") }

  func ket() {
    isUserInteractionEnabled = false
    UIView.animate(withDuration: 0.18, animations: { self.alpha = 0 }, completion: { _ in self.removeFromSuperview() })
  }
}
