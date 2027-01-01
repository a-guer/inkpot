#if os(macOS)
import InkpotCore
import SwiftUI

// Kitaplık'ın üç bölümü: sekmeleri ve "Hazır kitaplık" ile "Bağlantılar"ın ortak sayfası. Sekmeler her temada üç bölümde de
// aynı yerdedir; biçimleri temanın kendi gezinmesinin dilindedir.

extension KitaplikSekmesi {
    var ad: String {
        switch self {
        case .metinlerin: "Metinlerin"
        case .hazir: "Hazır kitaplık"
        case .baglantilar: "Bağlantılar"
        }
    }
}

// MARK: - Sekmeler

/// "Metinlerin · Hazır kitaplık · Bağlantılar". Tek sekme durağıdır, ←/→ gezer; tıklanınca odağı almaz (⌘V konakta kalır).
/// `sik`: dar yerde daha az pay.
struct KitaplikSekmeleri: View {
    let k: KitaplikBaglami
    var sik = false
    @FocusState private var odakta: Bool
    /// Sekme oklarla değişti: odak konağa dönmez, yeni bölümün sekmelerine geçer ki oklarla gezmeye devam edilsin.
    static var klavyeyle = false

    init(k: KitaplikBaglami, sik: Bool = false) {
        self.k = k
        self.sik = sik
    }

    var body: some View {
        let b = SekmeBicimi.Gorunus(sik: sik)
        HStack(spacing: 2) {
            ForEach(KitaplikSekmesi.allCases, id: \.self) { s in
                Button { k.sekmeSec(s) } label: {
                    Text(verbatim: s.ad)
                        .font(b.yazi)
                        .lineLimit(1)
                        .padding(.horizontal, b.pay)
                        .frame(height: b.boy)
                }
                .buttonStyle(SekmeBicimi(secili: s == k.sekme, b: b))
                .focusable(false)
                .accessibilityAddTraits(s == k.sekme ? .isSelected : [])
            }
        }
        .modifier(SekmeKapsulu())
        .fixedSize()
        .overlay {
            if odakta {
                RoundedRectangle(cornerRadius: min(Tema.Kose.dugme, 24), style: .continuous)
                    .strokeBorder(Tema.Renk.zeminVurgu, lineWidth: 2.5)
                    .padding(-3)
                    .allowsHitTesting(false)
            }
        }
        .focusable(interactions: .activate)
        .focusEffectDisabled()
        .focused($odakta)
        .onKeyPress(keys: [.leftArrow, .rightArrow]) { tus in
            guard tus.modifiers.isDisjoint(with: [.command, .option, .control, .shift]) else { return .ignored }
            gez(tus.key == .leftArrow ? -1 : 1)
            return .handled
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel(Text(verbatim: "Kitaplık bölümleri"))
        .onAppear {
            guard Self.klavyeyle else { return }
            // Konak da bu değişimi görsün diye bir adım sonra.
            Task {
                odakta = true
                Self.klavyeyle = false
            }
        }
    }

    private func gez(_ yon: Int) {
        let hepsi = KitaplikSekmesi.allCases
        guard let i = hepsi.firstIndex(of: k.sekme) else { return }
        Self.klavyeyle = true
        k.sekmeSec(hepsi[(i + yon + hepsi.count) % hepsi.count])
    }
}

private struct SekmeBicimi: ButtonStyle {
    /// Sekmenin yazısı, ölçüsü ve renkleri; temadan.
    @MainActor
    struct Gorunus {
        let yazi: Font
        let boy, pay, kose: CGFloat
        let renk, seciliRenk, dolgu, uzerinde: Color

