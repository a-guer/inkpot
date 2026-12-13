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
}
