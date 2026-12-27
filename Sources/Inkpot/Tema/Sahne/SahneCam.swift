#if os(macOS)
import InkpotCore
import SwiftUI

// Sahne temasının ortak parçaları: renkler, cam yüzey, düğme biçimi ve çerçeveye yerleştirme.

/// Taslağın kendi renkleri; öbürleri `Tema.Renk`'ten.
enum SahneRenk {
    static var mavi: Color { Tema.Renk.ikili(0x8DBDF3, 0x24437A) }
    static var mor: Color { Tema.Renk.ikili(0xC7B8EA, 0x3B3566) }
    static var sari: Color { Tema.Renk.ikili(0xFFD98A, 0x5B4A34) }

    /// Camın beyazı (taslakta %46).
    static var cam: Color { Tema.Renk.ikili(0xFFFFFF, 0x1D2B49, acikAlfa: 0.46, koyuAlfa: 0.55) }
    /// Ortadaki kitap kartı daha dolu (%62).
    static var ortaKart: Color { Tema.Renk.ikili(0xFFFFFF, 0x26365A, acikAlfa: 0.62, koyuAlfa: 0.72) }
    /// Resmin durduğu daire.
    static var resimZemini: Color { Tema.Renk.ikili(0xFFFFFF, 0xFFFFFF, acikAlfa: 0.35, koyuAlfa: 0.08) }
    /// Çipteki parça simgesinin dairesi.
    static var simgeZemini: Color { Tema.Renk.ikili(0xFFFFFF, 0xFFFFFF, acikAlfa: 0.70, koyuAlfa: 0.10) }

    /// Seçili sözcük ve konuşma düğmesi.
    static var vurgu: Color { Tema.Renk.de }
    static var vurguYazi: Color { Tema.Renk.ikili(0xFFFFFF, 0x14203A) }

    /// Resmin kâğıdı: açıkta kâğıtsız (çizim camın üstünde durur); koyuda koyu çizgiler kaybolmasın diye krem kâğıt.
    static func kagit(_ duzen: ColorScheme) -> Color? { duzen == .dark ? nil : .clear }
}

/// Taslağın yazısı: Onest, sıkı harf aralığıyla.
extension View {
    func sahneYazisi(_ boyut: CGFloat, _ agirlik: CGFloat, sikilik: CGFloat = 0) -> some View {
        font(Tema.yazi(.onest, boyut, [.wght: agirlik])).tracking(sikilik * boyut)
    }

    /// Görünümü çerçevesine koyar; kap sol üstten hizalı bir yığın olmalıdır.
    func sahneYeri(_ r: CGRect, _ hiza: Alignment = .center) -> some View {
        frame(width: max(r.width, 0), height: max(r.height, 0), alignment: hiza)
            .offset(x: r.minX, y: r.minY)
    }

    /// Taslağın camı: beyaz ton, üstte parlak kenar, yumuşak mor gölge.
    func sahneCam<S: InsettableShape>(_ sekil: S, ton: Color? = nil, golge: Bool = true) -> some View {
        modifier(SahneCamYuzeyi(sekil: sekil, ton: ton, golge: golge))
    }
}

struct SahneCamYuzeyi<S: InsettableShape>: ViewModifier {
    let sekil: S
    let ton: Color?
    let golge: Bool
    @Environment(\.geceSahnesi) private var gece

    func body(content: Content) -> some View {
        content
            .camYuzey(sekil, ton: ton ?? (gece ? nil : SahneRenk.cam))
            .overlay { SahneCamKenari(sekil: sekil) }
            .shadow(color: Tema.Renk.sabit(0x281E50, golge ? 0.16 : 0), radius: 22, y: 18)
    }
}

/// Camın ince ışığı: üstte beyaz, aşağı doğru solar.
struct SahneCamKenari<S: InsettableShape>: View {
    let sekil: S
    @Environment(\.colorScheme) private var renkDuzeni

    var body: some View {
        let ust: Double = renkDuzeni == .dark ? 0.30 : 0.95
        let alt: Double = renkDuzeni == .dark ? 0.08 : 0.45
        sekil
            .strokeBorder(LinearGradient(colors: [Color.white.opacity(ust), Color.white.opacity(alt)],
                                         startPoint: .top, endPoint: .bottom), lineWidth: 1)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }
}

