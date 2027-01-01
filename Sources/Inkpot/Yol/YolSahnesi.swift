#if os(macOS)
import AppKit
import InkpotCore
import SwiftUI

/// Kıyı yolunun sahnesi: gök ve deniz, üstünde yürüyen yol, durak levhaları, kaldığın lambanın nefesi, lambanın ipucu.
/// Kamerayı yalnız buradaki katlar okur.
struct YolSahnesi: View {
    let harita: YolHaritasi
    let hal: YolHali
    let cerceve: YolCercevesi
    let gezinti: YolGezintisi
    /// Kaldığın lamba; nil: hepsi yanıyor ya da henüz bilinmiyor.
    let kalan: Int?
    /// Arka plan olarak durur (Çiftler): karartılır, kıpırdamaz, fareye yanıt vermez.
    let sonuk: Bool
    /// Kaldığın yer kartının yeri; altında kalan levha gizlenir.
    let kart: CGRect?
    let lambaAc: (Int) -> Void
    @Environment(\.accessibilityReduceMotion) private var hareketiAzalt

    var body: some View {
        ZStack(alignment: .topLeading) {
            ZeminKati(cerceve: cerceve)
                .equatable()
            // Çiftler'de hilal arama kutusuyla kartların arasında kesik kalır: orada doğmaz.
            AyKati(cerceve: cerceve)
                .equatable()
                .opacity(sonuk ? 0 : 1)
            YolKati(harita: harita, hal: hal, cerceve: cerceve, gezinti: gezinti)
            if !sonuk {
                if let kalan { NefesKati(yer: harita.duzen.yerler[kalan], cerceve: cerceve, kamera: gezinti.kamera) }
                SahneGirdisi(hareket: ustunde, tik: tik, kaydir: gezinti.kaydir)
                    .pointerStyle(gezinti.ipucu == nil ? .default : .link)
                LevhaKati(duraklar: harita.duzen.duraklar, cerceve: cerceve, kart: kart, kamera: gezinti.kamera) { i in
                    gezinti.duraga(i, hemen: hareketiAzalt)
                }
                if let ipucu = gezinti.ipucu, harita.liste.indices.contains(ipucu.sira) { ipucuLevhasi(ipucu) }
            }
            Tema.Renk.sabit(0x0B0E24, 0.74)
                .opacity(sonuk ? 1 : 0)
                .allowsHitTesting(false)
        }
        .frame(width: cerceve.boyut.width, height: cerceve.boyut.height, alignment: .topLeading)
        .background(Tema.Renk.sabit(0x141433))
        .clipped()
        .contentShape(Rectangle())
        .animation(Tema.Hareket.solma, value: sonuk)
        // Sahne tek resimdir: duraklar ve metinler listededir.
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: etiket))
        .accessibilityAddTraits(.isImage)
    }

    private var etiket: String {
        "Akşam denizinin kıyısında lambalı bir yol. "
            + (hal.kalan == nil && !hal.okunan.isEmpty ? "Bütün lambalar yanıyor." : "Okuduğun metinlerin lambaları yanıyor.") + " Metinler yandaki listede."
    }

    // MARK: Fare

    /// Farenin lambası; listenin ve kartın altında kalan yerde yoktur.
    private func lamba(_ n: CGPoint) -> Int? {
        guard n.x < cerceve.sahneEni, kart?.contains(n) != true else { return nil }
        return cerceve.bakis.lambaBul(harita.duzen.yerler, kamera: gezinti.kamera.yer - ondekiYol, x: n.x, y: n.y)
    }

    private func ustunde(_ n: CGPoint?) {
        let sira = n.flatMap(lamba)
        guard sira != gezinti.ipucu?.sira else { return }
        guard let sira, let l = cerceve.bakis.lamba(harita.duzen.yerler[sira] - gezinti.kamera.yer + ondekiYol) else {
            gezinti.ipucu = nil
            return
        }
        gezinti.ipucu = LambaIpucu(sira: sira, x: min(max(l.x, 150), cerceve.sahneEni - 140), y: l.y - max(12, l.r * 1.7))
    }

    private func tik(_ n: CGPoint) {
        guard let sira = lamba(n) else { return }
        gezinti.ipucu = nil
        lambaAc(sira)
    }

    private func ipucuLevhasi(_ i: LambaIpucu) -> some View {
        let r = harita.liste[i.sira]
        return VStack(spacing: 3) {
            Text(verbatim: r.t)
                .font(Tema.Yazi.baslik(15, agirlik: 600))
                .foregroundStyle(Tema.Renk.sabit(0x23302A))
                .environment(\.locale, ingilizceYerel)
            Text(verbatim: "\(r.tt) · \(r.w) sözcük\(hal.okunan[i.sira] ? " · okundu" : "")")
                .font(Tema.Yazi.arayuz(12.5))
                .foregroundStyle(Tema.Renk.sabit(0x46534D))
        }
        .multilineTextAlignment(.center)
        .fixedSize(horizontal: false, vertical: true)
        .padding(.horizontal, 14)
        .padding(.top, 9)
        .padding(.bottom, 10)
        .background(Tema.Renk.sabit(0xFFFAF0), in: RoundedRectangle(cornerRadius: min(Tema.Kose.cip, 14), style: .continuous))
        .shadow(color: .black.opacity(0.4), radius: 15, y: 10)
        .frame(width: 290, height: 160, alignment: .bottom)
        .position(x: i.x, y: i.y - 80)
        .allowsHitTesting(false)
        .transition(.opacity.animation(Tema.Hareket.dokunus))
    }
}

