import Foundation

/// Bir belirtecin açık ve koyu görünümdeki rengi (`0xRRGGBB`).
public struct RenkCifti: Equatable, Sendable {
    public let acik: UInt32
    public let koyu: UInt32

    public init(acik: UInt32, koyu: UInt32) {
        self.acik = acik; self.koyu = koyu
    }
}

/// Temanın renk tablosu (spec: `docs/superpowers/specs/2026-12-27-temalar-design.md`).
/// `murekkep`, `ikincil`, `soluk` ve üç kelime rengi `sayfa` üstünde; `zeminYazi`, `zeminIkincil` `zemin`
/// üstünde; `dugmeYazi` `dugme` üstünde en az 4,5:1 (testle tutulur).
public struct TemaPaleti: Equatable, Sendable {
    public let zemin, zeminYazi, zeminIkincil, sayfa, murekkep, ikincil, soluk, dugme, dugmeYazi,
               sayilabilir, sayilamaz, duzensiz: RenkCifti
    /// Eş/zıt çiftin iki yanının izi: yazının altında `ciftIzi` opaklığında; üstündeki mürekkep en az 7:1 (testle tutulur).
    public let ciftA, ciftB: RenkCifti

    public static let ciftIzi = 0.45

    public static func palet(_ t: TemaKimligi) -> TemaPaleti {
        /// Açık / koyu aynı.
        func tek(_ r: UInt32) -> RenkCifti { RenkCifti(acik: r, koyu: r) }
        func cift(_ acik: UInt32, _ koyu: UInt32) -> RenkCifti { RenkCifti(acik: acik, koyu: koyu) }

        return switch t {
        case .aksam:
            TemaPaleti(
                zemin: tek(0x141B3C), zeminYazi: tek(0xF3EEE2), zeminIkincil: tek(0xDEDCEA), sayfa: tek(0x151B40),
                murekkep: tek(0xF3EEE2), ikincil: tek(0xDEDCEA), soluk: tek(0xCFCFE0), dugme: tek(0xFFC95C),
                dugmeYazi: tek(0x1A1A33), sayilabilir: tek(0x8DB8FF), sayilamaz: tek(0xFFA873),
                duzensiz: tek(0xC9B2F5), ciftA: tek(0xA98410), ciftB: tek(0x1F9783))
        case .pul:
            TemaPaleti(
                zemin: cift(0x1E4A40, 0x0E2A24), zeminYazi: cift(0xF6F1DF, 0xEDE9DC),
                zeminIkincil: cift(0xDCE3D4, 0xC5C9BF), sayfa: cift(0xFFFFFF, 0x16211E),
                murekkep: cift(0x1F2B27, 0xEDE9DC), ikincil: cift(0x3F4E48, 0xC5C9BF),
                soluk: cift(0x55635D, 0xA3AAA2), dugme: cift(0x1E4A40, 0xF6F1DF),
                dugmeYazi: cift(0xFFFFFF, 0x1F2B27), sayilabilir: cift(0x1F5FC4, 0x7FB0FF),
                sayilamaz: cift(0xB8480F, 0xF0935C), duzensiz: cift(0x74509F, 0xB79BE6),
                ciftA: cift(0xFFD84A, 0x937C05), ciftB: cift(0x6EDCC0, 0x0A8E7A))
        case .kitap:
            TemaPaleti(
                zemin: cift(0x5B1F2E, 0x2A1018), zeminYazi: cift(0xFFFFFF, 0xF1E7E2),
                zeminIkincil: cift(0xF0DEDF, 0xD9C5C8), sayfa: cift(0xFCFCFA, 0x1E1C1B),
                murekkep: cift(0x20242B, 0xEDE8DF), ikincil: cift(0x3A404A, 0xC9C3B8),
                soluk: cift(0x4B515B, 0xA69F94), dugme: cift(0x5B1F2E, 0x8E3A50),
                dugmeYazi: cift(0xFFFFFF, 0xFFFFFF), sayilabilir: cift(0x1F5FB8, 0x7DAEF2),
                sayilamaz: cift(0xB4480F, 0xEB9460), duzensiz: cift(0x74509F, 0xB89BE0),
                ciftA: cift(0xF2CE5C, 0x9C7C0B), ciftB: cift(0x86D6BA, 0x219271))
        case .afis:
            TemaPaleti(
                zemin: cift(0xFFFFFF, 0x0E1116), zeminYazi: cift(0x0E1116, 0xF4F5F7),
                zeminIkincil: cift(0x2F353D, 0xCDD2DA), sayfa: cift(0xFFFFFF, 0x14181F),
                murekkep: cift(0x0E1116, 0xF4F5F7), ikincil: cift(0x2F353D, 0xCDD2DA),
                soluk: cift(0x4E555F, 0xA0A7B2), dugme: cift(0x0E1116, 0xF4F5F7),
                dugmeYazi: cift(0xFFFFFF, 0x0E1116), sayilabilir: cift(0x1B4FD0, 0x6E9BFF),
                sayilamaz: cift(0xB8430A, 0xFF8F4D), duzensiz: cift(0x6A35D9, 0xB394FF),
                ciftA: cift(0xFFDB1F, 0xAC9511), ciftB: cift(0x35DCC8, 0x0EA99A))
        case .sahne:
            TemaPaleti(
                zemin: cift(0xBFDCFA, 0x14203A), zeminYazi: cift(0x1B1A2E, 0xEEF2FA),
                zeminIkincil: cift(0x3F3A55, 0xC9D2E6), sayfa: cift(0xEAF4FF, 0x1D2B49),
                murekkep: cift(0x1B1A2E, 0xEEF2FA), ikincil: cift(0x3F3A55, 0xC9D2E6),
                soluk: cift(0x4A4562, 0xA9B4CD), dugme: cift(0x1B1A2E, 0xEEF2FA),
                dugmeYazi: cift(0xFFFFFF, 0x1B1A2E), sayilabilir: cift(0x1550B0, 0x8DBDF3),
                sayilamaz: cift(0xA8380A, 0xFFB277), duzensiz: cift(0x6A3FA0, 0xC7B8EA),
                ciftA: cift(0xFFD54A, 0x977A03), ciftB: cift(0x58D9B4, 0x0D8B74))
        }
    }
}

/// WCAG 2 kontrast oranı (1…21) iki `0xRRGGBB` renk arasında; sıra önemsiz.
public func kontrast(_ a: UInt32, _ b: UInt32) -> Double {
    func parlaklik(_ renk: UInt32) -> Double {
        func kanal(_ kaydirma: UInt32) -> Double {
            let c = Double((renk >> kaydirma) & 0xFF) / 255
            return c <= 0.04045 ? c / 12.92 : pow((c + 0.055) / 1.055, 2.4)
        }
        return 0.2126 * kanal(16) + 0.7152 * kanal(8) + 0.0722 * kanal(0)
    }
    let x = parlaklik(a), y = parlaklik(b)
    return (max(x, y) + 0.05) / (min(x, y) + 0.05)
}
