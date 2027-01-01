#if os(macOS)
import AppKit
import InkpotCore
import SwiftUI

/// Metin sonunun temaya göre görünüşü; varsayılanı temanın kâğıdındadır. Tema yalnız farkını verir (`XOku.swift`).
struct MetninSonuBicimi {
    /// Metinle arasındaki ayraç.
    enum Ayrac {
        case cizgi(Color, CGFloat)
        /// Kesik çizgi (albümün dikişi).
        case dikis(Color)
        /// Ortada kısa çizgi (kitabın bölüm sonu).
        case kisa(Color)
        case yok
    }

    var ayrac: Ayrac = .cizgi(Tema.Renk.ayirici, 1)
    /// Ayraçtan sonraki pay, bölümlerin arası ve en alttaki pay.
    var ustPay: CGFloat = 30
    var aralik: CGFloat = 28
    var altPay: CGFloat = 0
    var enGenis: CGFloat = .infinity
    var kose: CGFloat = min(Tema.Kose.kart, 18)
    /// "Okudum" kutusunun ve "Sıradaki metin"in dolgusu.
    var kutu: Color = Tema.Renk.murekkep.opacity(0.045)
    var siradaki: Color = .clear
    var siradakiKenari: Color = Tema.Renk.murekkep.opacity(0.14)
    var siradakiKalinligi: CGFloat = 1
    /// Kutular yerine aralarında ince çizgi olan satırlar; verilirse dolgu ve kenar çizilmez.
    var satirCizgisi: Color? = nil
    /// Yazıların katı: kâğıdındaki yazı büyük olan temada bunlar da büyür.
    var yaziKati: CGFloat = 1
    var siradakiPunto: CGFloat = 19
    /// Başlıkların harf aralığı, puntonun katı.
    var baslikAraligi: CGFloat = 0
    var onay: Color = Tema.Renk.sayilabilir
    var alistirma = AlistirmaBicimi()
    /// `OkuMetniBicimi.satirSonu`: altta yarım başlık, soru ya da kutu görünmez. Alttaki solması 0 olan kaydırmada verilir.
    var satirSonu: CGFloat? = nil

    fileprivate func punto(_ p: CGFloat, _ agirlik: Font.Weight = .regular) -> Font {
        Tema.Yazi.arayuz((p * yaziKati * 2).rounded() / 2, agirlik)
    }
}

/// Metnin son sayfasından sonrası: alıştırma, "Okudum" (yolun lambası yanar, çiftler tekrara girer), metnin çiftleri, sıradaki
/// metin ve kaynak satırı. Kendi metninde yalnız bulunan eş ve zıtları tekrara katma önerisi vardır. Söyleyecek şeyi yoksa
/// boştur. Metnin altına, kaydırılan içeriğin içine konur: boyu görülen orandan düşer (`ZiyaretKaydi.son`).
struct MetninSonu: View {
    let o: OkuBaglami
    /// Metinle arasındaki boşluk; görülen orana o da katılmaz.
    let ust: CGFloat
    let bicim: MetninSonuBicimi

    init(_ o: OkuBaglami, ust: CGFloat = 34, bicim: MetninSonuBicimi = MetninSonuBicimi()) {
        self.o = o
        self.ust = ust
        self.bicim = bicim
    }

    var body: some View {
        let ziyaret = o.model.ziyaret
        VStack(spacing: 0) {
            if o.sonSayfa {
                Group {
                    if let ikizId = o.metin.ikizId {
                        if let kayit = o.kayit { HazirSonu(o: o, ikizId: ikizId, kayit: kayit, ust: ust, b: bicim) }
                    } else {
                        KendiSonu(o: o, ust: ust, b: bicim)
                    }
                }
                .id(o.metin.id)
            }
        }
        .sonuSatirPayi(bicim.satirSonu)
        .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { ziyaret.sonDegisti($0) }
    }
}

// MARK: - Kabuk

