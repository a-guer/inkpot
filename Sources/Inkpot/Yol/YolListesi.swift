#if os(macOS)
import Accessibility
import InkpotCore
import SwiftUI

/// Yolun metinleri: üstte duraklar ve arama, altta liste. Listenin kayması yolun yürüyüşüdür (`YolGezintisi`).
///
/// Liste tek sekme durağıdır: ↑/↓ satırlar, Page Up/Down beşer, Home/End yolun iki ucu, ↩ ya da Boşluk açar.
struct YolListesi: View {
    let harita: YolHaritasi
    let hal: YolHali
    let gezinti: YolGezintisi
    /// Açılmakta olan metin.
    let acilan: String?
    let ac: (String) -> Void
    @Environment(UygulamaDurumu.self) private var durum
    @Environment(BolumOturumu.self) private var oturum
    @Environment(\.accessibilityReduceMotion) private var hareketiAzalt
    @FocusState private var odakta: Bool
    /// Odak halkası yalnız klavye kullanılınca görünür: liste açılışta odağı sessizce alır.
    @State private var klavyede = false

    private static let enCokSonuc = 60

    var body: some View {
        @Bindable var yol = oturum.yol
        let bulunan = harita.arama.ara(yol.arama)
        VStack(spacing: 0) {
            VStack(spacing: 10) {
                DurakSeridi(duraklar: harita.duzen.duraklar, oranlar: hal.oranlar, secili: bulunan == nil ? gezinti.durak : nil) { i in
                    gezinti.duraga(i, aramada: bulunan != nil, hemen: hareketiAzalt)
                    yol.arama = ""
                }
                AramaAlani("Yolda ara: başlık, konu, sözcük", metin: $yol.arama, etiket: "Yolda metin ara") { odakta = true }
            }
            .padding(EdgeInsets(top: 14, leading: 16, bottom: 12, trailing: 16))
            Tema.Renk.sabit(0xFFFFFF, 0.1)
                .frame(height: 1)
            VStack(spacing: 0) {
                if let bulunan { sonuclar(bulunan) } else { liste }
            }
            .focusable()
            .focusEffectDisabled()
            .focused($odakta)
            .onKeyPress(keys: [.upArrow, .downArrow, .pageUp, .pageDown, .home, .end, .return, .space]) { tus($0, bulunan) }
            .onAppear { odakta = true }
            .onChange(of: odakta) { _, yeni in
                if !yeni { klavyede = false }
            }
        }
        .foregroundStyle(Tema.Renk.sabit(0xF3EEE4))
        .modifier(YolPanosu(zemin: Tema.Renk.sabit(0x131532), opaklik: 0.93, kenar: Tema.Renk.sabit(0xFFFFFF, 0.13)))
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Yolun metinleri")
    }

    // MARK: Yol

    private var liste: some View {
        GeometryReader { g in
            YolKaydirici(harita: harita, hal: hal, gezinti: gezinti, gorunen: g.size.height, satir: satir, durak: durakBasligi)
                .overlay(alignment: .trailing) {
                    YolHaritaSeridi(harita: harita, hal: hal, gezinti: gezinti)
                        .padding(.vertical, 8)
                        .padding(.trailing, 5)
                }
                .overlay(alignment: .bottom) {
                    if let kalan = hal.kalan, !gezinti.kalanGorunur {
                        Button { gezinti.git(kalan, hemen: hareketiAzalt) } label: {
                            HStack(spacing: 8) {
                                CizgiSimge(.lamba, 15)
                                Text("Kaldığın yere dön")
                                    .font(Tema.Yazi.arayuz(13, .semibold))
                            }
                            .padding(.leading, 13)
                            .padding(.trailing, 16)
                            .frame(height: 38)
                        }
                        .buttonStyle(YolAmberBicimi(kose: 19))
                        .shadow(color: Tema.Renk.sabit(0x050618, 0.55), radius: 13, y: 8)
                        .padding(.bottom, 14)
                        .transition(.opacity)
                    }
                }
                .animation(Tema.Hareket.solma, value: gezinti.kalanGorunur)
        }
    }

