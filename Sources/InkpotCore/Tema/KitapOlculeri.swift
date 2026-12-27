#if canImport(CoreGraphics)
import CoreGraphics
#endif
import Foundation

/// Karttaki "nasıl kurulmuş" satırının ölçüsü (pt): parçalar yan yana, aralarında "+".
public struct KitapParcaOlcusu: Equatable, Sendable {
    /// Parça resminin kenarı.
    public let simge: CGFloat
    /// Bir parçanın sütunu: resim, altında yazı ve anlamı (uzun yazı burada küçülür ya da iki satır olur).
    public let birim: CGFloat
    /// "+" işaretinin yeri ve iki yanındaki boşluk.
    public let arti: CGFloat
    public let ara: CGFloat
    /// Parçalar tek satıra sığar; sığmazsa satır sarar.
    public let tekSatir: Bool

    /// `adet` parçanın `genislik`'e tek satırda sığdığı en büyük ölçü; hiçbiri sığmazsa en küçüğü (`tekSatir` yanlış).
    /// Taslaktaki ölçü (104 pt resim) iki parçada 342 pt ister.
    public init(adet: Int, genislik: CGFloat) {
        let n = CGFloat(max(adet, 1))
        let yer = genislik.isFinite ? genislik : 0
        // Resim, sütun, "+", ara.
        let adaylar: [(CGFloat, CGFloat, CGFloat, CGFloat)] = [
            (104, 148, 22, 12), (84, 124, 20, 9), (64, 98, 18, 6), (52, 78, 16, 3),
        ]
        let son = adaylar[adaylar.count - 1]
        let uyan = adaylar.first { n * $0.1 + (n - 1) * ($0.2 + 2 * $0.3) <= yer }
        let s = uyan ?? son
        simge = s.0; birim = s.1; arti = s.2; ara = s.3
        tekSatir = uyan != nil
    }
}

public extension KitapDuzeni {
    /// Okunan metnin boyu, okurun seçtiği boyut varsayılandayken (pt). Taslakta 25; dar sütunda biraz küçülür (satırda
    /// yeterince sözcük kalsın), büyük sayfada biraz büyür.
    var okumaYazisi: CGFloat {
        if metinSutunu < 330 { return 23 }
        if metinSutunu < 360 { return 24 }
        return olcek > 1 ? (25 * (1 + (olcek - 1) * 0.6)).rounded() : 25
    }

    /// Metnin başlığı (pt): taslakta 42; uzun başlık küçülür ki sayfayı doldurmasın.
    func baslikBoyu(harf: Int) -> CGFloat {
        let taban: CGFloat = switch harf {
        case ...36: 42
        case ...64: 36
        case ...110: 30
        default: 26
        }
        return (taban * min(max(olcek, 0.8), 1.25)).rounded()
    }
}