/// Ayraç ve bölüm: VoiceOver'da "Metnin sonu".
private struct Kabuk<Icerik: View>: View {
    let ust: CGFloat
    let b: MetninSonuBicimi
    @ViewBuilder let icerik: Icerik

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ayrac
            VStack(alignment: .leading, spacing: b.satirCizgisi == nil ? b.aralik : 0) { icerik }
                .padding(.top, b.ustPay)
        }
        .frame(maxWidth: b.enGenis, alignment: .leading)
        .padding(.top, ust)
        .padding(.bottom, b.altPay)
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .contain)
        .accessibilityLabel(Text(verbatim: "Metnin sonu"))
    }

    @ViewBuilder
    private var ayrac: some View {
        switch b.ayrac {
        case .cizgi(let renk, let en):
            Rectangle().fill(renk).frame(height: en).accessibilityHidden(true)
        case .dikis(let renk):
            YatayCizgi()
                .stroke(renk, style: StrokeStyle(lineWidth: 1.5, dash: [6, 6]))
                .frame(height: 1.5)
                .accessibilityHidden(true)
        case .kisa(let renk):
            Rectangle().fill(renk)
                .frame(width: 64, height: 1)
                .frame(maxWidth: .infinity)
                .accessibilityHidden(true)
        case .yok:
            EmptyView()
        }
    }
}

private struct YatayCizgi: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: rect.minX, y: rect.midY))
        p.addLine(to: CGPoint(x: rect.maxX, y: rect.midY))
        return p
    }
}

private extension View {
    /// Bölümün kutusu; satırlı biçimde kutu yerine üstünde çizgi olan satır. `cizgili`: satırın üstünde çizgi var.
    @ViewBuilder
    func sonuKutusu(_ b: MetninSonuBicimi, dolgu: Color = .clear, kenar: Color = .clear, kalinlik: CGFloat = 1, yan: CGFloat = 20,
                    dikey: CGFloat = 14, cizgili: Bool = true) -> some View {
        if let cizgi = b.satirCizgisi {
            padding(.vertical, 14)
                .overlay(alignment: .top) {
                    if cizgili { Rectangle().fill(cizgi).frame(height: 1).accessibilityHidden(true) }
                }
        } else {
            let sekil = RoundedRectangle(cornerRadius: b.kose, style: .continuous)
            padding(.horizontal, yan)
                .padding(.vertical, dikey)
                .background(dolgu, in: sekil)
                .overlay(sekil.strokeBorder(kenar, lineWidth: kalinlik).allowsHitTesting(false))
                .contentShape(sekil)
        }
    }
}

/// Yazımın hâli: düğme yazılırken döner, yazılamazsa not değişir.
private enum YazimHali { case durgun, yaziliyor, yazilamadi }

private let yazilamadiNotu = "Şu an kaydedilemedi; biraz sonra yeniden dene."

// MARK: - Hazır metin

private struct HazirSonu: View {
    let o: OkuBaglami
    let ikizId: String
    let kayit: HazirKayit
    let ust: CGFloat
    let b: MetninSonuBicimi
    @Environment(BolumOturumu.self) private var oturum
    @State private var siradaki: SiradakiMetin? = nil

    var body: some View {
        let sorular = Alistirma.sorular(kayit)
        Kabuk(ust: ust, b: b) {
            AlistirmaGorunumu(sorular: sorular, secimler: oturum.yanitlar[ikizId] ?? [:], bicim: b.alistirma) { no, yanit in
                oturum.yanitlar[ikizId, default: [:]][no] = yanit
            }
            .padding(.bottom, b.satirCizgisi == nil || sorular.isEmpty ? 0 : 26)
            OkudumKutusu(o: o, ikizId: ikizId, ciftVar: !kayit.g.isEmpty, b: b, cizgili: !sorular.isEmpty) {
                Alistirma.sonuc(sorular, yanitlar: oturum.yanitlar[ikizId] ?? [:])
            }
            if !kayit.g.isEmpty || !kayit.v.isEmpty { MetninCiftleri(kayit: kayit, b: b) }
            if let siradaki { SiradakiDugmesi(metin: siradaki, b: b) { ac(siradaki.id) } }
            KaynakSatiri(kayit: kayit, uyari: !o.yoldaMi && !kayit.g.isEmpty, b: b)
        }
        // Yolun listesi sonradan gelirse sıradaki metin yeniden sorulur.
        .task(id: o.durum.yolListesi.count) { siradaki = await o.durum.siradakiMetin(ikizId) }
    }

    private func ac(_ id: String) {
        let durum = o.durum
        Task { _ = try? await durum.hazirMetinAc(id) }
    }
}

