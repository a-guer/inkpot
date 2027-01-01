#if canImport(CoreGraphics)
import CoreGraphics
#endif
import Foundation

/// Pul temasında Kitaplık'ın kart ızgarası ve bir kartın içi. Ölçüler pt, y aşağı; ızgaranın kökeni ilk satırın
/// üstünde, pencerenin sol kenarındadır (`izgaraUstu`).
///
/// 1440'ta üç sütun, 452×310 kart, 18 yatay ve 20 dikey ara. Sütun sayısı genişliğe uyar, kart sütunu doldurur;
/// bütün kartlar eşit boydadır. Geçersiz genişlikte tek sütun ve boş çerçeveler.
public struct PulKitaplikDuzeni: Equatable, Sendable {
    /// Bir karttaki en çok pul.
    public static let enCokPul = 3

    /// Sayfa pencerenin 76. noktasında başlar: bölümün sekmeleri, altında büyük sayı ve getirme düğmeleri (`basSatiri`),
    /// sonra `izgaraPayi` kadar boşluk. Sekmeler ızgarayı taslaktaki 228'den 22 pt aşağı indirir.
    public static let sayfaUstu: CGFloat = 76
    public static let sekmeSatiri: CGFloat = 42
    public static let basSatiri: CGFloat = 104
    public static let izgaraPayi: CGFloat = 28
    /// Açılış şeridi ve panel kapalıyken ızgaranın penceredeki yeri.
    public static var izgaraUstu: CGFloat { sayfaUstu + sekmeSatiri + basSatiri + izgaraPayi }

    public let sutun: Int
    /// Satır sayısı; metin yoksa 0.
    public let satir: Int
    /// Her kartın ölçüsü.
    public let kart: CGSize
    public let aralikX: CGFloat = 18
    public let aralikY: CGFloat = 20
    /// Karttaki pulun ölçüsü (15×19 diş); en çok 120 geniş, dar kartta üçü de sığacak kadar küçülür.
    public let pul: CGSize
    /// Kart içinde (kökeni kartın sol üst köşesi) başlık, kaynak ve yüzde alanı: pulların altı. 106 pt; taslak
    /// yazılarıyla iki satır başlık (25 pt) ve alt satır sığar, görünüm uzun başlığı iki satırda keser.
    public let yaziAlani: CGRect
    /// Izgaranın yüksekliği, kenar payı olmadan; metin yoksa 0.
    public let toplamYukseklik: CGFloat

    private let kenar: CGFloat

    /// - Parameters:
    ///   - genislik: Pencere içeriğinin genişliği, pt (iki yandaki 24'lük paylar dahil).
    ///   - adet: Kart sayısı; eksi değer 0 sayılır.
    public init(genislik: CGFloat, adet: Int) {
        let g = pulOlcusu(CGSize(width: genislik, height: 1)).width
        let n = max(0, adet)
        let yan = min(24, g / 10)
        kenar = yan
        let ic = g - 2 * yan
        let s = max(1, Int(((ic + aralikX) / (452 + aralikX)).rounded()))
        sutun = s
        satir = n == 0 ? 0 : (n - 1) / s + 1
        guard g > 0 else {
            kart = .zero; pul = .zero; yaziAlani = .zero; toplamYukseklik = 0
            return
        }
        let en = (ic - CGFloat(s - 1) * aralikX) / CGFloat(s)
        let icPay = min(20, en / 4)
        let pulEni = min(120, max(0, (en - 2 * icPay - 2 * Self.pulAraligi) / 3))
        pul = CGSize(width: pulEni, height: pulEni * 19 / 15)
        let yaziUstu = Self.pulUstu + pul.height + 15
        let yaziBoyu: CGFloat = 106
        yaziAlani = CGRect(x: icPay, y: yaziUstu, width: en - 2 * icPay, height: yaziBoyu)
        kart = CGSize(width: en, height: yaziUstu + yaziBoyu + 18)
        toplamYukseklik = satir == 0 ? 0 : CGFloat(satir) * (kart.height + aralikY) - aralikY
    }

    /// Asıl / Kolay seçimi (36 pt yüksek) olan kartta seçimin yeri: tek satır başlığın altı, boş kalan ikinci satır. Kart
    /// uzamaz; altında kaynak ve yüzde satırına 37 pt kalır.
    public var secimAlani: CGRect {
        CGRect(x: yaziAlani.minX, y: yaziAlani.minY + 33, width: min(yaziAlani.width, 264), height: 36)
    }

    private static let pulAraligi: CGFloat = 14
    private static let pulUstu: CGFloat = 19

    /// `sira`'ncı kartın ızgaradaki çerçevesi; eksi sıra 0 sayılır.
    public func cerceve(_ sira: Int) -> CGRect {
        let i = max(0, sira)
        return CGRect(x: kenar + CGFloat(i % sutun) * (kart.width + aralikX),
                      y: CGFloat(i / sutun) * (kart.height + aralikY), width: kart.width, height: kart.height)
    }

    /// Kart içindeki pulların çerçeveleri (kökeni kartın sol üst köşesi), 14 arayla kartın ortasına dizili.
    /// `adet` 0…3'e kısılır: metnin resimli kelimesi üçten azsa kalanlar yine ortalanır.
    public func pulCerceveleri(adet: Int) -> [CGRect] {
        let n = min(max(adet, 0), Self.enCokPul)
        guard n > 0 else { return [] }
        let adim = pul.width + Self.pulAraligi
        let sol = (kart.width - CGFloat(n) * adim + Self.pulAraligi) / 2
        return (0..<n).map {
            CGRect(x: sol + CGFloat($0) * adim, y: Self.pulUstu, width: pul.width, height: pul.height)
        }
    }
}