    private func durakBasligi(_ i: Int) -> some View {
        let d = harita.duzen.duraklar[i], biliniyor = hal.yuzdeler != nil
        return HStack(spacing: 14) {
            Text(verbatim: d.lvl)
                .font(Tema.Yazi.arayuz(17, .bold))
                .foregroundStyle(Tema.Renk.sabit(0x2B2140))
                .frame(width: 48, height: 48)
                .background(Circle().fill(Tema.Renk.sabit(0xFFD37A)))
                .background(Circle().fill(RadialGradient(colors: [Tema.Renk.sabit(0xFFD37A, 0.34), Tema.Renk.sabit(0xFFD37A, 0)], center: .center,
                                                         startRadius: 18, endRadius: 46)).frame(width: 92, height: 92))
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 1) {
                Text(verbatim: d.ad)
                    .font(Tema.Yazi.baslik(21))
                    .foregroundStyle(Tema.Renk.sabit(0xFFF6E2))
                    .lineLimit(1)
                    .accessibilityLabel(Text(verbatim: "\(d.lvl), \(d.ad)"))
                    .accessibilityAddTraits(.isHeader)
                if biliniyor || i > 0 {
                    Text(verbatim: d.cumle)
                        .foregroundStyle(IkizGecesi.ikincil)
                        .lineLimit(1)
                }
                if let o = hal.ortalamalar[i] {
                    Text(verbatim: "Buradaki metinlerin ortalama \(YolMetni.anliyorsun(o)).")
                        .foregroundStyle(IkizGecesi.baglanti)
                        .lineLimit(2)
                } else if !biliniyor, i == 0 {
                    Text("Seviyeni öğrenince burada anlama oranın görünür.")
                        .foregroundStyle(IkizGecesi.baglanti)
                        .lineLimit(2)
                    if durum.taramaYenilenebilirMi {
                        Button("Taramayı aç", action: durum.taramayiYenidenAc)
                            .buttonStyle(IkizBaglantiBicimi(boyut: 12.5))
                            .padding(.vertical, -4)
                    }
                }
            }
            .font(Tema.Yazi.arayuz(12.5))
            .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
        .padding(EdgeInsets(top: 12, leading: 18, bottom: 6, trailing: 34))
        .frame(height: YolListeDuzeni.durakBoyu)
    }

    private func satir(_ i: Int) -> some View {
        let r = harita.liste[i]
        return YolSatirGorunumu(r: r, yanik: hal.okunan[i], burada: i == hal.kalan, yuzde: hal.yuzdeler?[r.id], vurgulu: i == gezinti.vurgu,
                                odakta: klavyede && odakta && i == gezinti.etkin, aciliyor: acilan == r.id,
                                sonuncu: i == harita.liste.count - 1) {
            gezinti.etkin = i
            ac(r.id)
        } ustunde: { ic in
            if ic { gezinti.vurgu = i } else if gezinti.vurgu == i { gezinti.vurgu = nil }
        }
    }

    // MARK: Arama

    private func sonuclar(_ bulunan: [Int]) -> some View {
        ScrollViewReader { kaydirici in
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 0) {
                    Text(verbatim: bulunan.isEmpty ? "Bu yolda böyle bir metin yok. Başka bir sözcük dene ya da Hazır kitaplık’ta ara."
                         : "\(bulunan.count) metin")
                        .font(Tema.Yazi.arayuz(13))
                        .foregroundStyle(IkizGecesi.ikincil)
                        .lineSpacing(3)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(EdgeInsets(top: 14, leading: 20, bottom: 8, trailing: 20))
                    ForEach(bulunan.prefix(Self.enCokSonuc), id: \.self) { satir($0) }
                }
            }
            .scrollIndicators(.never)
            .onChange(of: gezinti.etkin) { _, yeni in
                if klavyede { kaydirici.scrollTo(yeni) }
            }
            .onChange(of: bulunan, initial: true) { _, yeni in
                if let ilk = yeni.first, !yeni.contains(gezinti.etkin) { gezinti.etkin = ilk }
                AccessibilityNotification.Announcement(yeni.isEmpty ? "Metin bulunamadı" : "\(yeni.count) metin").post()
            }
        }
    }

    // MARK: Klavye

    private func tus(_ t: KeyPress, _ bulunan: [Int]?) -> KeyPress.Result {
        guard t.modifiers.isDisjoint(with: [.command, .option, .control, .shift]) else { return .ignored }
        let dizi = bulunan.map { Array($0.prefix(Self.enCokSonuc)) } ?? Array(harita.liste.indices)
        guard !dizi.isEmpty else { return .ignored }
        let yer = dizi.firstIndex(of: gezinti.etkin) ?? 0
        let adim: Int
        switch t.key {
        case .return, .space:
            klavyede = true
            ac(harita.liste[dizi[yer]].id)
            return .handled
        case .upArrow: adim = -1
        case .downArrow: adim = 1
        case .pageUp: adim = -5
        case .pageDown: adim = 5
        case .home: adim = -dizi.count
        case .end: adim = dizi.count
        default: return .ignored
        }
        klavyede = true
        let yeni = dizi[min(max(yer + adim, 0), dizi.count - 1)]
        gezinti.vurgu = yeni
        if bulunan == nil { gezinti.etkinlestir(yeni, ortala: abs(adim) > 1) } else { gezinti.etkin = yeni }
        return .handled
    }
}