/// "Okudum": alıştırma yanıtlanmadan da basılır. Okununca yerini sonucu söyleyen satır alır; yolda lambası yanar.
private struct OkudumKutusu: View {
    let o: OkuBaglami
    let ikizId: String
    let ciftVar: Bool
    let b: MetninSonuBicimi
    let cizgili: Bool
    let sonuc: () -> AlistirmaSonucu
    @State private var hal = YazimHali.durgun
    @Environment(\.accessibilityReduceMotion) private var hareketiAzalt

    private var okundu: Bool { o.durum.ciftAnligi.okunduMu(ikizId) }

    private var bekleyen: String {
        if hal == .yazilamadi { return yazilamadiNotu }
        if o.yoldaMi { return "Bitirdiğinde yolundaki lambası yansın." }
        return ciftVar ? "Bitirdiğinde eş ve zıtları yarın akşamki yürüyüşe katılsın." : "Bitirdiğinde okuduklarına eklensin."
    }

    private var bitti: (bas: String, son: String) {
        (o.yoldaMi ? "Lambası yandı." : "Bu metni okudun.",
         ciftVar ? " Eş ve zıtları yarın akşamki yürüyüşte karşına çıkar." : "")
    }

    var body: some View {
        HStack(spacing: 14) {
            if o.yoldaMi {
                YolLambasi(yanik: okundu, boy: 34)
                    .id(okundu)
                    .transition(hareketiAzalt ? .opacity : .scale(scale: 0.92).combined(with: .opacity))
            } else if okundu {
                CizgiSimge(.onayDaire, 22)
                    .foregroundStyle(b.onay)
                    .transition(.opacity)
            }
            yazi
                .font(b.punto(14.5))
                .foregroundStyle(Tema.Renk.ikincil)
                .lineSpacing(3)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
            if !okundu {
                Button(action: okudum) {
                    HStack(spacing: 7) {
                        if hal == .yaziliyor {
                            ProgressView().controlSize(.small)
                        } else {
                            Image(systemName: "checkmark").font(.system(size: 13, weight: .semibold))
                        }
                        Text(verbatim: "Okudum").fixedSize()
                    }
                }
                .buttonStyle(.tema(.dolu, yukseklik: 42))
                .disabled(hal == .yaziliyor)
                .transition(.opacity)
            }
        }
        .frame(minHeight: 40)
        .sonuKutusu(b, dolgu: b.kutu, yan: 16, dikey: 10, cizgili: cizgili)
        .sonuParcasi()
        .animation(Tema.Hareket.uygun(hareketiAzalt), value: okundu)
        .animation(Tema.Hareket.solma, value: hal)
        .onChange(of: okundu) { _, yeni in
            if yeni { AccessibilityNotification.Announcement(AttributedString(bitti.bas + bitti.son)).post() }
        }
        .onChange(of: hal) { _, yeni in
            if yeni == .yazilamadi { AccessibilityNotification.Announcement(AttributedString(yazilamadiNotu)).post() }
        }
    }

    private var yazi: Text {
        guard okundu else { return Text(verbatim: bekleyen) }
        let bas = Text(verbatim: bitti.bas).font(b.punto(14.5, .semibold)).foregroundStyle(Tema.Renk.murekkep)
        return Text("\(bas)\(Text(verbatim: bitti.son))")
    }

    private func okudum() {
        guard hal != .yaziliyor else { return }
        hal = .yaziliyor
        let durum = o.durum, sonuc = self.sonuc()
        Task {
            do {
                try await durum.metniOkudum(ikizId, sonuc: sonuc)
                hal = .durgun
            } catch {
                hal = .yazilamadi
            }
        }
    }
}

/// Metnin bütün eş, zıt ve notlu sözcükleri bir arada; kapalı başlar.
private struct MetninCiftleri: View {
    let kayit: HazirKayit
    let b: MetninSonuBicimi
    @State private var acik = false
    @Environment(\.accessibilityReduceMotion) private var hareketiAzalt

