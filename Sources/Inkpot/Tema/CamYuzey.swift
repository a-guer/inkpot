#if os(macOS)
import InkpotCore
import SwiftUI

extension EnvironmentValues {
    /// Kasaba ve Akşam yürüyüşü: arkada gece sahnesi var; cam tonsuzdur (sahne parıldasın), yazı koyu görünümdedir.
    @Entry var geceSahnesi: Bool = false
    /// Gece sahnesindeki hep açık cam kartın içi: renk dili `Tema.AcikKart`'tan.
    @Entry var acikKart: Bool = false
}

extension TemaKimligi {
    /// Zemini düz boya olan temalar (Pul, Açık kitap, Afiş): camın arkasında gösterecek bir şey yoktur, yalnız zeminin rengi
    /// kâğıdı kirletir (yeşilde nane, bordoda bej). Taslaklarda da yüzey düz kâğıttır; cam yerine kâğıt çizilir. Gece
    /// sahnelerinde (Kasaba, Akşam yürüyüşü) bu temalarda da gerçek cam kalır.
    var duzKagit: Bool {
        switch self {
        case .pul, .kitap, .afis: true
        case .aksam, .sahne: false
        }
    }
}

/// Gerçek Liquid Glass yüzey, temanın cam tonuyla; düz kâğıt temalarında kâğıt ve yumuşak gölge. "Saydamlığı azalt"
/// açıkken opak kâğıt yüzey ve ince kenar.
struct CamYuzey<S: Shape>: ViewModifier {
    let sekil: S
    /// Verilirse temanın tonu (`Tema.Renk.cam`) yerine bu ton (ör. kelime kartı).
    var ton: Color? = nil
    /// "Saydamlığı azalt"ta kâğıdın rengi; nil: `Tema.Renk.kagit`. Hep açık kartlar kendi kâğıdını verir.
    var opak: Color? = nil
    @Environment(\.accessibilityReduceTransparency) private var saydamligiAzalt
    @Environment(\.geceSahnesi) private var geceSahnesi

    @ViewBuilder
    func body(content: Content) -> some View {
        if saydamligiAzalt {
            content
                .background(opak ?? Tema.Renk.kagit, in: sekil)
                .overlay(sekil.stroke(Tema.Renk.murekkep.opacity(0.14), lineWidth: 0.5))
        } else if !geceSahnesi, TemaDeposu.ortak.secili.duzKagit {
            // Gölge yalnız kâğıdındır: içindeki yazı ve resimler gölge almaz.
            content
                .background((opak ?? Tema.Renk.kagit).shadow(.drop(color: Color.black.opacity(0.12), radius: 9, y: 4)),
                            in: sekil)
                .overlay(sekil.stroke(Tema.Renk.murekkep.opacity(0.10), lineWidth: 0.5).allowsHitTesting(false))
        } else {
            content.glassEffect(cam, in: sekil)
        }
    }

    private var cam: Glass {
        if let ton { return Glass.regular.tint(ton) }
        return geceSahnesi ? .regular : Glass.regular.tint(Tema.Renk.cam)
    }
}

extension View {
    func camYuzey<S: Shape>(_ sekil: S, ton: Color? = nil, opak: Color? = nil) -> some View {
        modifier(CamYuzey(sekil: sekil, ton: ton, opak: opak))
    }

    /// Küçük etkileşimli cam denetim (40–44 pt daire ya da kapsül): temanın cam tonu, sistemin üstüne gelme ve basılma
    /// tepkisi; "Saydamlığı azalt"ta opak. `dolgu`: belirgin hâl (ör. okurken Dinle), düğme renginde.
    func camDenetim<S: Shape>(_ sekil: S, dolgu: Bool = false) -> some View {
        modifier(CamDenetim(sekil: sekil, dolgu: dolgu))
    }
}

struct CamDenetim<S: Shape>: ViewModifier {
    let sekil: S
    let dolgu: Bool
    @Environment(\.accessibilityReduceTransparency) private var saydamligiAzalt
    @Environment(\.geceSahnesi) private var geceSahnesi