        init(sik: Bool) {
            switch TemaDeposu.ortak.secili {
            case .aksam, .afis:
                yazi = Tema.Yazi.arayuz(sik ? 13.5 : 14, .semibold)
                (boy, pay, kose) = (34, sik ? 11 : 16, min(Tema.Kose.dugme, 17))
                renk = TemaDeposu.ortak.secili == .aksam ? Tema.Renk.murekkep : Tema.Renk.ikincil
                seciliRenk = Tema.Renk.dugmeYazi
                (dolgu, uzerinde) = (Tema.Renk.dugme, Tema.Renk.murekkep.opacity(0.08))
            case .pul:
                yazi = PulYazi.baslik(14, 560)
                (boy, pay, kose) = (34, sik ? 11 : 16, 17)
                (renk, seciliRenk) = (Tema.Renk.zeminYazi, Tema.Renk.zemin)
                (dolgu, uzerinde) = (Tema.Renk.zeminYazi, Tema.Renk.zeminYazi.opacity(0.12))
            case .kitap:
                yazi = KitapYazi.orta(16)
                (boy, pay, kose) = (32, sik ? 8 : 12, 8)
                (renk, seciliRenk) = (Tema.Renk.zeminIkincil, Tema.Renk.zeminYazi)
                (dolgu, uzerinde) = (Color.white.opacity(0.16), Color.white.opacity(0.12))
            case .sahne:
                yazi = Tema.Yazi.arayuz(14, .semibold)
                (boy, pay, kose) = (34, sik ? 11 : 16, 17)
                (renk, seciliRenk) = (Tema.Renk.murekkep, Tema.Renk.murekkep)
                (dolgu, uzerinde) = (Tema.Renk.ikili(0xFFFFFF, 0xA9C4F5, acikAlfa: 0.92, koyuAlfa: 0.22),
                                     Tema.Renk.murekkep.opacity(0.06))
            }
        }
    }

    let secili: Bool
    let b: Gorunus

    func makeBody(configuration: Configuration) -> some View {
        Govde(s: self, etiket: configuration.label, basili: configuration.isPressed)
    }

    private struct Govde<Etiket: View>: View {
        let s: SekmeBicimi
        let etiket: Etiket
        let basili: Bool
        @State private var uzerinde = false

        private var dolgu: Color {
            if s.secili { return s.b.dolgu }
            return uzerinde ? s.b.uzerinde : .clear
        }

        var body: some View {
            let sekil = RoundedRectangle(cornerRadius: s.b.kose, style: .continuous)
            etiket
                .foregroundStyle(s.secili ? s.b.seciliRenk : s.b.renk)
                .background(sekil.fill(dolgu))
                .contentShape(sekil)
                .opacity(basili ? 0.8 : 1)
                .onHover { uzerinde = $0 }
                .animation(Tema.Hareket.dokunus, value: uzerinde)
                .animation(Tema.Hareket.solma, value: s.secili)
        }
    }
}

/// Sekmeleri saran kapsül; Açık kitap'ta yoktur: adlar masaya yazılıdır.
private struct SekmeKapsulu: ViewModifier {
    func body(content: Content) -> some View {
        let sekil = RoundedRectangle(cornerRadius: min(Tema.Kose.dugme, 21), style: .continuous)
        switch TemaDeposu.ortak.secili {
        case .aksam:
            content.padding(4).aksamCam(sekil, .dock)
        case .pul:
            content.padding(4).background(Tema.Renk.zeminYazi.opacity(0.10), in: sekil)
        case .kitap:
            content
        case .afis:
            content
                .padding(4)
                .background(Tema.Renk.kartYuzeyi, in: sekil)
                .overlay(sekil.strokeBorder(Tema.Renk.murekkep.opacity(0.12), lineWidth: 1).allowsHitTesting(false))
        case .sahne:
            content.padding(4).sahneCam(sekil)
        }
    }
}

/// "Hepsini gör ›": hazır kitaplığın sekmesine geçer. Yazısı ve rengi bulunduğu yerindir.
struct HepsiniGor: View {
    let k: KitaplikBaglami
    let yazi: Font
    let renk: Color
    var simge: CGFloat = 13
    @State private var uzerinde = false

