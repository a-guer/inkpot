import Foundation

/// Metnin sonundaki soru; seçenekler karışık sıradadır.
public struct AlistirmaSorusu: Identifiable, Equatable, Sendable {
    public let no: Int
    public let soru: String
    public let secenekler: [String]
    public let dogru: String
    public let aciklama: String

    public var id: Int { no }

    public init(no: Int, soru: String, secenekler: [String], dogru: String, aciklama: String) {
        self.no = no; self.soru = soru; self.secenekler = secenekler; self.dogru = dogru; self.aciklama = aciklama
    }
}

public struct AlistirmaSonucu: Equatable, Sendable {
    public let dogru: Int
    public let cevaplanan: Int

    public static let bos = AlistirmaSonucu(dogru: 0, cevaplanan: 0)

    public init(dogru: Int, cevaplanan: Int) { self.dogru = dogru; self.cevaplanan = cevaplanan }
}

public enum Alistirma {
    /// Seçeneklerin sırası buna bağlıdır, değiştirilmez. Her karakterden yalnız ilk UTF-16 birimi girer.
    private static func ozet(_ s: String) -> UInt32 {
        s.unicodeScalars.reduce(7) { $0 &* 31 &+ UInt32($1.utf16.first ?? 0) }
    }

    /// Karıştırma tohumludur: aynı soru hep aynı sırayla gelir.
    private static func kararliKaristir(_ dizi: [String], tohum: String) -> [String] {
        dizi.enumerated().map { (sira: $0.offset, anahtar: ozet("\(tohum)\($0.offset)\($0.element)"), deger: $0.element) }
            .sorted { ($0.anahtar, $0.sira) < ($1.anahtar, $1.sira) }.map(\.deger)
    }

    /// Hazır kitaplık metinlerinde boştur.
    public static func sorular(_ k: HazirKayit) -> [AlistirmaSorusu] {
        k.q.enumerated().compactMap { no, q in
            q.secenekler.first.map {
                AlistirmaSorusu(no: no, soru: q.soru, secenekler: kararliKaristir(q.secenekler, tohum: "\(k.id)\(no)"), dogru: $0, aciklama: q.aciklama)
            }
        }
    }

    /// `metin`: seçimden sonra görünen kısa açıklama.
    public static func denetle(_ s: AlistirmaSorusu, yanit: String) -> (dogru: Bool, metin: String) {
        let dogru = yanit == s.dogru
        return (dogru, (dogru ? "Doğru. " : "Doğrusu: \(s.dogru). ") + s.aciklama)
    }

    /// `yanitlar`: soru no → seçilen yanıt. Yanıtlanmayan soru sayılmaz.
    public static func sonuc(_ s: [AlistirmaSorusu], yanitlar: [Int: String]) -> AlistirmaSonucu {
        let cevaplanan = s.filter { yanitlar[$0.no] != nil }
        return AlistirmaSonucu(dogru: cevaplanan.filter { yanitlar[$0.no] == $0.dogru }.count, cevaplanan: cevaplanan.count)
    }
}
