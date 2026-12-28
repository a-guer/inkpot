#if os(macOS)
import SwiftUI

/// Uygulamanın metinli düğmeleri tek biçimden: dolu (belirgin eylem), cam (ikinci eylem) ya da sade (zeminsiz). Renk,
/// yazı ve köşe temadan (`Tema.Kose.dugme`: Akşam ve Sahne'de kapsül, Afiş'te köşeli). Üstüne gelince hafif ton,
/// basılınca koyulaşır ve küçülür ("Hareketi azalt"ta yalnız ton); kapalıyken soluk; "Saydamlığı azalt"ta cam opaktır.
///
/// `zeminde`: düğme kart ya da kâğıt üstünde değil, doğrudan pencere zemini üstünde. Zemini düğme renginde olan temalarda
/// (Pul, Açık kitap) dolu düğme orada tersine döner; yoksa zeminde kaybolurdu.
struct TemaDugmesi: ButtonStyle {
    enum Tur: Equatable {
        case dolu
        /// `vurgulu`: süren iş (ör. okurken Dinle), düğme renginde cam.
        case cam(vurgulu: Bool = false)
        case sade
    }

    var tur: Tur = .dolu
    var zeminde = false
    var yukseklik: CGFloat = 44
    var yatayPay: CGFloat = 18
    var yazi: CGFloat = 14
    /// Genişliği doldurur (kart altındaki tam genişlik düğme).
    var genis = false

    func makeBody(configuration: Configuration) -> some View {
        Govde(b: self, etiket: configuration.label, basili: configuration.isPressed)
    }

    private struct Govde<Etiket: View>: View {
        let b: TemaDugmesi
        let etiket: Etiket
        let basili: Bool
        @State private var uzerinde = false
        @Environment(\.accessibilityReduceMotion) private var hareketiAzalt
        @Environment(\.accessibilityReduceTransparency) private var saydamligiAzalt
        @Environment(\.isEnabled) private var etkin

        private var dolgulu: Bool { b.tur == .dolu || b.tur == .cam(vurgulu: true) }

        private var yaziRengi: Color {
            if dolgulu { return b.zeminde ? Tema.Renk.zeminDugmeYazi : Tema.Renk.dugmeYazi }
            // Cam kendi tonunu taşır: üstündeki yazı mürekkep. Sade düğmenin zemini yoktur.
            if b.tur == .sade { return b.zeminde ? Tema.Renk.zeminIkincil : Tema.Renk.ikincil }
            return Tema.Renk.murekkep
        }

        private var dolguRengi: Color { b.zeminde ? Tema.Renk.zeminDugme : Tema.Renk.dugme }

        /// Üstüne gelme ve basılma tonu.
        private var ton: Color {
            guard etkin else { return .clear }
            let k = dolgulu ? (basili ? 0.16 : (uzerinde ? 0.08 : 0)) : (basili ? 0.10 : (uzerinde ? 0.05 : 0))
            return yaziRengi.opacity(k)
        }

        var body: some View {
            let sekil = RoundedRectangle(cornerRadius: min(Tema.Kose.dugme, b.yukseklik / 2), style: .continuous)
            let govde = etiket
                .font(Tema.Yazi.arayuz(b.yazi, dolgulu ? .semibold : .medium))
                .symbolRenderingMode(.hierarchical)
                .foregroundStyle(yaziRengi)
                .lineLimit(1)
                .padding(.horizontal, b.yatayPay)
                .frame(maxWidth: b.genis ? .infinity : nil)
                .frame(height: b.yukseklik)
                .contentShape(sekil)
            Group {
                switch b.tur {
                case .dolu:
                    govde.background(sekil.fill(dolguRengi))
                case .cam(let vurgulu):
                    if vurgulu && (saydamligiAzalt || TemaDeposu.ortak.secili.duzKagit) {
                        govde.background(sekil.fill(dolguRengi))
                    } else {
                        govde.camYuzey(sekil, ton: vurgulu ? dolguRengi : nil)
                            .overlay {
                                // Afiş'te beyaz zemin üstünde beyaz cam görünmez: ince siyah kenar.
                                if TemaDeposu.ortak.secili == .afis, !vurgulu {
                                    sekil.strokeBorder(Tema.Renk.murekkep.opacity(0.24), lineWidth: 1)
                                        .allowsHitTesting(false)
                                }
                            }
                    }
                case .sade:
                    govde
                }
            }
            .overlay { sekil.fill(ton).allowsHitTesting(false) }
            .scaleEffect(basili && !hareketiAzalt ? 0.97 : 1)
            .opacity(etkin ? 1 : 0.5)
            .onHover { uzerinde = $0 }
            .animation(Tema.Hareket.dokunus, value: uzerinde)
            .animation(Tema.Hareket.dokunus, value: basili)
            .animation(Tema.Hareket.dokunus, value: etkin)
        }
    }
}

extension ButtonStyle where Self == TemaDugmesi {
    static func tema(_ tur: TemaDugmesi.Tur = .dolu, zeminde: Bool = false, yukseklik: CGFloat = 44,
                     yatayPay: CGFloat = 18, yazi: CGFloat = 14, genis: Bool = false) -> TemaDugmesi {
        TemaDugmesi(tur: tur, zeminde: zeminde, yukseklik: yukseklik, yatayPay: yatayPay, yazi: yazi, genis: genis)
    }
}
#endif