// MARK: - Çizim katları

private struct AyKati: View, Equatable {
    let cerceve: YolCercevesi

    nonisolated static func == (a: AyKati, b: AyKati) -> Bool { a.cerceve == b.cerceve }

    var body: some View {
        Canvas { ctx, _ in YolCizeri.ay(ctx, cerceve) }
            .allowsHitTesting(false)
    }
}

/// Gök, deniz, tepeler ve yolun taşı: yalnız boy değişince çizilir.
private struct ZeminKati: View, Equatable {
    let cerceve: YolCercevesi

    nonisolated static func == (a: ZeminKati, b: ZeminKati) -> Bool { a.cerceve == b.cerceve }

    var body: some View {
        Canvas { ctx, _ in YolCizeri.zemin(ctx, cerceve) }
            .allowsHitTesting(false)
    }
}

/// Yol, köyler, tekneler, fener ve lambalar: yürüyünce çizilir. Saat yalnız bir lamba tutuşurken işler.
private struct YolKati: View {
    let harita: YolHaritasi
    let hal: YolHali
    let cerceve: YolCercevesi
    let gezinti: YolGezintisi

    var body: some View {
        let kamera = gezinti.kamera.yer - ondekiYol, vurgu = gezinti.ipucu?.sira ?? gezinti.vurgu, yanis = gezinti.yanis
        TimelineView(.animation(paused: yanis == nil)) { saat in
            Canvas { ctx, _ in
                let sonen = yanis.map { (sira: $0.sira, guc: $0.guc(saat.date)) }
                YolCizeri.yol(ctx, cerceve, YolKaresi(dunya: harita.dunya, yerler: harita.duzen.yerler, boy: harita.duzen.boy,
                                                      oranlar: hal.oranlar, kamera: kamera, vurgu: vurgu) { i in
                    guard hal.okunan[i] else { return 0 }
                    return sonen?.sira == i ? sonen?.guc ?? 1 : 1
                })
            }
        }
        .allowsHitTesting(false)
    }
}

/// Kaldığın lambanın nefesi. Uzaktaysa ya da listenin altındaysa yoktur; pencere arkadayken ve "Hareketi azalt"ta durur.
private struct NefesKati: View {
    let yer: Double
    let cerceve: YolCercevesi
    let kamera: YolKamerasi
    @Environment(\.accessibilityReduceMotion) private var hareketiAzalt
    @Environment(\.appearsActive) private var pencereOnde

    var body: some View {
        if let l = cerceve.bakis.lamba(yer - kamera.yer + ondekiYol), l.k >= 0.2, l.x <= cerceve.sahneEni {
            let sakin = hareketiAzalt || !pencereOnde
            TimelineView(.animation(minimumInterval: 1 / 30, paused: sakin)) { saat in
                let t = saat.date.timeIntervalSinceReferenceDate / 2.6
                let nefes = sakin ? 1 : (1 - cos(t * .pi)) / 2, u = t - t.rounded(.down), yayilma = 1 - (1 - u) * (1 - u)
                ZStack {
                    Circle()
                        .fill(RadialGradient(stops: [.init(color: Tema.Renk.sabit(0xFFD68A, 0.62), location: 0),
                                                     .init(color: Tema.Renk.sabit(0xFFD37A, 0.26), location: 0.38),
                                                     .init(color: Tema.Renk.sabit(0xFFD37A, 0.08), location: 0.68),
                                                     .init(color: Tema.Renk.sabit(0xFFD37A, 0), location: 1)],
                                             center: .center, startRadius: 0, endRadius: 74))
                        .frame(width: 148, height: 148)
                        .scaleEffect(sakin ? 1 : 0.9 + 0.16 * nefes)
                        .opacity(0.45 + 0.55 * nefes)
                    Circle()
                        .strokeBorder(Tema.Renk.sabit(0xFFE7AE, 0.85), lineWidth: 2)
                        .frame(width: 92, height: 92)
                        .scaleEffect(sakin ? 1 : 0.72 + 0.78 * yayilma)
                        .opacity(sakin ? 0.6 : 0.8 * (1 - yayilma))
                }
            }
            .scaleEffect(max(0.35, l.k))
            .position(x: l.x, y: l.y)
            .allowsHitTesting(false)
        }
    }
}

