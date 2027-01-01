#if os(macOS)
import Accessibility
import InkpotCore
import SwiftUI

/// Yol: A1'den C1'e metinler, akşam denizinin kıyısında. Her metin bir lamba, okununca yanar; beş durak, sonda fener. İkinci
/// sekmede eş ve zıt çiftler.
///
/// Ortam her temada gecedir; temanın yazıları ve köşeleri kalır. Sahne bütün alanı, kabuğun arkasını da kaplar; denetimler kabuğun
/// payından (`pay`) kaçar.
struct YolGorunumu: View {
    private let pay: GecePayi
    @Environment(UygulamaDurumu.self) private var durum
    @Environment(BolumOturumu.self) private var oturum
    @Environment(\.accessibilityReduceMotion) private var hareketiAzalt
    @State private var gezinti = YolGezintisi()
    /// Açılmakta olan metin.
    @State private var acilan: String? = nil
    /// Metin açılamadıysa nedeni.
    @State private var not: String? = nil
    /// Kaldığın yer kartının yeri.
    @State private var kartYeri: CGRect? = nil
    @FocusState private var ciftOdagi: String?

    init(pay: GecePayi) { self.pay = pay }

    private static let sekmeler: [(deger: YolSekmesi, ad: String)] = [(.metinler, "Metinler"), (.ciftler, "Çiftler")]
    nonisolated private static let alan = "yol"

    /// Liste ve okunanlar geldi.
    private var hazir: Bool { durum.yolDurumu == .hazir && !durum.yolListesi.isEmpty }
    private var okunamadi: Bool { durum.yolDurumu == .hata || (durum.yolDurumu == .hazir && durum.yolListesi.isEmpty) }

    var body: some View {
        let (harita, hal) = oturum.yol.bellek.al(durum, oturum.yol)
        GeometryReader { g in
            if g.size.width > 0, g.size.height > 0 { sayfa(harita, hal, YolYerlesimi(g.size, pay, TemaDeposu.ortak.secili)) }
        }
        .onChange(of: Okunanlar(hazir: hazir, okunan: hal.okunan), initial: true) { yeniLamba(harita, hal) }
        .task(id: gezinti.yanis) { await yurut(hal) }
        .onDisappear {
            gezinti.dur()
            // Açılan metnin kendi kartına dokunulmaz.
            if durum.acikKart != nil, !durum.bolum.okuMu { durum.kartKapat() }
        }
    }

