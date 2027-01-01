#if os(macOS)
import InkpotCore
import SwiftUI

/// Pul temasının kendi sabitleri. Pul basılı kâğıttır: koyu görünümde de açık kalır (çizimlerin çizgileri koyudur), yalnız
/// biraz kısılır. Üstündeki yazı her görünümde aynı mürekkeptir.
enum PulRenk {
    /// Pulun, kelime kartının resim kutusunun ve damganın mürekkebi.
    static var murekkep: Color { Tema.Renk.sabit(0x1F2B27) }
    /// Pulun beyaz kenarı.
    static var pul: Color { Tema.Renk.ikili(0xFFFEFA, 0xE6E2D5) }
    /// Pulun kenarındaki ince dikişin rengi; pul koyu görünümde de açıktır.
    static var dikis: Color { Tema.Renk.sabit(0x1E4A40, 0.28) }
    /// Kartın ve sayfanın kâğıdındaki dikiş: kâğıt koyulaşınca krem.
    static var kagitDikisi: Color { Tema.Renk.ikili(0x1E4A40, 0xEDE9DC, acikAlfa: 0.28, koyuAlfa: 0.24) }
    /// Dikişin yeşil duvardaki tonu: taslakta zemin deliklerden görünür.
    static var duvarDikisi: Color { Tema.Renk.sabit(0x1E4A40, 0.72) }
    /// Koyu görünümde sayfanın ve kartların kenarı: zeminden az ayrılan kâğıt. Açık görünümde görünmez.
    static var kenar: Color { Tema.Renk.ikili(0xFFFFFF, 0xEDE9DC, acikAlfa: 0, koyuAlfa: 0.10) }

    /// Krem denetimler (Dinle, Kolaylaştır, ses düğmesi) sayfanın ve kartın üstünde.
    static var krem: Color { Tema.Renk.ikili(0xF3F0E4, 0x24332E) }
    /// Parça simgesinin dairesi: çizim koyu çizgilidir, koyu görünümde de açık kalır.
    static var parca: Color { Tema.Renk.ikili(0xF3F0E4, 0xDAD6C8) }
    /// Kelime kartının ve Kitaplık kartının zemini.
    static var kart: Color { Tema.Renk.ikili(0xFFFEFA, 0x1B2925) }
    static var metinKarti: Color { Tema.Renk.kartYuzeyi }
    /// Sayfanın yazısı.
    static var yazi: Color { Tema.Renk.ikili(0x1B2436, 0xEDE9DC) }
    /// Sayfadaki küçük resimlerin kâğıdı.
    static var resimKagidi: Color { Tema.Renk.ikili(0xFFFFFF, 0xEFECE1) }
    /// Kitaplık kartındaki yüzde.
    static var yuzde: Color { Tema.Renk.ikili(0xB23A2E, 0xF0907F) }

    /// Pulun renkli yüzü: kelimenin renk dilinden (sayılabilir mavimsi, sayılamaz şeftali). Rengi olmayan kelime sıcak
    /// kremdir: taslaktaki duvar gibi soğuk ve sıcak yüzler karışır.
    static func yuz(_ h: HalkaRengi) -> AnyShapeStyle {
        let mavi = Tema.Renk.ikili(0xE9EEF6, 0xCFD7E3), seftali = Tema.Renk.ikili(0xFBE9D8, 0xE5D0BC)
        switch h {
        case .sayilabilir: return AnyShapeStyle(mavi)
        case .sayilamaz: return AnyShapeStyle(seftali)
        case .ikili: return bolunmus(mavi, seftali)
        case .duzensiz: return AnyShapeStyle(Tema.Renk.ikili(0xEEE7F6, 0xD6CCE2))
        case .notr: return AnyShapeStyle(Tema.Renk.ikili(0xFAEFD3, 0xE2D8BD))
        }
    }

    /// Kelime kartındaki resim kutusunun zemini. `resimli` değilken (çiziliyor, not) koyu görünümde kutu da koyudur:
    /// içindeki yazı temanın mürekkebiyledir.
    static func kutu(_ h: HalkaRengi, resimli: Bool) -> AnyShapeStyle {
        let mavi = Tema.Renk.ikili(0xD9E6FB, resimli ? 0xC3D2E8 : 0x223345)
        let seftali = Tema.Renk.ikili(0xFCE3CE, resimli ? 0xE8CDB4 : 0x3D2E24)
        switch h {
        case .sayilabilir: return AnyShapeStyle(mavi)
        case .sayilamaz: return AnyShapeStyle(seftali)
        case .ikili: return bolunmus(mavi, seftali)
        case .duzensiz: return AnyShapeStyle(Tema.Renk.ikili(0xE6DCF3, resimli ? 0xD0C3DF : 0x342B40))
        case .notr: return AnyShapeStyle(Tema.Renk.ikili(0xECE9DD, resimli ? 0xD5D2C6 : 0x24332E))
        }
    }

    /// Kartı açık sözcüğün sayfadaki zemini.
    static func secili(_ h: HalkaRengi) -> Color {
        switch h {
        case .sayilabilir, .ikili: Tema.Renk.ikili(0xD5E4FF, 0x274672)
        case .sayilamaz: Tema.Renk.ikili(0xFFE2CC, 0x65381F)
        case .duzensiz: Tema.Renk.ikili(0xE8DCF6, 0x47375F)
        case .notr: Tema.Renk.ikili(0xE9E5D6, 0x34423D)
        }
    }

    /// Sayılabilir de sayılamaz da olan kelime: bir renkten öbürüne yumuşak geçiş (keskin çapraz çizgi pulda leke gibi
    /// duruyordu).
    private static func bolunmus(_ a: Color, _ b: Color) -> AnyShapeStyle {
        AnyShapeStyle(LinearGradient(
            stops: [.init(color: a, location: 0), .init(color: a, location: 0.35),
                    .init(color: b, location: 0.65), .init(color: b, location: 1)],
            startPoint: .topLeading, endPoint: .bottomTrailing))
    }
}

/// Pul temasının Bricolage ağırlıkları. Yazı değişkendir: `.fontWeight` ve `.bold()` bunlarda çalışmaz. macOS harfleri
/// taslağın tarayıcısından biraz kalın çizer (koyu zeminde daha çok): küçük yazılarda ağırlık bunun için azıcık düşüktür.
enum PulYazi {
    static func baslik(_ boyut: CGFloat, _ agirlik: CGFloat = 800) -> Font {
        Tema.yazi(.bricolage, boyut, [.wght: agirlik, .opsz: min(max(boyut, 12), 96), .wdth: 100])
    }
}

extension HalkaRengi {
    /// Pulun rengi: kelimenin renk dili, türü bilinmeden (sayılabilirlik yalnız isimde vardır).
    static func pul(_ p: PulOgesi) -> HalkaRengi {
        halkaRengi(sayilabilirlik: p.sayilabilirlik, duzensiz: p.duzensiz, tur: nil)
    }
}
#endif
