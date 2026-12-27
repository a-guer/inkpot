#if os(macOS)
import InkpotCore
import SwiftUI

/// Akşam yolu temasının kabuğu: bütün pencere gece limanıdır; üstünde sol üstte ad ve küçük notlar, altta ortada rıhtım
/// çubuğu (dock) yüzer. Bölüm bütün pencereyi kaplar ve kendi camlarını `AksamKabuk`un boşluklarına koyar; üst satırın
/// sağı bölümündür (Oku'nun denetimleri, Kitaplık'ın getirme düğmeleri).
///
/// Kasaba ve Akşam yürüyüşünde sahneyi konak çizer; burada yalnız ad ve dock kalır.
struct AksamDuzen<Icerik: View>: TemaDuzeni {
    let d: DuzenBaglami
    @ViewBuilder let icerik: Icerik

    init(d: DuzenBaglami, @ViewBuilder icerik: () -> Icerik) {
        self.d = d
        self.icerik = icerik()
    }

    /// Üstte adın satırı, altta dock. Çiplerin ve kartların kendi payları (22 ve 24) bunun üstüne eklenir. Kasaba'nın
    /// çipleri ayın altında başlar, caddesi son tezgâhlar kartın üstündeyken biter.
    static func gecePayi(_ pencere: CGSize) -> GecePayi {
        let kabuk = AksamKabuk(boyut: pencere)
        return GecePayi(solu: 0, ust: kabuk.ustSatir.maxY - 14, alt: kabuk.boyut.height - kabuk.dock.minY,
                        cip: 56, yolSonu: kabuk.kasabaYolSonu)
    }

