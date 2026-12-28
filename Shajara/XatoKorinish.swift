import UIKit

final class XatoKorinish: UIView {

  enum Holat { case internetYoq, ulanmoqda, saytOchilmadi }
  var holat: Holat = .internetYoq { didSet { yangila() } }
  var qaytaUrinish: (() -> Void)?
  private let sarlavha = UILabel()
  private let izoh = UILabel()
  private let tugma = UIButton(type: .system)

  override init(frame: CGRect) {
    super.init(frame: frame)
    backgroundColor = UIColor(named: "Fon")

    let belgi = UIImageView(image: UIImage(systemName: "wifi.slash"))
    belgi.tintColor = UIColor(red: 0x2f / 255.0, green: 0x5d / 255.0, blue: 0x50 / 255.0, alpha: 1)
    belgi.contentMode = .scaleAspectFit
    belgi.translatesAutoresizingMaskIntoConstraints = false
    belgi.heightAnchor.constraint(equalToConstant: 56).isActive = true

    sarlavha.font = .preferredFont(forTextStyle: .title2)
    sarlavha.adjustsFontForContentSizeCategory = true
    sarlavha.textAlignment = .center
    sarlavha.numberOfLines = 0

    izoh.font = .preferredFont(forTextStyle: .body)
    izoh.adjustsFontForContentSizeCategory = true
    izoh.textColor = .secondaryLabel
    izoh.textAlignment = .center
    izoh.numberOfLines = 0

    tugma.titleLabel?.font = .preferredFont(forTextStyle: .headline)
    tugma.backgroundColor = UIColor(red: 0x2f / 255.0, green: 0x5d / 255.0, blue: 0x50 / 255.0, alpha: 1)
    tugma.setTitleColor(.white, for: .normal)
    tugma.layer.cornerRadius = 14
    tugma.contentEdgeInsets = UIEdgeInsets(top: 14, left: 28, bottom: 14, right: 28)
    tugma.addTarget(self, action: #selector(bosildi), for: .touchUpInside)

    let ustun = UIStackView(arrangedSubviews: [belgi, sarlavha, izoh, tugma])
    ustun.axis = .vertical
    ustun.alignment = .center
    ustun.spacing = 16
    ustun.setCustomSpacing(28, after: izoh)
    ustun.translatesAutoresizingMaskIntoConstraints = false
    addSubview(ustun)
    NSLayoutConstraint.activate([
      ustun.centerYAnchor.constraint(equalTo: centerYAnchor),
      ustun.leadingAnchor.constraint(equalTo: layoutMarginsGuide.leadingAnchor, constant: 8),
      ustun.trailingAnchor.constraint(equalTo: layoutMarginsGuide.trailingAnchor, constant: -8),
    ])
    yangila()
  }

  required init?(coder: NSCoder) { fatalError("init(coder:) ishlatilmaydi") }

  override var isHidden: Bool {
    didSet { if !isHidden { yangila() } }
  }

  private func yangila() {
    switch holat {
    case .internetYoq: sarlavha.text = Matn.internetYoq; izoh.text = Matn.internetKutish
    case .ulanmoqda: sarlavha.text = Matn.ulanmoqda; izoh.text = Matn.oziUrinadi
    case .saytOchilmadi: sarlavha.text = Matn.saytOchilmadi; izoh.text = Matn.oziUrinadi
    }
    tugma.setTitle(Matn.qaytaUrinish, for: .normal)
  }

  @objc private func bosildi() {
    qaytaUrinish?()
  }
}