    init(k: KitaplikBaglami, yazi: Font, renk: Color, simge: CGFloat = 13) {
        self.k = k
        self.yazi = yazi
        self.renk = renk
        self.simge = simge
    }

    var body: some View {
        Button { k.sekmeSec(.hazir) } label: {
            HStack(spacing: 5) {
                Text("Hepsini gör")
                    .underline(uzerinde)
                CizgiSimge(.sag, simge, kalinlik: 2.3)
            }
            .font(yazi)
            .foregroundStyle(renk)
            .lineLimit(1)
            .fixedSize()
            .frame(minHeight: 28)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { uzerinde = $0 }
        .help("Hazır kitaplığın bütün metinleri")
    }
}

// MARK: - Ortak sayfa

/// "Hazır kitaplık" ve "Bağlantılar"ın ölçüleri (pt): başlık sırası "Metinlerin"deki yerinde, altında süzgeç ve raflar.
@MainActor
struct KitaplikRafOlculeri {
    /// Başlık sırası (ad ve sekmeler), pencerede.
    var bas: CGRect
    /// Sayfanın adı; nil: temada adın yeri yoktur, yalnız VoiceOver'a söylenir.
    var adPuntosu: CGFloat?
    var hiza: Alignment = .leading
    /// Süzgecin üstündeki boşluk.
    var suzgecUstu: CGFloat = 18
    /// Süzgecin ve rafların pencere kenarından uzaklığı.
    var sol: CGFloat = 28
    var sag: CGFloat = 28
    var izgaraUstu: CGFloat = 12
    var izgaraAlti: CGFloat = 28
    /// Rafların durduğu cam pano (Akşam); yoksa raflar pencerenin dibine iner.
    var pano: CGRect?

    init(pencere p: CGSize, kitap: KitapDuzeni, metinSayisi: Int) {
        switch TemaDeposu.ortak.secili {
        case .aksam:
            let s = AksamKitaplikYerlesimi(metinSayisi: metinSayisi, boyut: p).sokak
            bas = CGRect(x: s.baslik.minX, y: s.baslik.minY, width: s.baslik.width, height: s.baslik.height)
            adPuntosu = s.baslikPunto
            let yan = max(24, s.baslik.minX - 28), ust = s.baslik.maxY + 8
            pano = CGRect(x: yan, y: ust, width: p.width - 2 * yan, height: max(p.height - 98 - ust, 0))
            (suzgecUstu, sol, sag) = (26, yan + 28, yan + 28)
        case .pul:
            bas = CGRect(x: 24, y: 0, width: p.width - 48, height: PulKitaplikDuzeni.sekmeSatiri)
            (suzgecUstu, sol, sag, izgaraUstu, izgaraAlti) = (20, 24, 24, 14, 32)
        case .kitap:
            bas = KitaplikRafOlculeri.kitapSekmeleri(genislik: p.width)
            (suzgecUstu, sol, sag) = (12, kitap.solSayfa.minX, 92)
        case .afis:
            bas = KitaplikRafOlculeri.afisBasligi(genislik: p.width)
            adPuntosu = KitaplikRafOlculeri.adPuntosu(genislik: p.width)
        case .sahne:
            bas = CGRect(x: 24, y: sahneSekmelerininAlti - 42, width: p.width - 48, height: 42)
            hiza = .center
        }
    }

    /// Açık kitap'ta sekmeler masada, uygulamanın adının sağındadır; kitap onların altında durur.
    static func kitapSekmeleri(genislik: CGFloat) -> CGRect {
        CGRect(x: 188, y: 0, width: max(genislik - 188 - 92, 0), height: 52)
    }

    /// Afiş'in sabit başlık sırası: üstte 26, altta 14 boşluk.
    static let afisBasBoyu: CGFloat = 88
    static func afisBasligi(genislik: CGFloat) -> CGRect {
        CGRect(x: 28, y: 26, width: max(genislik - 56, 0), height: 48)
    }

