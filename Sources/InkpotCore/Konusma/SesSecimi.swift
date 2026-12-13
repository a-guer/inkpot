import Foundation

public enum SesKalitesi: Int, Comparable, Sendable {
    case varsayilan = 1, gelismis = 2, premium = 3

    public static func < (a: SesKalitesi, b: SesKalitesi) -> Bool { a.rawValue < b.rawValue }

    public var ad: String {
        switch self {
        case .varsayilan: "Basit"
        case .gelismis: "Geliştirilmiş"
        case .premium: "Premium"
        }
    }
}

public struct SesBilgisi: Equatable, Identifiable, Sendable {
    public let id: String
    public let ad: String
    public let dil: String
    public let kalite: SesKalitesi

    public init(id: String, ad: String, dil: String, kalite: SesKalitesi) {
        self.id = id
        self.ad = ad
        self.dil = dil
        self.kalite = kalite
    }
}

public enum SesRehberi: Equatable, Sendable {
    case sesYok, dahaIyisiVar

    public var baslik: String {
        switch self {
        case .sesYok: "İngilizce ses yüklü değil"
        case .dahaIyisiVar: "Daha doğal bir ses var"
        }
    }

    public var metin: String {
        switch self {
        case .sesYok: "Dinlemek için Mac'ine bir İngilizce ses indir. Bir kez yapılır, birkaç dakika sürer."
        case .dahaIyisiVar: "Şu anki İngilizce ses basit kalitede. Geliştirilmiş ya da Premium bir ses çok daha doğal okur."
        }
    }

    /// Başlığın yanındaki SF Symbol.
    public var simge: String {
        switch self {
        case .sesYok: "speaker.slash"
        case .dahaIyisiVar: "waveform"
        }
    }

    /// Sistem Ayarları adımları; son adım seçilen ölçünün dilini adlandırır.
    public func adimlar(olcun: Olcun) -> [String] {
        ["Sistem Ayarları'nı aç",
         "Erişilebilirlik › Seslendirilen İçerik",
         "Sistem sesi › Sesleri Yönet…",
         "\(olcun.sistemSesDili) altından bir ses indir; Premium en doğalıdır"]
    }
}

public enum SesSecimi {
    private static func dil(_ v: SesBilgisi) -> String { v.dil.lowercased().replacingOccurrences(of: "_", with: "-") }

    /// `en` ile başlayan sesler: seçili ölçün, öbür ölçün, diğer `en-*`; her grupta kalite azalan, sonra ad.
    public static func ingilizceSesler(_ s: [SesBilgisi], olcun: Olcun) -> [SesBilgisi] {
        let secili = olcun.dilKodu.lowercased()
        let obur = (olcun == .gb ? Olcun.us : Olcun.gb).dilKodu.lowercased()
        func grup(_ v: SesBilgisi) -> Int { dil(v) == secili ? 0 : (dil(v) == obur ? 1 : 2) }
        return s.filter { dil($0) == "en" || dil($0).hasPrefix("en-") }.sorted { a, b in
            if grup(a) != grup(b) { return grup(a) < grup(b) }
            if a.kalite != b.kalite { return a.kalite > b.kalite }
            return a.ad.localizedCaseInsensitiveCompare(b.ad) == .orderedAscending
        }
    }

    /// Tercih İngilizce listedeyse o, değilse listenin ilki (seçili ölçün önce).
    public static func sec(_ s: [SesBilgisi], tercih: String?, olcun: Olcun) -> SesBilgisi? {
        let liste = ingilizceSesler(s, olcun: olcun)
        if let tercih, let v = liste.first(where: { $0.id == tercih }) { return v }
        return liste.first
    }

    /// İngilizce ses yoksa `.sesYok`; en iyisi basitse `.dahaIyisiVar`; değilse `nil`.
    public static func durum(_ s: [SesBilgisi], olcun: Olcun) -> SesRehberi? {
        let liste = ingilizceSesler(s, olcun: olcun)
        guard let enIyi = liste.map(\.kalite).max() else { return .sesYok }
        return enIyi == .varsayilan ? .dahaIyisiVar : nil
    }
}

public enum KonusmaHizi: String, Codable, CaseIterable, Sendable {
    case yavas, normal

    public static let varsayilan = KonusmaHizi.yavas

    public var oran: Float {
        switch self {
        case .yavas: 0.42
        case .normal: 0.5
        }
    }

    public var ad: String {
        switch self {
        case .yavas: "Yavaş"
        case .normal: "Normal"
        }
    }
}