    private func sayfa(_ harita: YolHaritasi, _ hal: YolHali, _ y: YolYerlesimi) -> some View {
        @Bindable var yol = oturum.yol
        let ciftlerde = yol.sekme == .ciftler
        return ZStack(alignment: .topLeading) {
            YolSahnesi(harita: harita, hal: hal, cerceve: y.cerceve, gezinti: gezinti, kalan: hazir ? hal.kalan : nil, sonuk: ciftlerde,
                       kart: ciftlerde ? nil : kartYeri?.offsetBy(dx: y.cerceve.sol, dy: 0), lambaAc: lambaAc(harita))
                .offset(x: -y.cerceve.sol)
            HStack(spacing: y.dar ? 14 : 20) {
                Text("Yol")
                    .font(Tema.Yazi.baslik(y.dar ? 32 : 40))
                    .foregroundStyle(IkizGecesi.baslik)
                    .shadow(color: Tema.Renk.sabit(0x0C0C28, 0.5), radius: 9, y: 2)
                    .fixedSize()
                    .accessibilityAddTraits(.isHeader)
                SekmeCubugu(Self.sekmeler, secili: $yol.sekme, etiket: "Yol", sik: y.dar)
            }
            .offset(x: y.dar ? 18 : 28, y: y.baslikUstu)
            if ciftlerde {
                CiftlerGorunumu(harita: harita, dar: y.dar, altPay: y.altPay, acilan: acilan, not: not, odak: $ciftOdagi, ac: ac)
                    .frame(width: y.ciftlerEni, height: max(0, y.boyut.height - y.ciftlerUstu))
                    .offset(y: y.ciftlerUstu)
                    .transition(.opacity)
            } else if hazir {
                YolListesi(harita: harita, hal: hal, gezinti: gezinti, acilan: acilan, ac: ac)
                    .id(ObjectIdentifier(harita))
                    .frame(width: y.panelEni, height: max(0, y.boyut.height - y.ust - y.panelAlti))
                    .offset(x: y.boyut.width - y.panelEni - y.panelSagi, y: y.ust)
                    .transition(.opacity)
                kartYuvasi(y) {
                    KaldiginYerKarti(harita: harita, hal: hal, olcu: y.kartOlcusu, sayfa: sayfa(hal.kalan.map { harita.liste[$0].id }),
                                     aciliyor: acilan != nil && acilan == hal.kalan.map { harita.liste[$0].id }, not: not, ac: ac,
                                     goster: { goster(harita, hal) }, hazirKitapliga: hazirKitapliga)
                }
            } else {
                kartYuvasi(y) { YolBekleyisKarti(okunamadi: okunamadi, olcu: y.kartOlcusu, yenile: durum.ikizYenidenDene) }
            }
        }
        .frame(width: y.boyut.width, height: y.boyut.height, alignment: .topLeading)
        .coordinateSpace(.named(Self.alan))
        .accessibilityHidden(yol.acikCift != nil || durum.acikKart != nil)
        .animation(Tema.Hareket.solma, value: yol.sekme)
        .animation(Tema.Hareket.solma, value: hazir)
        .animation(Tema.Hareket.solma, value: not)
        // Odak ayrıntıyı açan karta döner.
        .onChange(of: yol.acikCift) { eski, yeni in
            if yeni == nil, let eski { Task { ciftOdagi = eski.k } }
        }
        .onChange(of: yol.acilacak) { _, id in
            guard let id else { return }
            yol.acilacak = nil
            ac(id)
        }
        .onChange(of: yol.sekme) {
            gezinti.dur()
            gezinti.ipucu = nil
            not = nil
        }
    }

    private func kartYuvasi(_ y: YolYerlesimi, @ViewBuilder _ kart: () -> some View) -> some View {
        kart()
            .frame(width: y.kartEni)
            .onGeometryChange(for: CGRect.self) { $0.frame(in: .named(Self.alan)) } action: { kartYeri = $0 }
            .padding(.leading, y.kartSolu)
            .padding(.bottom, y.altPay)
            .frame(width: y.boyut.width, height: y.boyut.height, alignment: .bottomLeading)
            .transition(.opacity)
    }

    // MARK: Açma

    /// Kaldığın metnin sayfası (1'den); hiç açılmadıysa 0.
    private func sayfa(_ id: String?) -> Int {
        guard let id, let m = durum.metinler.first(where: { $0.ikizId == id }) else { return 0 }
        return m.sayfalar.indices.contains(m.sonSayfa) ? m.sonSayfa + 1 : 1
    }

    private func ac(_ id: String) {
        guard acilan == nil else { return }
        acilan = id
        not = nil
        Task {
            do {
                if try await !durum.hazirMetinAc(id) { acilamadi("Bu metin veride bulunamadı.") }
            } catch {
                acilamadi("Metin açılamadı. Birkaç saniye sonra yeniden dene.")
            }
            acilan = nil
        }
    }

    private func acilamadi(_ neden: String) {
        not = neden
        AccessibilityNotification.Announcement(neden).post()
    }

    private func lambaAc(_ harita: YolHaritasi) -> (Int) -> Void {
        { i in
            gezinti.etkin = i
            ac(harita.liste[i].id)
        }
    }

    private func hazirKitapliga() {
        oturum.kitaplik.sekme = .hazir
        withAnimation(Tema.Hareket.uygun(hareketiAzalt)) { durum.bolum = .kitaplik }
    }

