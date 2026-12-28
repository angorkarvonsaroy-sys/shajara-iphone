import Foundation

enum Matn {

  static var yozuv = Eslab.yozuv

  static func tanla(_ lotin: String, _ kirill: String, _ arab: String) -> String {
    switch yozuv {
    case "kirill": return kirill
    case "arab": return arab
    default: return lotin
    }
  }

  static var bekor: String { tanla("Bekor qilish", "Бекор қилиш", "بېکار قیلیش") }
  static var ha: String { tanla("Ha", "Ҳа", "هه") }
  static var yuklanmadi: String {
    tanla("Fayl yuklab olinmadi. Qayta urinib ko‘ring.", "Файл юклаб олинмади. Қайта уриниб кўринг.",
          "فیل یوکلب آلینمدی. قیته اورینیب کورینگ.")
  }
  static var internetYoq: String { tanla("Internet yo‘q", "Интернет йўқ", "اینتېرنېت یوق") }
  static var tekshiring: String {
    tanla("Internet ulanganini tekshirib, qayta urinib ko‘ring.", "Интернет уланганини текшириб, қайта уриниб кўринг.",
          "اینتېرنېت اولنگنینی تېکشیریب, قیته اورینیب کورینگ.")
  }

  static var internetKutish: String {
    tanla("Internet qaytishi bilan sahifa o‘zi ochiladi.", "Интернет қайтиши билан саҳифа ўзи очилади.", "اینتېرنېت قیتیشی بیلن سهیفه اوزی آچیلدی.")
  }
  static var yuklanmoqda: String { tanla("Yuklanmoqda…", "Юкланмоқда…", "یوکلنماقده…") }
  static var ulanmoqda: String { tanla("Ulanmoqda…", "Уланмоқда…", "اولنماقده…") }
  static var saytOchilmadi: String { tanla("Sayt hozir ochilmadi", "Сайт ҳозир очилмади", "سیت هازیر آچیلمدی") }
  static var oziUrinadi: String {
    tanla("Bir necha soniyada o‘zi qayta urinadi.", "Бир неча сонияда ўзи қайта уринади.", "بیر نېچه سانییده اوزی قیته اوریندی.")
  }
  static var shajaraniOching: String { tanla("Shajarani oching", "Шажарани очинг", "شجرنی آچینگ") }
  static var qaytaUrinish: String { tanla("Qayta urinish", "Қайта уриниш", "قیته اورینیش") }
}
