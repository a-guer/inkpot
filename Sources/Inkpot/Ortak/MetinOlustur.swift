#if os(macOS)
import Foundation
import InkpotCore

/// Ham metinden yeni bir `Metin` kurar; boş ya da yalnız boşluk olan metinde nil.
/// `baslik` (web sayfasının kendi başlığı) verilip doluysa ilk satırın yerine o kullanılır, `metinBasligi`'nin
/// 60 karakter kuralıyla kısaltılır. `adres` web bağlantısının (son) adresidir (`Metin.adres`).
func metinOlustur(_ ham: String, kaynak: MetinKaynagi, tarih: Date = Date(), baslik: String? = nil,
                  adres: String? = nil) -> Metin? {
    let temiz = ham.trimmingCharacters(in: .whitespacesAndNewlines)
    guard !temiz.isEmpty else { return nil }
    let sayfalar = sayfalaraBol(temiz)
    guard !sayfalar.isEmpty else { return nil }
    let verilen = baslik.map { metinBasligi($0) } ?? ""
    return Metin(baslik: verilen.isEmpty ? metinBasligi(temiz) : verilen, kaynak: kaynak, sayfalar: sayfalar,
                 eklenme: tarih, adres: adres)
}
#endif
