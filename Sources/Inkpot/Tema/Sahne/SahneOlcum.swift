#if os(macOS)
import CoreText
import Foundation
import InkpotCore
import SwiftUI

/// Sahnedeki cümlenin yazısı ve kapladığı yer.
struct SahneMetinOlcusu: Equatable {
    /// `OkuMetniBicimi.katsayi`.
    var katsayi: CGFloat = 1
    /// Satırların boyu birbirine yakın olsun diye daraltılmış genişlik (taslakta `text-wrap: balance`).
    var genislik: CGFloat = 0
    var yukseklik: CGFloat = 0
    /// Sözcük arası boşluk: seçili sözcüğün dolgusu komşusuna değmesin.
    var bosluk: CGFloat = 0
}

/// Cümlenin satırlarını çizmeden önce ölçer: yerleşim ölçümden beslenen bir geri dönüş olmadan tek geçişte bulunur. Son
/// sonuç saklanır (okunan sözcük değişince yeniden ölçülmez). Gözlenmez.
@MainActor
final class SahneOlcum {
    static let agirlik: CGFloat = 600
    static let harfAraligi: CGFloat = -0.035
    static let satirKati: CGFloat = 1.24

    private struct Anahtar: Equatable {
        let metin: String
        let boy: CGFloat
        let okur: CGFloat
        let enGenis: CGFloat
    }

    private var anahtar: Anahtar?
    private var sonuc = SahneMetinOlcusu()

    /// `boy`: sahnenin seçtiği punto (varsayılan yazı boyutunda); `okur`: okurun yazı boyutu.
    func olc(_ parcalar: [OkumaParcasi], boy: CGFloat, okur: CGFloat, enGenis: CGFloat) -> SahneMetinOlcusu {
        let yeni = Anahtar(metin: parcalar.map(\.metin).joined(), boy: boy, okur: okur, enGenis: enGenis)
        if yeni == anahtar { return sonuc }
        anahtar = yeni
        sonuc = Self.hesapla(parcalar, boy: boy, okur: okur, enGenis: enGenis)
        return sonuc
    }

    private static func hesapla(_ parcalar: [OkumaParcasi], boy: CGFloat, okur: CGFloat,
                                enGenis: CGFloat) -> SahneMetinOlcusu {
        var o = SahneMetinOlcusu(katsayi: boy / OkumaOlculeri.varsayilan)
        let ogeler = akisOgeleri(parcalar)
        guard !ogeler.isEmpty, enGenis > 1 else { return o }
        var yazi = punto(okur * o.katsayi)
        var olculer = genislikler(ogeler, yazi: yazi)
        let turler = ogeler.map(\.tur)
        // Satıra sığmayan tek parça (uzun web adresi) varsa bütün cümle küçülür, en çok üçte bire.
        let enUzun = satirla(olculer.0, turler, 1).genislik
        if enUzun > enGenis {
            o.katsayi *= max(enGenis / enUzun * 0.97, 0.34)
            yazi = punto(okur * o.katsayi)
            olculer = genislikler(ogeler, yazi: yazi)
        }
        o.bosluk = olculer.1
        let tam = satirla(olculer.0, turler, enGenis)
        let hedef = tam.satirUstleri.count
        var alt = min(satirla(olculer.0, turler, 1).genislik, enGenis)
        var ust = enGenis
        if satirla(olculer.0, turler, alt).satirUstleri.count == hedef { ust = alt }
        while ust - alt > 1 {
            let orta = (alt + ust) / 2
            if satirla(olculer.0, turler, orta).satirUstleri.count == hedef { ust = orta } else { alt = orta }
        }
        // Ekrandaki kutular piksele yuvarlanır: satır başına birkaç nokta pay, yoksa son sözcük alta düşerdi.
        o.genislik = min((ust + 10).rounded(.up), enGenis)
        o.yukseklik = CGFloat(hedef) * (yazi * satirKati).rounded()
        return o
    }

    /// `OkuMetniBicimi.olcu` ile aynı yuvarlama.
    private static func punto(_ boyut: CGFloat) -> CGFloat { (boyut * 2).rounded() / 2 }

    private static func satirla(_ genislikler: [CGFloat], _ turler: [AkisTuru], _ enGenis: CGFloat) -> AkisYerlesimi {
        akisYerlestir(genislikler: genislikler, turler: turler, enGenis: enGenis, satirYuksekligi: 1, paragrafAraligi: 0)
    }

    /// Akış öğelerinin genişlikleri ve sözcük arası boşluk.
    private static func genislikler(_ ogeler: [AkisOgesi], yazi: CGFloat) -> ([CGFloat], CGFloat) {
        let sikilik = harfAraligi * yazi
        let bosluk = Tema.okumaOlcusu(yazi, agirlik: agirlik).bosluk + sikilik
        let font = Tema.Yazi.okumaCT(yazi, agirlik: agirlik)
        let sonuc: [CGFloat] = ogeler.map { (oge: AkisOgesi) -> CGFloat in
            switch oge.tur {
            case .bosluk, .yapisikBosluk: return bosluk
            case .paragraf: return 0
            case .sozcuk, .noktalama:
                let sayi = CGFloat(oge.metin.count)
                guard let font else { return sayi * yazi * 0.55 }
                let nitelik: [NSAttributedString.Key: Any] = [
                    NSAttributedString.Key(kCTFontAttributeName as String): font,
                ]
                let satir = CTLineCreateWithAttributedString(
                    NSAttributedString(string: oge.metin, attributes: nitelik) as CFAttributedString)
                let en = CGFloat(CTLineGetTypographicBounds(satir, nil, nil, nil))
                return max(en + sayi * sikilik, 0).rounded(.up)
            }
        }
        return (sonuc, bosluk)
    }
}
#endif
