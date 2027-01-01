#if os(macOS)
import InkpotCore
import SwiftUI

/// Yol'un ikinci sekmesi: bütün eş ve zıt gruplar. Türkçe ya da İngilizce aranır, geçtiği metne gidilir. Okunan metinlerin
/// çiftleri "tekrarda"dır: akşam yürüyüşünde sorulur.
struct CiftlerGorunumu: View {
    let harita: YolHaritasi
    let dar: Bool
    /// Son kartın altında kabuğa bırakılan pay.
    let altPay: CGFloat
    /// Açılmakta olan metin.
    let acilan: String?
    /// Metin açılamadıysa nedeni.
    let not: String?
    /// Ayrıntısından dönülen çift: odak onun kartına gelir.
    let odak: FocusState<String?>.Binding
    let ac: (String) -> Void
    @Environment(UygulamaDurumu.self) private var durum
    @Environment(BolumOturumu.self) private var oturum
    @State private var bellek = CiftSuzmeBellegi()
    /// Veriler bir kez okundu (ya da okunamadı).
    @State private var okundu = false
    @State private var konum = ScrollPosition(idType: String.self)
    /// Izgara bırakıldığı yere kondu: kayması artık saklanır.
    @State private var yerlesti = false
    @FocusState private var listede: Bool

    private var yanPay: CGFloat { dar ? 18 : 28 }

    var body: some View {
        @Bindable var yol = oturum.yol
        let hazir = !durum.ciftListesiTumu.isEmpty, bulunan = hazir ? bellek.suz(durum, yol.cift) : []
        VStack(spacing: 0) {
            ust($yol.cift, sayi: hazir ? bulunan.count : nil)
                .padding(.horizontal, yanPay)
                .padding(.bottom, dar ? 12 : 14)
            if let not {
                Text(verbatim: not)
                    .font(Tema.Yazi.arayuz(13))
                    .foregroundStyle(Tema.Renk.sabit(0xFFC79A))
                    .padding(.horizontal, yanPay)
                    .padding(.bottom, 10)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            if !hazir {
                bekleyis
            } else if bulunan.isEmpty {
                bos(tekrarYok: yol.cift.tekrarda && !bellek.tekrardaVar(durum))
            } else {
                izgara(bulunan)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .task {
            await durum.ikizHazir()
            okundu = true
        }
        .onChange(of: yol.cift) {
            yol.ciftKayma = 0
            konum.scrollTo(edge: .top)
        }
    }

    // MARK: Süzgeçler

    @ViewBuilder
    private func ust(_ f: Binding<CiftSuzgeci>, sayi: Int?) -> some View {
        let arama = AramaAlani("Türkçe ya da İngilizce ara: sıcak, cold…", metin: f.sorgu, etiket: "Çift ara") { listede = true }
        let cipler = HStack(spacing: 14) {
            SeviyeCipleri(f.seviye, ad: "Çiftin zorluğu")
            SecimCipi("Tekrarda", secili: f.wrappedValue.tekrarda) { f.wrappedValue.tekrarda.toggle() }
                .fixedSize()
        }
        let adet = Text(verbatim: sayi.map { "\(binlik($0)) \(f.wrappedValue == CiftSuzgeci() ? "eş ve zıt çift" : "çift bulundu")" } ?? "")
            .font(Tema.Yazi.arayuz(13))
            .monospacedDigit()
            .foregroundStyle(IkizGecesi.ikincil)
            .fixedSize()
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 14) {
                arama.frame(minWidth: 280, maxWidth: 420)
                cipler
                Spacer(minLength: 0)
                adet
            }
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 14) {
                    arama.frame(maxWidth: 420)
                    Spacer(minLength: 0)
                    adet
                }
                cipler
            }
        }
    }

    // MARK: Izgara

    private func izgara(_ bulunan: [CiftGrubu]) -> some View {
        ScrollView {
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 316), spacing: 16)], spacing: 16) {
                ForEach(bulunan) { g in
                    CiftKarti(g: g, tekrarda: durum.ciftAnligi.tekrardaMi(g), metin: metin(g), aciliyor: acilan, odak: odak,
                              ayrinti: { oturum.yol.acikCift = g }, ac: ac)
                }
            }
            .padding(.top, 11)
            .padding(.horizontal, yanPay)
            .padding(.bottom, altPay)
        }
        .scrollPosition($konum)
        .onScrollGeometryChange(for: CGFloat.self) { $0.contentOffset.y } action: { _, y in
            if yerlesti { oturum.yol.ciftKayma = y }
        }
        .onAppear {
            if oturum.yol.ciftKayma > 0 { konum.scrollTo(y: oturum.yol.ciftKayma) }
            yerlesti = true
        }
        .onDisappear { yerlesti = false }
        // Kartlar süzgeçlerin altında yumuşakça kaybolur.
        .mask {
            VStack(spacing: 0) {
                LinearGradient(colors: [.clear, .black], startPoint: .top, endPoint: .bottom)
                    .frame(height: 10)
                Color.black
            }
        }
        .padding(.top, -8)
        .focusable()
        .focusEffectDisabled()
        .focused($listede)
        .accessibilityLabel("Çiftler")
    }

    /// Çiftin geçtiği ilk metin.
    private func metin(_ g: CiftGrubu) -> YolSatiri? { g.m.lazy.compactMap(harita.sira).first.map { harita.liste[$0] } }

    // MARK: Durumlar

    @ViewBuilder
    private var bekleyis: some View {
        if okundu {
            IkizDurumu("Çiftler okunamadı.", aciklama: nil, dugme: "Yeniden dene", eylem: yenile)
                .padding(.top, 72)
        } else {
            HStack(spacing: 10) {
                ProgressView()
                    .controlSize(.small)
                Text("Pencereler yanıyor…")
                    .font(Tema.Yazi.arayuz(14))
                    .foregroundStyle(IkizGecesi.ikincil)
            }
            .accessibilityElement(children: .combine)
            .padding(.top, 72)
        }
    }

    private func bos(tekrarYok: Bool) -> some View {
        IkizDurumu(tekrarYok ? "Tekrarda henüz çift yok" : "Böyle bir çift bulunamadı",
                   aciklama: tekrarYok
                       ? "Yoldan bir metin okuyup \"Okudum\" deyince içindeki çiftler buraya gelir ve akşam yürüyüşünde sorulur."
                       : "Sözcüğün yalın hâlini dene (gittim yerine gitmek) ya da süzgeci boşalt.",
                   dugme: "Bütün çiftleri göster") { oturum.yol.cift = CiftSuzgeci() }
            .padding(.top, 72)
    }

    private func yenile() {
        okundu = false
        durum.ikizYenidenDene()
        Task {
            await durum.ikizHazir()
            okundu = true
        }
    }
}

