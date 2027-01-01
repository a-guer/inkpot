#if canImport(CoreGraphics)
import CoreGraphics
#endif
import Foundation

/// Bir sayfanın iç boşlukları (pt). `yan` hem sol hem sağdır.
public struct KitapIcBosluk: Equatable, Sendable {
    public let ust: CGFloat
    public let yan: CGFloat
    public let alt: CGFloat
}

/// Sağ kenardaki kurdele sekmenin yeri, pencere koordinatlarında (pt).
public struct KitapSekmesi: Equatable, Sendable {
    /// Çizilen kurdele: sayfanın kenarından başlar, ucu yığının altında kalır (yığından önce çizilir). Simge
    /// bu çerçevenin ortasındadır.
    public let cizim: CGRect
    /// Yığının dışında kalan, görünen ve tıklanan kısım; genişliği 900×600'den itibaren en az 44.
    public let gorunen: CGRect
}

/// Kıvrım gölgesinin yatay geçiş durağı: `konum` 0…1 (soldan), `saydamlik` 0…1; renk #1E232D.
public struct KitapKivrimDuragi: Equatable, Sendable {
    public let konum: Double
    public let saydamlik: Double
}

/// Açık kitap temasının yayılımı: masa, sayfa yığını, sayfalar, kıvrım, sekmeler ve iç boşluklar.
///
/// Bütün dikdörtgenler pencere koordinatlarındadır (pt, sol üst köşe 0,0) ve tam sayıdır (sayfaya sığsın diye
/// alçalan sekmeler dışında). 1440×900'de taslakla birebirdir. Kitap pencereyle büyür, sayfa 800×1000'i (tek sayfada 860×1000'i) aşmaz; artan yer masadır ve
/// kitap ortada durur. 900×600'den büyük her pencerede her şey pencerenin içindedir. Geçersiz ya da 360'tan
/// küçük bir kenar (ilk ölçüm geçişi) 360 sayılır: sonuç hep sonlu ve pozitiftir.
///
/// Çizim sırası: sekmeler, `yiginAlt` (#E4E4DF, gölge 0 30 60 %45), `yiginUst` (#F1F1ED), sayfalar, `kivrim`.
public struct KitapDuzeni: Equatable, Sendable {
    /// Bu genişlikten (pt) itibaren iki sayfa; altında tek sayfa.
    public static let genisEsigi: CGFloat = 1080
    /// Sayfaların ve yığının dış köşe yarıçapı (pt); sekmelerin sağ köşeleri `sekmeKosesi`.
    public static let sayfaKosesi: CGFloat = 6
    public static let sekmeKosesi: CGFloat = 8

    /// Pencere `genisEsigi`'nden dar: yalnız `solSayfa` vardır.
    public let tekSayfa: Bool
    /// Uygulama adının satırı; soldaki pencere düğmelerine 96 pt bırakır.
    public let ustSatir: CGRect
    /// Sayfa yığınının altta görünen iki kenarı: `yiginAlt` en altta ve en geniş.
    public let yiginAlt: CGRect
    public let yiginUst: CGRect
    /// Metnin sayfası; tek sayfada kitabın kendisi.
    public let solSayfa: CGRect
    /// Kartın ve İçindekiler'in sayfası; `solSayfa`'ya bitişik ve eş boyda. Tek sayfada nil.
    public let sagSayfa: CGRect?
    /// Orta kıvrımın gölgesi (tıklama almaz); tek sayfada sayfanın sol kenarında yarım gölge.
    public let kivrim: CGRect
    /// Yukarıdan aşağıya, istenen sayıda sekme.
    public let sekmeler: [KitapSekmesi]
    /// Taslağa göre ölçek (0,72…1,25): başlık, süs ve büyük yazılar için; 1440×900'de 1.
    public let olcek: CGFloat

