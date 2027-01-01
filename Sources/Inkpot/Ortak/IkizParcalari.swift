#if os(macOS)
import InkpotCore
import SwiftUI

// Yol, Çiftler, Hazır kitaplık, Bağlantılar, metnin sonu ve kartın çift bölümünün ortak küçük parçaları. Renkleri bulundukları
// yerden alırlar: gece sahnesinde (`\.geceSahnesi`) akşamın sabit renkleri, hep açık kartta (`\.acikKart`) kartın renkleri,
// yoksa temanın kâğıdı. Yazı ve köşe hep temadandır.

/// Gece sahnesinin üstündeki ikiz parçalarının renkleri; her temada aynı.
enum IkizGecesi {
    static var yazi: Color { Tema.Renk.sabit(0xECE8F4) }
    static var baslik: Color { Tema.Renk.sabit(0xFFF6E2) }
    static var ikincil: Color { Tema.Renk.sabit(0xCFCBE0) }
    static var soluk: Color { Tema.Renk.sabit(0xBDB9D2) }
    static var baglanti: Color { Tema.Renk.sabit(0xFFDF9C) }
    static var odak: Color { Tema.Renk.sabit(0xFFD98A) }
    /// Çiftin sıcak ve serin yanı, koyu zemin üstünde yazı olarak.
    static var sicak: Color { Tema.Renk.sabit(0xFFD98A) }
    static var serin: Color { Tema.Renk.sabit(0x93E2CD) }
}

// MARK: - Lamba

/// Yolun lambası: okunan metinde yanık; `bekleyen`, kaldığın yerdeki. Süstür: okunmuşluk yanındaki denetimin etiketindedir.
struct YolLambasi: View {
    let yanik: Bool
    let bekleyen: Bool
    /// Eni; boyu bunun 1,2 katı.
    let boy: CGFloat
    @Environment(\.geceSahnesi) private var geceSahnesi
    @Environment(\.acikKart) private var acikKart

    init(yanik: Bool, bekleyen: Bool = false, boy: CGFloat = 30) {
        self.yanik = yanik
        self.bekleyen = bekleyen
        self.boy = boy
    }

    private var gece: Bool { geceSahnesi && !acikKart }

    /// Kâğıtta gövde mürekkeptendir: gecenin açık morları orada seçilmez.
    private var govde: Color { (acikKart ? Tema.AcikKart.murekkep : Tema.Renk.murekkep).opacity(0.62) }

    private var isilti: Color {
        if yanik { return gece ? Tema.Renk.sabit(0xFFD37A, 0.26) : Tema.Renk.sabit(0xFFC44A, 0.46) }
        return bekleyen ? Tema.Renk.sabit(0xFFD37A, gece ? 0.18 : 0.30) : .clear
    }
    private var cam: Color {
        if yanik { return Tema.Renk.sabit(gece ? 0xFFE7AE : 0xFFD46B) }
        if bekleyen { return Tema.Renk.sabit(gece ? 0xFFD98A : 0xFFD46B, gece ? 0.30 : 0.45) }
        return gece ? Tema.Renk.sabit(0x969ED6, 0.22) : govde.opacity(0.12)
    }
    private var demir: Color {
        guard gece else { return govde }
        return Tema.Renk.sabit(yanik ? 0xD9B877 : (bekleyen ? 0xFFD98A : 0x7F86B4))
    }
    private var cizgi: Color {
        guard gece else { return govde }
        return Tema.Renk.sabit(yanik ? 0xA5762F : (bekleyen ? 0xFFD98A : 0x8D93C4))
    }