/// Sahne'nin düğmesi. `cam`: cam kapsül; `koyu`: mürekkep dolgu; `vurgu`: mavi dolgu; `duz`: zeminsiz (cam kapsülün
/// içinde). `daire` verilirse o çapta daire, yoksa `yukseklik` boyunda kapsül.
struct SahneDugmesi: ButtonStyle {
    enum Tur { case cam, koyu, vurgu, duz }

    var tur: Tur = .cam
    var yukseklik: CGFloat = 48
    var daire = false
    var yatayPay: CGFloat = 20
    var yazi: CGFloat = 15
    /// Genişliği doldurur.
    var genis = false

    func makeBody(configuration: Configuration) -> some View {
        SahneDugmeGovdesi(b: self, etiket: configuration.label, basili: configuration.isPressed)
    }
}

private struct SahneDugmeGovdesi<Etiket: View>: View {
    let b: SahneDugmesi
    let etiket: Etiket
    let basili: Bool
    @State private var uzerinde = false
    @Environment(\.isEnabled) private var etkin
    @Environment(\.accessibilityReduceMotion) private var hareketiAzalt

    private var yaziRengi: Color {
        switch b.tur {
        case .cam, .duz: Tema.Renk.murekkep
        case .koyu: Tema.Renk.dugmeYazi
        case .vurgu: SahneRenk.vurguYazi
        }
    }

    private var dolgu: Color {
        switch b.tur {
        case .cam, .duz: .clear
        case .koyu: Tema.Renk.dugme
        case .vurgu: SahneRenk.vurgu
        }
    }

    private var ton: Double {
        guard etkin else { return 0 }
        return basili ? 0.14 : (uzerinde ? 0.07 : 0)
    }

    var body: some View {
        olculu
            .foregroundStyle(yaziRengi)
            .background { Capsule().fill(dolgu) }
            .overlay { Capsule().fill(yaziRengi.opacity(ton)).allowsHitTesting(false) }
            .contentShape(Capsule())
            .modifier(SahneDugmeCami(cam: b.tur == .cam))
            .opacity(etkin ? 1 : 0.4)
            .scaleEffect(basili && !hareketiAzalt ? 0.97 : 1)
            .onHover { uzerinde = $0 }
            .animation(Tema.Hareket.dokunus, value: uzerinde)
            .animation(Tema.Hareket.dokunus, value: basili)
            .animation(Tema.Hareket.dokunus, value: etkin)
    }

    @ViewBuilder
    private var olculu: some View {
        let icerik = etiket
            .font(Tema.yazi(.onest, b.yazi, [.wght: 600]))
            .symbolRenderingMode(.hierarchical)
            .lineLimit(1)
            .kartBulaniklastir(3, saydamlik: 0.6)
        if b.daire {
            icerik.frame(width: b.yukseklik, height: b.yukseklik)
        } else {
            icerik
                .padding(.horizontal, b.yatayPay)
                .frame(maxWidth: b.genis ? .infinity : nil)
                .frame(height: b.yukseklik)
        }
    }
}

private struct SahneDugmeCami: ViewModifier {
    let cam: Bool

    @ViewBuilder
    func body(content: Content) -> some View {
        if cam { content.sahneCam(Capsule()) } else { content }
    }
}

/// Çizimin kendisi olan düğmeler (resim dairesi, kitap kartı): yalnız basılınca hafifçe küçülür.
struct SahneBasma: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        SahneBasmaGovdesi(etiket: configuration.label, basili: configuration.isPressed)
    }
}

private struct SahneBasmaGovdesi<Etiket: View>: View {
    let etiket: Etiket
    let basili: Bool
    @Environment(\.accessibilityReduceMotion) private var hareketiAzalt

    var body: some View {
        etiket
            .scaleEffect(basili && !hareketiAzalt ? 0.985 : 1)
            .opacity(basili ? 0.85 : 1)
            .animation(Tema.Hareket.dokunus, value: basili)
    }
}
#endif