    /// Okunan metnin iç boşlukları: `yan` kenar resimlerinin şeridini içerir, `alt` alttaki düğme satırını.
    public let metinIci: KitapIcBosluk
    /// Ortalı metin başlığının yan boşluğu (pt); sütundan geniştir.
    public let baslikYani: CGFloat
    /// Metin sütununun genişliği (pt).
    public let metinSutunu: CGFloat
    /// Dinle · yüzde · Kolaylaştır satırı.
    public let ayak: CGRect
    /// Kartın ve Kitaplık sayfalarının iç boşlukları (Kitaplık'ta üst: sol sayfa 44, İçindekiler 40).
    public let kartIci: KitapIcBosluk
    /// Karttaki zeminli büyük resim; alçak sayfada kısalır (en az 140, en çok 420).
    public let kartResmi: CGSize
    /// "Yeni bir sayfa aç"ın üstündeki resim: 3:2; alçak ya da çok geniş sayfada
    /// kısalır (120…420), görüntü kırpılarak doldurur.
    public let kitaplikResmi: CGSize

    /// Kenar resimlerinin şeridi ve sütunla arası (pt).
    private let serit: CGFloat
    private let ara: CGFloat

    /// - Parameters:
    ///   - pencere: içerik alanının boyu (pt).
    ///   - sekmeSayisi: 0 ve altı sekmesiz; sayfaya ya da Kasaba'nın ön vitrininin üstüne sığmayan sekmeler alçalır.
    ///   - seciliSekme: daha uzun çizilen sekmenin sırası; nil ya da aralık dışıysa hiçbiri.
    public init(pencere: CGSize, sekmeSayisi: Int = 4, seciliSekme: Int? = nil) {
        func kenar(_ x: CGFloat) -> CGFloat { x.isFinite ? min(max(x, 360), 100_000) : 360 }
        let gen = kenar(pencere.width).rounded(.down), yuk = kenar(pencere.height).rounded(.down)
        let tek = gen < Self.genisEsigi
        tekSayfa = tek
        // Pencere düğmelerinin ortası (26) ile aynı hizada.
        ustSatir = CGRect(x: 96, y: 4, width: gen - 120, height: 44)

        // Masa payı: sağda her zaman sekmelere yer kalır.
        let solPay = kitapAra(gen, 1080, 1440, 30, 80), sagPay = kitapAra(gen, 1080, 1440, 72, 80)
        let ustPay: CGFloat = 64, altPay = kitapAra(yuk, 600, 900, 24, 40)
        let bosGen = gen - solPay - sagPay, bosYuk = yuk - ustPay - altPay
        let g = tek ? min(bosGen, 860) : min((bosGen / 2).rounded(.down), 800)
        let y = min(bosYuk, 1000, (g * 1.6).rounded(.down))
        let kitapGen = tek ? g : 2 * g
        let sol = CGRect(x: solPay + ((bosGen - kitapGen) / 2).rounded(.down),
                         y: ustPay + ((bosYuk - y) / 2).rounded(.down), width: g, height: y)
        solSayfa = sol
        sagSayfa = tek ? nil : CGRect(x: sol.maxX, y: sol.minY, width: g, height: y)
        yiginUst = CGRect(x: sol.minX - 3, y: sol.minY + 4, width: kitapGen + 6, height: y)
        yiginAlt = CGRect(x: sol.minX - 6, y: sol.minY + 8, width: kitapGen + 12, height: y)

        let yarimKivrim = min(max((g * 60 / 640).rounded(), 40), 70)
        kivrim = tek ? CGRect(x: sol.minX, y: sol.minY, width: yarimKivrim, height: y)
                     : CGRect(x: sol.maxX - yarimKivrim, y: sol.minY, width: 2 * yarimKivrim, height: y)

        // Sekmeler sayfanın kenarından çıkar; pencerenin kenarına 8 pt kalır.
        let sagKenar = sol.minX + kitapGen
        let uzun = min(72, gen - sagKenar - 8), n = max(0, sekmeSayisi)
        let ilk = sol.minY + 56
        var adim = min(66, (y - 66) / CGFloat(max(n, 1))), boy = adim * 52 / 66
        // Kasaba'da sekmeler en öndeki vitrinin üstünde biter: alçak pencerede sıkışırlar (en az 44 boy, 6 ara; o da
        // sığmazsa sıkışmazlar). Her bölümde aynı yerdedirler ki bölüm değişince kaymasınlar.
        let yer = CGFloat(KasabaDuzeni.onCatiUstu(yukseklik: Double(yuk))) - 6 - ilk, aralik = CGFloat(n - 1)
        if n > 1, aralik * adim + boy > yer {
            let b = max(44, (yer * 52 / (66 * CGFloat(n) - 14)).rounded(.down)), a = ((yer - b) / aralik).rounded(.down)
            if a >= b + 6 { (adim, boy) = (min(adim, a), min(boy, b)) }
        }
        let sekmeAdimi = adim, sekmeBoyu = boy
        sekmeler = (0..<n).map { i in
            let cizim = CGRect(x: sagKenar, y: ilk + CGFloat(i) * sekmeAdimi,
                               width: i == seciliSekme ? uzun : uzun - 14, height: sekmeBoyu)
            return KitapSekmesi(cizim: cizim, gorunen: CGRect(x: cizim.minX + 6, y: cizim.minY,
                                                              width: cizim.width - 6, height: cizim.height))
        }
        olcek = min(max(min(g / 640, y / 796), 0.72), 1.25)

        serit = kitapAra(g, 480, 640, 72, 96)
        ara = kitapAra(g, 480, 640, 10, 22)
        let yan = kitapAra(g, 480, 640, 8, 16) + serit + ara
        metinIci = KitapIcBosluk(ust: kitapAra(y, 500, 796, 36, 54), yan: yan, alt: 72)
        baslikYani = yan - 60
        metinSutunu = g - 2 * yan
        let ayakPayi = kitapAra(g, 480, 640, 24, 40)
        ayak = CGRect(x: sol.minX + ayakPayi, y: sol.maxY - 62, width: g - 2 * ayakPayi, height: 44)
        let kartYani = kitapAra(g, 480, 640, 36, 56)
        kartIci = KitapIcBosluk(ust: kitapAra(y, 500, 796, 24, 36), yan: kartYani, alt: 28)
        let icGen = g - 2 * kartYani
        kartResmi = CGSize(width: icGen, height: min(max(y - 466, 140), 420))
        kitaplikResmi = CGSize(width: icGen, height: max(120, min((icGen * 2 / 3).rounded(), y - 444, 420)))
    }

