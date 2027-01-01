#if os(macOS)
import InkpotCore
import SwiftUI

enum YolMetni {
    /// "%88’ini anlıyorsun".
    static func anliyorsun(_ yuzde: Int) -> String {
        "%\(yuzde)\(yuzdeBelirtmeEki(yuzde).replacingOccurrences(of: "'", with: "’")) anlıyorsun"
    }
}

/// Sahnenin önünde duran koyu pano: liste ve kaldığın yer kartı. Arkasında bulanıklık yoktur: sahne yürürken her karede yeniden
/// hesaplanırdı. "Saydamlığı azalt"ta bütünüyle dolu.
struct YolPanosu: ViewModifier {
    let zemin: Color
    let opaklik: Double
    let kenar: Color
    @Environment(\.accessibilityReduceTransparency) private var saydamligiAzalt
    @Environment(\.colorSchemeContrast) private var karsitlik

    func body(content: Content) -> some View {
        let sekil = RoundedRectangle(cornerRadius: min(Tema.Kose.yuzey, 26), style: .continuous)
        content
            .background(zemin.opacity(saydamligiAzalt ? 1 : opaklik), in: sekil)
            .clipShape(sekil)
            .overlay(sekil.strokeBorder(karsitlik == .increased ? Color.white.opacity(0.6) : kenar, lineWidth: 1).allowsHitTesting(false))
            .contentShape(sekil)
            .background {
                // Gölge yalnız dışarı düşer: yarı saydam panonun altında koyuluk birikmez.
                sekil
                    .fill(zemin)
                    .shadow(color: Tema.Renk.sabit(0x050618, 0.5), radius: 26, y: 18)
                    .mask {
                        Rectangle()
                            .padding(-90)
                            .overlay(sekil.blendMode(.destinationOut))
                            .compositingGroup()
                    }
                    .allowsHitTesting(false)
            }
    }
}

/// Sahnenin sıcak ana düğmesi: "Devam et", "Kaldığın yere dön".
struct YolAmberBicimi: ButtonStyle {
    let kose: CGFloat

    func makeBody(configuration: Configuration) -> some View { Govde(etiket: configuration.label, kose: kose, basili: configuration.isPressed) }

    private struct Govde<Etiket: View>: View {
        let etiket: Etiket
        let kose: CGFloat
        let basili: Bool
        @State private var uzerinde = false
        @Environment(\.accessibilityReduceMotion) private var hareketiAzalt
        @Environment(\.isEnabled) private var etkin

        var body: some View {
            let sekil = RoundedRectangle(cornerRadius: min(Tema.Kose.dugme, kose), style: .continuous)
            etiket
                .foregroundStyle(Tema.Renk.sabit(0x1F1A38))
                .background(Tema.Renk.sabit(basili ? 0xF5BD5A : uzerinde ? 0xFFD88F : 0xFFCB6E), in: sekil)
                .contentShape(sekil)
                .scaleEffect(basili && !hareketiAzalt ? 0.985 : 1)
                .opacity(etkin ? 1 : 0.8)
                .onHover { uzerinde = $0 }
                .animation(Tema.Hareket.dokunus, value: uzerinde)
                .animation(Tema.Hareket.dokunus, value: basili)
        }
    }
}

/// Gece sahnesindeki küçük düğmelerin üzerine gelince aydınlanan zemini.
struct YolSessizBicimi: ButtonStyle {
    var kose: CGFloat = 14
    var zemin = 0.0
    var uzerindeki = 0.16

    func makeBody(configuration: Configuration) -> some View { Govde(b: self, etiket: configuration.label, basili: configuration.isPressed) }

    private struct Govde<Etiket: View>: View {
        let b: YolSessizBicimi
        let etiket: Etiket
        let basili: Bool
        @State private var uzerinde = false

        var body: some View {
            let sekil = RoundedRectangle(cornerRadius: min(Tema.Kose.dugme, b.kose), style: .continuous)
            etiket
                .background(Tema.Renk.sabit(0xFFFFFF, uzerinde ? b.uzerindeki : b.zemin), in: sekil)
                .contentShape(sekil)
                .opacity(basili ? 0.75 : 1)
                .onHover { uzerinde = $0 }
                .animation(Tema.Hareket.dokunus, value: uzerinde)
        }
    }
}
#endif