    var body: some View {
        let ciftli = !kayit.g.isEmpty
        VStack(alignment: .leading, spacing: 16) {
            Button { acik.toggle() } label: {
                HStack(spacing: 10) {
                    Text(verbatim: ciftli ? "Bu metnin çiftleri" : "Bu metnin kelimeleri")
                        .font(b.punto(15, .semibold))
                        .foregroundStyle(Tema.Renk.murekkep)
                    Text(verbatim: "\(ciftli ? kayit.g.count : kayit.v.count)")
                        .font(b.punto(12.5))
                    Spacer(minLength: 8)
                    Image(systemName: "chevron.down")
                        .font(.system(size: 12, weight: .semibold))
                        .rotationEffect(.degrees(acik ? 180 : 0))
                }
                .foregroundStyle(Tema.Renk.ikincil)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityValue(Text(verbatim: acik ? "açık" : "kapalı"))
            if acik {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 250), spacing: 24, alignment: .topLeading)],
                          alignment: .leading, spacing: 16) {
                    ForEach(Array(kayit.g.enumerated()), id: \.offset) { _, g in Grup(g: g, b: b).sonuParcasi() }
                    ForEach(Array(kayit.v.enumerated()), id: \.offset) { _, v in Not(v: v, b: b).sonuParcasi() }
                }
                .transition(.opacity)
            }
        }
        .sonuKutusu(b, kenar: Tema.Renk.murekkep.opacity(0.14))
        // Açık kutu sayfadan uzun olabilir: başlığı görününce belirir, içindekiler tek tek.
        .sonuParcasi(ilk: 48)
        .animation(Tema.Hareket.uygun(hareketiAzalt), value: acik)
    }

    private struct Grup: View {
        let g: MetinGrubu
        let b: MetninSonuBicimi

        var body: some View {
            VStack(alignment: .leading, spacing: 2) {
                yanlar(g.a.joined(separator: ", "), g.b.joined(separator: ", "))
                    .font(b.punto(16, .semibold))
                    .foregroundStyle(Tema.Renk.murekkep)
                    .environment(\.locale, ingilizceYerel)
                yanlar(g.ta, g.b.isEmpty ? "" : g.tb)
                    .font(b.punto(14))
                    .foregroundStyle(Tema.Renk.murekkep)
                if !g.xa.isEmpty || !g.xb.isEmpty {
                    Text("ayrıca \(yanlar(g.xa.joined(separator: ", "), g.xb.joined(separator: ", ")))")
                        .font(b.punto(12.5))
                        .foregroundStyle(Tema.Renk.ikincil)
                }
                if let n = g.n {
                    Text(verbatim: n)
                        .font(b.punto(12.5))
                        .foregroundStyle(Tema.Renk.ikincil)
                }
            }
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text(verbatim: okunan))
        }

        /// "sıcak ↔ soğuk"; bir yanı yoksa yalnız öbürü.
        private func yanlar(_ a: String, _ b: String) -> Text {
            guard !b.isEmpty else { return Text(verbatim: a) }
            let ok = Text(verbatim: a.isEmpty ? "↔ " : " ↔ ").foregroundStyle(Tema.Renk.ikincil)
            return Text("\(Text(verbatim: a))\(ok)\(Text(verbatim: b))")
        }

        private var okunan: String {
            func soz(_ a: String, _ b: String) -> String { b.isEmpty ? a : (a.isEmpty ? "zıddı \(b)" : "\(a), zıddı \(b)") }
            let ek = g.xa.isEmpty && g.xb.isEmpty ? nil : "ayrıca \(soz(g.xa.joined(separator: ", "), g.xb.joined(separator: ", ")))"
            return [soz(g.a.joined(separator: ", "), g.b.joined(separator: ", ")), soz(g.ta, g.b.isEmpty ? "" : g.tb), ek, g.n]
                .compactMap { $0 }.joined(separator: ". ")
        }
    }

    private struct Not: View {
        let v: SozNotu
        let b: MetninSonuBicimi

        var body: some View {
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: v.soz)
                    .font(b.punto(16, .semibold))
                    .environment(\.locale, ingilizceYerel)
                Text(verbatim: v.turkce).font(b.punto(14))
            }
            .foregroundStyle(Tema.Renk.murekkep)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityElement(children: .combine)
        }
    }
}

private struct SiradakiDugmesi: View {
    let metin: SiradakiMetin
    let b: MetninSonuBicimi
    let ac: () -> Void
    @State private var uzerinde = false
    @Environment(\.accessibilityReduceMotion) private var hareketiAzalt

    private var alt: String {
        [metin.au, metin.w > 0 ? "\(metin.w) sözcük" : ""].filter { !$0.isEmpty }.joined(separator: " · ")
    }

