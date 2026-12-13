import Foundation

/// İngilizce ölçünü: İngiliz (en-GB) ya da Amerikan (en-US).
public enum Olcun: String, Codable, Sendable {
    case gb, us

    public var ad: String {
        switch self {
        case .gb: "İngiliz"
        case .us: "Amerikan"
        }
    }

    /// Sistem sesi dil kodu.
    public var dilKodu: String {
        switch self {
        case .gb: "en-GB"
        case .us: "en-US"
        }
    }

    /// Sistem Ayarları'nda ses dilinin adı.
    public var sistemSesDili: String {
        switch self {
        case .gb: "English (United Kingdom)"
        case .us: "English (United States)"
        }
    }
}

public extension Olcun {
    /// Kartın ölçün çipindeki kısa ad.
    var kisaAd: String {
        switch self {
        case .gb: "GB"
        case .us: "US"
        }
    }

    /// Öbür ölçün: kartın `okunus2`'si bunundur.
    var diger: Olcun { self == .gb ? .us : .gb }
}