    var body: some View {
        let k = boy / 30
        ZStack {
            // Işıltı lambanın kutusundan taşar; bulanıklık süzgeci yerine yumuşak leke (uzun listede ucuz).
            Circle()
                .fill(RadialGradient(colors: [isilti, isilti, isilti.opacity(0)], center: .center,
                                     startRadius: 0, endRadius: 17 * k))
                .frame(width: 34 * k, height: 34 * k)
                .position(x: 15 * k, y: 15 * k)
            LambaParcasi(parca: .cam).fill(cam)
            LambaParcasi(parca: .demir).fill(demir)
            LambaParcasi(parca: .cizgi).stroke(cizgi, style: StrokeStyle(lineWidth: max(k, 0.75), lineJoin: .round))
        }
        .frame(width: boy, height: boy * 1.2)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

/// Lambanın parçaları, 30 × 36'lık kutudan.
private struct LambaParcasi: Shape {
    enum Parca { case cam, demir, cizgi }
    let parca: Parca

    func path(in rect: CGRect) -> Path {
        let k = rect.width / 30
        func n(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: rect.minX + x * k, y: rect.minY + y * k) }
        func kutu(_ x: CGFloat, _ y: CGFloat, _ en: CGFloat, _ boy: CGFloat) -> CGRect {
            CGRect(origin: n(x, y), size: CGSize(width: en * k, height: boy * k))
        }
        let cam = [n(9.6, 10.5), n(20.4, 10.5), n(18.1, 21.5), n(11.9, 21.5)]
        var p = Path()
        switch parca {
        case .cam:
            p.addLines(cam)
            p.closeSubpath()
        case .demir:
            p.addLines([n(8, 10.5), n(12.6, 6), n(17.4, 6), n(22, 10.5)])
            p.closeSubpath()
            p.addRect(kutu(11.4, 21.5, 7.2, 1.8))
            p.addRect(kutu(14.1, 23.3, 1.8, 10.7))
            p.addRect(kutu(14.2, 3.6, 1.6, 2.4))
        case .cizgi:
            p.addLines(cam)
            p.closeSubpath()
            p.addLines([n(15, 10.5), n(15, 21.5)])
        }
        return p
    }
}

// MARK: - Çiftler

/// Metnin örnek çiftleri tek satırda: "hot ↔ cold · big ↔ small"; eş anlamlıda yalnız sözcük. Sığmayan çift yarım görünmez,
/// bütünüyle gizlenir. `boyut`: yazının puntosu.
struct CiftOrnekleri: View {
    let ciftler: [String]
    let boyut: CGFloat
    @Environment(\.geceSahnesi) private var geceSahnesi

    init(_ k: [String], enFazla: Int = 3, boyut: CGFloat = 12) {
        ciftler = Array(k.prefix(enFazla))
        self.boyut = boyut
    }

    var body: some View {
        if !ciftler.isEmpty {
            TekSatirDuzeni {
                ForEach(Array(ciftler.enumerated()), id: \.offset) { i, k in
                    Cift(k: k, ayrac: i > 0, boyut: boyut, gece: geceSahnesi)
                }
            }
            .clipped()
            .environment(\.locale, ingilizceYerel)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text(verbatim: ciftler.map(Self.soz).joined(separator: ", ")))
        }
    }

    private static func soz(_ k: String) -> String {
        let (a, b) = ciftYanlari(k)
        return b.map { "\(a), zıddı \($0)" } ?? a
    }

    private struct Cift: View {
        let k: String
        let ayrac: Bool
        let boyut: CGFloat
        let gece: Bool

        var body: some View {
            let (a, b) = ciftYanlari(k)
            let isaret = gece ? IkizGecesi.soluk : Tema.Renk.soluk
            HStack(spacing: 0) {
                if ayrac {
                    Text(verbatim: "·").foregroundStyle(isaret).padding(.horizontal, 6)
                }
                Text(verbatim: a).foregroundStyle(gece ? IkizGecesi.sicak : Tema.Renk.ikincil)
                if let b {
                    Text(verbatim: "↔").foregroundStyle(isaret).padding(.horizontal, 4)
                    Text(verbatim: b).foregroundStyle(gece ? IkizGecesi.serin : Tema.Renk.ikincil)
                }
            }
            .font(Tema.Yazi.arayuz(boyut, .semibold))
            .lineLimit(1)
            .truncationMode(.tail)
        }
    }
}