    @ViewBuilder
    func body(content: Content) -> some View {
        if saydamligiAzalt {
            content
                .background(dolgu ? Tema.Renk.dugme : Tema.Renk.kagit, in: sekil)
                .overlay(sekil.stroke(Tema.Renk.murekkep.opacity(0.18), lineWidth: 0.5))
        } else if dolgu {
            content.glassEffect(Glass.regular.tint(Tema.Renk.dugme).interactive(), in: sekil)
        } else if geceSahnesi {
            content.glassEffect(.regular.interactive(), in: sekil)
        } else if TemaDeposu.ortak.secili.duzKagit {
            content
                .background(Tema.Renk.kagit, in: sekil)
                .overlay {
                    // Kâğıt üstünde kâğıt düğme: kenarı çizer. Afiş'te zemin bembeyaz, kenar daha koyu (`TemaDugmesi` gibi).
                    sekil.stroke(Tema.Renk.murekkep.opacity(TemaDeposu.ortak.secili == .afis ? 0.24 : 0.16), lineWidth: 1)
                        .allowsHitTesting(false)
                }
        } else {
            content.glassEffect(Glass.regular.tint(Tema.Renk.cam).interactive(), in: sekil)
        }
    }
}

/// Ortak ekranların pencere zemini: temanın zemin rengi ve iki yumuşak parıltı.
/// Her düzen kendi parıltılarını varsayılansız bir `switch` ile seçer (R4-12): yeni düzen unutulamaz.
struct ArkaPlan: View {
    enum Duzen { case kitaplik, oku, hikaye }
    var duzen: Duzen = .kitaplik

    /// Bir parıltı: renk, merkez ve bitiş yarıçapı (çerçevenin kesri).
    private struct Parilti {
        let renk: Color
        let merkez: UnitPoint
        let yaricap: CGFloat
    }

    /// Üstteki (büyük) ve alttaki parıltı.
    private var pariltilar: (ust: Parilti, alt: Parilti) {
        switch duzen {
        case .kitaplik:
            (Parilti(renk: Tema.Renk.maviParilti, merkez: UnitPoint(x: 0.2, y: 0.1), yaricap: 0.75),
             Parilti(renk: Tema.Renk.sicakParilti, merkez: UnitPoint(x: 0.9, y: 0.85), yaricap: 0.65))
        case .oku:
            (Parilti(renk: Tema.Renk.sicakParilti, merkez: UnitPoint(x: 0.12, y: 0.18), yaricap: 0.75),
             Parilti(renk: Tema.Renk.maviParilti, merkez: UnitPoint(x: 0.92, y: 0.9), yaricap: 0.65))
        case .hikaye:
            // Tuval (Hikaye.dc.html): sağ üstte sıcak, sol altta lila parıltı.
            (Parilti(renk: Tema.Renk.sicakParilti, merkez: UnitPoint(x: 0.85, y: 0.12), yaricap: 0.75),
             Parilti(renk: Tema.Renk.lilaParilti, merkez: UnitPoint(x: 0.08, y: 0.92), yaricap: 0.65))
        }
    }

    var body: some View {
        let (ust, alt) = pariltilar
        ZStack {
            Tema.Renk.zemin
            EllipticalGradient(colors: [ust.renk, ust.renk.opacity(0)], center: ust.merkez,
                               startRadiusFraction: 0, endRadiusFraction: ust.yaricap)
            EllipticalGradient(colors: [alt.renk, alt.renk.opacity(0)], center: alt.merkez,
                               startRadiusFraction: 0, endRadiusFraction: alt.yaricap)
        }
        .accessibilityHidden(true)
    }
}

/// Tasarlanmış boş / hata durumu: SF Symbol, başlık, kısa açıklama. Doğrudan pencere zemini üstünde durur.
struct BosDurum<Eylem: View>: View {
    let simge: String
    let baslik: String
    let aciklama: String
    @ViewBuilder var eylem: Eylem

    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: simge)
                .font(.system(size: 44, weight: .light))
                .symbolRenderingMode(.hierarchical)
                .foregroundStyle(Tema.Renk.soluk)
                .frame(width: 92, height: 92)
                .camYuzey(Circle())
                .padding(.bottom, 6)
            Text(baslik)
                .font(Tema.Yazi.baslik(26))
                .foregroundStyle(Tema.Renk.zeminYazi)
                .multilineTextAlignment(.center)
            Text(aciklama)
                .font(Tema.Yazi.arayuz(14))
                .foregroundStyle(Tema.Renk.zeminIkincil)
                .multilineTextAlignment(.center)
                .lineSpacing(3)
                .frame(maxWidth: 380)
                .fixedSize(horizontal: false, vertical: true)
            eylem.padding(.top, 8)
        }
        .padding(32)
        .accessibilityElement(children: .contain)
    }
}

extension BosDurum where Eylem == EmptyView {
    init(simge: String, baslik: String, aciklama: String) {
        self.init(simge: simge, baslik: baslik, aciklama: aciklama) { EmptyView() }
    }
}
#endif
