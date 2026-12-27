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
    /// Cümlenin puntosu ve kartı açık sözcüğün hapının bir yandaki payı (taslakta 50 puntoda 14).
    var punto: CGFloat = 0
    var pay: CGFloat = 0
    /// Satırda bir yanda açılan yer: payın 2 fazlası, yapışık noktalama da hapa değmesin.
    var yer: CGFloat { pay + 2 }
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
        let secili: Int?
    }

    private var anahtar: Anahtar?
    private var sonuc = SahneMetinOlcusu()

    /// `boy`: sahnenin seçtiği punto (varsayılan yazı boyutunda); `okur`: okurun yazı boyutu; `secili`: kartı yanda
    /// açık sözcüğün kimliği (dolgusu satırda yer kaplar).
    func olc(_ parcalar: [OkumaParcasi], secili: Int?, boy: CGFloat, okur: CGFloat, enGenis: CGFloat) -> SahneMetinOlcusu {
        let yeni = Anahtar(metin: parcalar.map(\.metin).joined(), boy: boy, okur: okur, enGenis: enGenis, secili: secili)
        if yeni == anahtar { return sonuc }
        anahtar = yeni
        sonuc = Self.hesapla(parcalar, secili: secili, boy: boy, okur: okur, enGenis: enGenis)
        return sonuc
    }

    /// Hapın bir yandaki payı.
    private static func pay(_ yazi: CGFloat) -> CGFloat { (yazi * 0.28).rounded() }

    private static func hesapla(_ parcalar: [OkumaParcasi], secili: Int?, boy: CGFloat, okur: CGFloat,
                                enGenis: CGFloat) -> SahneMetinOlcusu {
        var o = SahneMetinOlcusu(katsayi: boy / OkumaOlculeri.varsayilan)
        let ogeler = akisOgeleri(parcalar)
        guard !ogeler.isEmpty, enGenis > 1 else { return o }
        var yazi = punto(okur * o.katsayi)
        let seciliOge = secili.flatMap { s in
            ogeler.firstIndex { oge in oge.parca.map { parcalar.indices.contains($0) && parcalar[$0].id == s } ?? false }
        }
        func olcul(_ yazi: CGFloat) -> [CGFloat] {
            var g = genislikler(ogeler, yazi: yazi)
            if let i = seciliOge { g[i] += 2 * (pay(yazi) + 2) }
            return g
        }
        var olculer = olcul(yazi)
        let turler = ogeler.map(\.tur)
        // Satıra sığmayan tek parça (uzun web adresi) varsa bütün cümle küçülür, en çok üçte bire.
        let enUzun = satirla(olculer, turler, 1).genislik
        if enUzun > enGenis {
            o.katsayi *= max(enGenis / enUzun * 0.97, 0.34)
            yazi = punto(okur * o.katsayi)
            olculer = olcul(yazi)
        }
        o.punto = yazi
        o.pay = pay(yazi)
        let tam = satirla(olculer, turler, enGenis)
        let hedef = tam.satirUstleri.count
        var alt = min(satirla(olculer, turler, 1).genislik, enGenis)
        var ust = enGenis
        if satirla(olculer, turler, alt).satirUstleri.count == hedef { ust = alt }
        while ust - alt > 1 {
            let orta = (alt + ust) / 2
            if satirla(olculer, turler, orta).satirUstleri.count == hedef { ust = orta } else { alt = orta }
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

    /// Akış öğelerinin genişlikleri.
    private static func genislikler(_ ogeler: [AkisOgesi], yazi: CGFloat) -> [CGFloat] {
        let sikilik = harfAraligi * yazi
        let bosluk = Tema.okumaOlcusu(yazi, agirlik: agirlik).bosluk + sikilik
        let font = Tema.Yazi.okumaCT(yazi, agirlik: agirlik)
        return ogeler.map { (oge: AkisOgesi) -> CGFloat in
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
    }
}
#endif