/// Tek satır: sığmayan öğe ve ardındakiler görünür alanın dışına konur (çağıran `.clipped()` eder). İlk öğe tek başına
/// sığmıyorsa verilen ene daralır.
private struct TekSatirDuzeni: Layout {
    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let (sayi, en, boy) = olc(proposal.width ?? .infinity, subviews)
        return sayi == 0 ? .zero : CGSize(width: en, height: boy)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let (sayi, _, _) = olc(bounds.width, subviews)
        var x = bounds.minX
        for (i, alt) in subviews.enumerated() {
            guard i < sayi else {
                alt.place(at: CGPoint(x: bounds.minX, y: bounds.maxY + 200), proposal: .unspecified)
                continue
            }
            let dogal = alt.sizeThatFits(.unspecified)
            let en = min(dogal.width, bounds.maxX - x)
            alt.place(at: CGPoint(x: x, y: bounds.midY), anchor: .leading,
                      proposal: ProposedViewSize(width: max(en, 0), height: dogal.height))
            x += en
        }
    }

    /// Sığan öğe sayısı (en az bir), toplam en ve en yüksek boy.
    private func olc(_ enGenis: CGFloat, _ subviews: Subviews) -> (sayi: Int, en: CGFloat, boy: CGFloat) {
        var sayi = 0
        var en: CGFloat = 0
        var boy: CGFloat = 0
        for alt in subviews {
            let b = alt.sizeThatFits(.unspecified)
            // Yarım piksellik yuvarlama farkı son çifti düşürmesin.
            if sayi > 0, en + b.width > enGenis + 0.5 { break }
            sayi += 1
            en = min(en + b.width, enGenis)
            boy = max(boy, b.height)
        }
        return (sayi, en, boy)
    }
}

/// Çiftin bir yanı: fosforlu kalem izinin (%45) üstünde sözcük. Renk tek taşıyıcı değildir: hangi yan olduğunu çağıran
/// simge ya da sözle söyler; "Karşıtlığı artır"da izin altında çizgi vardır.
struct CiftSozcugu: View {
    let soz: String
    let yan: CiftYani
    let boyut: CGFloat
    @Environment(\.acikKart) private var acikKart
    @Environment(\.colorSchemeContrast) private var karsitlik

    init(_ s: String, yan: CiftYani, boyut: CGFloat = 16) {
        soz = s
        self.yan = yan
        self.boyut = boyut
    }

    var body: some View {
        let sekil = RoundedRectangle(cornerRadius: min(Tema.Kose.cip, 15), style: .continuous)
        let renk = Tema.Renk.ciftRengi(yan, acikKart: acikKart)
        Text(verbatim: soz)
            .font(Tema.Yazi.okuma(boyut, agirlik: 500))
            .foregroundStyle(acikKart ? Tema.AcikKart.murekkep : Tema.Renk.murekkep)
            .multilineTextAlignment(.leading)
            .padding(.horizontal, 11)
            .padding(.vertical, 3)
            .frame(minHeight: 30)
            .background(renk.opacity(TemaPaleti.ciftIzi), in: sekil)
            .overlay(alignment: .bottom) {
                if karsitlik == .increased {
                    Capsule().fill(renk).frame(height: 2).padding(.horizontal, 8).padding(.bottom, 2)
                }
            }
            .contentShape(sekil)
            .environment(\.locale, ingilizceYerel)
    }
}

// MARK: - Süzgeçler