    var body: some View {
        Button(action: ac) {
            HStack(spacing: 16) {
                VStack(alignment: .leading, spacing: 3) {
                    Text(verbatim: "Sıradaki metin").font(b.punto(12.5))
                    Text(verbatim: metin.t)
                        .font(Tema.Yazi.baslik(b.siradakiPunto))
                        .tracking(b.baslikAraligi * b.siradakiPunto)
                        .foregroundStyle(Tema.Renk.murekkep)
                        .multilineTextAlignment(.leading)
                        .environment(\.locale, ingilizceYerel)
                    if !alt.isEmpty { Text(verbatim: alt).font(b.punto(12.5)) }
                }
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
                CizgiSimge(.sag, 20)
                    .offset(x: uzerinde && !hareketiAzalt ? 3 : 0)
            }
            .foregroundStyle(Tema.Renk.ikincil)
            .sonuKutusu(b, dolgu: b.siradaki, kenar: b.siradakiKenari, kalinlik: b.siradakiKalinligi)
            .background {
                // Satırlı biçimde üstüne gelme tonu satırın iki yanına taşar.
                let sekil = RoundedRectangle(cornerRadius: b.satirCizgisi == nil ? b.kose : 6, style: .continuous)
                sekil.fill(Tema.Renk.murekkep.opacity(uzerinde ? 0.045 : 0))
                    .padding(.horizontal, b.satirCizgisi == nil ? 0 : -12)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(SonuBasmaBicimi())
        .sonuParcasi()
        .onHover { uzerinde = $0 }
        .pointerStyle(.link)
        .animation(Tema.Hareket.uygun(hareketiAzalt), value: uzerinde)
        .accessibilityLabel(Text(verbatim: ["Sıradaki metin", metin.t, alt].filter { !$0.isEmpty }.joined(separator: ", ")))
    }
}

private struct SonuBasmaBicimi: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.opacity(configuration.isPressed ? 0.75 : 1)
    }
}

/// Metnin kaynağı ve atfı; adresi açılır, metin (atfıyla) kopyalanır.
private struct KaynakSatiri: View {
    let kayit: HazirKayit
    /// Yolun metinleri elle denetlendi; kitaplıktakilerin işaretleri otomatiktir.
    let uyari: Bool
    let b: MetninSonuBicimi
    @Environment(\.openURL) private var adresiAc
    /// Kopyalamanın sonucu: 2 sn görünür.
    @State private var kopya: Bool? = nil

    var body: some View {
        let kunye = kayit.kunye
        VStack(alignment: .leading, spacing: 5) {
            Text(verbatim: kunye.metin)
                .textSelection(.enabled)
                .sonuParcasi()
            HStack(spacing: 16) {
                if let adres = kunye.adres {
                    Button { adresiAc(adres) } label: { etiket("Kaynağı aç", CizgiSimge(.disari, 12)) }
                        .help(adres.absoluteString)
                }
                Button(action: kopyala) {
                    if kopya == true {
                        etiket("Kopyalandı", Image(systemName: "checkmark").font(.system(size: 10, weight: .bold)))
                    } else {
                        etiket(kopya == nil ? "Metni kopyala" : "Kopyalanamadı", CizgiSimge(.kopyala, 12))
                    }
                }
            }
            .buttonStyle(KaynakBaglantiBicimi(yazi: b.punto(12.5, .semibold)))
            .sonuParcasi()
            if uyari {
                Text(verbatim: "Kitaplık metinlerinde eş ve zıtlar otomatik işaretlenir; arada yanlış bir işaret görebilirsin.")
                    .sonuParcasi()
            }
        }
        .font(b.punto(12.5))
        .lineSpacing(3)
        .foregroundStyle(Tema.Renk.ikincil)
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: .infinity, alignment: .leading)
        .sonuKutusu(b, yan: 0, dikey: 0)
        .task(id: kopya) {
            guard kopya != nil else { return }
            try? await Task.sleep(for: .seconds(2))
            if !Task.isCancelled { kopya = nil }
        }
    }

    private func etiket(_ ad: String, _ simge: some View) -> some View {
        HStack(spacing: 4) {
            Text(verbatim: ad)
            simge.accessibilityHidden(true)
        }
    }

    private func kopyala() {
        let pano = NSPasteboard.general
        pano.clearContents()
        let tamam = pano.setString(kayit.panoMetni, forType: .string)
        kopya = tamam
        AccessibilityNotification.Announcement(AttributedString(tamam ? "Kopyalandı" : "Kopyalanamadı")).post()
    }
}

private struct KaynakBaglantiBicimi: ButtonStyle {
    let yazi: Font