/// Süzülmüş liste yalnız süzgeç ya da çift verisi değişince yeniden kurulur. Görünüm gövdesinden sorulur, gözlemlenmez.
@MainActor
private final class CiftSuzmeBellegi {
    private var son: (suzgec: CiftSuzgeci, surum: Int, sayi: Int, bulunan: [CiftGrubu])?

    func suz(_ durum: UygulamaDurumu, _ f: CiftSuzgeci) -> [CiftGrubu] {
        let surum = durum.ciftSurumu, sayi = durum.ciftListesiTumu.count, anlik = durum.ciftAnligi
        if let son, son.suzgec == f, son.surum == surum, son.sayi == sayi { return son.bulunan }
        let bulunan = durum.ciftArama?.suz(f, tekrarda: anlik.tekrardaMi) ?? []
        son = (f, surum, sayi, bulunan)
        return bulunan
    }

    func tekrardaVar(_ durum: UygulamaDurumu) -> Bool { durum.ciftListesiTumu.contains(where: durum.ciftAnligi.tekrardaMi) }
}

// MARK: - Kart

/// Bir çift: iki yanık pencere, notu, geçtiği metin.
private struct CiftKarti: View {
    static let boy: CGFloat = 222
    let g: CiftGrubu
    let tekrarda: Bool
    let metin: YolSatiri?
    let aciliyor: String?
    let odak: FocusState<String?>.Binding
    let ayrinti: () -> Void
    let ac: (String) -> Void

