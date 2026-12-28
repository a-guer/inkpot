#if canImport(CoreGraphics)
import CoreGraphics
#endif
import Foundation

/// Akşam sahnesinin renkleri (`0xRRGGBB`), taslaktan. Yazı ve denetim renkleri `TemaPaleti`'ndedir.
public enum AksamBoya {
    /// Gökyüzü geçişi, yukarıdan ufka.
    public static let gok: [UInt32] = [0x12203F, 0x22476F, 0x5F7FA0, 0xF2B48A]
    /// Su geçişi, ufuktan aşağı.
    public static let su: [UInt32] = [0x3F6488, 0x0D1330]
    /// Ev gövdeleri; sırayla döner.
    public static let duvarlar: [UInt32] = [0xC9727A, 0x5E86B8, 0xD9A65B, 0x6FA08E, 0xA07BB0, 0xE0C7A2, 0x7C93C9, 0xB8705A]
    /// Pencere çerçevesi, korniş, fener gövdesi, tentenin açık şeridi, madalyon halkası.
    public static let krem: UInt32 = 0xF3EEE2
    /// Yanan pencere, vitrin, kapı tokmağı, fener lambası.
    public static let isik: UInt32 = 0xFFC95C
    /// Açık tonlu yanan pencere, ışık hüzmesi, sudaki parıltı.
    public static let acikIsik: UInt32 = 0xFFE09A
    /// Sönük pencere ve kapı.
    public static let karanlik: UInt32 = 0x1B2146
    /// Üçgen çatı ve baca.
    public static let cati: UInt32 = 0x2A2342
    /// Tentenin ve fenerin kırmızısı.
    public static let kirmizi: UInt32 = 0xC4524A
    public static let tepe: UInt32 = 0x263B58
    public static let rihtim: UInt32 = 0x6E6A72
}

/// SwiftUI `Path`'ine bire bir çevrilen yol (pt, sol üst köşe başlangıç, y aşağı).
public struct AksamYolu: Equatable, Sendable {
    public enum Parca: Equatable, Sendable {
        case basla(CGPoint)
        case cizgi(CGPoint)
        /// `addQuadCurve(to: son, control: kontrol)`.
        case egri(kontrol: CGPoint, son: CGPoint)
        /// `addCurve(to: son, control1: k1, control2: k2)`.
        case kubik(k1: CGPoint, k2: CGPoint, son: CGPoint)
        case kapat
    }

    public let parcalar: [Parca]

    init(_ parcalar: [Parca]) { self.parcalar = parcalar }

    /// Köşeleri verilen kapalı çokgen.
    init(cokgen: [CGPoint]) {
        parcalar = cokgen.enumerated().map { $0.offset == 0 ? .basla($0.element) : .cizgi($0.element) } + [.kapat]
    }

    /// Bütün noktaları (eğrilerin denetim noktaları dahil) saran dikdörtgen; boş yolda sıfır.
    public var cerceve: CGRect {
        let n = parcalar.flatMap { p -> [CGPoint] in
            switch p {
            case .basla(let a), .cizgi(let a): [a]
            case .egri(let k, let s): [k, s]
            case .kubik(let a, let b, let s): [a, b, s]
            case .kapat: []
            }
        }
        guard let x0 = n.map(\.x).min(), let x1 = n.map(\.x).max(),
              let y0 = n.map(\.y).min(), let y1 = n.map(\.y).max() else { return .zero }
        return CGRect(x: x0, y: y0, width: x1 - x0, height: y1 - y0)
    }
}

/// `x`'i `alt...ust`'e kırpar; sayı değilse `alt`.
func aksamKirp(_ x: CGFloat, _ alt: CGFloat, _ ust: CGFloat) -> CGFloat {
    x.isNaN ? alt : min(max(x, alt), max(alt, ust))
}

extension SabitUretec {
    /// `[0, 1)`; standart kitaplığın `random(in:)`'ine bağlı değildir, sürümle değişmez.
    mutating func birim() -> CGFloat { CGFloat(Double(next() >> 11) / 9_007_199_254_740_992) }

    mutating func arasi(_ a: CGFloat, _ b: CGFloat) -> CGFloat { a + (b - a) * birim() }

    /// `secenekler` boş olmamalı.
    mutating func sec<T>(_ secenekler: [T]) -> T {
        secenekler[min(Int(birim() * CGFloat(secenekler.count)), secenekler.count - 1)]
    }
}