    // MARK: Yürüyüş

    private func goster(_ harita: YolHaritasi, _ hal: YolHali) {
        guard let kalan = hal.kalan else { return }
        let aramada = harita.arama.ara(oturum.yol.arama) != nil
        gezinti.git(kalan, aramada: aramada, hemen: hareketiAzalt)
        if aramada { oturum.yol.arama = "" }
    }

    /// Son gelişten beri okunan metnin lambası gözünün önünde tutuşur.
    private func yeniLamba(_ harita: YolHaritasi, _ hal: YolHali) {
        guard hazir else { return }
        let onceki = oturum.yol.sonGorulenOkunan
        oturum.yol.sonGorulenOkunan = Set(harita.liste.indices.lazy.filter { hal.okunan[$0] }.map { harita.liste[$0].id })
        guard let onceki, !hareketiAzalt, oturum.yol.sekme == .metinler,
              let yeni = harita.liste.indices.last(where: { hal.okunan[$0] && !onceki.contains(harita.liste[$0].id) }) else { return }
        oturum.yol.arama = ""
        gezinti.yanis = LambaYanisi(sira: yeni, bas: Date().addingTimeInterval(0.35))
    }

    /// Lamba durulunca yol bir sonrakine yürür.
    private func yurut(_ hal: YolHali) async {
        guard let yanis = gezinti.yanis else { return }
        gezinti.git(yanis.sira, hemen: true)
        try? await Task.sleep(for: .milliseconds(1500))
        guard !Task.isCancelled else { return }
        if let kalan = hal.kalan, oturum.yol.sekme == .metinler { gezinti.git(kalan, hemen: hareketiAzalt) }
        gezinti.yanis = nil
    }
}

private struct Okunanlar: Equatable {
    let hazir: Bool
    let okunan: [Bool]
}

/// Bölümün yerleşimi, pencerenin boyundan ve kabuğun payından.
struct YolYerlesimi {
    let boyut: CGSize
    let dar: Bool
    /// Listenin üst kenarı: trafik ışıklarının ve kabuğun altında.
    let ust: CGFloat
    let baslikUstu: CGFloat
    /// Alttaki kartın ve son çiftin altında kalan pay.
    let altPay: CGFloat
    let panelEni: CGFloat
    let panelSagi: CGFloat
    let panelAlti: CGFloat
    let kartSolu: CGFloat
    let kartEni: CGFloat
    let kartOlcusu: KaldiginYerOlcusu
    let ciftlerUstu: CGFloat
    let ciftlerEni: CGFloat
    let cerceve: YolCercevesi

    init(_ boyut: CGSize, _ pay: GecePayi, _ tema: TemaKimligi) {
        let en = boyut.width, boy = boyut.height, kitap = tema == .kitap, dar = en < 1000, ust = max(54, pay.ust + 12)
        // Açık kitap'ın sayfa kenarındaki ayraçlar sağda durur.
        let panelSagi: CGFloat = kitap ? 88 : 16, panelEni = yolPanelEni(en), bosEn = en - panelEni - (panelSagi - 16)
        let altPay = max(dar ? 14 : 24, pay.alt + 8)
        self.boyut = boyut
        self.dar = dar
        self.ust = ust
        baslikUstu = ust + (tema == .aksam ? 10 : 0)
        self.altPay = altPay
        self.panelEni = panelEni
        self.panelSagi = panelSagi
        panelAlti = max(16, altPay - 8)
        kartEni = dar ? min(max(bosEn * (kitap ? 0.576 : 0.5), 236), 290) : min(400, bosEn * (kitap ? 0.5 : 0.46))
        kartOlcusu = KaldiginYerOlcusu(dar: dar, alcak: boy - ust - pay.alt < 600)
        ciftlerUstu = ust + (tema == .aksam ? 68 : 58)
        ciftlerEni = kitap ? en - 64 : en
        kartSolu = dar ? 16 : 28
        let c = YolCercevesi(boyut: CGSize(width: en + pay.solu, height: boy), sahneEni: en + pay.solu - panelEni - panelSagi,
                             ust: max(0, ust - 20), alt: pay.alt, sol: pay.solu, kay: 0)
        cerceve = c.kaymis(yolKaymasi(c.bakis, kartSagi: pay.solu + kartSolu + kartEni, sahneEni: c.sahneEni))
    }
}