    var body: some View {
        let pano = panoCercevesi
        ZStack(alignment: .topLeading) {
            manzara
            if let pano {
                AksamPanosu(cerceve: pano)
                    .transition(.opacity)
            }
            icerik
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                // Hikâye panonun içinde durur; öbür bölümler bütün pencerede. Pay bölümle birden değişir (kaymaz).
                .animation(nil) { $0.padding(icPay(pano)) }
                .environment(\.panoKosesi, AksamOlcu.panelKosesi)
                .zIndex(1)
            // Kipsel kartın örtüsü gezinmenin de üstünü kaplar.
            AksamGezinmesi(d: d)
                .kabukKapali(d)
                .zIndex(d.kipselKart ? 0 : 2)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    @ViewBuilder
    private var manzara: some View {
        if !d.gece {
            let tur: AksamLimani.Tur = d.bolum == .kitaplik ? .kitaplik : .sokak
            AksamLimani(tur: tur)
                .id(tur)
                .transition(.opacity)
        }
    }

    /// Kendi camını çizmeyen içerik için pano: Hikâye'nin sayfası ve "Bu metin artık yok" durumu. Yoksa nil.
    private var panoCercevesi: CGRect? {
        switch d.bolum {
        case .hikaye:
            let y = AksamOkuYerlesimi(boyut: d.pencere, kartAcik: true)
            return y.genis ? y.panel.union(y.kartYeri) : y.panel
        case .oku(let id) where !d.durum.metinler.contains(where: { $0.id == id }):
            return AksamOkuYerlesimi(boyut: d.pencere, kartAcik: false).panel
        case .oku, .kitaplik, .kasaba, .yuruyus:
            return nil
        }
    }

    private func icPay(_ pano: CGRect?) -> EdgeInsets {
        guard let pano, d.bolum == .hikaye else { return EdgeInsets() }
        let b = AksamKabuk(boyut: d.pencere).boyut
        return EdgeInsets(top: pano.minY, leading: pano.minX, bottom: b.height - pano.maxY,
                          trailing: b.width - pano.maxX)
    }
}

/// Oku'nun paneliyle aynı camdan boş pano.
private struct AksamPanosu: View {
    let cerceve: CGRect

    var body: some View {
        Color.clear
            .aksamCam(RoundedRectangle(cornerRadius: AksamOlcu.panelKosesi, style: .continuous), .panel)
            .background { AksamGolgesi(kose: AksamOlcu.panelKosesi) }
            .frame(width: cerceve.width, height: cerceve.height)
            .offset(x: cerceve.minX, y: cerceve.minY)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }
}

/// Görünümlerin ortak ölçüleri (yerleşim `AksamKabuk`ta).
enum AksamOlcu {
    static let panelKosesi: CGFloat = 34
    static let dockKosesi: CGFloat = 32
}

// MARK: - Gezinme

private struct AksamGezinmesi: View {
    let d: DuzenBaglami

    var body: some View {
        let kabuk = AksamKabuk(boyut: d.pencere)
        VStack(spacing: 0) {
            HStack(spacing: 18) {
                Text("Inkpot")
                    .font(Tema.Yazi.baslik(22, agirlik: 700))
                    .foregroundStyle(Tema.Renk.zeminYazi)
                    .fixedSize()
                    .accessibilityAddTraits(.isHeader)
                AksamNotlari(d: d, genislik: kabuk.boyut.width)
                Spacer(minLength: 0)
            }
            .frame(height: kabuk.ustSatir.height)
            .padding(.leading, AksamKabuk.adSol)
            .padding(.top, kabuk.ustSatir.minY)
            Spacer(minLength: 0)
            AksamDock(d: d)
                .padding(.bottom, kabuk.boyut.height - kabuk.dock.maxY)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

/// Rıhtım çubuğu: dört bölüm; açık olan sarı ışıkta.
private struct AksamDock: View {
    let d: DuzenBaglami
    @Namespace private var secim
    @Environment(\.accessibilityReduceMotion) private var hareketiAzalt

    init(d: DuzenBaglami) { self.d = d }

    var body: some View {
        let sekil = RoundedRectangle(cornerRadius: AksamOlcu.dockKosesi, style: .continuous)
        HStack(spacing: 6) {
            ForEach(d.satirlar) { s in
                AksamDockOgesi(satir: s, alan: secim)
            }
        }
        .padding(7)
        .aksamCam(sekil, .dock)
        .background { AksamGolgesi(kose: AksamOlcu.dockKosesi) }
        .animation(Tema.Hareket.uygun(hareketiAzalt), value: d.satir(.kasaba).rozet)
        .animation(Tema.Hareket.uygun(hareketiAzalt), value: d.satir(.hikaye).nokta)
        .accessibilityElement(children: .contain)
        .accessibilityLabel(Text("Bölümler"))
    }
}

private struct AksamDockOgesi: View {
    let satir: DuzenBaglami.Satir
    let alan: Namespace.ID

    var body: some View {
        BolumDugmesi(satir) {
            HStack(spacing: 10) {
                Image(systemName: simge)
                    .font(.system(size: 17, weight: .semibold))
                    .symbolRenderingMode(.monochrome)
                    .frame(width: 22)
                    .overlay(alignment: .topTrailing) { isaret.offset(x: 9, y: -9) }
                Text(satir.ad)
                    .lineLimit(1)
                    .fixedSize()
            }
        }
        .buttonStyle(AksamDockBicimi(secili: satir.secili, alan: alan))
    }

    /// Taslaktaki simgeler: açık kitap, ev, dört kare, raftaki kitaplar.
    private var simge: String { satir.id == .oku ? "book" : satir.simge }

    /// Rozet ve nokta simgenin köşesinde: çubuğun genişliği değişmez.
    @ViewBuilder
    private var isaret: some View {
        if let rozet = satir.rozet {
            Text(verbatim: "\(rozet)")
                .font(Tema.Yazi.arayuz(11, .bold))
                .monospacedDigit()
                .foregroundStyle(satir.secili ? AksamTon.sari : Tema.Renk.dugmeYazi)
                .padding(.horizontal, 5)
                .frame(minWidth: 17, minHeight: 17)
                .background(satir.secili ? Tema.Renk.dugmeYazi : AksamTon.sari, in: Capsule())
                .fixedSize()
                .transition(.opacity)
                .accessibilityHidden(true)
        } else if satir.nokta {
            Circle()
                .fill(satir.secili ? Tema.Renk.dugmeYazi : AksamTon.sari)
                .frame(width: 8, height: 8)
                .offset(x: -3, y: 4)
                .transition(.opacity)
                .accessibilityHidden(true)
        }
    }
}

private struct AksamDockBicimi: ButtonStyle {
    let secili: Bool
    let alan: Namespace.ID

    func makeBody(configuration: Configuration) -> some View {
        AksamDockGovdesi(etiket: configuration.label, basili: configuration.isPressed, secili: secili, alan: alan)
    }
}

private struct AksamDockGovdesi<Etiket: View>: View {
    let etiket: Etiket
    let basili: Bool
    let secili: Bool
    let alan: Namespace.ID
    @State private var uzerinde = false
    @Environment(\.accessibilityReduceMotion) private var hareketiAzalt

    private var ton: Double { basili ? 0.16 : (uzerinde && !secili ? 0.09 : 0) }

    var body: some View {
        etiket
            .font(Tema.Yazi.arayuz(15, .semibold))
            .foregroundStyle(secili ? Tema.Renk.dugmeYazi : Tema.Renk.murekkep)
            .padding(.horizontal, 20)
            .frame(height: 50)
            .background {
                ZStack {
                    if secili { isik }
                    Capsule().fill((secili ? Color.black : Color.white).opacity(ton))
                }
            }
            .contentShape(Capsule())
            .scaleEffect(basili && !hareketiAzalt ? 0.97 : 1)
            .onHover { uzerinde = $0 }
            .animation(Tema.Hareket.dokunus, value: uzerinde)
            .animation(Tema.Hareket.dokunus, value: basili)
    }

    /// Seçim çubukta kayar; "Hareketi azalt"ta yerinde solar.
    @ViewBuilder
    private var isik: some View {
        if hareketiAzalt {
            Capsule().fill(AksamTon.sari).transition(.opacity)
        } else {
            Capsule().fill(AksamTon.sari).matchedGeometryEffect(id: "secim", in: alan)
        }
    }
}

// MARK: - Notlar

/// Kabuğun kutuları adın yanında iki küçük çip: sayaç (gecede kasabanın toplamı, yoksa bu oturumun yeni evleri) ve not
/// (örnek kitaplık ya da bağlantı). Tıklanınca kutunun kendisi açılır. Dar pencerede yalnız simge.
private struct AksamNotlari: View {
    let d: DuzenBaglami
    let genislik: CGFloat
    @Environment(\.accessibilityReduceMotion) private var hareketiAzalt

    /// Dar pencerede sağdaki denetimlere yer kalsın: çip yalnız simgedir (bağlantı uyarısı biraz daha geç kısalır).
    private var genis: Bool { genislik >= 1180 }

    var body: some View {
        HStack(spacing: 8) {
            if let sayac {
                AksamNotCipi(simge: sayac.simge, metin: sayac.metin, renk: AksamTon.altBaslik, genis: genis) {
                    KenarSayaci(d: d)
                }
                .transition(.opacity)
            }
            if KenarNotu.gorunur(d) {
                AksamNotCipi(simge: not.simge, metin: not.metin,
                             renk: not.onemli ? Tema.Renk.het : AksamTon.altBaslik, genis: genislik >= (not.onemli ? 1000 : 1180)) {
                    KenarNotu(d: d)
                }
                .transition(.opacity)
            }
        }
        .animation(Tema.Hareket.uygun(hareketiAzalt), value: sayac?.metin)
        .animation(Tema.Hareket.uygun(hareketiAzalt), value: d.durum.ayarlarTamam)
    }

    private struct Cip {
        let simge: String
        let metin: String
        /// Bağlantı eksik: uyarı renginde (bağlantısız uygulama resim çizemez).
        var onemli = false
    }

    private var sayac: Cip? {
        if d.gece {
            let toplam = kasabaToplami(kasaba: d.durum.kasaba, sehir: d.durum.kasabaSehir)
            return Cip(simge: "house.fill", metin: "\(binlik(toplam)) kelime")
        }
        let yeni = d.durum.oturumKelimeleri.count
        return yeni > 0 ? Cip(simge: "house.fill", metin: "\(yeni) yeni ev") : nil
    }

    private var not: Cip {
        if d.durum.ornekModu {
            return d.durum.ornekKurulamadi ? Cip(simge: "exclamationmark.circle", metin: "Örnek açılamadı")
                : Cip(simge: "sparkles", metin: "Örnek kitaplık")
        }
        return d.durum.anahtarErisimiYok ? Cip(simge: "lock.fill", metin: "Anahtar erişimi yok", onemli: true)
            : Cip(simge: "paintbrush.pointed", metin: "Bağlantı gerekli", onemli: true)
    }
}

private struct AksamNotCipi<Kutu: View>: View {
    let simge: String
    let metin: String
    let renk: Color
    let genis: Bool
    @ViewBuilder let kutu: Kutu
    @State private var acik = false
    @State private var uzerinde = false

    init(simge: String, metin: String, renk: Color, genis: Bool, @ViewBuilder kutu: () -> Kutu) {
        self.simge = simge
        self.metin = metin
        self.renk = renk
        self.genis = genis
        self.kutu = kutu()
    }

    var body: some View {
        Button { acik.toggle() } label: {
            HStack(spacing: 6) {
                Image(systemName: simge)
                    .font(.system(size: 11.5, weight: .medium))
                if genis {
                    Text(verbatim: metin)
                        .font(Tema.Yazi.arayuz(13, .medium))
                        .monospacedDigit()
                        .fixedSize()
                }
            }
            .foregroundStyle(renk)
            .padding(.horizontal, genis ? 11 : 0)
            .frame(minWidth: 30)
            .frame(height: 30)
            .background(Color.white.opacity(uzerinde || acik ? 0.16 : 0.07), in: Capsule())
            .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .onHover { uzerinde = $0 }
        .animation(Tema.Hareket.dokunus, value: uzerinde)
        .help(Text(verbatim: metin))
        .accessibilityLabel(Text(verbatim: metin))
        .popover(isPresented: $acik, arrowEdge: .bottom) {
            kutu
                .frame(width: 228)
                .padding(12)
        }
    }
}
#endif