    func makeBody(configuration: Configuration) -> some View {
        Govde(etiket: configuration.label, yazi: yazi, basili: configuration.isPressed)
    }

    private struct Govde<Etiket: View>: View {
        let etiket: Etiket
        let yazi: Font
        let basili: Bool
        @State private var uzerinde = false

        var body: some View {
            etiket
                .font(yazi)
                .underline(uzerinde)
                .foregroundStyle(Tema.Renk.sayilabilir)
                .opacity(basili ? 0.7 : 1)
                .padding(.vertical, 3)
                .contentShape(Rectangle())
                .onHover { uzerinde = $0 }
                .pointerStyle(.link)
        }
    }
}

// MARK: - Kendi metni

/// Kendi metnindeki eş ve zıtlar akşam yürüyüşüne katılabilir. Tekrarda olmayan çift yoksa boş.
private struct KendiSonu: View {
    let o: OkuBaglami
    let ust: CGFloat
    let b: MetninSonuBicimi
    @State private var ciftler: [MetinGrubu] = []
    /// Tekrara giren çift sayısı.
    @State private var eklenen = 0
    @State private var hal = YazimHali.durgun
    @Environment(\.accessibilityReduceMotion) private var hareketiAzalt

    private var eklendi: String { "\(eklenen) çift tekrarda, ilki yarın akşam." }

    var body: some View {
        let sayi = o.durum.ciftAnligi.tekrardaOlmayanlar(ciftler).count
        // Boşken de durur: çiftleri isteyen görev bu görünümündür.
        VStack(spacing: 0) {
            if sayi > 0 || eklenen > 0 {
                Kabuk(ust: ust, b: b) { kutu(sayi) }
                    .transition(.opacity)
            }
        }
        .frame(maxWidth: .infinity)
        .animation(Tema.Hareket.uygun(hareketiAzalt), value: eklenen)
        .animation(Tema.Hareket.solma, value: hal)
        .task(id: o.durum.isaretSozlugu != nil) { ciftler = await o.durum.kendiCiftleri(o.metin) }
        .onChange(of: eklenen) { _, yeni in
            if yeni > 0 { AccessibilityNotification.Announcement(AttributedString(eklendi)).post() }
        }
        .onChange(of: hal) { _, yeni in
            if yeni == .yazilamadi { AccessibilityNotification.Announcement(AttributedString(yazilamadiNotu)).post() }
        }
    }

    private func kutu(_ sayi: Int) -> some View {
        // Dar sütunda düğme yazının altına iner.
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 14) { parcalar(sayi) }
            VStack(alignment: .leading, spacing: 10) { parcalar(sayi) }
        }
        .frame(minHeight: 40)
        .sonuKutusu(b, dolgu: b.kutu, yan: 16, dikey: 10, cizgili: false)
        .sonuParcasi()
    }

    @ViewBuilder
    private func parcalar(_ sayi: Int) -> some View {
        HStack(spacing: 14) {
            if eklenen > 0 {
                CizgiSimge(.onayDaire, 22).foregroundStyle(b.onay)
            }
            Text(verbatim: eklenen > 0 ? eklendi
                 : (hal == .yazilamadi ? yazilamadiNotu : "Metindeki eş ve zıt anlamlılar akşam yürüyüşüne katılabilir."))
                .font(b.punto(14.5))
                .foregroundStyle(Tema.Renk.ikincil)
                .lineSpacing(3)
                .fixedSize(horizontal: false, vertical: true)
                .frame(minWidth: 180, idealWidth: 220, maxWidth: .infinity, alignment: .leading)
        }
        if eklenen == 0 {
            Button(action: kat) {
                HStack(spacing: 7) {
                    if hal == .yaziliyor { ProgressView().controlSize(.small) } else { CizgiSimge(.arti, 15) }
                    Text(verbatim: sayi == 1 ? "Bu metindeki çifti tekrara kat" : "Bu metindeki \(sayi) çifti tekrara kat").fixedSize()
                }
            }
            .buttonStyle(.tema(.cam(), yukseklik: 42))
            .disabled(hal == .yaziliyor)
        }
    }

    private func kat() {
        guard hal != .yaziliyor else { return }
        hal = .yaziliyor
        let durum = o.durum, ciftler = self.ciftler
        Task {
            do {
                eklenen = try await durum.ciftleriAksamaKat(ciftler)
                hal = .durgun
            } catch {
                hal = .yazilamadi
            }
        }
    }
}
#endif