/// Yol'un kipsel katmanı: çift ayrıntısı, üstünde ondan açılan kelime kartı. Bölümün içinde duramaz: kabuk gecede bölümün
/// üstündedir. Kabuğun dışında, pencerenin en üstündedir (`AnaGorunum`); örtüsü gezinmeyi de karartır.
struct YolKatmani: View {
    let d: DuzenBaglami
    @Environment(UygulamaDurumu.self) private var durum
    @Environment(BolumOturumu.self) private var oturum
    @Environment(\.accessibilityReduceMotion) private var hareketiAzalt

    var body: some View {
        let yol = oturum.yol
        ZStack {
            if let g = yol.acikCift {
                let (harita, hal) = yol.bellek.al(durum, yol)
                CiftAyrintisi(g: g, harita: harita, hal: hal, kapat: { yol.acikCift = nil }, ac: { yol.acilacak = $0 })
                    .transition(.opacity)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .modifier(YolKelimeKarti(boy: d.pencere.height))
        // Kabuğun kendi bölümüne verdiği ölçüler: kelime kartı temanındır.
        .environment(\.kitapDuzeni, KitapDuzeni(pencere: d.pencere, sekmeSayisi: d.satirlar.count,
                                                seciliSekme: d.satirlar.firstIndex { $0.secili }))
        .environment(\.sahneZemini, SahneZeminBilgisi(pencere: d.pencere))
        .animation(Tema.Hareket.uygun(hareketiAzalt), value: yol.acikCift)
    }
}

/// Çift ayrıntısından açılan kelime kartı: Oku'daki kipsel kartın aynısı. Kapanınca ayrıntıya dönülür.
private struct YolKelimeKarti: ViewModifier {
    let boy: CGFloat
    @Environment(UygulamaDurumu.self) private var durum
    @Environment(\.accessibilityReduceMotion) private var hareketiAzalt

    func body(content: Content) -> some View {
        content
            .overlay {
                ZStack {
                    if let anahtar = durum.acikKart {
                        KartZemini(kapat: durum.kartKapat)
                            .padding(-3000)
                            .transition(.opacity)
                        KelimeKarti(anahtar: anahtar, alanYuksekligi: boy, kapat: durum.kartKapat)
                            .padding(.horizontal, 24)
                            .transition(hareketiAzalt ? .opacity : .scale(scale: 0.96).combined(with: .opacity))
                            .zIndex(1)
                    }
                }
                // Kart sahnenin parçası değildir: temanın kendi kartıdır.
                .environment(\.geceSahnesi, false)
            }
            .overlayPreferenceValue(SesRehberiCapasi.self) { capalar in
                if let yer = durum.sesRehberiYeri, durum.seslendirici.rehber == .sesYok {
                    SesRehberiKatmani(yer: yer, rehber: .sesYok, olcun: durum.seslendirici.olcun, capalar: capalar) { durum.sesRehberiYeri = nil }
                        .transition(.opacity)
                }
            }
            .environment(\.kartKipi, .kipsel)
            .animation(Tema.Hareket.uygun(hareketiAzalt), value: durum.acikKart)
            .animation(Tema.Hareket.uygun(hareketiAzalt), value: durum.sesRehberiYeri)
            .onChange(of: durum.acikKart) { _, acik in
                if acik != nil { durum.seslendirici.duraklat() }
            }
            .onChange(of: durum.seslendirici.rehber) { _, yeni in
                if yeni != .sesYok { durum.sesRehberiYeri = nil }
            }
    }
}
#endif
