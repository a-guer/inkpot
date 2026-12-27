#if os(macOS)
import InkpotCore
import SwiftUI

// Sahne temasının ortak parçaları: renkler, cam yüzey, düğme biçimi ve çerçeveye yerleştirme.

/// Taslağın kendi renkleri; öbürleri `Tema.Renk`'ten.
enum SahneRenk {
    static var mavi: Color { Tema.Renk.ikili(0x8DBDF3, 0x24437A) }
    static var mor: Color { Tema.Renk.ikili(0xC7B8EA, 0x3B3566) }
    static var sari: Color { Tema.Renk.ikili(0xFFD98A, 0x5B4A34) }

    /// Camın içindeki beyaz (taslakta %46); koyuda gecenin açık mavisi.
    static var cam: Color { Tema.Renk.ikili(0xFFFFFF, 0xA9C4F5, acikAlfa: 0.46, koyuAlfa: 0.09) }
    /// Ortadaki kitap kartı daha dolu (%62).
    static var ortaKart: Color { Tema.Renk.ikili(0xFFFFFF, 0xA9C4F5, acikAlfa: 0.62, koyuAlfa: 0.13) }
    /// Gerçek camın (Liquid Glass) tonu: cam kendi beyazını kattığından beyaz yerine taslaktaki uçuk mavi.
    static var camTonu: Color { Tema.Renk.ikili(0xCDEBFF, 0xA9C4F5, acikAlfa: 0.40, koyuAlfa: 0.09) }
    static var ortaKartTonu: Color { Tema.Renk.ikili(0xCDEBFF, 0xA9C4F5, acikAlfa: 0.58, koyuAlfa: 0.13) }

    /// Zemin renklerinin camdan görünen, doygunlaşmış hâli (taslakta `saturate(1.8)`): opak cam bunlarla boyanır.
    static var camZemini: Color { Tema.Renk.ikili(0xACDFFF, 0x14203A) }
    static var camMavisi: Color { Tema.Renk.ikili(0x6DC2FF, 0x24437A) }
    static var camMoru: Color { Tema.Renk.ikili(0xCDB3FF, 0x3B3566) }
    static var camSarisi: Color { Tema.Renk.ikili(0xFFD64F, 0x5B4A34) }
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

    /// Tek satırlık kelimenin genişliğe sığan puntosu (en çok `enCok`, en az 13). `minimumScaleFactor` sığan kelimeyi de en
    /// küçüğe indiriyordu.
    func sigan(_ kelime: String, enCok: CGFloat, genislik: CGFloat) -> CGFloat {
        min(enCok, max(genislik / (CGFloat(max(kelime.count, 1)) * 0.60), 13)).rounded()
    }

    /// Görünümü çerçevesine koyar; kap sol üstten hizalı bir yığın olmalıdır.
    func sahneYeri(_ r: CGRect, _ hiza: Alignment = .center) -> some View {
        frame(width: max(r.width, 0), height: max(r.height, 0), alignment: hiza)
            .offset(x: r.minX, y: r.minY)
    }

    /// Taslağın camı: arkadaki daireleri uçuk gösteren mavi cam, parlak kenar, altında yumuşak mor gölge.
    func sahneCam<S: InsettableShape>(_ sekil: S, _ tur: SahneCamTuru = .cam) -> some View {
        modifier(SahneCamYuzeyi(sekil: sekil, tur: tur))
    }
}

/// Camın doluluğu: çip ve düğme, ortadaki kitap kartı, yazı taşıyan panel.
enum SahneCamTuru {
    case cam, orta, panel

    /// Opak camda doygun zeminin üstüne gelen ton.
    var ton: Color {
        switch self {
        case .cam: SahneRenk.cam
        case .orta: SahneRenk.ortaKart
        case .panel: Tema.Renk.kartCami
        }
    }

    /// Gerçek camın tonu.
    var camTonu: Color {
        switch self {
        case .cam: SahneRenk.camTonu
        case .orta: SahneRenk.ortaKartTonu
        case .panel: Tema.Renk.kartCami
        }
    }
}

struct SahneCamYuzeyi<S: InsettableShape>: ViewModifier {
    let sekil: S
    let tur: SahneCamTuru
    @Environment(\.geceSahnesi) private var gece
    @Environment(\.accessibilityReduceTransparency) private var saydamligiAzalt

    func body(content: Content) -> some View {
        camli(content)
            .overlay { SahneCamKenari(sekil: sekil) }
            // Gölge yalnız camın dışına düşer: `.shadow` içindeki resimlere ve düğmelere de gölge verirdi.
            .background { SahneGolgesi(sekil: sekil) }
    }

    @ViewBuilder
    private func camli(_ content: Content) -> some View {
        if saydamligiAzalt && !gece {
            content.background { SahneOpakCam(sekil: sekil, ton: tur.ton) }
        } else {
            content.camYuzey(sekil, ton: gece ? nil : tur.camTonu)
        }
    }
}

