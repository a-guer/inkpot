import Foundation

/// Bir kelimenin afişindeki renkler (`HalkaRengi`'nden). Yazı ve düğme en az 4,5:1, ön ek en az 3:1 (testle tutulur).
public struct AfisRenkleri: Equatable, Sendable {
    /// Afişin zemini; metinde seçili kelimenin kutusu da bu renktedir (yazısı `yazi`).
    public let zemin: RenkCifti
    /// İki türlü kelimenin sağ yarısı (`AfisIcYerlesimi.sagYari`); ötekilerde `nil`.
    public let ikinciZemin: RenkCifti?
    /// Açık daire. İki türlüde yalnız `AfisIcYerlesimi.sagYari`nın solunda kalan parçası.
    public let daire: RenkCifti
    /// İki türlüde dairenin `sagYari`ya düşen parçası (dairenin kendi yarısı değil); ötekilerde `nil`.
    public let ikinciDaire: RenkCifti?
    /// Dev kelime, anlam ve IPA. `zemin` (ve `ikinciZemin`) üstünde en az 4,5:1. Dev kelimenin ilk satırının üstü
    /// taslaktaki gibi `daire`ye biner; mavi ve morda beyaz harfin orada kalan parçası bilerek düşük karşıtlıdır.
    public let yazi: RenkCifti
    /// Dev "a" / "some" / "≠": zeminde de dairede de okunur.
    public let onEk: RenkCifti
    /// Seslendir düğmesi.
    public let dugme, dugmeYazi: RenkCifti
    /// Alttaki parça şeridi.
    public let serit, seritYazi: RenkCifti

    public static func renkler(_ halka: HalkaRengi) -> AfisRenkleri {
        func cift(_ acik: UInt32, _ koyu: UInt32) -> RenkCifti { RenkCifti(acik: acik, koyu: koyu) }
        func tek(_ r: UInt32) -> RenkCifti { cift(r, r) }
        let siyah = tek(0x0E1116), beyaz = tek(0xFFFFFF)
        func afis(_ zemin: RenkCifti, _ daire: RenkCifti, yazi: RenkCifti, onEk: RenkCifti, dugme: RenkCifti,
                  dugmeYazi: RenkCifti, ikinciZemin: RenkCifti? = nil, ikinciDaire: RenkCifti? = nil) -> AfisRenkleri {
            AfisRenkleri(zemin: zemin, ikinciZemin: ikinciZemin, daire: daire, ikinciDaire: ikinciDaire, yazi: yazi,
                         onEk: onEk, dugme: dugme, dugmeYazi: dugmeYazi, serit: siyah, seritYazi: beyaz)
        }
        return switch halka {
        case .sayilabilir:
            afis(cift(0x2B6BFF, 0x2A66F0), cift(0x9CC3FF, 0x8FB6F2), yazi: beyaz, onEk: siyah, dugme: beyaz,
                 dugmeYazi: tek(0x1B4FD0))
        case .sayilamaz:
            afis(cift(0xFF7A2E, 0xEE6E25), cift(0xFFCB2E, 0xF0BC24), yazi: siyah, onEk: siyah, dugme: siyah,
                 dugmeYazi: beyaz)
        case .ikili:
            // Tek yazı rengi iki yarıda da okunsun diye mavi yarı biraz açıktır, yazı siyahtır.
            afis(cift(0x4F84FF, 0x4A7DF2), cift(0x9CC3FF, 0x8FB6F2), yazi: siyah, onEk: siyah, dugme: siyah,
                 dugmeYazi: beyaz, ikinciZemin: cift(0xFF7A2E, 0xEE6E25), ikinciDaire: cift(0xFFCB2E, 0xF0BC24))
        case .duzensiz:
            afis(cift(0x7C4DEE, 0x7A4CE6), cift(0xCDB8FF, 0xBFA8F5), yazi: beyaz, onEk: siyah, dugme: beyaz,
                 dugmeYazi: tek(0x5A2BC4))
        case .notr:
            // Daire koyu gri: üstüne binen beyaz kelime seçilsin.
            afis(cift(0x1D222B, 0x262C36), tek(0x7D8694), yazi: beyaz, onEk: beyaz, dugme: beyaz,
                 dugmeYazi: siyah)
        }
    }

    /// Kitaplık kutularının dönen altı rengi, taslaktaki sırayla: mavi, sarı, pembe, turuncu, yeşil, lila.
    public static let kutular: [AfisKutuRengi] = {
        func cift(_ acik: UInt32, _ koyu: UInt32) -> RenkCifti { RenkCifti(acik: acik, koyu: koyu) }
        let siyah = cift(0x0E1116, 0x0E1116), beyaz = cift(0xFFFFFF, 0xFFFFFF), kirik = cift(0xFFFFFF, 0xF0F1F4)
        return [
            AfisKutuRengi(zemin: cift(0x2B6BFF, 0x2A66F0), yazi: beyaz, daire: cift(0x9CC3FF, 0x8FB6F2)),
            AfisKutuRengi(zemin: cift(0xFFCB2E, 0xF0BC24), yazi: siyah, daire: kirik),
            AfisKutuRengi(zemin: cift(0xFFB3CF, 0xF0A3C0), yazi: siyah, daire: kirik),
            AfisKutuRengi(zemin: cift(0xFF7A2E, 0xEE6E25), yazi: siyah, daire: cift(0xFFCB2E, 0xF0BC24)),
            AfisKutuRengi(zemin: cift(0x19A463, 0x1A9F60), yazi: siyah, daire: cift(0x9BE8BF, 0x8CD9B0)),
            AfisKutuRengi(zemin: cift(0xC9B8F5, 0xB9A7E8), yazi: siyah, daire: kirik),
        ]
    }()

    /// `sira`nın rengi (`AfisKutusu.renkSirasi`); altıda bir döner, negatif sıra da geçerlidir.
    public static func kutu(_ sira: Int) -> AfisKutuRengi {
        kutular[((sira % kutular.count) + kutular.count) % kutular.count]
    }
}

/// Kitaplık kutusunun renk üçlüsü. Yazı zeminde en az 4,5:1.
public struct AfisKutuRengi: Equatable, Sendable {
    public let zemin, yazi, daire: RenkCifti

    /// Yazı dairenin üstünde de okunuyor mu (iki görünümde de ≥ 4,5:1); değilse `afisKutuIci` daireyi yüzdeden
    /// uzak tutar. Yalnız mavi kutuda (beyaz yazı) yanlıştır.
    public var yaziDairedeOkunur: Bool {
        kontrast(yazi.acik, daire.acik) >= 4.5 && kontrast(yazi.koyu, daire.koyu) >= 4.5
    }
}