/// Listenin kayan kısmı: boyları sabit durak başlıkları ve satırlar, yalnız görünenler kurulur. Yerler kesin olduğundan kamera ve
/// liste hiç ayrılmaz.
private struct YolKaydirici<Satir: View, Durak: View>: View {
    let harita: YolHaritasi
    let hal: YolHali
    let gezinti: YolGezintisi
    let gorunen: CGFloat
    let satir: (Int) -> Satir
    let durak: (Int) -> Durak
    @Environment(BolumOturumu.self) private var oturum

    private struct Yer: Equatable {
        let y: Double
        let gorunen: Double
    }

    var body: some View {
        @Bindable var gezinti = gezinti
        ScrollView {
            ZStack(alignment: .topLeading) {
                Color.clear
                    .frame(height: harita.yerlesim.boy)
                    .accessibilityHidden(true)
                ForEach(gezinti.pencere.clamped(to: harita.ogeler.indices), id: \.self) { i in
                    oge(harita.ogeler[i].oge)
                        .offset(y: harita.ogeler[i].y)
                }
            }
        }
        .scrollIndicators(.never)
        .scrollPosition($gezinti.konum)
        .onScrollGeometryChange(for: Yer.self) { g in
            Yer(y: g.contentOffset.y, gorunen: g.containerSize.height)
        } action: { _, yeni in
            gezinti.kaydi(yeni.y, gorunen: yeni.gorunen, kalan: hal.kalan, oturum: oturum.yol)
        }
        .onScrollPhaseChange { _, yeni in
            if yeni == .interacting { gezinti.dur() }
        }
        .onAppear { gezinti.yerles(harita, kalan: hal.kalan, gorunen: gorunen, oturum: oturum.yol) }
        .onDisappear { gezinti.dur() }
    }

    @ViewBuilder
    private func oge(_ o: YolHaritasi.Oge) -> some View {
        switch o {
        case .durak(let i): durak(i)
        case .metin(let i): satir(i)
        }
    }
}

/// Yolun bir metni: lambası, başlığı, Türkçesi, özeti ve çiftleri.
private struct YolSatirGorunumu: View {
    let r: YolSatiri
    let yanik: Bool
    let burada: Bool
    let yuzde: Int?
    let vurgulu: Bool
    let odakta: Bool
    let aciliyor: Bool
    let sonuncu: Bool
    let ac: () -> Void
    let ustunde: (Bool) -> Void

