#if os(macOS)
import InkpotCore
import SwiftUI

/// Listenin üstündeki duraklar: altlarındaki çizgi orada yanan lambalar kadar ışıklıdır. Tıklanınca o durağa yürünür.
struct DurakSeridi: View {
    let duraklar: [YolDuragi]
    let oranlar: [Double]
    /// Listenin başındaki durak; aramada nil.
    let secili: Int?
    let sec: (Int) -> Void

    var body: some View {
        HStack(spacing: 4) {
            ForEach(Array(duraklar.enumerated()), id: \.element.id) { i, d in
                Button { sec(i) } label: {
                    VStack(spacing: 5) {
                        Text(verbatim: d.lvl)
                            .font(Tema.Yazi.arayuz(13.5, .semibold))
                        Capsule()
                            .fill(Tema.Renk.sabit(0xBEC4F0, 0.25))
                            .overlay(alignment: .leading) {
                                Capsule()
                                    .fill(Tema.Renk.sabit(0xFFCB6E))
                                    .frame(width: 26 * oranlar[i])
                            }
                            .frame(width: 26, height: 3)
                    }
                    .frame(maxWidth: .infinity)
                    .frame(height: 38)
                }
                .buttonStyle(DurakBicimi(secili: i == secili))
                .accessibilityLabel(Text(verbatim: "\(d.lvl), \(d.ad)"))
                .accessibilityAddTraits(i == secili ? .isSelected : [])
                .help(Text(verbatim: d.ad))
            }
        }
        .padding(4)
        .background(Tema.Renk.sabit(0xFFFFFF, 0.07), in: RoundedRectangle(cornerRadius: min(Tema.Kose.cip, 14), style: .continuous))
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Duraklar")
    }
}

private struct DurakBicimi: ButtonStyle {
    let secili: Bool

    func makeBody(configuration: Configuration) -> some View {
        Govde(etiket: configuration.label, secili: secili, basili: configuration.isPressed)
    }

    private struct Govde<Etiket: View>: View {
        let etiket: Etiket
        let secili: Bool
        let basili: Bool
        @State private var uzerinde = false

        var body: some View {
            let sekil = RoundedRectangle(cornerRadius: min(Tema.Kose.cip, 10), style: .continuous)
            etiket
                .foregroundStyle(secili ? Color.white : Tema.Renk.sabit(0xD9D5E8))
                .background(Tema.Renk.sabit(0xFFFFFF, secili ? 0.16 : basili ? 0.12 : uzerinde ? 0.07 : 0), in: sekil)
                .contentShape(sekil)
                .onHover { uzerinde = $0 }
                .animation(Tema.Hareket.dokunus, value: uzerinde)
                .animation(Tema.Hareket.dokunus, value: secili)
        }
    }
}

/// Yolun küçük haritası: her metin bir çizgi, okunanlar ışıklı, görünen kısım çerçeveli. Sürükleyince yolda gezilir. Farenindir;
/// klavye ve VoiceOver aynı işi listede ve duraklarda bulur.
struct YolHaritaSeridi: View {
    static let en: CGFloat = 18
    let harita: YolHaritasi
    let hal: YolHali
    let gezinti: YolGezintisi

    var body: some View {
        ZStack {
            Cizgiler(harita: harita, hal: hal)
            Cerceve(kayma: gezinti.kayma, boy: harita.yerlesim.boy)
        }
        .frame(width: Self.en)
        .contentShape(Rectangle())
        .overlay {
            GeometryReader { g in
                Color.clear
                    .contentShape(Rectangle())
                    .gesture(DragGesture(minimumDistance: 0).onChanged { s in
                        let oran = s.location.y / max(g.size.height, 1)
                        gezinti.atla(oran * harita.yerlesim.boy - gezinti.kayma.gorunen / 2)
                    })
            }
        }
        .help("Yolun tamamı")
        .accessibilityHidden(true)
    }

    private struct Cizgiler: View {
        let harita: YolHaritasi
        let hal: YolHali

        var body: some View {
            Canvas { ctx, boyut in
                let d = harita.duzen.duraklar, ara = 7.0
                let adim = (Double(boyut.height) - ara * Double(max(d.count - 1, 0))) / Double(max(harita.liste.count, 1))
                var yanik = Path(), sonuk = Path()
                for (s, durak) in d.enumerated() {
                    for i in durak.satirlar where i != hal.kalan {
                        let r = CGRect(x: 5, y: Double(s) * ara + Double(i) * adim, width: Double(boyut.width) - 10, height: max(0.8, adim - 0.55))
                        if hal.okunan[i] { yanik.addRect(r) } else { sonuk.addRect(r) }
                    }
                }
                ctx.fill(sonuk, with: .color(Tema.Renk.sabit(0xBEC4F0, 0.26)))
                ctx.fill(yanik, with: .color(Tema.Renk.sabit(0xFFCB6E, 0.9)))
                if let i = hal.kalan {
                    let y = Double(harita.durak(i)) * ara + Double(i) * adim
                    ctx.fill(Path(CGRect(x: 2, y: y, width: Double(boyut.width) - 4, height: max(2, adim - 0.55))), with: .color(Tema.Renk.sabit(0xFFF0C4)))
                }
            }
        }
    }

    /// Listenin görünen kısmı.
    private struct Cerceve: View {
        let kayma: YolKaymasi
        let boy: Double

        var body: some View {
            let y = kayma.y, gorunen = kayma.gorunen
            Canvas { ctx, boyut in
                let h = Double(boyut.height), uzun = max(18, gorunen / max(boy, 1) * h)
                let r = CGRect(x: 1, y: min(max(y / max(boy, 1) * h, 0), h - uzun) + 1, width: Double(boyut.width) - 2, height: uzun - 2)
                ctx.stroke(Path(roundedRect: r, cornerRadius: 4), with: .color(Tema.Renk.sabit(0xF3EEE4, 0.75)), lineWidth: 1.5)
            }
        }
    }
}
#endif