    var body: some View {
        let sekil = RoundedRectangle(cornerRadius: min(Tema.Kose.kart, 20), style: .continuous)
        VStack(alignment: .leading, spacing: 0) {
            Button(action: ayrinti) { CiftPencereleri(g: g) }
                .buttonStyle(PencereBicimi())
                .focused(odak, equals: g.k)
                .help("Ayrıntısı")
                .accessibilityHint("Ayrıntısını açar")
            Text(verbatim: g.n ?? (g.b.isEmpty ? "Aynı şeyi söyleyen sözcükler; aralarındaki farkı metinde görürsün." : ""))
                .font(Tema.Yazi.arayuz(12.5))
                .foregroundStyle(Tema.Renk.sabit(0xD5D1E4))
                .lineLimit(2)
                .padding(.horizontal, 8)
                .padding(.top, 9)
            Spacer(minLength: 0)
            alt
        }
        .padding(8)
        .frame(height: Self.boy, alignment: .top)
        .background(Tema.Renk.sabit(0x22224E), in: sekil)
        .overlay(sekil.strokeBorder(Tema.Renk.sabit(0xFFFFFF, 0.1), lineWidth: 1).allowsHitTesting(false))
        .accessibilityElement(children: .contain)
    }

    private var alt: some View {
        HStack(spacing: 8) {
            Text(verbatim: g.lvl)
                .font(Tema.Yazi.arayuz(12, .bold))
                .foregroundStyle(IkizGecesi.sicak)
            if tekrarda {
                HStack(spacing: 4) {
                    YolLambasi(yanik: true, boy: 13)
                    Text("tekrarda")
                        .foregroundStyle(IkizGecesi.baglanti)
                }
                .help("Okuduğun bir metinde geçti; akşam yürüyüşünde karşına çıkar")
            }
            Spacer(minLength: 0)
            if let metin {
                Button { ac(metin.id) } label: {
                    HStack(spacing: 6) {
                        Text(verbatim: metin.t)
                            .lineLimit(1)
                            .truncationMode(.tail)
                            .environment(\.locale, ingilizceYerel)
                        if aciliyor == metin.id {
                            ProgressView().controlSize(.mini)
                        } else {
                            CizgiSimge(.sag, 14, kalinlik: 2.3)
                        }
                    }
                    .padding(.leading, 11)
                    .padding(.trailing, 8)
                    .frame(height: 28)
                }
                .buttonStyle(YolSessizBicimi())
                .help(Text(verbatim: "Metne git: \(metin.t)"))
                .accessibilityLabel(Text(verbatim: "Geçtiği metne git: \(metin.t)"))
            }
            if g.m.count > 1 {
                Button(action: ayrinti) {
                    Text(verbatim: "+\(g.m.count - 1)")
                        .padding(.horizontal, 9)
                        .frame(height: 28)
                }
                .buttonStyle(YolSessizBicimi(zemin: 0.09))
                .fixedSize()
                .help(Text(verbatim: "Geçtiği \(g.m.count) metin"))
                .accessibilityLabel(Text(verbatim: "Geçtiği \(g.m.count) metin"))
            }
        }
        .font(Tema.Yazi.arayuz(12, .semibold))
        .foregroundStyle(IkizGecesi.yazi)
        .lineLimit(1)
        .frame(height: 28)
        .padding(.leading, 8)
        .padding(.trailing, 2)
    }
}

private struct PencereBicimi: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View { Govde(etiket: configuration.label, basili: configuration.isPressed) }

    private struct Govde<Etiket: View>: View {
        let etiket: Etiket
        let basili: Bool
        @State private var uzerinde = false

        var body: some View {
            etiket
                .contentShape(Rectangle())
                .brightness(basili ? -0.04 : uzerinde ? 0.035 : 0)
                .onHover { uzerinde = $0 }
                .animation(Tema.Hareket.dokunus, value: uzerinde)
        }
    }
}

/// Akşamın iki penceresi: sıcak ışık `a` yanı, serin ışık `b` yanı. Zıddı olmayan grup tek geniş penceredir. `iri`: ayrıntıda.
struct CiftPencereleri: View {
    let g: CiftGrubu
    var iri = false
    /// Sözcüğün kartını açar; verilmezse pencerede düğme yoktur.
    var kartAc: ((CiftYani) -> Void)? = nil

    var body: some View {
        HStack(spacing: 6) {
            pencere(.a)
            if !g.b.isEmpty { pencere(.b) }
        }
        .frame(height: iri ? nil : 122)
        .fixedSize(horizontal: false, vertical: iri)
        .overlay {
            if !g.b.isEmpty {
                CizgiSimge(.cift, 15, kalinlik: 2.4)
                    .foregroundStyle(.white)
                    .frame(width: iri ? 34 : 28, height: iri ? 34 : 28)
                    .background(Circle().fill(Tema.Renk.sabit(iri ? 0x20204C : 0x22224E)))
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
            }
        }
    }