// MARK: - Levhalar

/// Durağın levhası köyün girişinde, yolun kara kenarında durur; direği oraya iner. Uzakta yalnız kod, yakında adı da yazılıdır.
private struct LevhaKati: View {
    let duraklar: [YolDuragi]
    let cerceve: YolCercevesi
    let kart: CGRect?
    let kamera: YolKamerasi
    let sec: (Int) -> Void

    var body: some View {
        let b = cerceve.bakis
        let levhalar = duraklar.enumerated().compactMap { i, d -> Levha? in
            let uzak = d.yer + 0.8 - kamera.yer + ondekiYol
            guard uzak > -1.4 else { return nil }
            let n = b.nokta(uzak, yan: 1.16)
            return n.k > 0.012 ? Levha(sira: i, durak: d, uzak: uzak, taban: n, ust: n.y - 0.92 * b.birim * n.k - 10) : nil
        }
        LevhaDuzeni(levhalar: levhalar, enUst: cerceve.ust + 118, sag: cerceve.sahneEni, kart: kart) {
            // Levha ve direği ayrı yerleşir: direğin boyu levhanın çıktığı yere bağlıdır. Önce bütün direkler: uzaktakinin
            // direği öndeki levhanın yazısından değil, arkasından geçer.
            ForEach(levhalar) { l in
                LinearGradient(colors: [Tema.Renk.sabit(0x6B628C), Tema.Renk.sabit(0x2A2446)], startPoint: .top, endPoint: .bottom)
                    .allowsHitTesting(false)
                    .opacity(l.gorunurluk)
            }
            ForEach(levhalar) { l in
                Button { sec(l.sira) } label: {
                    HStack(spacing: 7) {
                        Text(verbatim: l.durak.lvl)
                            .font(Tema.Yazi.arayuz(12, .bold))
                            .foregroundStyle(Tema.Renk.sabit(0xFFD98A))
                        if l.yakin {
                            Text(verbatim: l.durak.ad)
                                .font(Tema.Yazi.arayuz(12, .semibold))
                                .foregroundStyle(Tema.Renk.sabit(0xF3EEE4))
                        }
                    }
                    .fixedSize()
                    .padding(.horizontal, 10)
                    .frame(height: LevhaDuzeni.boy)
                }
                .buttonStyle(LevhaBicimi())
                .focusable(false)
                .pointerStyle(.link)
                .help(Text(verbatim: "\(l.durak.lvl) · \(l.durak.ad)"))
                .opacity(l.gorunurluk)
            }
        }
        .frame(width: cerceve.boyut.width, height: cerceve.boyut.height)
    }
}

private struct Levha: Identifiable {
    let sira: Int
    let durak: YolDuragi
    /// Kameradan uzaklığı (adım); geçilen levha söner.
    let uzak: Double
    let taban: YolNoktasi
    /// Levhanın alt kenarı için istenen yer.
    let ust: Double

    var id: String { durak.id }
    var yakin: Bool { taban.k > 0.075 }
    var gorunurluk: Double { uzak < 0 ? max(0, 1 + uzak / 1.4) : 1 }
}

