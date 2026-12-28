#if canImport(CoreGraphics)
import CoreGraphics
#endif
import Foundation

/// Öğrenilmiş kelimenin pulundaki posta damgası: iç içe iki daire ve sağında üç dalgalı çizgi. Ölçüler pt,
/// köken pulun sol üst köşesi, y aşağı. Yalnız çizgiyle çizilir (taslakta #1F2B27, 0,5 saydamlık). Taslak 60 pt ve daha
/// dar pula damga vurmaz; buna görünüm karar verir.
///
/// Daireler hep pulun içindedir; dalgalar pulun içinde başlar ve bilerek sağ kenarı aşar: görünüm damgayı
/// `PulKenari.yol` ile kırpar. Geçersiz ölçüde yarıçaplar 0, `dalgalar` boştur.
public struct PulDamgasi: Equatable, Sendable {
    /// İkinci dereceden eğri parçası (`Path.addQuadCurve(to: bitis, control: kontrol)`).
    public struct Egri: Equatable, Sendable {
        public let bitis: CGPoint
        public let kontrol: CGPoint
    }

    /// Soldan sağa bir dalga: tepe, çukur, tepe.
    public struct Dalga: Equatable, Sendable {
        public let baslangic: CGPoint
        public let egriler: [Egri]
    }

    /// İki dairenin ortak merkezi.
    public let merkez: CGPoint
    public let disYaricap: CGFloat
    public let icYaricap: CGFloat
    public let cizgiKalinligi: CGFloat
    /// Yukarıdan aşağı üç dalga.
    public let dalgalar: [Dalga]

    /// - Parameter pul: Pulun dış ölçüsü, pt. Damga genişliğe göre ölçeklenir; basık pulda yüksekliğe sığar.
    public init(pul: CGSize) {
        let o = pulOlcusu(pul)
        // Taslağın çizimi 150×90 birimdir ve pulun sağ kenarı 112,5. birime denk gelir.
        let s = min(o.width / 150, o.height / 90)
        func nokta(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: o.width + (x - 112.5) * s, y: y * s) }
        merkez = nokta(50, 42)
        disYaricap = 30 * s
        icYaricap = 19 * s
        cizgiKalinligi = 2.5 * s
        let taban: [CGFloat] = s > 0 ? [24, 38, 52] : []
        dalgalar = taban.map { y in
            Dalga(baslangic: nokta(84, y), egriler: [
                Egri(bitis: nokta(108, y), kontrol: nokta(96, y - 8)),
                Egri(bitis: nokta(132, y), kontrol: nokta(120, y + 8)),
                Egri(bitis: nokta(156, y), kontrol: nokta(144, y - 8)),
            ])
        }
    }
}
