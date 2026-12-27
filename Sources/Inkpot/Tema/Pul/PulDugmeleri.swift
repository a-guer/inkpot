#if os(macOS)
import SwiftUI

/// Pul temasının düz kapsülü ya da dairesi (cam değil: taslaktaki basılı görünüş). Üstüne gelince ve basılınca ton,
/// basılınca hafif küçülme ("Hareketi azalt"ta yalnız ton); kapalıyken soluk.
struct PulDugmeBicimi: ButtonStyle {
    let zemin: Color
    let yazi: Color
    var yukseklik: CGFloat = 44
    var yatayPay: CGFloat = 17
    var boyut: CGFloat = 15
    /// Kare ölçü: simge düğmesi.
    var daire = false
    /// Verilirse etiketin yerine bu SF simgesi çizilir (adı düğmenin VoiceOver etiketinde kalır).
    var simge: String? = nil

    func makeBody(configuration: Configuration) -> some View {
        PulDugmeGovdesi(b: self, etiket: configuration.label, basili: configuration.isPressed)
    }

    /// Sayfanın ve kartın üstündeki krem düğme; `vurgulu`: süren iş (okurken Dinle).
    static func krem(vurgulu: Bool = false, yukseklik: CGFloat = 44, yatayPay: CGFloat = 17,
                     daire: Bool = false) -> PulDugmeBicimi {
        PulDugmeBicimi(zemin: vurgulu ? Tema.Renk.dugme : PulRenk.krem,
                       yazi: vurgulu ? Tema.Renk.dugmeYazi : Tema.Renk.murekkep,
                       yukseklik: yukseklik, yatayPay: yatayPay, daire: daire)
    }
}

private struct PulDugmeGovdesi<Etiket: View>: View {
    let b: PulDugmeBicimi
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
        icerik
            .font(Tema.Yazi.arayuz(b.boyut, .semibold))
            .foregroundStyle(b.yazi)
            .lineLimit(1)
            .padding(.horizontal, b.daire ? 0 : b.yatayPay)
            .frame(width: b.daire ? b.yukseklik : nil, height: b.yukseklik)
            .background {
                Capsule().fill(b.zemin)
                Capsule().fill(b.yazi.opacity(ton))
            }
            .contentShape(Capsule())
            .scaleEffect(basili && !hareketiAzalt ? 0.97 : 1)
            .opacity(etkin ? 1 : 0.5)
            .onHover { uzerinde = $0 }
            .animation(Tema.Hareket.dokunus, value: uzerinde)
            .animation(Tema.Hareket.dokunus, value: basili)
    }

    @ViewBuilder
    private var icerik: some View {
        if let simge = b.simge {
            Image(systemName: simge)
                .font(.system(size: 16, weight: .semibold))
        } else {
            etiket
        }
    }
}
#endif