/// Levhaları yakından uzağa yerleştirir: üst üste binen uzaktaki göğe doğru çıkar, kartın altında kalan gizlenir. Alt
/// görünümler önce direkler, sonra aynı sırayla levhalardır.
private struct LevhaDuzeni: Layout {
    static let boy: CGFloat = 26
    private static let ara: CGFloat = 5
    let levhalar: [Levha]
    let enUst: CGFloat
    let sag: CGFloat
    let kart: CGRect?

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        proposal.replacingUnspecifiedDimensions()
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var konan: [CGRect] = []
        for (i, l) in levhalar.enumerated() where subviews.count == 2 * levhalar.count {
            let direk = subviews[i], levha = subviews[levhalar.count + i], en = levha.sizeThatFits(.unspecified).width
            let x = min(max(CGFloat(l.taban.x) - en / 2, 8), sag - en - 12)
            var kutu = CGRect(x: x, y: max(CGFloat(l.ust), enUst) - Self.boy, width: en, height: Self.boy)
            for o in konan where o.insetBy(dx: -Self.ara, dy: -Self.ara).intersects(kutu) { kutu.origin.y = o.minY - Self.boy - Self.ara }
            konan.append(kutu)
            let gizli = kart.map { kutu.maxX > $0.minX && kutu.minX < $0.maxX && kutu.maxY > $0.minY - 4 } ?? false
            // Gizlenen levha alanın dışına konur.
            let kay = gizli ? -4000 : 0, n = CGPoint(x: bounds.minX + kutu.minX + CGFloat(kay), y: bounds.minY + kutu.minY)
            levha.place(at: n, proposal: ProposedViewSize(width: en, height: Self.boy))
            direk.place(at: CGPoint(x: n.x + en / 2, y: n.y + Self.boy), anchor: .top,
                        proposal: ProposedViewSize(width: max(1, 5 * l.taban.k), height: max(0, CGFloat(l.taban.y) - kutu.maxY)))
        }
    }
}

private struct LevhaBicimi: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View { Govde(etiket: configuration.label, basili: configuration.isPressed) }

    private struct Govde<Etiket: View>: View {
        let etiket: Etiket
        let basili: Bool
        @State private var uzerinde = false

        var body: some View {
            let sekil = RoundedRectangle(cornerRadius: min(Tema.Kose.dugme, 13), style: .continuous)
            etiket
                .background(uzerinde ? Tema.Renk.sabit(0x343062, 0.95) : Tema.Renk.sabit(0x181838, 0.9), in: sekil)
                .overlay(sekil.strokeBorder(Tema.Renk.sabit(0xFFE7AE, 0.34), lineWidth: 1).allowsHitTesting(false))
                .contentShape(sekil)
                .opacity(basili ? 0.8 : 1)
                .onHover { uzerinde = $0 }
                .animation(Tema.Hareket.dokunus, value: uzerinde)
        }
    }
}

// MARK: - Girdi

/// Sahnenin faresi: lambanın üstünde durma, tıklama ve listeyi yürüten kaydırma. Kaydırma olayı SwiftUI'de yalnız
/// kaydırılan görünüme gider; sahnenin kendisi kaymadığından olayları bu görünüm alır.
private struct SahneGirdisi: NSViewRepresentable {
    /// nil: fare sahneden çıktı.
    let hareket: (CGPoint?) -> Void
    let tik: (CGPoint) -> Void
    let kaydir: (Double) -> Void

    func makeNSView(context: Context) -> Gorunum {
        let g = Gorunum()
        g.girdi = self
        return g
    }

    func updateNSView(_ g: Gorunum, context: Context) { g.girdi = self }

    final class Gorunum: NSView {
        var girdi: SahneGirdisi?
        private var basilan: CGPoint?

        override var isFlipped: Bool { true }
        override var mouseDownCanMoveWindow: Bool { false }

        override func updateTrackingAreas() {
            super.updateTrackingAreas()
            trackingAreas.forEach(removeTrackingArea)
            addTrackingArea(NSTrackingArea(rect: .zero, options: [.mouseMoved, .mouseEnteredAndExited, .activeInKeyWindow, .inVisibleRect],
                                           owner: self, userInfo: nil))
        }

        private func yer(_ e: NSEvent) -> CGPoint { convert(e.locationInWindow, from: nil) }

        override func mouseMoved(with e: NSEvent) { girdi?.hareket(yer(e)) }
        override func mouseExited(with e: NSEvent) { girdi?.hareket(nil) }
        override func mouseDown(with e: NSEvent) { basilan = yer(e) }

        override func mouseUp(with e: NSEvent) {
            defer { basilan = nil }
            let n = yer(e)
            guard let basilan, hypot(n.x - basilan.x, n.y - basilan.y) < 6 else { return }
            girdi?.tik(n)
        }

        override func scrollWheel(with e: NSEvent) {
            guard e.scrollingDeltaY != 0 else { return }
            // Çentikli tekerlek satır sayar.
            girdi?.kaydir(-Double(e.scrollingDeltaY) * (e.hasPreciseScrollingDeltas ? 1 : 32))
        }
    }
}
#endif