    /// `kivrim`'in soldan sağa geçişi; tek sayfada yalnız sağ yarısı.
    public var kivrimDuraklari: [KitapKivrimDuragi] {
        let d: [(Double, Double)] = tekSayfa ? [(0, 0.2), (0.3, 0.05), (1, 0)]
                                             : [(0, 0), (0.35, 0.05), (0.5, 0.2), (0.65, 0.05), (1, 0)]
        return d.map { KitapKivrimDuragi(konum: $0.0, saydamlik: $0.1) }
    }

    /// Metin sütununun iki yanındaki resim şeritleri, **sütun koordinatlarında** (sütunun sol üstü 0,0).
    /// `yukseklik` (pt) metnin yüksekliği ile sayfada metne ayrılan yerin **büyüğüdür**: yalnız metnin
    /// yüksekliği verilirse bir iki satırlık metnin resimleri küçülür ya da hiç görünmez.
    public func kenarAlani(yukseklik: CGFloat) -> KitapKenarAlani {
        KitapKenarAlani(serit: serit, ara: ara, sutun: metinSutunu, yukseklik: yukseklik)
    }

    /// Bu yayılımın sayfasındaki İçindekiler listesi (`adet` metin).
    public func icindekiler(adet: Int) -> KitapIcindekiler {
        KitapIcindekiler(adet: adet, sayfaYuksekligi: solSayfa.height, genislik: kartResmi.width)
    }
}

/// `x`, `x0…x1` aralığında giderken `y0…y1` (tam sayıya yuvarlanmış); dışında uçlarda kalır.
private func kitapAra(_ x: CGFloat, _ x0: CGFloat, _ x1: CGFloat, _ y0: CGFloat, _ y1: CGFloat) -> CGFloat {
    let t = min(max((x - x0) / (x1 - x0), 0), 1)
    return (y0 + (y1 - y0) * t).rounded()
}