    static func adPuntosu(genislik: CGFloat) -> CGFloat { genislik <= 720 ? 30 : 40 }
}

/// Bölümün adı ve sekmeleri; ad olan temalarda yan yana.
struct KitaplikBasligi: View {
    let k: KitaplikBaglami
    let punto: CGFloat?
    var hiza: Alignment = .leading

    init(k: KitaplikBaglami, punto: CGFloat?, hiza: Alignment = .leading) {
        self.k = k
        self.punto = punto
        self.hiza = hiza
    }

    /// Akşam'da sokağın başlığıyla aynı yazı; sekmeler sağda.
    private var aksam: Bool { TemaDeposu.ortak.secili == .aksam }
    private var siki: CGFloat { TemaDeposu.ortak.secili == .afis ? -0.045 : (aksam ? -0.02 : -0.01) }

    var body: some View {
        if let punto {
            HStack(spacing: 24) {
                Text("Kitaplık")
                    .font(aksam ? Tema.Yazi.baslik(punto, agirlik: 700) : Tema.Yazi.baslik(punto))
                    .tracking(siki * punto)
                    .foregroundStyle(Tema.Renk.zeminYazi)
                    .lineLimit(1)
                    .fixedSize()
                    .accessibilityAddTraits(.isHeader)
                if aksam { Spacer(minLength: 0) }
                KitaplikSekmeleri(k: k, sik: punto < 34)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        } else {
            KitaplikSekmeleri(k: k)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: hiza)
        }
    }
}

/// Ortak iki bölümün sayfası: başlık sırası, süzgeç, getirme notu ve altında içerik (raflar, boş durum). `icerik` kalan
/// yeri doldurur; yan payları ölçülerden kendisi alır (kaydırma çubuğu kenarda kalsın diye).
struct KitaplikRafSayfasi<Suzgec: View, Icerik: View>: View {
    let k: KitaplikBaglami
    let suzgec: Suzgec
    let icerik: (KitaplikRafOlculeri) -> Icerik
    @Environment(\.kitapDuzeni) private var kitap
    @Environment(\.accessibilityReduceMotion) private var hareketiAzalt

    init(k: KitaplikBaglami, @ViewBuilder suzgec: () -> Suzgec,
         @ViewBuilder icerik: @escaping (KitaplikRafOlculeri) -> Icerik) {
        self.k = k
        self.suzgec = suzgec()
        self.icerik = icerik
    }

    var body: some View {
        GeometryReader { g in
            let o = KitaplikRafOlculeri(pencere: g.size, kitap: kitap, metinSayisi: k.ogeler.count)
            let govde = o.pano ?? CGRect(x: 0, y: o.bas.maxY, width: g.size.width, height: max(g.size.height - o.bas.maxY, 0))
            ZStack(alignment: .topLeading) {
                if let pano = o.pano {
                    RafPanosu()
                        .frame(width: pano.width, height: pano.height)
                        .offset(x: pano.minX, y: pano.minY)
                }
                sutun(o, govde)
                    .frame(width: govde.width, height: govde.height, alignment: .top)
                    .clipShape(UnevenRoundedRectangle(bottomLeadingRadius: o.pano == nil ? 0 : RafPanosu.kose,
                                                      bottomTrailingRadius: o.pano == nil ? 0 : RafPanosu.kose,
                                                      style: .continuous))
                    .offset(x: govde.minX, y: govde.minY)
                KitaplikBasligi(k: k, punto: o.adPuntosu, hiza: o.hiza)
                    .frame(width: o.bas.width, height: o.bas.height)
                    .offset(x: o.bas.minX, y: o.bas.minY)
            }
            .frame(width: g.size.width, height: g.size.height, alignment: .topLeading)
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel(Text(verbatim: "Kitaplık, \(k.sekme.ad)"))
    }

    private func sutun(_ o: KitaplikRafOlculeri, _ govde: CGRect) -> some View {
        // Panoda içerik panonun kenarından ölçülür.
        let sol = o.sol - govde.minX
        // Panonun üstü başlığın 8 altındadır: süzgeç başlıktan ölçülür.
        let ust = o.suzgecUstu - (o.pano == nil ? 0 : 8)
        return VStack(alignment: .leading, spacing: 0) {
            VStack(alignment: .leading, spacing: 10) {
                suzgec
                if k.not != nil {
                    KitaplikNotSatiri(k: k)
                        .padding(.horizontal, 13)
                        .padding(.vertical, 9)
                        .background(Tema.Renk.kartYuzeyi,
                                    in: RoundedRectangle(cornerRadius: min(Tema.Kose.satir, 12), style: .continuous))
                }
            }
            .padding(.top, ust)
            .padding(.leading, sol)
            .padding(.trailing, o.sag - govde.minX)
            .padding(.bottom, 2)
            .animation(Tema.Hareket.uygun(hareketiAzalt), value: k.not)
            icerik(o.govdede(govde))
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        }
    }
}

extension KitaplikRafOlculeri {
    /// Yan payları gövdenin kendi kenarından ölçülmüş kopya.
    fileprivate func govdede(_ r: CGRect) -> KitaplikRafOlculeri {
        var o = self
        o.sol -= r.minX
        o.sag -= r.minX
        return o
    }
}

/// Akşam'da rafların durduğu koyu cam: arkasında evlerin ışığı değil gece görünür, kapaklar okunur.
private struct RafPanosu: View {
    static let kose: CGFloat = 34
    @Environment(\.accessibilityReduceTransparency) private var saydamligiAzalt