/// Arama alanı. Esc önce yazıyı siler, alan boşken `cikis` çağrılır (çağıran odağı geri alır); × da siler. `etiket`:
/// VoiceOver'ın söylediği ad.
struct AramaAlani: View {
    let yertutucu: String
    @Binding var metin: String
    let etiket: String
    let cikis: () -> Void
    @Environment(\.geceSahnesi) private var gece
    @Environment(\.accessibilityReduceMotion) private var hareketiAzalt
    @FocusState private var odakta: Bool
    @State private var uzerinde = false

    init(_ yertutucu: String, metin: Binding<String>, etiket: String, cikis: @escaping () -> Void) {
        self.yertutucu = yertutucu
        _metin = metin
        self.etiket = etiket
        self.cikis = cikis
    }

    private var yukseklik: CGFloat { gece ? 38 : 42 }
    private var yaziBoyu: CGFloat { gece ? 14 : 15 }
    private var soluk: Color { gece ? IkizGecesi.soluk : Tema.Renk.soluk }
    private var zemin: Color { gece ? Tema.Renk.sabit(0xFFFFFF, 0.08) : Tema.Renk.kartYuzeyi }
    private var kenar: Color {
        if odakta { return gece ? IkizGecesi.odak : Tema.Renk.de.opacity(0.8) }
        if gece { return Tema.Renk.sabit(0xFFFFFF, uzerinde ? 0.26 : 0.14) }
        return Tema.Renk.murekkep.opacity(uzerinde ? 0.3 : 0.18)
    }

    var body: some View {
        let sekil = RoundedRectangle(cornerRadius: min(Tema.Kose.dugme, yukseklik / 2), style: .continuous)
        HStack(spacing: 9) {
            CizgiSimge(.ara, 17)
                .foregroundStyle(soluk)
            TextField(etiket, text: $metin, prompt: Text(verbatim: ""))
                .textFieldStyle(.plain)
                .font(Tema.Yazi.arayuz(yaziBoyu))
                .foregroundStyle(gece ? Color.white : Tema.Renk.murekkep)
                .autocorrectionDisabled()
                .lineLimit(1)
                .focused($odakta)
                .onKeyPress(.escape) {
                    esc()
                    return .handled
                }
                .onExitCommand(perform: esc)
                // Yer tutucu alanın kendisinden değil (`KitaplikBaglantiAlani`): paketteki yazılarda sistemin yer tutucusu
                // metinden birkaç nokta yukarıda duruyor.
                .background(alignment: .leading) {
                    if metin.isEmpty {
                        Text(verbatim: yertutucu)
                            .font(Tema.Yazi.arayuz(yaziBoyu))
                            .foregroundStyle(soluk)
                            .lineLimit(1)
                            .truncationMode(.tail)
                            .allowsHitTesting(false)
                            .accessibilityHidden(true)
                    }
                }
                .accessibilityLabel(Text(verbatim: etiket))
            if !metin.isEmpty {
                Button {
                    metin = ""
                    odakta = true
                } label: {
                    CizgiSimge(.kapat, 12, kalinlik: 2.6)
                        .foregroundStyle(soluk)
                        .frame(width: 26, height: 26)
                        .contentShape(Circle())
                }
                .buttonStyle(AramaSilBicimi(renk: soluk))
                .accessibilityLabel("Aramayı temizle")
                .help("Aramayı temizle")
                .transition(.opacity)
            }
        }
        .padding(.leading, 14)
        .padding(.trailing, 8)
        .frame(height: yukseklik)
        .background(zemin, in: sekil)
        .overlay(sekil.strokeBorder(kenar, lineWidth: odakta ? 2 : 1).allowsHitTesting(false))
        .contentShape(sekil)
        .onTapGesture { odakta = true }
        .onHover { uzerinde = $0 }
        .animation(Tema.Hareket.dokunus, value: uzerinde)
        .animation(Tema.Hareket.uygun(hareketiAzalt), value: odakta)
        .animation(Tema.Hareket.dokunus, value: metin.isEmpty)
    }

    private func esc() {
        if metin.isEmpty { cikis() } else { metin = "" }
    }
}

