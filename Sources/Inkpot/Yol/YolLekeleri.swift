#if os(macOS)
import Foundation
import SwiftUI

/// Kararlı, 0…1 arası sayı: aynı ev hep aynı evdir.
func yolRasgelesi(_ n: Double) -> Double {
    let x = sin(n * 127.1 + 11.7) * 43758.5453
    return x - x.rounded(.down)
}

/// Lamba ışığının önceden çizilmiş üç lekesi: baş, taşa düşen ışık, sudaki iz. Yürürken her karede yüzlerce ışık konur;
/// degrade ya da bulanıklık yerine hazır resim kullanılır.
@MainActor
enum YolLekeleri {
    static let isik = resim(YolLekesi.halka(boy: 192, renk: (255, 214, 138),
                                            [(0, 0.5), (0.1, 0.46), (0.2, 0.32), (0.38, 0.14), (0.64, 0.04), (1, 0)]))
    static let tas = resim(YolLekesi.halka(boy: 128, renk: (255, 203, 122), [(0, 0.62), (0.3, 0.36), (0.65, 0.1), (1, 0)]))
    static let su = resim(YolLekesi.su(boy: 192))

    private static func resim(_ l: YolLekesi) -> Image {
        let bilgi = CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue)
        guard let uzay = CGColorSpace(name: CGColorSpace.sRGB), let veri = CGDataProvider(data: Data(l.pikseller) as CFData),
              let cg = CGImage(width: l.boy, height: l.boy, bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: l.boy * 4, space: uzay,
                               bitmapInfo: bilgi, provider: veri, decode: nil, shouldInterpolate: true, intent: .defaultIntent)
        else { return Image(size: CGSize(width: 1, height: 1)) { _ in } }
        return Image(decorative: cg, scale: 1)
    }
}

/// Lekenin pikselleri: sRGB, saydamlıkla çarpılmış RGBA.
struct YolLekesi {
    typealias Renk = (r: Double, g: Double, b: Double)
    let boy: Int
    let pikseller: [UInt8]

    /// Ortadan dışa sönen yuvarlak ışık. `duraklar`: yarıçapın oranı ve saydamlık.
    static func halka(boy: Int, renk: Renk, _ duraklar: [(yer: Double, alfa: Double)]) -> YolLekesi {
        let orta = Double(boy) / 2
        return YolLekesi(boy: boy, renk: renk) { x, y in
            let u = hypot(x - orta, y - orta) / orta
            guard let i = duraklar.firstIndex(where: { $0.yer >= u }) else { return 0 }
            guard i > 0 else { return duraklar[0].alfa }
            let (a, b) = (duraklar[i - 1], duraklar[i])
            return a.alfa + (b.alfa - a.alfa) * (u - a.yer) / (b.yer - a.yer)
        }
    }

    /// Suda kırılan ışık: aşağı indikçe genişleyip seyrelen yatay parçalar.
    static func su(boy: Int) -> YolLekesi {
        let b = Double(boy), olcek = b / 128
        let parcalar = (0..<15).map { i in
            let s = Double(i)
            return (x: b / 2 + (yolRasgelesi(s + 40) - 0.5) * b * 0.022 * s, y: (3 + s * 8.2) * olcek,
                    en: b * (0.14 + 0.022 * s) * (0.75 + 0.5 * yolRasgelesi(s + 3)), kalin: (2.9 - 0.09 * s) * olcek,
                    alfa: 0.62 * (1 - s / 15))
        }
        return YolLekesi(boy: boy, renk: (255, 220, 150)) { x, y in
            var gecen = 1.0
            for p in parcalar where abs(y - p.y) < p.kalin + 1 && abs(x - p.x) < p.en {
                let u = abs(x - p.x) / p.en, yari = p.kalin * (1 - u * u).squareRoot()
                // Kenar bir piksel yumuşar.
                let kaplama = min(max(yari - abs(y - p.y) + 0.5, 0), 1)
                gecen *= 1 - p.alfa * (1 - u) * kaplama
            }
            return 1 - gecen
        }
    }

    private init(boy: Int, renk: Renk, alfa: (Double, Double) -> Double) {
        var p = [UInt8](repeating: 0, count: boy * boy * 4)
        for y in 0..<boy {
            for x in 0..<boy {
                let (fx, fy) = (Double(x) + 0.5, Double(y) + 0.5), a = alfa(fx, fy), i = (y * boy + x) * 4
                guard a > 0 else { continue }
                p[i] = UInt8((renk.r * a).rounded())
                p[i + 1] = UInt8((renk.g * a).rounded())
                p[i + 2] = UInt8((renk.b * a).rounded())
                p[i + 3] = UInt8((255 * a).rounded())
            }
        }
        self.boy = boy
        pikseller = p
    }
}
#endif
