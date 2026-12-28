#if canImport(CoreGraphics)
import CoreGraphics
#endif
import Foundation

/// Afişteki dev kelimenin boyu.
public struct AfisKelimeBoyu: Equatable, Sendable {
    public enum Karar: String, Sendable {
        /// En büyük puntoda tek satıra sığdı.
        case sigar
        /// Tek satır, küçültüldü.
        case kucult
        /// Öbek bir boşluktan iki satıra bölündü.
        case kir
        /// En küçük punto da sığmıyor: yazı ayrıca `sikisma` kadar ölçeklenir. Öbek yine iki satır olabilir
        /// (`satir`, `kirilma`).
        case sikistir
    }

    /// Punto, pt; `enAz`…`enCok`.
    public let punto: CGFloat
    /// 1 ya da 2. Satır aralığı punto × 0,95.
    public let satir: Int
    /// Puntonun üstüne uygulanan ölçek (0…1]; yalnız `.sikistir`de 1'den küçük.
    public let sikisma: CGFloat
    /// İkinci satırın başladığı sözcüğün sırası; tek satırda `nil`.
    public let kirilma: Int?
    public let karar: Karar

    /// Kelimenin kapladığı yükseklik, pt; `afisIcYerlesimi`'ne verilir.
    public var yukseklik: CGFloat { punto * sikisma * afisSatirOrani * CGFloat(satir) }
}

/// Dev yazının satır yüksekliği ÷ punto.
private let afisSatirOrani: CGFloat = 0.95

/// Dev kelimenin puntosu. `sozcukEnleri`: öbeğin boşluklardan ayrılmış sözcüklerinin `olcuPuntosu`ndaki
/// ölçülmüş enleri, `boslukEni` aynı puntoda bir boşluk; `genislik`×`yukseklik` alan (`afisKelimeAlani`), pt.
///
/// Tek satır yeğlenir; öbek yalnız iki satırda punto 1,2 kattan çok büyüyorsa bölünür. Sözcüğün içinden
/// bölünmez: tek uzun sözcük `enAz`a kadar küçülür, sonra sıkışır. Punto yarım puntoya aşağı yuvarlanır.
/// Ölçü yoksa `enCok` (yüksekliğin izin verdiği kadar); alan geçersizse `enAz`, sıkışmasız.
public func afisKelimeBoyu(sozcukEnleri: [CGFloat], boslukEni: CGFloat, olcuPuntosu: CGFloat, genislik: CGFloat,
                           yukseklik: CGFloat, enCok: CGFloat = 106, enAz: CGFloat = 34) -> AfisKelimeBoyu {
    let alt = max(1, enAz), ust = max(alt, enCok)
    guard genislik.isFinite, yukseklik.isFinite, genislik > 0, yukseklik > 0 else {
        return AfisKelimeBoyu(punto: alt, satir: 1, sikisma: 1, kirilma: nil, karar: .kucult)
    }
    let olculu = olcuPuntosu.isFinite && olcuPuntosu > 0
    let em = sozcukEnleri.map { olculu && $0.isFinite && $0 > 0 ? $0 / olcuPuntosu : 0 }
    let bosluk = olculu && boslukEni.isFinite && boslukEni > 0 ? boslukEni / olcuPuntosu : 0
    func en(_ r: Range<Int>) -> CGFloat { em[r].reduce(0, +) + CGFloat(max(0, r.count - 1)) * bosluk }
    /// Sınırsız sığan punto.
    func sigan(_ enGenis: CGFloat, _ satir: CGFloat) -> CGFloat {
        let y = yukseklik / (afisSatirOrani * satir)
        return enGenis > 0 ? min(y, genislik / enGenis) : y
    }

    let tek = sigan(en(0..<em.count), 1)
    var iki: (punto: CGFloat, yer: Int)?
    if em.count > 1 {
        for yer in 1..<em.count {
            let p = sigan(max(en(0..<yer), en(yer..<em.count)), 2)
            if p > (iki?.punto ?? 0) { iki = (p, yer) }
        }
    }
    let bolunur = iki.map { min($0.punto, ust) > min(tek, ust) * 1.2 } ?? false
    let ham = bolunur ? (iki?.punto ?? tek) : tek
    let punto = min(ust, max(alt, (ham * 2).rounded(.down) / 2))
    let sikisma = min(1, ham / punto)
    return AfisKelimeBoyu(
        punto: punto, satir: bolunur ? 2 : 1, sikisma: sikisma, kirilma: bolunur ? iki?.yer : nil,
        karar: sikisma < 1 ? .sikistir : bolunur ? .kir : punto < ust ? .kucult : .sigar)
}

/// Boşluksuz (ya da bölünmesi istenmeyen) kelime için kısa yol: `olculenEn`, kelimenin `olcuPuntosu`ndaki eni.
public func afisKelimeBoyu(olculenEn: CGFloat, olcuPuntosu: CGFloat, genislik: CGFloat, yukseklik: CGFloat,
                           enCok: CGFloat = 106, enAz: CGFloat = 34) -> AfisKelimeBoyu {
    afisKelimeBoyu(sozcukEnleri: [olculenEn], boslukEni: 0, olcuPuntosu: olcuPuntosu, genislik: genislik,
                   yukseklik: yukseklik, enCok: enCok, enAz: enAz)
}