    /// Uzun öbek küçülür, bölünmez.
    private func boyut(_ s: String) -> CGFloat {
        let n = s.count
        return (n <= 8 ? 27 : n <= 11 ? 23 : n <= 15 ? 19 : 16) + (iri ? 6 : 0)
    }

    private func pencere(_ yan: CiftYani) -> some View {
        let sozler = g.sozler(yan), ilk = sozler.first ?? "", sicak = yan == .a
        let sekil = RoundedRectangle(cornerRadius: min(Tema.Kose.cip, 13), style: .continuous)
        let isik: [Color] = sicak ? [Tema.Renk.sabit(0xFFC765), Tema.Renk.sabit(0xFFE0A0), Tema.Renk.sabit(0xFFEDC6)]
            : [Tema.Renk.sabit(0x78CFBA), Tema.Renk.sabit(0xAEE9DA), Tema.Renk.sabit(0xD2F5EC)]
        return VStack(spacing: 0) {
            Text(verbatim: ilk)
                .font(Tema.Yazi.baslik(boyut(ilk), dar: true))
                .environment(\.locale, ingilizceYerel)
                .minimumScaleFactor(0.7)
                .lineLimit(iri ? nil : 2)
            Text(verbatim: g.turkce(yan))
                .font(Tema.Yazi.arayuz(iri ? 15 : 13, .medium))
                .lineLimit(iri ? nil : 2)
                .padding(.top, 3)
            if sozler.count > 1 {
                Text(verbatim: "≈ " + sozler.dropFirst().joined(separator: ", "))
                    .font(Tema.Yazi.arayuz(iri ? 14 : 12))
                    .lineLimit(iri ? nil : 1)
                    .truncationMode(.tail)
                    .padding(.top, iri ? 9 : 5)
                    .accessibilityLabel(Text(verbatim: "eş anlamlısı " + sozler.dropFirst().joined(separator: ", ")))
            }
            if let kartAc {
                Button { kartAc(yan) } label: {
                    Text("Kartı aç")
                        .font(Tema.Yazi.arayuz(13, .semibold))
                        .padding(.horizontal, 12)
                        .frame(height: 30)
                }
                .buttonStyle(KartAcBicimi())
                .help(Text(verbatim: "\(ilk): kelime kartını aç"))
                .accessibilityLabel(Text(verbatim: "\(ilk), kartı aç"))
                .padding(.top, 12)
            }
        }
        .multilineTextAlignment(.center)
        .foregroundStyle(Tema.Renk.sabit(sicak ? 0x35200A : 0x0D302B))
        .padding(.horizontal, iri ? 20 : 10)
        .padding(.vertical, iri ? 18 : 8)
        .frame(maxWidth: .infinity, minHeight: iri ? 168 : nil, maxHeight: .infinity)
        .background {
            GeometryReader { olcu in
                // Işık pencerenin altından gelir.
                let r = max(olcu.size.width * 0.9, olcu.size.height * 1.1)
                sekil.fill(RadialGradient(stops: [.init(color: isik[0], location: 0), .init(color: isik[1], location: 0.58), .init(color: isik[2], location: 1)],
                                          center: .bottom, startRadius: 0, endRadius: r))
            }
        }
        .clipShape(sekil)
        .accessibilityElement(children: kartAc == nil ? .combine : .contain)
    }
}

/// Yanık pencerenin üstündeki düğme: pencerenin kendi koyu yazısıyla.
private struct KartAcBicimi: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View { Govde(etiket: configuration.label, basili: configuration.isPressed) }

    private struct Govde<Etiket: View>: View {
        let etiket: Etiket
        let basili: Bool
        @State private var uzerinde = false

        var body: some View {
            let sekil = RoundedRectangle(cornerRadius: min(Tema.Kose.dugme, 15), style: .continuous)
            etiket
                .background(Color.black.opacity(basili ? 0.22 : uzerinde ? 0.16 : 0.09), in: sekil)
                .contentShape(sekil)
                .onHover { uzerinde = $0 }
                .animation(Tema.Hareket.dokunus, value: uzerinde)
        }
    }
}
#endif