/// Camın altındaki yumuşak gölge (taslakta 0 18 44, %16); şeklin içi boştur.
struct SahneGolgesi<S: InsettableShape>: View {
    let sekil: S

    var body: some View {
        ZStack {
            sekil.fill(Tema.Renk.ikili(0x281E50, 0x050A18, acikAlfa: 0.16, koyuAlfa: 0.34))
                .blur(radius: 22)
                .offset(y: 18)
            sekil.fill(Color.black)
                .blendMode(.destinationOut)
        }
        .compositingGroup()
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

// MARK: - Opak cam

/// Sahnenin zemini: opak cam arkasındaki daireleri buradan bilir. Kabuk (`SahneDuzen`) yazar.
struct SahneZeminBilgisi: Equatable {
    var pencere = CGSize(width: 1440, height: 900)
    var kitaplik = false
}

extension EnvironmentValues {
    @Entry var sahneZemini: SahneZeminBilgisi = SahneZeminBilgisi()
}

/// "Saydamlığı azalt"ta cam: arkası görünmez, ama taslaktaki görünümü boyanır. Zemin rengi ve üç daire, pencerede durdukları
/// yerde ve kenarları yumuşak, camın içinde yeniden çizilir; üstüne camın beyazı gelir.
struct SahneOpakCam<S: InsettableShape>: View {
    let sekil: S
    let ton: Color
    @Environment(\.sahneZemini) private var zemin

    var body: some View {
        sekil.fill(SahneRenk.camZemini)
            .overlay {
                GeometryReader { g in
                    daireler(g.frame(in: .global))
                }
                .clipShape(sekil)
            }
            .overlay { sekil.fill(ton) }
            .overlay { SahneCamIsigi(sekil: sekil) }
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }

    private func daireler(_ cerceve: CGRect) -> some View {
        let yerler: [CGRect] = sahneDaireleri(pencere: zemin.pencere, kitaplik: zemin.kitaplik)
        let renkler: [Color] = [SahneRenk.camMavisi, SahneRenk.camMoru, SahneRenk.camSarisi]
        return ZStack(alignment: .topLeading) {
            Color.clear
            ForEach(0..<renkler.count, id: \.self) { i in
                if yerler.indices.contains(i) {
                    let yer = yerler[i].insetBy(dx: -SahneYumusakDaire.tasma, dy: -SahneYumusakDaire.tasma)
                    SahneYumusakDaire(renk: renkler[i], cap: yerler[i].width)
                        .sahneYeri(yer.offsetBy(dx: -cerceve.minX, dy: -cerceve.minY))
                }
            }
        }
    }
}

/// Kenarı bulanık daire (taslakta `blur(22px)`): bulanıklık süzgeci yerine renk geçişi, sürüklerken de ucuzdur.
private struct SahneYumusakDaire: View {
    static let tasma: CGFloat = 44

    let renk: Color
    let cap: CGFloat

    private var duraklar: [Gradient.Stop] {
        let paylar: [Double] = [1, 0.93, 0.84, 0.69, 0.5, 0.31, 0.16, 0.07, 0]
        return paylar.enumerated().map { i, pay in
            Gradient.Stop(color: renk.opacity(pay), location: CGFloat(i) / CGFloat(paylar.count - 1))
        }
    }

    var body: some View {
        Rectangle().fill(RadialGradient(stops: duraklar, center: .center,
                                        startRadius: max(cap / 2 - Self.tasma, 0), endRadius: cap / 2 + Self.tasma))
    }
}

/// Camın kenarlarından içeri sızan ışık (taslakta `inset 0 -10px 24px`): altta belirgin.
private struct SahneCamIsigi<S: InsettableShape>: View {
    let sekil: S
    @Environment(\.colorScheme) private var renkDuzeni

    var body: some View {
        sekil.stroke(Color.white.opacity(renkDuzeni == .dark ? 0.04 : 0.15), lineWidth: 22)
            .blur(radius: 8)
            .offset(y: -7)
            .clipShape(sekil)
    }
}

/// Camın ince ışığı: üstte beyaz, aşağı doğru solar.
struct SahneCamKenari<S: InsettableShape>: View {
    let sekil: S
    @Environment(\.colorScheme) private var renkDuzeni

    var body: some View {
        let ust: Double = renkDuzeni == .dark ? 0.30 : 1
        let alt: Double = renkDuzeni == .dark ? 0.10 : 0.60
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
            .background { Capsule(style: .circular).fill(dolgu) }
            .overlay { Capsule(style: .circular).fill(yaziRengi.opacity(ton)).allowsHitTesting(false) }
            .contentShape(Capsule(style: .circular))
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
        if cam { content.sahneCam(Capsule(style: .circular)) } else { content }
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
