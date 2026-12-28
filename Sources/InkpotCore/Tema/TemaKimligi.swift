import Foundation

/// Seçilebilen temalar. Ham değer `UserDefaults`'taki (`tema`) ve yedekteki değerdir: değişmez.
public enum TemaKimligi: String, CaseIterable, Codable, Sendable, Identifiable {
    case aksam, pul, kitap, afis, sahne

    public static let varsayilan: TemaKimligi = .aksam

    /// Kayıtlı değer; bilinmeyen (daha yeni bir sürümün teması) ya da `nil` varsayılana döner.
    public init(kayitli: String?) {
        self = kayitli.flatMap(TemaKimligi.init(rawValue:)) ?? .varsayilan
    }

    /// Bilinmeyen ad çözmeyi bozmaz: yedek okunur kalır.
    public init(from decoder: Decoder) throws {
        self.init(kayitli: try decoder.singleValueContainer().decode(String.self))
    }

    public var id: String { rawValue }

    public var ad: String {
        switch self {
        case .aksam: "Akşam"
        case .pul: "Pul"
        case .kitap: "Açık kitap"
        case .afis: "Afiş"
        case .sahne: "Sahne"
        }
    }

    /// Görünüm sekmesindeki tek cümle.
    public var aciklama: String {
        switch self {
        case .aksam: "Deniz fenerli gece kasabasında, her metnin bir kapısı var."
        case .pul: "Yeşil masada okudukça büyüyen bir pul duvarı."
        case .kitap: "Kenarında resimler olan iki sayfalık açık bir kitap."
        case .afis: "Her kelimeyi dev harfli, canlı renkli bir afiş yapar."
        case .sahne: "Her seferinde tek cümle, ortada kocaman bir resim."
        }
    }

    /// Sistem açık görünümdeyken bile koyu kalır.
    public var hepKoyu: Bool { self == .aksam }
}