    var body: some View {
        let sekil = RoundedRectangle(cornerRadius: Self.kose, style: .continuous)
        Group {
            if saydamligiAzalt {
                sekil.fill(LinearGradient(colors: [Tema.Renk.sabit(0x0D1C43), Tema.Renk.sabit(0x243250)],
                                          startPoint: .top, endPoint: .bottom))
            } else {
                sekil.fill(Tema.Renk.sabit(0x0F183E, 0.72))
                    .glassEffect(.regular, in: sekil)
            }
        }
        .overlay { sekil.strokeBorder(Color.white.opacity(0.17), lineWidth: 1) }
        .background { AksamGolgesi(kose: Self.kose) }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

// MARK: - Raf ızgarası

/// Uzun liste: satır boyu sabit, yalnız görünen kartlar kurulur. Kaydığı yer oturumda tutulur (`kaydi`), `surum` değişince
/// (yeni süzgecin sonucu) başa döner.
struct KitaplikIzgarasi<Oge: Identifiable, Ust: View, Kart: View>: View where Oge.ID == String {
    let ogeler: [Oge]
    let enAz: CGFloat
    let aralik: CGFloat
    let olcu: KitaplikRafOlculeri
    let surum: Int
    let etiket: String
    let kayma: CGFloat
    let kaydi: (CGFloat) -> Void
    let ust: Ust?
    let kart: (Oge) -> Kart
    @State private var konum: ScrollPosition
    /// Açılışta istenen yere gelinmeden önceki sıfır kayma oturumdakinin üstüne yazılmaz.
    @State private var yerlesti: Bool

    init(_ ogeler: [Oge], enAz: CGFloat, aralik: CGFloat, olcu: KitaplikRafOlculeri, surum: Int, etiket: String,
         kayma: CGFloat, kaydi: @escaping (CGFloat) -> Void, ust: Ust?, @ViewBuilder kart: @escaping (Oge) -> Kart) {
        self.ogeler = ogeler
        self.enAz = enAz
        self.aralik = aralik
        self.olcu = olcu
        self.surum = surum
        self.etiket = etiket
        self.kayma = kayma
        self.kaydi = kaydi
        self.ust = ust
        self.kart = kart
        _konum = State(initialValue: ScrollPosition(idType: String.self, y: kayma))
        _yerlesti = State(initialValue: kayma < 1)
    }

    var body: some View {
        ScrollView {
            LazyVGrid(columns: [GridItem(.adaptive(minimum: enAz), spacing: aralik, alignment: .top)], spacing: aralik) {
                Section {
                    ForEach(ogeler) { kart($0) }
                } header: {
                    if let ust { ust }
                }
            }
            .padding(.top, olcu.izgaraUstu)
            .padding(.leading, olcu.sol)
            .padding(.trailing, olcu.sag)
            .padding(.bottom, olcu.izgaraAlti)
        }
        .scrollPosition($konum)
        .scrollEdgeEffectHidden(true, for: .all)
        .onScrollGeometryChange(for: CGFloat.self) { $0.contentOffset.y } action: { _, y in
            if !yerlesti {
                guard abs(y - kayma) < 2 else { return }
                yerlesti = true
            }
            kaydi(max(y, 0))
        }
        .onScrollPhaseChange { _, yeni in
            if yeni != .idle { yerlesti = true }
        }
        .onChange(of: surum) {
            yerlesti = true
            konum.scrollTo(edge: .top)
        }
        // Kartlar süzgecin altına girerken kesilmez, solar.
        .mask {
            VStack(spacing: 0) {
                LinearGradient(colors: [.black.opacity(0), .black], startPoint: .top, endPoint: .bottom)
                    .frame(height: 11)
                Rectangle()
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel(Text(verbatim: etiket))
    }
}

// MARK: - Süzgeç sırası

/// Süzgecin parçaları soldan sağa, sığmayınca alt satıra. `suzgecEsnek` verilen parça en az eniyle yer tutar, satırda kalan
/// yeri (en çok eni kadar) doldurur.
struct SuzgecDuzeni: Layout {
    var aralik: CGFloat = 12
    var satirAraligi: CGFloat = 10

    fileprivate struct Esneklik: LayoutValueKey {
        static let defaultValue: ClosedRange<CGFloat>? = nil
    }

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let yerler = yerlestir(proposal.width ?? .infinity, subviews)
        let en = proposal.width.flatMap { $0.isFinite ? $0 : nil } ?? yerler.map(\.maxX).max() ?? 0
        return CGSize(width: en, height: yerler.map(\.maxY).max() ?? 0)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        for (alt, r) in zip(subviews, yerlestir(bounds.width, subviews)) {
            alt.place(at: CGPoint(x: bounds.minX + r.minX, y: bounds.minY + r.minY),
                      proposal: ProposedViewSize(width: r.width, height: r.height))
        }
    }

    private func yerlestir(_ genislik: CGFloat, _ subviews: Subviews) -> [CGRect] {
        let esnekler = subviews.map { $0[Esneklik.self] }
        let enler = zip(subviews, esnekler).map { alt, e in
            min(e?.lowerBound ?? alt.sizeThatFits(.unspecified).width, genislik)
        }
        // Satırlar.
        var satirlar: [Range<Int>] = []
        var bas = 0
        var dolu: CGFloat = 0
        for i in enler.indices {
            let gereken = i == bas ? enler[i] : dolu + aralik + enler[i]
            if i > bas, gereken > genislik + 0.5 {
                satirlar.append(bas..<i)
                (bas, dolu) = (i, enler[i])
            } else {
                dolu = gereken
            }
        }
        if bas < enler.count { satirlar.append(bas..<enler.count) }

        var yerler = [CGRect](repeating: .zero, count: enler.count)
        var y: CGFloat = 0
        for satir in satirlar {
            var en = enler
            if genislik.isFinite {
                let dolan: CGFloat = satir.reduce(0) { $0 + enler[$1] } + CGFloat(satir.count - 1) * aralik
                var kalan = genislik - dolan
                // Önce küçük payı olan büyür ki artan yer öbürüne kalsın.
                let sirali = satir.filter { esnekler[$0] != nil }
                    .sorted { (esnekler[$0]?.upperBound ?? 0) < (esnekler[$1]?.upperBound ?? 0) }
                for (j, i) in sirali.enumerated() {
                    guard kalan > 0, let e = esnekler[i] else { break }
                    let pay = min(kalan / CGFloat(sirali.count - j), e.upperBound - en[i])
                    en[i] += max(pay, 0)
                    kalan -= max(pay, 0)
                }
            }
            let boylar = satir.map { subviews[$0].sizeThatFits(ProposedViewSize(width: en[$0], height: nil)).height }
            let boy = boylar.max() ?? 0
            var x: CGFloat = 0
            for (i, h) in zip(satir, boylar) {
                yerler[i] = CGRect(x: x, y: y + (boy - h) / 2, width: en[i], height: h)
                x += en[i] + aralik
            }
            y += boy + satirAraligi
        }
        return yerler
    }
}

extension View {
    /// `SuzgecDuzeni`nde en az ve en çok en.
    func suzgecEsnek(_ enAz: CGFloat, _ enCok: CGFloat = .infinity) -> some View {
        layoutValue(key: SuzgecDuzeni.Esneklik.self, value: enAz...enCok)
    }
}

/// Açılır seçim: "Kaynak  Hepsi ⌄". Süzgeçteki arama alanıyla aynı boyda; uzun seçenek düğmede kısalır.
struct SuzgecMenusu<D: Hashable>: View {
    let ad: String
    let secenekler: [(deger: D, ad: String)]
    @Binding var secili: D

    init(_ ad: String, secili: Binding<D>, secenekler: [(deger: D, ad: String)]) {
        self.ad = ad
        self.secenekler = secenekler
        _secili = secili
    }

    private var seciliAd: String { secenekler.first { $0.deger == secili }?.ad ?? "" }
    private var kisaAd: String { seciliAd.count > 24 ? "\(seciliAd.prefix(23))…" : seciliAd }

    var body: some View {
        Menu {
            Picker(ad, selection: $secili) {
                ForEach(secenekler, id: \.deger) { s in
                    Text(verbatim: s.ad).tag(s.deger)
                }
            }
            .pickerStyle(.inline)
            .labelsHidden()
        } label: {
            HStack(spacing: 7) {
                Text(verbatim: ad)
                    .font(Tema.Yazi.arayuz(13, .medium))
                    .foregroundStyle(Tema.Renk.soluk)
                Text(verbatim: kisaAd)
                    .font(Tema.Yazi.arayuz(13, .semibold))
                    .foregroundStyle(Tema.Renk.murekkep)
                Image(systemName: "chevron.down")
                    .font(.system(size: 9, weight: .bold))
                    .foregroundStyle(Tema.Renk.soluk)
                    .accessibilityHidden(true)
            }
            .lineLimit(1)
        }
        .menuStyle(.button)
        .menuIndicator(.hidden)
        .buttonStyle(SuzgecMenuBicimi())
        .fixedSize()
        .accessibilityLabel(Text(verbatim: ad))
        .accessibilityValue(Text(verbatim: seciliAd))
    }
}

private struct SuzgecMenuBicimi: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        Govde(etiket: configuration.label, basili: configuration.isPressed)
    }

    private struct Govde<Etiket: View>: View {
        let etiket: Etiket
        let basili: Bool
        @State private var uzerinde = false

        var body: some View {
            let sekil = RoundedRectangle(cornerRadius: min(Tema.Kose.dugme, 21), style: .continuous)
            etiket
                .padding(.leading, 15)
                .padding(.trailing, 13)
                .frame(height: 42)
                .background(Tema.Renk.kartYuzeyi, in: sekil)
                .overlay(sekil.strokeBorder(Tema.Renk.murekkep.opacity(uzerinde || basili ? 0.34 : 0.14), lineWidth: 1)
                    .allowsHitTesting(false))
                .contentShape(sekil)
                .onHover { uzerinde = $0 }
                .animation(Tema.Hareket.dokunus, value: uzerinde)
        }
    }
}
#endif
