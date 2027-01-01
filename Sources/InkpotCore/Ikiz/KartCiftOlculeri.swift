#if canImport(CoreGraphics)
import CoreGraphics
#endif
import Foundation

/// Sayfanın görülen kısmı (0…1), yalnız metne göre: altındaki metin sonunun boyu (`son`) paydadan düşer, yoksa metnin tamamı
/// görülmüşken sayfa yarım sayılırdı. `gorulenAlt`: görünen alanın alt kenarı, içeriğin koordinatında. Ölçü yokken 0.
public func metinOrani(gorulenAlt: Double, icerik: Double, son: Double) -> Double {
    let metin = icerik - max(son, 0)
    guard gorulenAlt.isFinite, metin.isFinite, metin > 0 else { return 0 }
    return min(max(gorulenAlt / metin, 0), 1)
}

/// Kartın kapalıyken gösterdiği eş ve zıt satırları: her grupta eş anlamlılar bir, zıtlar bir satır.
public func ciftSatirSayisi(_ gruplar: [KartCiftGrubu]) -> Int {
    gruplar.prefix(KartCiftleri.acikGrup).reduce(0) { $0 + ($1.es.isEmpty ? 0 : 1) + ($1.zit.isEmpty ? 0 : 1) }
}

/// Akşam'ın kartında kelimenin nasıl kurulduğunu anlatan bölüm.
public enum AksamKurulus: Equatable, Sendable {
    case yok
    /// Yalnız aynı aileden kelimelerin çipleri (sayısı).
    case aile(Int)
    /// Parça kutuları; altında ailesi de olabilir.
    case parcalar

    /// Üstündeki aralıkla tuttuğu boy. İki çip tek sıraya sığar, fazlası ikinci sıraya inebilir.
    var boy: Double {
        switch self {
        case .yok: 0
        case .aile(let n): n > 2 ? 88 : 48
        case .parcalar: 130
        }
    }
}

/// Akşam'ın yandaki kartında resmin dışındaki her şeyin (kelime, anlam, parçalar, eş ve zıtlar, ayak) tuttuğu boy.
/// `ciftSatiri`: `ciftSatirSayisi`.
public func aksamKartYazisi(kart: CGSize, kurulus: AksamKurulus, ciftSatiri: Int) -> Double {
    (kart.height < 700 ? 302 : 332) + kurulus.boy + (ciftSatiri > 0 ? 62 + 38 * Double(ciftSatiri) : 0)
}

/// Akşam'ın yandaki kartındaki yuvarlak resmin çapı. Taslak: 516 × 718 kartta 256. Alçak kartta resim, altındakiler
/// kaydırmadan sığacak kadar küçülür: en az 120, eş ve zıtlar da varsa 96. Dar kartta da küçülür.
public func aksamKartResmi(kart: CGSize, kurulus: AksamKurulus, ciftSatiri: Int) -> Double {
    let yazi = aksamKartYazisi(kart: kart, kurulus: kurulus, ciftSatiri: ciftSatiri)
    let sigan = min(256 * kart.height / 718, kart.width * 0.5, kart.height - yazi)
    return max(ciftSatiri > 0 ? 96 : 120, sigan).rounded()
}

/// Yürüyüşün çift kartında yazanlar. Cevapta Türkçesi öndedir; İngilizcesi yalnız fenere sığmayan karşılıklar varsa yazılır.
extension YuruyusCifti {
    /// Zıtta ↔, eş anlamlıda ≈.
    public var isaret: String { zit ? "↔" : "≈" }
    /// İşaretin okunuşu.
    public var isaretAdi: String { zit ? "zıddı" : "eş anlamlısı" }

    /// Doğru cevaplar; fenerde ilki yazar.
    public var arkalar: [String] {
        arka.split(separator: ",").map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
    }

    /// Eş anlamlıların Türkçesi çoğu zaman aynıdır: bir kez yazılır.
    private var turkceler: [String] { (onTr == arkaTr ? [onTr] : [onTr, arkaTr]).filter { !$0.isEmpty } }

    public var turkceSatiri: String? { turkceler.isEmpty ? nil : turkceler.joined(separator: " \(isaret) ") }

    public var ingilizceSatiri: String? {
        arkalar.count > 1 || turkceler.isEmpty ? arkalar.joined(separator: " · ") : nil
    }

    /// Açılan kartın VoiceOver cümlesi.
    public var okunan: String {
        ["\(on): \(isaretAdi) \(arkalar.joined(separator: ", "))", turkceler.joined(separator: ", "), not ?? ""]
            .filter { !$0.isEmpty }.joined(separator: ". ")
    }
}
