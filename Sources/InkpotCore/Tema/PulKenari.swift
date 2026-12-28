#if canImport(CoreGraphics)
import CoreGraphics
#endif
import Foundation

/// Pul teması ölçülerinin ortak süzgeci: bir kenarı sıfır, eksi, sayı değil ya da bir milyon pt'den büyük olan
/// ölçü boş sayılır (SwiftUI'nin "sınırsız" önerisi `greatestFiniteMagnitude` de olabilir; `Int`'e sığmaz).
func pulOlcusu(_ o: CGSize) -> CGSize {
    let gecerli = 0.0.nextUp...1_000_000
    return gecerli.contains(o.width) && gecerli.contains(o.height) ? o : .zero
}

/// Delikli kenar yolunun bir adımı. SwiftUI `Path`'e bire bir çevrilir (`move`, `addLine`, `addCurve`,
/// `closeSubpath`); yay yönü sorusu kalmasın diye yaylar kübik eğridir. Birim pt, y aşağı.
public enum PulYolu: Equatable, Sendable {
    case tasi(CGPoint)
    case cizgi(CGPoint)
    case egri(CGPoint, kontrol1: CGPoint, kontrol2: CGPoint)
    case kapat
}

/// Bir posta pulunun geometrisi: delikli dış kenar, içindeki renkli yüzey, resim ve kelime alanları.
/// Bütün ölçüler pt, köken pulun sol üst köşesi, y aşağı.
///
/// Çentikler köşelerden başlayıp her kenarda tam sayıda dişle biter. Taslak pulu: 120×144, adım 8, 15×18 diş.
/// Geçersiz ölçüde (kenarı sıfır, eksi, sonsuz ya da bir milyon pt'den büyük) her şey boştur (`yol` ve `centikler` boş dizi).
public struct PulKenari: Equatable, Sendable {
    /// Yatay ve dikey kenardaki diş sayısı (3…500); geçersiz ölçüde 0.
    public let disX: Int
    public let disY: Int
    /// Komşu iki çentik merkezinin arası, pt: `disX · adimX` tam genişlik, `disY · adimY` tam yüksekliktir.
    /// `PulDuvari.pul` ve `PulKitaplikDuzeni.pul` ölçülerinde (75 pt ve daha geniş pul) ikisi eşittir.
    public let adimX: CGFloat
    public let adimY: CGFloat
    /// Çentik dairesinin yarıçapı, pt (kısa adımın 0,34'ü; komşu çentikler değmez).
    public let yaricap: CGFloat
    /// Çentik merkezleri: sol üst köşeden saat yönünde, köşeler dahil, yinelenmez.
    public let centikler: [CGPoint]
    /// Beyaz kenarın içindeki renkli yüzey: her yandan bir diş adımı içeride.
    public let yuzey: CGRect
    /// Kare resim alanı, `yuzey`'in içinde. Etiket varsa üste yaslı ve etiketten ayrı, yoksa ortada.
    public let resim: CGRect
    /// Kelimenin alanı (sola yaslı, tek satır): `yuzey`'in içinde, resmin altında. 60 pt ve daha dar ya da iki parçanın
    /// sığmayacağı kadar basık pulda `nil`.
    public let etiket: CGRect?
    /// Etiketin yazı boyu, pt: genişliğin onda biri, en az 12. Uzun kelimeyi görünüm `minimumScaleFactor` ile sığdırır.
    public let yaziBoyu: CGFloat

    private let olcu: CGSize

