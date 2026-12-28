#if os(macOS)
import InkpotCore
import SwiftUI

// Akşam'ın ortak malzemesi: taslaktaki renk sabitleri, koyu cam, camın dış gölgesi ve iki düğme biçimi.

/// Taslaktaki sabit renkler (`TemaPaleti` ve `AksamBoya` dışında kalanlar).
enum AksamTon {
    /// Camın içindeki koyu dolgu: sahne parlak olsa da üstündeki yazı okunur.
    static var gece: Color { Tema.Renk.sabit(0x0F1430) }
    /// Sokaktaki levhalar.
    static var levha: Color { Tema.Renk.sabit(0x20233F) }
    static var sari: Color { Tema.Renk.sabit(AksamBoya.isik) }
    static var krem: Color { Tema.Renk.sabit(AksamBoya.krem) }
    /// Sayfadaki metin.
    static var metin: Color { Tema.Renk.sabit(0xF6F1E6) }
    static var altBaslik: Color { Tema.Renk.sabit(0xE6E3EF) }
    /// Cam içindeki kutu, çip ve küçük düğme.
    static var kutu: Color { Color.white.opacity(0.10) }
}

// MARK: - Cam

/// Camın türü: içindeki koyu dolgunun yoğunluğu ve "Saydamlığı azalt"taki opak geçişi.
enum AksamCamTuru {
    case panel, dock, dugme

    var koyuluk: Double {
        switch self {
        case .panel: 0.42
        case .dock: 0.60
        case .dugme: 0.60
        }
    }

    /// Dolgunun rengi. Sistem camı arkasını grileştirip karartır; panelde üst yarı doygun gece mavisi, alt yarı arkadaki
    /// evlerin sıcak ışığıdır, düğme de gökten açık bir mavidir (taslaktaki gibi).
    var dolgu: Gradient {
        switch self {
        case .panel:
            Gradient(stops: [Gradient.Stop(color: Tema.Renk.sabit(0x020C4C), location: 0.40),
                             Gradient.Stop(color: Tema.Renk.sabit(0x4A3E64), location: 0.58),
                             Gradient.Stop(color: Tema.Renk.sabit(0x4A3E64), location: 0.90),
                             Gradient.Stop(color: Tema.Renk.sabit(0x2A2C58), location: 1)])
        case .dock:
            Gradient(colors: [AksamTon.gece])
        case .dugme:
            Gradient(colors: [Tema.Renk.sabit(0x32518A)])
        }
    }

    /// "Saydamlığı azalt": arkası görünmez, ama gecenin tonları kalır (camın taslaktaki renkleri).
    var opak: Gradient {
        switch self {
        case .panel:
            Gradient(stops: [Gradient.Stop(color: Tema.Renk.sabit(0x0D1C43), location: 0),
                             Gradient.Stop(color: Tema.Renk.sabit(0x0F264F), location: 0.38),
                             Gradient.Stop(color: Tema.Renk.sabit(0x243250), location: 0.54),
                             Gradient.Stop(color: Tema.Renk.sabit(0x3D3850), location: 0.78),
                             Gradient.Stop(color: Tema.Renk.sabit(0x2A3050), location: 1)])
        case .dock:
            Gradient(colors: [Tema.Renk.sabit(0x262946), Tema.Renk.sabit(0x2C2A46)])
        case .dugme:
            Gradient(colors: [Tema.Renk.sabit(0x283F68), Tema.Renk.sabit(0x2A4169)])
        }
    }
}

/// Koyu cam yüzey: Liquid Glass, üstünde gece dolgusu ve taslaktaki ince açık kenar.
struct AksamCam<S: InsettableShape>: ViewModifier {
    let sekil: S
    let tur: AksamCamTuru
    @Environment(\.accessibilityReduceTransparency) private var saydamligiAzalt

    func body(content: Content) -> some View {
        zeminli(content)
            .overlay {
                sekil.strokeBorder(kenar, lineWidth: 1)
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
            }
    }

    @ViewBuilder
    private func zeminli(_ content: Content) -> some View {
        if saydamligiAzalt {
            content.background {
                sekil.fill(LinearGradient(gradient: tur.opak, startPoint: .top, endPoint: .bottom))
            }
        } else {
            content
                .background {
                    sekil.fill(LinearGradient(gradient: tur.dolgu, startPoint: .top, endPoint: .bottom))
                        .opacity(tur.koyuluk)
                }
                .glassEffect(.regular, in: sekil)
        }
    }

    private var kenar: LinearGradient {
        LinearGradient(colors: [Color.white.opacity(0.28), Color.white.opacity(0.12)],
                       startPoint: .top, endPoint: .bottom)
    }
}

