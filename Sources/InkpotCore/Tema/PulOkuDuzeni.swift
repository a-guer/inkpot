#if canImport(CoreGraphics)
import CoreGraphics
#endif
import Foundation

/// Pul temasında Oku ekranının çerçeveleri. Ölçüler pt; köken pencere içeriğinin sol üst köşesi, y aşağı.
///
/// - **Geniş** (≥ 1080): solda beyaz sayfa (1440'ta 716, oranı korunur, en çok 900), sağda kalan alanın
///   tamamında pul duvarı; kelime kartı duvarın ortasında durur.
/// - **Dar** (< 1080): sayfa tam genişlik, duvar yok (`nil`); kart sayfanın ortasında üst katmandır.
///
/// Sayfa ile duvar bitişik ama ayrık alanlardır; aralarındaki 22 pt duvarın kendi sol payıdır.
/// Geçersiz pencere ölçüsünde bütün çerçeveler boştur.
public struct PulOkuDuzeni: Equatable, Sendable {
    /// Duvarın göründüğü en küçük pencere genişliği, pt.
    public static let genisEsigi: CGFloat = 1080
    /// Kartın taslaktaki ölçüsü: genişlik sabittir, yükseklik içerikle uzar.
    public static let kartOlcusu = CGSize(width: 402, height: 476)
    /// Kart bu ölçünün altına ancak alanın kendisi daha küçükse iner; önce kenar payı azalır.
    public static let kartEnAz = CGSize(width: 340, height: 360)

    public let genis: Bool
    /// Beyaz sayfa (köşe 14).
    public let sayfa: CGRect
    /// Sayfanın içerik alanı: başlık satırı, metin ve alt satır bunun içindedir. Metin satırı okunaklı kalsın diye
    /// en çok 760 pt; daha geniş sayfada ortalanır.
    public let sayfaIci: CGRect
    /// Pul duvarının görünen alanı (`PulDuvari(alan: duvar.size, …)`); dar pencerede `nil`.
    public let duvar: CGRect?

    /// - Parameters:
    ///   - pencere: Pencere içeriğinin ölçüsü, pt.
    ///   - ustPay: Sayfanın üstünde kalan yer (sekme satırı ve aralığı), pt. Taslakta 76; kabuk sekmeleri kendisi
    ///     ayırıyorsa 0 verilir. Pencereden büyükse pencereye kısılır; geçersizse 76.
    public init(pencere: CGSize, ustPay: CGFloat = 76) {
        let o = pulOlcusu(pencere)
        let ust = min(max(ustPay.isFinite ? ustPay : 76, 0), o.height)
        let kenar = min(24, o.width / 2)
        genis = o.width >= Self.genisEsigi
        let en = genis ? min(o.width * 716 / 1440, 900) : o.width - 2 * kenar
        let boy = max(0, o.height - ust - 24)
        sayfa = CGRect(x: kenar, y: ust, width: en, height: boy)
        let yan = min(max(min(max(62 * en / 716, 40), 62), (en - 760) / 2), en / 2)
        let dikey = min(1, boy / 120)
        sayfaIci = CGRect(x: kenar + yan, y: ust + 34 * dikey, width: en - 2 * yan, height: boy - 60 * dikey)
        duvar = genis ? CGRect(x: kenar + en, y: ust, width: o.width - kenar - en, height: boy) : nil
    }

    /// Kelime kartının çerçevesi, pencere koordinatında: genişte duvarın, darda sayfanın ortasında ve hep onun içinde.
    /// - Parameter icerikYuksekligi: Kartın içeriğinin istediği yükseklik, pt. Az içerik kartı 476'nın altına
    ///   indirmez; alana sığmayan içerik kart içinde kayar (alçak alanda kart 476'dan kısadır). Geçersiz değer 476
    ///   sayılır.
    public func kart(icerikYuksekligi: CGFloat = PulOkuDuzeni.kartOlcusu.height) -> CGRect {
        let alan = duvar ?? sayfa
        let (ust, alt, sol, sag): (CGFloat, CGFloat, CGFloat, CGFloat) = duvar == nil
            ? (12, 12, 12, 12) : (PulDuvari.ustPay, PulDuvari.altPay, PulDuvari.solPay, PulDuvari.sagPay)
        /// Paylar düşülmüş aralık; en az ölçüye yer kalmıyorsa paylar orantılı küçülür, en çok sıfıra dek.
        func aralik(_ bas: CGFloat, _ boy: CGFloat, _ once: CGFloat, _ sonra: CGFloat, enAz: CGFloat) -> (CGFloat, CGFloat) {
            let oran = min(max((boy - enAz) / (once + sonra), 0), 1)
            return (bas + once * oran, boy - (once + sonra) * oran)
        }
        let (x, en) = aralik(alan.minX, alan.width, sol, sag, enAz: Self.kartEnAz.width)
        let (y, boy) = aralik(alan.minY, alan.height, ust, alt, enAz: Self.kartEnAz.height)
        let istenen = icerikYuksekligi.isFinite ? max(icerikYuksekligi, Self.kartOlcusu.height) : Self.kartOlcusu.height
        let g = min(Self.kartOlcusu.width, en), h = min(istenen, boy)
        return CGRect(x: x + (en - g) / 2, y: y + (boy - h) / 2, width: g, height: h)
    }
}