private struct AramaSilBicimi: ButtonStyle {
    let renk: Color

    func makeBody(configuration: Configuration) -> some View {
        Govde(etiket: configuration.label, renk: renk, basili: configuration.isPressed)
    }

    private struct Govde<Etiket: View>: View {
        let etiket: Etiket
        let renk: Color
        let basili: Bool
        @State private var uzerinde = false

        var body: some View {
            etiket
                .background(Circle().fill(renk.opacity(basili ? 0.24 : (uzerinde ? 0.14 : 0))))
                .onHover { uzerinde = $0 }
                .animation(Tema.Hareket.dokunus, value: uzerinde)
        }
    }
}

/// Seviye çipleri; "Hepsi" boş süzgeçtir. Gündüz tek kapsülde, gecede tek tek çipler. `ad`: VoiceOver'a topluluğun adı;
/// `sayilar`: seviye başına metin sayısı (ipucunda ve VoiceOver'da söylenir).
struct SeviyeCipleri: View {
    @Binding var secili: String?
    let ad: String
    let sayilar: [String: Int]?
    @Environment(\.geceSahnesi) private var gece

    init(_ secili: Binding<String?>, ad: String = "Metnin zorluğu", sayilar: [String: Int]? = nil) {
        _secili = secili
        self.ad = ad
        self.sayilar = sayilar
    }

    var body: some View {
        HStack(spacing: gece ? 6 : 2) {
            cip(nil)
            ForEach(seviyeler, id: \.self) { cip($0) }
        }
        .modifier(SecimKapsulu(gorunur: !gece))
        .fixedSize()
        .accessibilityElement(children: .contain)
        .accessibilityLabel(Text(verbatim: ad))
    }

    private func cip(_ s: String?) -> some View {
        SecimCipi(s ?? "Hepsi", secili: secili == s, ipucu: sayi(s)) { secili = s }
    }

    private func sayi(_ s: String?) -> String? {
        guard let sayilar else { return nil }
        let n = s.map { sayilar[$0] ?? 0 } ?? sayilar.values.reduce(0, +)
        return binlik(n)
    }
}

/// Seviye çiplerinin biçiminde tek çip: açık ve kapalı hâli vardır (ör. Çiftler'in "Tekrarda"sı).
struct SecimCipi: View {
    let ad: String
    let secili: Bool
    let ipucu: String?
    let eylem: () -> Void
    @Environment(\.geceSahnesi) private var gece

    init(_ ad: String, secili: Bool, ipucu: String? = nil, eylem: @escaping () -> Void) {
        self.ad = ad
        self.secili = secili
        self.ipucu = ipucu
        self.eylem = eylem
    }

    var body: some View {
        Button(action: eylem) {
            Text(verbatim: ad)
                .font(Tema.Yazi.arayuz(13, .semibold))
                .lineLimit(1)
                .padding(.horizontal, 12)
                .frame(minWidth: 42)
                .frame(height: 34)
        }
        .buttonStyle(SecimBicimi(secili: secili, yer: gece ? .geceCipi : .gunduz))
        .accessibilityAddTraits(secili ? .isSelected : [])
        .accessibilityValue(Text(verbatim: ipucu ?? ""))
        .help(ipucu ?? "")
    }
}

/// İki üç seçenekli bölümlü anahtar. ←/→ gezer; tek sekme durağıdır ve tıklanınca odağı almaz (Kitaplık'ta ⌘V konakta kalır).
/// `sik`: dar pencerede daha az pay.
struct SekmeCubugu<D: Hashable>: View {
    let ogeler: [(deger: D, ad: String)]
    @Binding var secili: D
    let etiket: String
    let sik: Bool
    @Environment(\.geceSahnesi) private var gece
    @Environment(\.accessibilityReduceMotion) private var hareketiAzalt
    @FocusState private var odakta: Bool

