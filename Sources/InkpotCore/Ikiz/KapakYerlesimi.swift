#if canImport(CoreGraphics)
import CoreGraphics
#endif
import Foundation

/// Hazır metnin kapağının deseni (`KapakDeseni.desen`); `tek`, zıddı olmayan sözcüğün dairesi.
public enum KapakYuzu: Int, CaseIterable, Sendable {
    case yanYana, capraz, ufuk, ikiDaire, tek

    /// Sözcükler yan yana durur: her birine kapağın yarısından azı kalır.
    public var yanda: Bool { self == .yanYana || self == .ikiDaire }

    /// Yan yana sığmayan uzun çiftin deseni: aynı renkler, sözcükler alt alta.
    var altAlta: KapakYuzu {
        switch self {
        case .yanYana: .capraz
        case .ikiDaire: .ufuk
        case .capraz, .ufuk, .tek: self
        }
    }

    /// `ikiDaire`nin daireleri: yanlardan taşar, ikincisi ilkinin üstüne biner.
    public static func daireler(_ r: CGRect) -> [CGRect] {
        let cap = r.width * 0.62, tasma = r.width * 0.07
        return [r.minX - tasma, r.maxX + tasma - cap].map { CGRect(x: $0, y: r.midY - cap / 2, width: cap, height: cap) }
    }

    /// Sözcüklerin yeri. Yan yana duranların arasında en az 10 pt kalır; iki dairede her sözcük kendi renginin görünen
    /// kısmında ortalıdır.
    public func yerler(_ r: CGRect) -> [CGRect] {
        func pay(_ ust: CGFloat, _ sag: CGFloat, _ alt: CGFloat, _ sol: CGFloat) -> CGRect {
            CGRect(x: r.minX + sol, y: r.minY + ust, width: max(r.width - sol - sag, 0), height: max(r.height - ust - alt, 0))
        }
        let (w, h) = (r.width, r.height)
        return switch self {
        case .yanYana: [pay(14, w * 0.5 + 5, 0, 7), pay(14, 7, 0, w * 0.5 + 5)]
        case .capraz: [pay(24, w * 0.34, 34, 8), pay(56, 8, 6, w * 0.34)]
        case .ufuk: [pay(14, 30, h * 0.48, 34), pay(h * 0.56, 24, 4, 24)]
        case .ikiDaire:
            {
                let sinir = Self.daireler(r)[1].minX - r.minX
                return [pay(12, w - sinir + 6, 0, 6), pay(12, 6, 0, sinir + 6)]
            }()
        case .tek: [pay(22, w * 0.14, 2, w * 0.14)]
        }
    }
}

/// Kapağın yazısı: çiftin iki yanı aynı puntodadır, zıtlık boydan değil sözcükten gelir.
public struct KapakYerlesimi: Equatable, Sendable {
    public let yuz: KapakYuzu
    public let punto: Double
    /// Sözcüklerin yerleri, sırayla.
    public let yerler: [CGRect]
    /// Sözcüklerin yazılışı: bölünen öbekte satır sonu vardır. Çiftin bir yanı bölünüyorsa öbür öbek de bölünür
    /// ("get / stronger", "get / weaker").
    public let yazilar: [String]

    /// Yan yana bundan küçük kalan çift alt alta yazılır.
    private static let enKucuk = 16.0
    private static let satir = 1.2

    /// `en`: sözcüğün 1 puntodaki eni.
    public init(desen: Int, sozcukler: [String], boyut: CGSize, en: (String) -> Double) {
        let alan = CGRect(origin: .zero, size: boyut)
        func punto(_ yuz: KapakYuzu) -> Double {
            zip(sozcukler, yuz.yerler(alan)).map { Self.sigan($0, $1.size, en) }.min() ?? 0
        }
        let enUzun = Self.boy(sozcukler.map(\.count).max() ?? 0)
        var yuz = sozcukler.count < 2 ? KapakYuzu.tek : KapakYuzu(rawValue: desen) ?? .yanYana
        var boy = punto(yuz)
        if yuz.yanda, min(boy, enUzun) < Self.enKucuk {
            let oteki = punto(yuz.altAlta)
            if oteki > boy { (yuz, boy) = (yuz.altAlta, oteki) }
        }
        self.yuz = yuz
        let son = (min(boy, enUzun) * 2).rounded(.down) / 2
        self.punto = son
        let yerler = Array(yuz.yerler(alan).prefix(sozcukler.count))
        self.yerler = yerler
        let bolunen = zip(sozcukler, yerler).contains { $0.contains(" ") && en($0) * son > Double($1.width) }
        yazilar = zip(sozcukler, yerler).map { s, yer in
            guard bolunen, let b = Self.bolunus(s, yer.size, en), b.punto >= son else { return s }
            return b.yazi
        }
    }

    /// Uzun sözcük, yeri olsa da küçük yazılır.
    private static func boy(_ harf: Int) -> Double {
        switch harf {
        case ...6: 25
        case ...9: 21
        case ...13: 17
        default: 14
        }
    }

    /// Yere sığan en büyük punto; öbek iki satıra da bölünebilir.
    private static func sigan(_ s: String, _ yer: CGSize, _ en: (String) -> Double) -> Double {
        max(min(olcek(en(s), yer), Double(yer.height) / satir), bolunus(s, yer, en)?.punto ?? 0)
    }

    private static func olcek(_ en: Double, _ yer: CGSize) -> Double { en > 0 ? Double(yer.width) / en : .infinity }

    /// Öbeğin en büyük yazıldığı iki satırlık bölünüşü; tek sözcükte nil.
    private static func bolunus(_ s: String, _ yer: CGSize, _ en: (String) -> Double) -> (yazi: String, punto: Double)? {
        let p = s.split(separator: " ").map(String.init)
        return (1..<max(p.count, 1)).map { i in
            let (a, b) = (p[..<i].joined(separator: " "), p[i...].joined(separator: " "))
            return (a + "\n" + b, min(olcek(max(en(a), en(b)), yer), Double(yer.height) / (2 * satir)))
        }.max { $0.1 < $1.1 }
    }
}

/// Alıştırmadaki boşluğun çizgisi kaç boşluk karakteridir: en az `enAz` pt, yazının kendi boşluğuna (`birim`, pt) göre.
public func boslukSayisi(enAz: Double, birim: Double) -> Int {
    guard birim > 0, birim.isFinite else { return 8 }
    return max(Int((enAz / birim).rounded(.up)), 1)
}