extension View {
    func aksamCam<S: InsettableShape>(_ sekil: S, _ tur: AksamCamTuru) -> some View {
        modifier(AksamCam(sekil: sekil, tur: tur))
    }
}

/// Camın altındaki geniş, yumuşak gölge; yalnız şeklin dışına düşer (cam kararmaz). Yalnız boyu değişince çizilir.
struct AksamGolgesi: View {
    let kose: CGFloat
    private static let tasma: CGFloat = 90

    var body: some View {
        let kose = self.kose
        Canvas { ctx, boyut in
            let kutu = CGRect(origin: .zero, size: boyut).insetBy(dx: Self.tasma, dy: Self.tasma)
            guard kutu.width > 0, kutu.height > 0 else { return }
            let yol = Path(roundedRect: kutu, cornerRadius: min(kose, kutu.height / 2), style: .continuous)
            ctx.clip(to: yol, options: .inverse)
            ctx.addFilter(.blur(radius: 28))
            ctx.fill(yol.offsetBy(dx: 0, dy: 24), with: .color(Tema.Renk.sabit(0x040618, 0.45)))
        }
        .padding(-Self.tasma)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

// MARK: - Düğmeler

/// Akşam'ın kapsül düğmesi: üst satırda koyu cam, belirgin eylemde sarı ışık, cam panelin içinde açık dolgu.
struct AksamKapsulBicimi: ButtonStyle {
    enum Yuzey { case cam, sari, acik }

    var yuzey: Yuzey = .cam
    var yukseklik: CGFloat = 44
    var yatayPay: CGFloat = 18
    var yazi: CGFloat = 15

    func makeBody(configuration: Configuration) -> some View {
        AksamKapsulGovdesi(b: self, etiket: configuration.label, basili: configuration.isPressed)
    }
}

private struct AksamKapsulGovdesi<Etiket: View>: View {
    let b: AksamKapsulBicimi
    let etiket: Etiket
    let basili: Bool
    @State private var uzerinde = false
    @Environment(\.accessibilityReduceMotion) private var hareketiAzalt
    @Environment(\.isEnabled) private var etkin

    private var ton: Double {
        guard etkin else { return 0 }
        return basili ? 0.14 : (uzerinde ? 0.07 : 0)
    }

    var body: some View {
        zeminli
            .overlay {
                Capsule().fill((b.yuzey == .sari ? Color.black : Color.white).opacity(ton))
                    .allowsHitTesting(false)
            }
            .scaleEffect(basili && !hareketiAzalt ? 0.97 : 1)
            .opacity(etkin ? 1 : 0.5)
            .onHover { uzerinde = $0 }
            .animation(Tema.Hareket.dokunus, value: uzerinde)
            .animation(Tema.Hareket.dokunus, value: basili)
    }

    private var govde: some View {
        etiket
            .labelStyle(CizgiEtiketi())
            .font(Tema.Yazi.arayuz(b.yazi, .semibold))
            .symbolRenderingMode(.monochrome)
            .foregroundStyle(b.yuzey == .sari ? Tema.Renk.dugmeYazi : Tema.Renk.murekkep)
            .lineLimit(1)
            .fixedSize(horizontal: true, vertical: false)
            .padding(.horizontal, b.yatayPay)
            .frame(height: b.yukseklik)
            .contentShape(Capsule())
    }

    @ViewBuilder
    private var zeminli: some View {
        switch b.yuzey {
        case .cam: govde.aksamCam(Capsule(), .dugme)
        case .sari: govde.background(AksamTon.sari, in: Capsule())
        case .acik: govde.background(AksamTon.kutu, in: Capsule())
        }
    }
}

/// Cam panelin içindeki yuvarlak simge düğmesi (kapat, sesli oku, yazı boyutu).
struct AksamDaireBicimi: ButtonStyle {
    var boyut: CGFloat = 44

    func makeBody(configuration: Configuration) -> some View {
        AksamDaireGovdesi(boyut: boyut, etiket: configuration.label, basili: configuration.isPressed)
    }
}

private struct AksamDaireGovdesi<Etiket: View>: View {
    let boyut: CGFloat
    let etiket: Etiket
    let basili: Bool
    @State private var uzerinde = false
    @Environment(\.isEnabled) private var etkin

    var body: some View {
        etiket
            .foregroundStyle(Tema.Renk.murekkep)
            .frame(width: boyut, height: boyut)
            .background(Color.white.opacity(basili ? 0.26 : (uzerinde && etkin ? 0.19 : 0.12)), in: Circle())
            .contentShape(Circle())
            .opacity(etkin ? 1 : 0.4)
            .onHover { uzerinde = $0 }
            .animation(Tema.Hareket.dokunus, value: uzerinde)
            .animation(Tema.Hareket.dokunus, value: basili)
    }
}
#endif
