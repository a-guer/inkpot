import Foundation

/// Anlama yüzdesi söylenebilir mi: tarama yapılmış ya da bir kelimenin kaydı var. Değilse yüzde yalnız işlev sözcüklerinden
/// çıkardı ve herkese aynı, yanlış sayıyı gösterirdi.
public func yuzdeBilinir(_ anlik: OgrenmeAnligi) -> Bool { (anlik.tarama?.esik ?? 0) > 0 || !anlik.kayitlar.isEmpty }

/// Çözümlenmemiş hazır metnin anlayış tahmini, ağsız: derlemede çıkarılan sıklık bantları ile kullanıcının tarama eşiği ve
/// kayıtları. Kurallar `anlayis`'ınkidir: işlev sözcüğü bilinir, özel ad ve sayı girmez, listede olmayan sözcük bilinmez.
/// Bantların bilinen payı kurulurken bir kez hesaplanır; anlık değişince yenisi kurulur.
public struct YuzdeTahmini: Sendable {
    private let metinler: [String: [Int]]
    private let paylar: [Double]

    public init(bantlar: BantTablosu, anlik: OgrenmeAnligi, siklik: SiklikListesi?) {
        metinler = bantlar.metinler
        paylar = Self.bilinenPaylar(bantlar.sinirlar, anlik, siklik)
    }

    /// Bandın bilinen payı: eşiğe kadarki sıralar bilinir; kaydı olan kelimede kaydın durumu eşikten önce gelir
    /// (`OgrenmeAnligi.durum` ile aynı kural). Payda bandın bütün lemmalarıdır.
    private static func bilinenPaylar(_ sinirlar: [Int], _ anlik: OgrenmeAnligi, _ siklik: SiklikListesi?) -> [Double] {
        let esik = anlik.tarama?.esik ?? 0
        let altlar = [0] + sinirlar.dropLast()
        var bilinen = zip(altlar, sinirlar).map { alt, ust in min(max(esik - alt, 0), ust - alt) }
        if let siklik {
            var gorulen = Set<Int>()
            for kayit in anlik.kayitlar.values {
                // Phrasal verb'ün sırası fiilininkidir ama fiili bildirmez.
                guard let durum = kayit.durum, !kayit.anahtar.lemma.contains(" "), let sira = siklik.sira(kayit.anahtar.lemma),
                      let bant = sinirlar.firstIndex(where: { sira <= $0 }), (durum != .yeni) != (sira <= esik),
                      gorulen.insert(sira).inserted else { continue }
                bilinen[bant] += durum == .yeni ? -1 : 1
            }
        }
        return zip(bilinen, zip(altlar, sinirlar)).map { n, sinir in Double(n) / Double(max(sinir.1 - sinir.0, 1)) }
    }

    /// `Anlayis.yuzde` ile aynı kural; metin hazır değilse nil.
    public func yuzde(_ ikizId: String) -> Int? {
        guard let satir = metinler[ikizId], satir.count >= 3 else { return nil }
        let bantlar = zip(satir.dropFirst(3), paylar)
        let toplam = satir[0] + satir[2] + satir.dropFirst(3).reduce(0, +)
        if toplam == 0 { return nil }
        let bilinen = bantlar.reduce(Double(satir[0])) { $0 + Double($1.0) * $1.1 }
        return bilinen == Double(toplam) ? 100 : min(99, Int((100 * bilinen / Double(toplam)).rounded()))
    }

    /// Metinlerin yüzdelerinin ortalaması (yoldaki durak); hiçbiri bilinmiyorsa nil.
    public func ortalama(_ ids: [String]) -> Int? {
        let y = ids.compactMap(yuzde)
        return y.isEmpty ? nil : Int((Double(y.reduce(0, +)) / Double(y.count)).rounded())
    }
}
