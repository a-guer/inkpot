#if canImport(CoreGraphics)
import CoreGraphics
#endif
import Foundation

/// Pul duvarı: okuma sayfasının sağındaki alanda sütunlara dizilmiş `adet` pul. Ölçüler pt; köken alanın
/// (kaydırılan içeriğin) sol üst köşesi, y aşağı. Kenar payları içeriğin parçasıdır: gölgeler kırpılmaz.
///
/// Taslak: 700×800 alanda 5 sütun, 120×144 pul, yatay 11 ve dikey 14 ara, 25 pul tam sığar. Sütun sayısı
/// genişlikle artar, pul sütunu doldurur; geniş alanda pul da büyür (en çok ~1,5 kat). Her genişlikte en az bir
/// sütun vardır. Geçersiz ölçülü alanda pullar sıfır boylu, yükseklik 0'dır.
public struct PulDuvari: Equatable, Sendable {
    /// Kenar payları, pt (300 pt'den dar alanda yan paylar orantılı küçülür).
    public static let ustPay: CGFloat = 8, altPay: CGFloat = 16, solPay: CGFloat = 22, sagPay: CGFloat = 34

    /// Duvardaki pul sayısı (eksi değer 0 sayılır).
    public let adet: Int
    public let sutun: Int
    /// Dolu satır sayısı; pul yoksa 0.
    public let satir: Int
    /// Bir pulun ölçüsü: 15×18 diş, yani yükseklik genişliğin 1,2 katı.
    public let pul: CGSize
    public let aralikX: CGFloat = 11
    public let aralikY: CGFloat = 14
    /// Kaydırılan içeriğin yüksekliği, kenar payları dahil; pul yoksa yalnız paylar.
    public let toplamYukseklik: CGFloat
    /// Alana kaydırmadan tam sığan yer sayısı (dolu ya da boş).
    public let gorunenYuva: Int
    /// Az pul varken soluk boş yuva çizilebilecek yerler (`cerceve(_:)`), son puldan sonra başlar; pullar alanı
    /// dolduruyorsa ya da taşıyorsa boş aralık. Yuvalar `toplamYukseklik`'e girmez ama hep alanın içindedir.
    public var bosYuvalar: Range<Int> { adet..<max(adet, gorunenYuva) }

    private let sol: CGFloat

    /// - Parameters:
    ///   - alan: Duvarın görünen alanı, pt (`PulOkuDuzeni.duvar`'ın ölçüsü). Yükseklik yalnız `gorunenYuva`'yı etkiler.
    ///   - adet: Pul sayısı.
    public init(alan: CGSize, adet: Int) {
        let o = pulOlcusu(alan)
        let n = max(0, adet)
        self.adet = n
        let payOrani = min(1, o.width / 300)
        sol = Self.solPay * payOrani
        let ic = o.width - (Self.solPay + Self.sagPay) * payOrani
        // Büyük pencerede pul da biraz büyür: yalnız sütun eklenseydi duvar kum gibi ince dişlere dönerdi.
        let hedef = 120 * min(max((ic / 644).squareRoot(), 1), 1.4)
        let s = max(1, Int(((ic + aralikX) / (hedef + aralikX)).rounded()))
        sutun = s
        satir = n == 0 ? 0 : (n - 1) / s + 1
        let g = max(0, (ic - CGFloat(s - 1) * aralikX) / CGFloat(s))
        pul = CGSize(width: g, height: g * 18 / 15)
        guard g > 0 else {
            toplamYukseklik = 0
            gorunenYuva = 0
            return
        }
        toplamYukseklik = Self.ustPay + Self.altPay
            + (satir == 0 ? 0 : CGFloat(satir) * (pul.height + aralikY) - aralikY)
        let sigan = ((o.height - Self.ustPay - Self.altPay + aralikY + 0.001) / (pul.height + aralikY)).rounded(.down)
        gorunenYuva = Int(min(max(sigan, 0), 10_000)) * s
    }

    /// `sira`'ncı pulun çerçevesi; sıra soldan sağa, yukarıdan aşağı. `adet`'ten büyük sıra da geçerlidir
    /// (boş yuva); eksi sıra 0 sayılır.
    public func cerceve(_ sira: Int) -> CGRect {
        let i = max(0, sira)
        return CGRect(x: sol + CGFloat(i % sutun) * (pul.width + aralikX),
                      y: Self.ustPay + CGFloat(i / sutun) * (pul.height + aralikY),
                      width: pul.width, height: pul.height)
    }

    /// Dikdörtgenle (içerik koordinatında) ortak alanı olan pulların artan sıraları; kenar kenara değmek
    /// sayılmaz. Pencere koordinatındaki dikdörtgen (`PulOkuDuzeni.kart`) önce `duvar.origin` çıkarılıp kaydırma
    /// miktarı eklenerek çevrilir. Çok pulda yalnız görünenleri çizmek ve açık kartın örttüğü pulları VoiceOver'dan gizlemek için;
    /// iş, dönen pul sayısıyla orantılıdır. Boş ya da geçersiz dikdörtgende boş.
    public func ortusen(_ r: CGRect) -> [Int] {
        let (x0, x1, y0, y1) = (r.minX, r.maxX, r.minY, r.maxY)
        guard adet > 0, pul.width > 0, !x0.isNaN, !x1.isNaN, !y0.isNaN, !y1.isNaN else { return [] }
        func dizin(_ konum: CGFloat, _ adim: CGFloat, _ enCok: Int) -> Int {
            Int(min(max((konum / adim).rounded(.down), 0), CGFloat(min(enCok, 1 << 50))))
        }
        let adimX = pul.width + aralikX, adimY = pul.height + aralikY
        let s0 = dizin(y0 - Self.ustPay, adimY, satir - 1), s1 = dizin(y1 - Self.ustPay, adimY, satir - 1)
        let k0 = dizin(x0 - sol, adimX, sutun - 1), k1 = dizin(x1 - sol, adimX, sutun - 1)
        guard s0 <= s1, k0 <= k1 else { return [] }
        var sonuc: [Int] = []
        for s in s0...s1 {
            for k in k0...k1 {
                let i = s * sutun + k
                guard i < adet else { break }
                let c = cerceve(i)
                if min(c.maxX, x1) - max(c.minX, x0) > 0.001, min(c.maxY, y1) - max(c.minY, y0) > 0.001 {
                    sonuc.append(i)
                }
            }
        }
        return sonuc
    }
}
