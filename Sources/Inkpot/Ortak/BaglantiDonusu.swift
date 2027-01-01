#if os(macOS)
import Foundation
import InkpotCore

/// Açık kelime kartının isteği.
struct KartIstegi: Equatable, Sendable {
    let anahtar: KelimeAnahtari
    let tur: SozcukTuru
    let cumle: String
    /// Tür çözümlenmiş sayfadan geldi mi (K14).
    let cozumlu: Bool
    /// Tıklanan sözcüğün metindeki biçimi; karta metin dışından girildiyse nil.
    var yuzey: String? = nil
    /// Tıklanan yerin eş/zıt işareti: sözcüğün hangi anlamda kullanıldığını söyler.
    var isaret: SozcukIsareti? = nil

    /// Aynı kartın isteği, metnin başka bir yerinden.
    func isaretli(_ isaret: SozcukIsareti?, yuzey: String?, cumle: String) -> KartIstegi {
        KartIstegi(anahtar: anahtar, tur: tur, cumle: cumle.isEmpty ? self.cumle : cumle, cozumlu: cozumlu, yuzey: yuzey, isaret: isaret)
    }

    /// Kelimeye tıklanınca kart (yeniden) istenir mi. Kartı zaten açık olan kelimede hayır; ancak kart çözümsüz açıldıysa
    /// ve sözcük artık çözümlüyse evet: ilk bakış ve "baktı" sinyali yalnız çözümlü istekte yazılır.
    static func gerekli(_ anahtar: KelimeAnahtari, cozumlu: Bool, acikKart: KelimeAnahtari?, istek: KartIstegi?) -> Bool {
        guard acikKart == anahtar else { return true }
        guard cozumlu, let istek, istek.anahtar == anahtar else { return false }
        return !istek.cozumlu
    }
}

/// Bağlantı geri gelince (ağ yolu açıldı, kuyrukta bir çizim başardı ya da geri çekilen bekleme doldu)
/// bağlantı yüzünden yarım kalan işlerin kendiliğinden yeniden denenmesi (tasarım §5.4).
enum BaglantiDonusu {
    /// Açık kart bağlantı yüzünden boş kaldıysa aynı istekle yeniden denenir.
    static func kartYenilenir(acikKart: KelimeAnahtari?, istek: KartIstegi?, hata: KartHatasi?) -> Bool {
        guard let acikKart, let istek, istek.anahtar == acikKart else { return false }
        return hata == .baglanti
    }

    /// Kart hatasından sonra kendiliğinden yeniden denemeye kadar bekleme (kuyruğun yoklamasıyla aynı
    /// geri çekilme: 15 sn → 60 sn → 5 dk). Yalnız bağlantı hatasında; diğerlerinde nil.
    static func kartBeklemesi(_ hata: KartHatasi, adim: Int) -> Duration? {
        hata == .baglanti ? GeriCekilme.aralik(adim) : nil
    }
}
#endif
