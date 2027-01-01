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

    /// Sözcüklerin yeri. Yan yana duranların arasında en az 10 pt kalır.
    public func yerler(_ r: CGRect) -> [CGRect] {
        func pay(_ ust: CGFloat, _ sag: CGFloat, _ alt: CGFloat, _ sol: CGFloat) -> CGRect {
            CGRect(x: r.minX + sol, y: r.minY + ust, width: max(r.width - sol - sag, 0), height: max(r.height - ust - alt, 0))
        }
        let (w, h) = (r.width, r.height)
        return switch self {
        case .yanYana: [pay(14, w * 0.5 + 5, 0, 7), pay(14, 7, 0, w * 0.5 + 5)]
        case .capraz: [pay(24, w * 0.34, 34, 8), pay(56, 8, 6, w * 0.34)]
        case .ufuk: [pay(14, 30, h * 0.48, 34), pay(h * 0.56, 24, 4, 24)]
        case .ikiDaire: [pay(12, w * 0.5 + 6, 0, 6), pay(12, 6, 0, w * 0.5 + 6)]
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
        self.punto = (min(boy, enUzun) * 2).rounded(.down) / 2
        yerler = Array(yuz.yerler(alan).prefix(sozcukler.count))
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
        let (w, h) = (Double(yer.width), Double(yer.height)), p = s.split(separator: " ").map(String.init)
        func olcek(_ x: Double) -> Double { x > 0 ? w / x : .infinity }
        let tek = min(olcek(en(s)), h / satir)
        guard p.count > 1 else { return tek }
        return (1..<p.count).reduce(tek) { enIyi, i in
            max(enIyi, min(olcek(max(en(p[..<i].joined(separator: " ")), en(p[i...].joined(separator: " ")))), h / (2 * satir)))
        }
    }
}

/// Alıştırmadaki boşluğun çizgisi kaç boşluk karakteridir: en az `enAz` pt, yazının kendi boşluğuna (`birim`, pt) göre.
public func boslukSayisi(enAz: Double, birim: Double) -> Int {
    guard birim > 0, birim.isFinite else { return 8 }
    return max(Int((enAz / birim).rounded(.up)), 1)
}