    init(_ ogeler: [(deger: D, ad: String)], secili: Binding<D>, etiket: String, sik: Bool = false) {
        self.ogeler = ogeler
        _secili = secili
        self.etiket = etiket
        self.sik = sik
    }

    var body: some View {
        let kose = RoundedRectangle(cornerRadius: min(Tema.Kose.dugme, 22), style: .continuous)
        HStack(spacing: 2) {
            ForEach(Array(ogeler.enumerated()), id: \.element.deger) { _, oge in
                Button { sec(oge.deger) } label: {
                    Text(verbatim: oge.ad)
                        .font(Tema.Yazi.arayuz(sik ? 13 : 14, .semibold))
                        .lineLimit(1)
                        .padding(.horizontal, sik ? 12 : 16)
                        .frame(height: 34)
                }
                .buttonStyle(SecimBicimi(secili: oge.deger == secili, yer: gece ? .geceSekmesi : .gunduz))
                .focusable(false)
                .accessibilityAddTraits(oge.deger == secili ? .isSelected : [])
            }
        }
        .modifier(SecimKapsulu(gorunur: true))
        .fixedSize()
        .overlay {
            if odakta {
                kose.strokeBorder(gece ? IkizGecesi.odak : Tema.Renk.de, lineWidth: 2.5)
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
        .accessibilityLabel(Text(verbatim: etiket))
    }

    private func sec(_ d: D) {
        guard d != secili else { return }
        withAnimation(Tema.Hareket.uygun(hareketiAzalt)) { secili = d }
    }

    private func gez(_ yon: Int) {
        guard !ogeler.isEmpty, let i = ogeler.firstIndex(where: { $0.deger == secili }) else { return }
        sec(ogeler[(i + yon + ogeler.count) % ogeler.count].deger)
    }
}

/// Çiplerin ve sekmelerin ortak kapsülü.
private struct SecimKapsulu: ViewModifier {
    let gorunur: Bool
    @Environment(\.geceSahnesi) private var gece

    func body(content: Content) -> some View {
        let sekil = RoundedRectangle(cornerRadius: min(Tema.Kose.dugme, 21), style: .continuous)
        content
            .padding(gorunur ? 4 : 0)
            .background {
                if gorunur {
                    sekil.fill(gece ? Tema.Renk.sabit(0x18183A, 0.78) : Tema.Renk.kartYuzeyi)
                    sekil.strokeBorder(gece ? Tema.Renk.sabit(0xFFFFFF, 0.16) : Tema.Renk.murekkep.opacity(0.12), lineWidth: 1)
                }
            }
    }
}

/// Seçilebilir parçanın dolgusu ve yazı rengi.
private struct SecimBicimi: ButtonStyle {
    enum Yer { case gunduz, geceCipi, geceSekmesi }
    let secili: Bool
    let yer: Yer

    func makeBody(configuration: Configuration) -> some View {
        Govde(b: self, etiket: configuration.label, basili: configuration.isPressed)
    }

    private struct Govde<Etiket: View>: View {
        let b: SecimBicimi
        let etiket: Etiket
        let basili: Bool
        @State private var uzerinde = false

        private var yazi: Color {
            switch b.yer {
            case .gunduz: b.secili ? Tema.Renk.dugmeYazi : Tema.Renk.ikincil
            case .geceCipi: b.secili ? Tema.Renk.sabit(0x2B2140) : IkizGecesi.yazi
            case .geceSekmesi: b.secili ? Tema.Renk.sabit(0x23224A) : IkizGecesi.yazi
            }
        }
        private var dolgu: Color {
            switch b.yer {
            case .gunduz: b.secili ? Tema.Renk.dugme : Tema.Renk.murekkep.opacity(uzerinde ? 0.06 : 0)
            case .geceCipi: b.secili ? Tema.Renk.sabit(0xFFD37A) : Tema.Renk.sabit(0x282654, 0.72)
            case .geceSekmesi: b.secili ? Tema.Renk.sabit(0xF3EEE4) : Tema.Renk.sabit(0xFFFFFF, uzerinde ? 0.09 : 0)
            }
        }
        private var kenar: Color {
            guard b.yer == .geceCipi, !b.secili else { return .clear }
            return uzerinde ? Tema.Renk.sabit(0xFFE7AE, 0.55) : Tema.Renk.sabit(0xFFFFFF, 0.16)
        }

        var body: some View {
            let sekil = RoundedRectangle(cornerRadius: min(Tema.Kose.dugme, 17), style: .continuous)
            etiket
                .foregroundStyle(yazi)
                .background(sekil.fill(dolgu))
                .overlay(sekil.strokeBorder(kenar, lineWidth: 1))
                .contentShape(sekil)
                .opacity(basili ? 0.8 : 1)
                .onHover { uzerinde = $0 }
                .animation(Tema.Hareket.dokunus, value: uzerinde)
                .animation(Tema.Hareket.dokunus, value: b.secili)
        }
    }
}

// MARK: - Boş ve hata

/// Ekranın gövdesinde boş ya da hata durumu: başlık, açıklama ve tek düğme. Pencere zemini ya da gece sahnesi üstünde.
struct IkizDurumu: View {
    let baslik: String
    let aciklama: String?
    let dugme: String?
    let eylem: (() -> Void)?
    @Environment(\.geceSahnesi) private var gece

    init(_ baslik: String, aciklama: String?, dugme: String?, eylem: (() -> Void)?) {
        self.baslik = baslik
        self.aciklama = aciklama
        self.dugme = dugme
        self.eylem = eylem
    }

    var body: some View {
        VStack(spacing: 10) {
            Text(verbatim: baslik)
                .font(Tema.Yazi.baslik(24))
                .foregroundStyle(gece ? IkizGecesi.baslik : Tema.Renk.zeminYazi)
                .accessibilityAddTraits(.isHeader)
            if let aciklama {
                Text(verbatim: aciklama)
                    .font(Tema.Yazi.arayuz(14))
                    .foregroundStyle(gece ? IkizGecesi.ikincil : Tema.Renk.zeminIkincil)
                    .lineSpacing(3)
                    .frame(maxWidth: 400)
            }
            if let dugme, let eylem {
                if gece {
                    Button(dugme, action: eylem)
                        .buttonStyle(IkizBaglantiBicimi())
                        .padding(.top, 2)
                } else {
                    Button(dugme, action: eylem)
                        .buttonStyle(.tema(.cam(), zeminde: true, yukseklik: 40))
                        .padding(.top, 6)
                }
            }
        }
        .multilineTextAlignment(.center)
        .fixedSize(horizontal: false, vertical: true)
        .padding(.horizontal, 24)
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .contain)
    }
}

/// Gece sahnesinde altı çizili bağlantı ("Yeniden dene", "Taramayı aç").
struct IkizBaglantiBicimi: ButtonStyle {
    var boyut: CGFloat = 14

    func makeBody(configuration: Configuration) -> some View {
        Govde(etiket: configuration.label, boyut: boyut, basili: configuration.isPressed)
    }

    private struct Govde<Etiket: View>: View {
        let etiket: Etiket
        let boyut: CGFloat
        let basili: Bool
        @State private var uzerinde = false

        var body: some View {
            etiket
                .font(Tema.Yazi.arayuz(boyut, .semibold))
                .underline(true, color: IkizGecesi.baglanti.opacity(uzerinde ? 1 : 0.5))
                .foregroundStyle(IkizGecesi.baglanti)
                .opacity(basili ? 0.7 : 1)
                .padding(.vertical, 4)
                .contentShape(Rectangle())
                .onHover { uzerinde = $0 }
                .animation(Tema.Hareket.dokunus, value: uzerinde)
        }
    }
}
#endif