    var body: some View {
        Button(action: ac) {
            HStack(alignment: .top, spacing: 14) {
                YolLambasi(yanik: yanik, bekleyen: burada, boy: 28)
                    .frame(width: 34)
                    .padding(.top, 1)
                yazi
            }
            .padding(EdgeInsets(top: 10, leading: 18, bottom: 8, trailing: 32))
            .frame(height: YolListeDuzeni.metinBoyu, alignment: .top)
            .background(alignment: .topLeading) {
                // Lambaların arasından geçen yol; okunan kısmı ışıklı.
                if !sonuncu {
                    Capsule()
                        .fill(yanik ? AnyShapeStyle(LinearGradient(colors: [Tema.Renk.sabit(0xFFCB6E, 0.75), Tema.Renk.sabit(0xFFCB6E, 0.4)],
                                                                   startPoint: .top, endPoint: .bottom))
                              : AnyShapeStyle(Tema.Renk.sabit(0x969ED6, 0.26)))
                        .frame(width: 2, height: YolListeDuzeni.metinBoyu - 48)
                        .offset(x: 34, y: 50)
                }
            }
        }
        .buttonStyle(YolSatirBicimi(burada: burada, vurgulu: vurgulu, odakta: odakta))
        .focusable(false)
        .opacity(aciliyor ? 0.6 : 1)
        .onHover(perform: ustunde)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: etiket))
        .accessibilityAddTraits(.isButton)
        .accessibilityAction(.default, ac)
    }

    private var etiket: String {
        let hali = burada ? "Kaldığın yer. " : yanik ? "Okundu. " : ""
        return "\(r.t), \(r.tt). \(hali)\(r.s) \(r.w) sözcük\(r.eski ? ", eski metin" : "")\(yuzde.map { ", \(YolMetni.anliyorsun($0))" } ?? "")"
    }

    /// Satırın boyu sabittir: başlık ya da kaldığın metnin adı iki satıra taşarsa özete bir satır az kalır.
    private var yazi: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .firstTextBaseline, spacing: 10) {
                Text(verbatim: r.t)
                    .font(Tema.Yazi.baslik(16.5, agirlik: 600))
                    .foregroundStyle(.white)
                    .lineLimit(2)
                    .environment(\.locale, ingilizceYerel)
                    .frame(maxWidth: .infinity, alignment: .leading)
                if let yuzde {
                    Text(verbatim: "%\(yuzde)")
                        .font(Tema.Yazi.arayuz(13, .semibold))
                        .foregroundStyle(IkizGecesi.baglanti)
                        .help(Text(verbatim: YolMetni.anliyorsun(yuzde)))
                }
            }
            .layoutPriority(1)
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                if burada {
                    Text("Kaldığın yer")
                        .font(Tema.Yazi.arayuz(11, .bold))
                        .foregroundStyle(Tema.Renk.sabit(0x2B2140))
                        .padding(.horizontal, 7)
                        .padding(.vertical, 1)
                        .background(Tema.Renk.sabit(0xFFCB6E), in: RoundedRectangle(cornerRadius: min(Tema.Kose.cip, 8), style: .continuous))
                        .fixedSize()
                }
                Text(verbatim: r.tt)
                    .font(Tema.Yazi.arayuz(13))
                    .foregroundStyle(Tema.Renk.sabit(0xDCD8EA))
                    // Yanında rozet varken ad alta iner, kesilmez.
                    .lineLimit(burada ? 2 : 1)
            }
            .padding(.top, 1)
            .layoutPriority(1)
            Text(verbatim: r.s)
                .font(Tema.Yazi.arayuz(12.5))
                .foregroundStyle(IkizGecesi.soluk)
                .lineSpacing(1)
                .lineLimit(3)
                .padding(.top, 3)
            HStack(spacing: 10) {
                Text(verbatim: "\(r.w) sözcük\(r.eski ? " · eski" : "")")
                    .font(Tema.Yazi.arayuz(12))
                    .foregroundStyle(IkizGecesi.soluk)
                    .fixedSize()
                CiftOrnekleri(r.k)
            }
            .padding(.top, 5)
            .layoutPriority(1)
        }
        .multilineTextAlignment(.leading)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }
}

private struct YolSatirBicimi: ButtonStyle {
    let burada: Bool
    let vurgulu: Bool
    let odakta: Bool

    func makeBody(configuration: Configuration) -> some View {
        let sekil = RoundedRectangle(cornerRadius: min(Tema.Kose.satir, 14), style: .continuous)
        configuration.label
            .background {
                sekil
                    .fill(Tema.Renk.sabit(0xFFFFFF, configuration.isPressed ? 0.12 : vurgulu || odakta ? 0.075 : 0))
                    .overlay {
                        if burada {
                            sekil.fill(LinearGradient(colors: [Tema.Renk.sabit(0xFFCB6E, 0.2), Tema.Renk.sabit(0xFFCB6E, 0.06)],
                                                      startPoint: .leading, endPoint: .trailing))
                            sekil.strokeBorder(Tema.Renk.sabit(0xFFD98A, 0.4), lineWidth: 1)
                        }
                        if odakta { sekil.strokeBorder(IkizGecesi.odak, lineWidth: 2.5) }
                    }
                    .padding(EdgeInsets(top: 2, leading: 8, bottom: 2, trailing: 26))
            }
            .contentShape(Rectangle())
            .animation(Tema.Hareket.dokunus, value: vurgulu)
    }
}
#endif