    /// - Parameters:
    ///   - olcu: Pulun dış ölçüsü, pt.
    ///   - hedefAdim: İstenen diş adımı, pt; tam sayıda diş için kenar başına en yakın değere yuvarlanır.
    ///     Verilmezse ya da geçersizse kısa kenarın 1/15'i, en az 5 pt.
    public init(olcu istenen: CGSize, hedefAdim: CGFloat? = nil) {
        let o = pulOlcusu(istenen)
        olcu = o
        yaziBoyu = max(12, o.width * 0.1)
        guard o.width > 0 else {
            disX = 0; disY = 0; adimX = 0; adimY = 0; yaricap = 0; centikler = []
            yuzey = .zero; resim = .zero; etiket = nil
            return
        }
        let hedef = hedefAdim.flatMap { $0.isFinite && $0 > 0 ? $0 : nil } ?? max(5, min(o.width, o.height) / 15)
        func dis(_ kenar: CGFloat) -> Int { Int(min(max((kenar / hedef).rounded(), 3), 500)) }
        let nx = dis(o.width), ny = dis(o.height)
        let ax = o.width / CGFloat(nx), ay = o.height / CGFloat(ny)
        disX = nx; disY = ny; adimX = ax; adimY = ay
        yaricap = min(ax, ay) * 0.34
        var c: [CGPoint] = []
        c.reserveCapacity(2 * (nx + ny))
        for i in 0..<nx { c.append(CGPoint(x: CGFloat(i) * ax, y: 0)) }
        for i in 0..<ny { c.append(CGPoint(x: o.width, y: CGFloat(i) * ay)) }
        for i in 0..<nx { c.append(CGPoint(x: o.width - CGFloat(i) * ax, y: o.height)) }
        for i in 0..<ny { c.append(CGPoint(x: 0, y: o.height - CGFloat(i) * ay)) }
        centikler = c

        let y = CGRect(x: ax, y: ay, width: o.width - 2 * ax, height: o.height - 2 * ay)
        yuzey = y
        // Taslakta etiket yüzeyin solundan 7/104, altından 4/128 içeride.
        let satir = yaziBoyu * 1.25
        let etiketUstu = y.maxY - y.height / 32 - satir
        let bosluk = etiketUstu - y.minY
        let etiketVar = o.width > 60 && bosluk >= y.width / 2
        let kenar = min(y.width, etiketVar ? bosluk : y.height) * 0.975
        resim = CGRect(x: y.midX - kenar / 2, y: etiketVar ? y.minY : y.midY - kenar / 2, width: kenar, height: kenar)
        let icPay = y.width * 7 / 104
        etiket = etiketVar ? CGRect(x: y.minX + icPay, y: etiketUstu, width: y.width - 2 * icPay, height: satir) : nil
    }

    /// Pulun delikli dış çizgisi, saat yönünde kapalı tek yol. Hem dolgu hem gölge hem de isabet alanı içindir.
    public var yol: [PulYolu] {
        guard disX > 0 else { return [] }
        let kappa: CGFloat = 0.552_284_749_8
        let r = yaricap
        var sonuc: [PulYolu] = [.tasi(CGPoint(x: r, y: 0))]
        func cizgi(_ m: CGPoint, _ u: CGPoint) {
            sonuc.append(.cizgi(CGPoint(x: m.x + r * u.x, y: m.y + r * u.y)))
        }
        /// `m` merkezli dairede `u` yönünden `v` yönüne (birim vektörler) çeyrek yay.
        func ceyrek(_ m: CGPoint, _ u: CGPoint, _ v: CGPoint) {
            sonuc.append(.egri(CGPoint(x: m.x + r * v.x, y: m.y + r * v.y),
                               kontrol1: CGPoint(x: m.x + r * (u.x + kappa * v.x), y: m.y + r * (u.y + kappa * v.y)),
                               kontrol2: CGPoint(x: m.x + r * (v.x + kappa * u.x), y: m.y + r * (v.y + kappa * u.y))))
        }
        // Kenarlar sırayla: üst, sağ, alt, sol. Bir sonraki kenarın yönü aynı zamanda bu kenarda içerisidir.
        let yonler = [CGPoint(x: 1, y: 0), CGPoint(x: 0, y: 1), CGPoint(x: -1, y: 0), CGPoint(x: 0, y: -1)]
        var i = 0
        for (k, yon) in yonler.enumerated() {
            let ters = CGPoint(x: -yon.x, y: -yon.y), ic = yonler[(k + 1) % 4]
            let sayi = k % 2 == 0 ? disX : disY
            for j in 1..<sayi {
                let m = centikler[i + j]
                cizgi(m, ters)
                ceyrek(m, ters, ic)
                ceyrek(m, ic, yon)
            }
            i += sayi
            let kose = centikler[i % centikler.count]
            cizgi(kose, ters)
            ceyrek(kose, ters, ic)
        }
        sonuc.append(.kapat)
        return sonuc
    }

    /// Taslaktaki ince "dikiş": yüzeyin hemen dışında, çentiklerle hizalı kısa çizgiler (zemin renginde, soluk
    /// doldurulur). Artık süstür; pulun beyaz kenarında kalır, yüzeye değmez.
    public var dikisler: [CGRect] {
        guard disX > 0 else { return [] }
        let a = min(adimX, adimY), boy = a * 0.36, en = a * 0.09
        let ustY = adimY * 0.68 - en / 2, solX = adimX * 0.68 - en / 2
        var sonuc: [CGRect] = []
        for k in 1..<disX {
            let x = CGFloat(k) * adimX - boy / 2
            sonuc.append(CGRect(x: x, y: ustY, width: boy, height: en))
            sonuc.append(CGRect(x: x, y: olcu.height - ustY - en, width: boy, height: en))
        }
        for k in 1..<disY {
            let y = CGFloat(k) * adimY - boy / 2
            sonuc.append(CGRect(x: solX, y: y, width: en, height: boy))
            sonuc.append(CGRect(x: olcu.width - solX - en, y: y, width: en, height: boy))
        }
        return sonuc
    }
}
