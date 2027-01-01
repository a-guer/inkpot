#if os(macOS)
import InkpotCore
import SwiftUI

// Sahne temasının Oku parçaları: resim dairesi, komşu cümleler, ilerleme çizgileri, alt sıra, "Bütün sayfa" paneli
// ve metnin sonundaki durak.

// MARK: - Resim dairesi

/// Cam halka ve içindeki resim: kartı açık kelimenin, yoksa cümlede öne çıkan kelimenin resmi. Cümlede resimli kelime
/// yoksa cümlenin sırası.
struct SahneIsigi: View {
    let o: OkuBaglami
    let parcalar: [OkumaParcasi]
    let konum: SahneKonumu
    /// İçteki dairenin çapı.
    let cap: CGFloat
    @Environment(\.colorScheme) private var renkDuzeni

    var body: some View {
        ZStack {
            Circle().fill(SahneRenk.resimZemini)
            icerik
                .id(kimlik)
                .transition(.opacity)
                .kartBulaniklastir()
        }
        .frame(width: cap, height: cap)
        .padding(10)
        .sahneCam(Circle())
        .animation(Tema.Hareket.solma, value: kimlik)
    }

    private var ozet: KelimeOzeti? { o.model.metinGizli ? nil : o.oneCikan(icinde: parcalar) }

    private var kimlik: String {
        if o.kartYanda { return "kart" }
        if let ozet, let resim = ozet.resim { return "\(ozet.lemma)|\(resim)" }
        return "sira-\(konum.sayfa)-\(konum.sira)"
    }

    @ViewBuilder
    private var icerik: some View {
        if o.kartYanda {
            OkuKarti(o) { k in SahneKartResmi(k: k, cap: cap) }
        } else if let ozet, let parca = ozet.parca, let resim = ozet.resim {
            Button { o.kartAc(parca) } label: {
                SVGResmi(resim, boyut: cap, cerceve: false, yerTutucu: false, solarak: true,
                         kagit: SahneRenk.kagit(renkDuzeni))
                    .contentShape(Circle())
            }
            .buttonStyle(SahneBasma())
            .help("Kartını aç")
            .accessibilityLabel(Text("\(ozet.lemma) resmi"))
            .accessibilityHint(Text("Kelimenin kartını açar"))
        } else {
            SahneSirasi(konum: konum, cap: cap)
        }
    }
}

/// Kartı açık kelimenin dairedeki resmi; resmi çizilmeyen kelimede (işlev sözcüğü, özel ad) kelimenin kendisi.
private struct SahneKartResmi: View {
    let k: KartBaglami
    let cap: CGFloat
    @Environment(\.colorScheme) private var renkDuzeni

    private var resimsiz: Bool {
        if case .resimsiz = k.resim { return true }
        return false
    }

    /// Küçük dairede notun yazısı ve düğmesi sığmaz: eylemi olan notta dairenin tamamı düğmedir.
    private var kucukEylem: KartNotu? {
        guard cap < 130, case .not(let not) = k.resim, not.eylem != nil else { return nil }
        return not
    }

    var body: some View {
        if resimsiz {
            Text(k.lemma)
                .sahneYazisi(sigan(k.lemma, enCok: cap * 0.18, genislik: cap * 0.8), 700, sikilik: -0.03)
                .foregroundStyle(Tema.Renk.murekkep)
                .lineLimit(1)
                .frame(width: cap * 0.86, height: cap)
                .environment(\.locale, ingilizceYerel)
                .accessibilityHidden(true)
        } else if let not = kucukEylem, let eylem = not.eylem {
            Group {
                switch eylem {
                case .ayarlariAc: SettingsLink { eylemEtiketi(eylem, "gearshape") }
                case .yenidenDene: Button(action: k.yenidenCiz) { eylemEtiketi(eylem, "arrow.clockwise") }
                }
            }
            .buttonStyle(SahneBasma())
            .help(not.metin)
            .accessibilityHint(Text(not.metin))
        } else {
            KartResmiGorunumu(k: k, boyut: cap,
                              bicim: KartResimBicimi(halka: 0, kagit: SahneRenk.kagit(renkDuzeni), golge: false))
        }
    }

    private func eylemEtiketi(_ eylem: KartEylemi, _ simge: String) -> some View {
        VStack(spacing: 6) {
            Image(systemName: simge)
                .font(.system(size: 20, weight: .medium))
                .accessibilityHidden(true)
            Text(eylem.metin)
                .font(Tema.yazi(.onest, 12.5, [.wght: 600]))
                .multilineTextAlignment(.center)
                .lineLimit(2)
                .minimumScaleFactor(0.8)
        }
        .foregroundStyle(Tema.Renk.murekkep)
        .padding(.horizontal, 12)
        .frame(width: cap, height: cap)
        .background(SahneRenk.kagit(renkDuzeni) ?? Tema.Renk.kagit, in: Circle())
        .contentShape(Circle())
    }
}

/// Resimsiz cümlede dairenin içi: cümlenin sırası.
private struct SahneSirasi: View {
    let konum: SahneKonumu
    let cap: CGFloat

    var body: some View {
        VStack(spacing: 0) {
            if konum.cumle == nil {
                CizgiSimge(.oku, (cap * 0.26).rounded())
                    .foregroundStyle(Tema.Renk.soluk)
            } else {
                Text(verbatim: "\(konum.sira + 1)")
                    .sahneYazisi((cap * 0.36).rounded(), 700, sikilik: -0.04)
                    .foregroundStyle(Tema.Renk.murekkep.opacity(0.55))
                Text("\(konum.cumleler.count) cümleden")
                    .sahneYazisi(max((cap * 0.05).rounded(), 12), 500)
                    .foregroundStyle(Tema.Renk.ikincil)
            }
        }
        .monospacedDigit()
        .frame(width: cap, height: cap)
        .accessibilityHidden(true)
    }
}

/// Dairenin sağındaki iki küçük düğme: kartı kapat ve ayrıntılar.
struct SahneKartAraclari: View {
    let o: OkuBaglami
    let ayrinti: Binding<Bool>
    @Environment(\.accessibilityReduceMotion) private var hareketiAzalt

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Button(action: o.kartKapat) {
                CizgiSimge(.kapat, 16)
            }
            .buttonStyle(SahneDugmesi(tur: .cam, yukseklik: 38, daire: true))
            .help("Kartı kapat (Esc)")
            .accessibilityLabel(Text("Kartı kapat"))
            Button { ayrintiyiCevir() } label: {
                Text("Ayrıntılar")
            }
            .buttonStyle(SahneDugmesi(tur: ayrinti.wrappedValue ? .koyu : .cam, yukseklik: 38, yatayPay: 14, yazi: 13))
            .fixedSize()
            .help(ayrinti.wrappedValue ? "Ayrıntıları kapat" : "Kelimenin bütün kartını göster")
            .accessibilityValue(Text(ayrinti.wrappedValue ? "açık" : "kapalı"))
        }
    }

    private func ayrintiyiCevir() {
        withAnimation(Tema.Hareket.uygun(hareketiAzalt)) { ayrinti.wrappedValue.toggle() }
    }
}

// MARK: - Komşu cümleler

/// Önceki ya da sonraki cümle: tek satır, soluk; tıklanınca sahneye gelir.
struct SahneKomsuCumle: View {
    let metin: String
    let ileri: Bool
    let git: () -> Void

    var body: some View {
        Button(action: git) {
            Text(verbatim: metin)
                .truncationMode(.tail)
                .environment(\.locale, ingilizceYerel)
        }
        .buttonStyle(SahneKomsuBicimi())
        .help(ileri ? "Sonraki cümle (sağ ok)" : "Önceki cümle (sol ok)")
        .accessibilityLabel(Text(ileri ? "Sonraki cümle: \(metin)" : "Önceki cümle: \(metin)"))
    }
}

struct SahneKomsuBicimi: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        SahneKomsuGovdesi(etiket: configuration.label, basili: configuration.isPressed)
    }
}

private struct SahneKomsuGovdesi<Etiket: View>: View {
    let etiket: Etiket
    let basili: Bool
    @State private var uzerinde = false

    var body: some View {
        etiket
            .font(Tema.yazi(.onest, 20, [.wght: 400]))
            .foregroundStyle(uzerinde ? Tema.Renk.zeminYazi : Tema.Renk.zeminIkincil)
            .lineLimit(1)
            .opacity(basili ? 0.6 : 1)
            .contentShape(Rectangle())
            .onHover { uzerinde = $0 }
            .animation(Tema.Hareket.dokunus, value: uzerinde)
            .kartBulaniklastir()
    }
}

// MARK: - İlerleme çizgileri

/// Sol kenardaki çizgiler: her biri bir cümle (çok cümlede bir öbek). Tıklanınca en yakın çizginin cümlesi gelir.
struct SahneCizgiSutunu: View {
    let konum: SahneKonumu
    /// Bütün cümleler geride: metnin sonundaki durak açık.
    let bitti: Bool
    let yukseklik: CGFloat
    let git: (Int) -> Void
    @Environment(\.accessibilityReduceMotion) private var hareketiAzalt

    var body: some View {
        let cizgiler = sahneCizgileri(cumleSayisi: konum.cumleler.count, simdiki: konum.sira, yukseklik: yukseklik)
        ZStack(alignment: .topLeading) {
            Color.clear
            ForEach(cizgiler) { c in
                RoundedRectangle(cornerRadius: 3, style: .continuous)
                    .fill(Tema.Renk.zeminYazi.opacity(bitti && c.durum == .simdi ? 0.35 : c.saydamlik))
                    .sahneYeri(c.cerceve)
            }
        }
        .frame(width: 26, height: yukseklik, alignment: .topLeading)
        .contentShape(Rectangle())
        .onTapGesture { (nokta: CGPoint) in sec(nokta, cizgiler) }
        .animation(Tema.Hareket.uygun(hareketiAzalt), value: konum.sira)
        .animation(Tema.Hareket.uygun(hareketiAzalt), value: bitti)
        .kartBulaniklastir()
        .help(konum.cumleler.isEmpty ? "" : "Cümle \(konum.sira + 1) / \(konum.cumleler.count)")
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("Sayfadaki yer"))
        .accessibilityValue(Text("Cümle \(konum.sira + 1) / \(max(konum.cumleler.count, 1))"))
        .accessibilityAdjustableAction { yon in
            switch yon {
            case .increment: git(konum.sira + 1)
            case .decrement: git(konum.sira - 1)
            @unknown default: break
            }
        }
    }

    private func sec(_ nokta: CGPoint, _ cizgiler: [SahneCizgisi]) {
        let yakin = cizgiler.min { abs($0.cerceve.midY - nokta.y) < abs($1.cerceve.midY - nokta.y) }
        guard let yakin, abs(yakin.cerceve.midY - nokta.y) < 14 else { return }
        git(yakin.cumleler.lowerBound)
    }
}

// MARK: - Alt sıra

/// Sol altta metnin adı, yüzde ve yer; ortada ← Dinle →; sağ altta Kolaylaştır, Bütün sayfa, eş ve zıt izleri ve
/// yazı boyutu.
struct SahneAltSira: View {
    let o: OkuBaglami
    let s: SahneOkuOlcusu
    let konum: SahneKonumu
    let butunSayfa: Bool
    /// Metnin sonundaki durak açık; `sonuVar`: son cümleden ona gidilir.
    let sonda: Bool
    let sonuVar: Bool
    let git: (Int) -> Void
    let panel: () -> Void

    var body: some View {
        // Panel açıkken şerit onun altında kalır.
        let durumY = max(s.d.solEtiket.minY - 34, butunSayfa || sonda ? s.sayfaPaneli.maxY + 6 : 0)
        return ZStack(alignment: .topLeading) {
            durumSatiri
                .sahneYeri(CGRect(x: s.d.solEtiket.minX, y: durumY, width: s.d.durumEni(duruyor: o.dinleme == .durgun), height: 28), .leading)
            SahneYerEtiketi(o: o, en: s.d.solEtiket.width)
                .sahneYeri(s.d.solEtiket, .leading)
            SahneDenetimleri(o: o, geriVar: geriVar, ileriVar: ileriVar, butunSayfa: butunSayfa,
                             sonda: sonda, git: git)
                .sahneYeri(s.d.denetimler)
            SahneSagDugmeler(o: o, kisa: s.kisa, butunSayfa: butunSayfa, panel: panel)
                .sahneYeri(s.sagDugmeler, .trailing)
        }
    }

    private var geriVar: Bool { butunSayfa ? !o.ilkSayfa : konum.geriVar || sonda }
    private var ileriVar: Bool { butunSayfa ? !o.sonSayfa : !sonda && (konum.ileriVar || sonuVar) }

    /// Çözüm ve kolaylaştırma şeridi, kolay metin çipi; söylenecek bir şey yokken boş.
    private var durumSatiri: some View {
        HStack(spacing: 8) {
            // Boş çip de aralık bırakır: şerit altındaki adla hizalı kalsın.
            if o.kolayGosteriliyor { OkuKolayCipi(o: o) }
            OkuSeridi(o: o)
        }
        .kartBulaniklastir()
    }
}

/// "A Rainy Monday · %93 anlıyorsun" (taslaktaki satır ve yeri); altında küçük "Sayfa 1 / 2", e-kitapta bölüm ve
/// seviye bilinmiyorken oranın nasıl görüneceği. Söyleyecek şeyi yoksa alt satır yoktur; cümlenin yeri soldaki çizgilerdedir.
private struct SahneYerEtiketi: View {
    let o: OkuBaglami
    /// Etikete ayrılan yer.
    let en: CGFloat
    @Environment(\.accessibilityReduceMotion) private var hareketiAzalt

    var body: some View {
        HStack(spacing: 5) {
            Text(verbatim: o.baslik)
                .truncationMode(.tail)
                .environment(\.locale, ingilizceYerel)
                .help(o.baslik)
                .accessibilityAddTraits(.isHeader)
            if let y = o.yuzde { yuzde(y) }
        }
        .font(Tema.yazi(.onest, 15, [.wght: 500]))
        .foregroundStyle(Tema.Renk.zeminYazi)
        .frame(height: 20)
        .overlay(alignment: .topLeading) {
            if o.toplam > 1 || o.eskiNotuVar || o.seviyeBilinmiyor {
                altSatir
                    .frame(width: en, height: 20, alignment: .leading)
                    .offset(y: 21)
            }
        }
        .lineLimit(1)
        .kartBulaniklastir()
        .animation(Tema.Hareket.uygun(hareketiAzalt), value: o.yuzde)
    }

    private var altSatir: some View {
        HStack(spacing: 8) {
            if o.toplam > 1 {
                Text(verbatim: "Sayfa \(o.sayfa + 1) / \(o.toplam)")
                    .font(Tema.yazi(.onest, 13, [.wght: 500]))
                    .monospacedDigit()
                    .foregroundStyle(Tema.Renk.zeminIkincil)
                    .fixedSize()
            }
            OkuBolumDugmesi(o: o, kisa: true)
            if o.seviyeBilinmiyor {
                OkuSeviyeNotu(o: o, boyut: 13.5, renk: Tema.Renk.zeminIkincil, vurgu: Tema.Renk.zeminYazi, satirda: true)
            }
        }
    }

    private func yuzde(_ y: Int) -> some View {
        let sayi = Text(verbatim: "%\(y)").font(Tema.yazi(.onest, 15, [.wght: 700]))
        return Text("· \(sayi) anlıyorsun")
            .monospacedDigit()
            .fixedSize()
            .contentTransition(.numericText(value: Double(y)))
            .help(yuzdeIpucu)
            .accessibilityLabel(Text(verbatim: "%\(y) anlıyorsun" + yuzdeEki))
            .transition(.opacity)
    }

    /// E-kitapta "çözülen bölümlere göre": sığmadığı için ipucunda ve VoiceOver'da.
    private var yuzdeEki: String { o.yuzdeNotu.map { ", " + $0 } ?? "" }
    private var yuzdeIpucu: String { "Bu metnin sözcüklerinin ne kadarını bildiğin" + yuzdeEki }
}

/// Alt ortadaki cam kapsül.
private struct SahneDenetimleri: View {
    let o: OkuBaglami
    let geriVar: Bool
    let ileriVar: Bool
    let butunSayfa: Bool
    let sonda: Bool
    let git: (Int) -> Void

    var body: some View {
        HStack(spacing: 6) {
            ok(.sol, butunSayfa ? "Önceki sayfa" : (sonda ? "Son cümle" : "Önceki cümle"), "sol ok", -1)
                .disabled(!geriVar)
            SahneDinleDugmesi(o: o)
                .buttonStyle(SahneDugmesi(tur: .koyu, yukseklik: 52))
            ok(.sag, butunSayfa ? "Sonraki sayfa" : "Sonraki cümle", "sağ ok", 1)
                .disabled(!ileriVar)
        }
        .padding(6)
        .fixedSize()
        .sahneCam(Capsule(style: .circular))
    }

    private func ok(_ simge: CizgiSimgesi, _ ad: String, _ tus: String, _ fark: Int) -> some View {
        Button { git(fark) } label: {
            CizgiSimge(simge, 21)
        }
        .buttonStyle(SahneDugmesi(tur: .duz, yukseklik: 52, daire: true))
        .help("\(ad) (\(tus))")
        .accessibilityLabel(Text(ad))
    }
}

/// Sağ alttaki cam düğmeler; dar yerde yalnız simge.
private struct SahneSagDugmeler: View {
    let o: OkuBaglami
    let kisa: Bool
    let butunSayfa: Bool
    let panel: () -> Void

    var body: some View {
        HStack(spacing: 10) {
            kolay
            Button(action: panel) {
                etiket(butunSayfa ? "Cümle cümle" : "Bütün sayfa", .oku)
            }
            .buttonStyle(SahneDugmesi(tur: butunSayfa ? .koyu : .cam, daire: kisa))
            .help(butunSayfa ? "Cümle cümle okumaya dön" : "Sayfanın tamamını göster")
            .accessibilityLabel(Text(butunSayfa ? "Cümle cümle" : "Bütün sayfa"))
            OkuCiftDugmesi(o: o, simge: 19)
                .buttonStyle(SahneDugmesi(tur: .cam, daire: true))
            OkuBoyutDugmesi(o: o, simge: 16)
                .buttonStyle(SahneDugmesi(tur: .cam, daire: true))
        }
        .fixedSize()
    }

    @ViewBuilder
    private var kolay: some View {
        if o.kolayModu {
            SurumSecimi(kolay: true, asilYuzde: nil, kolayYuzde: nil, hazirlaniyor: o.kolayHazirlaniyor,
                        bicim: .arac, sec: o.kolayDegistir)
                .kartBulaniklastir(3, saydamlik: 0.6)
                .frame(height: 48)
                .sahneCam(Capsule(style: .circular))
        } else {
            Button { o.kolayDegistir(true) } label: {
                etiket("Kolaylaştır", .kolay)
            }
            .buttonStyle(SahneDugmesi(tur: .cam, daire: kisa))
            .help("Sayfayı bildiğin kelimelerle yeniden yaz · ⌘K")
            .accessibilityLabel(Text("Kolaylaştır"))
        }
    }

    private func etiket(_ ad: String, _ simge: CizgiSimgesi) -> some View {
        HStack(spacing: 10) {
            CizgiSimge(simge)
            if !kisa { Text(ad) }
        }
    }
}

// MARK: - Bütün sayfa

/// Sayfanın tamamı, kaydırılan cam panelde; sözcükler resimleriyle. Altında sayfa ve sayfa düğmeleri, metnin son
/// sayfasında alıştırma ve "Okudum".
struct SahneSayfaPaneli: View {
    let o: OkuBaglami
    /// Sayfanın görünen kısmı değişti: başı ve sonu, metnin oranı (0…1).
    let gorundu: (Double, Double) -> Void

    private struct Gorunen: Equatable {
        let bas: Double
        let son: Double
    }

    var body: some View {
        let sekil = RoundedRectangle(cornerRadius: Tema.Kose.yuzey, style: .continuous)
        let ziyaret = o.model.ziyaret
        // Panel sahnedeki cümleden açılır: üstte kalan, gösterilmeyen sözcükler görülmüş sayılmaz.
        OkuKaydirma(o, sozcukSozcuk: true) {
            VStack(spacing: 0) {
                OkuMetni(o, bicim: OkuMetniBicimi(enGenis: 700, agirlik: 450, butunKonumlar: true))
                    .frame(maxWidth: .infinity)
                MetninSonu(o, ust: 28)
                    .frame(maxWidth: 700)
                ayak
                    .padding(.top, 28)
            }
            .padding(.top, 44)
            .padding(.horizontal, 48)
            .padding(.bottom, 32)
            .background { Color.clear.okuBosTiklama(o) }
        }
        .onScrollGeometryChange(for: Gorunen?.self) { g in
            // Metnin altındaki alıştırma ve "Okudum" sayfanın boyundan sayılmaz.
            let boy = g.contentSize.height - ziyaret.son
            guard boy > 0, g.containerSize.height > 0 else { return nil }
            let bas = Double((g.contentOffset.y + g.contentInsets.top) / boy)
            let kap = Double(g.containerSize.height / boy)
            func yuvarla(_ x: Double) -> Double { (min(1, max(0, x)) * 200).rounded() / 200 }
            return Gorunen(bas: yuvarla(bas), son: yuvarla(bas + kap))
        } action: { _, yeni in
            if let yeni { gorundu(yeni.bas, yeni.son) }
        }
        .clipShape(sekil)
        .sahneCam(sekil, .panel)
        .accessibilityElement(children: .contain)
        .accessibilityLabel(Text("Sayfa \(o.sayfa + 1) / \(o.toplam)"))
    }

    private var ayak: some View {
        HStack(spacing: 10) {
            Text("Sayfa \(o.sayfa + 1) / \(o.toplam)")
                .font(Tema.yazi(.onest, 13, [.wght: 500]))
                .monospacedDigit()
                .foregroundStyle(Tema.Renk.ikincil)
                .lineLimit(1)
                .frame(maxWidth: .infinity, alignment: .leading)
            OkuOncekiDugmesi(o: o)
                .buttonStyle(SahneDugmesi(tur: .duz, yukseklik: 44))
            OkuSonrakiDugmesi(o: o)
                .buttonStyle(SahneDugmesi(tur: .koyu, yukseklik: 44))
        }
        .frame(maxWidth: 700)
    }
}

// MARK: - Metnin sonu

/// Son cümleden sonraki durak: metnin adı, alıştırma, "Okudum" ve sıradaki metin "Bütün sayfa"nın cam panelinde.
struct SahneSonu: View {
    let o: OkuBaglami
    /// Son cümleye döner.
    let geri: () -> Void
    /// Panelin altında görünmeyen kısım var: alt kenar solar.
    @State private var asagidaVar = false

    /// Panelin kendisi metnin sonudur: ayıran çizgi gereksiz.
    private static var bicim: MetninSonuBicimi {
        var b = MetninSonuBicimi()
        b.ayrac = .yok
        b.ustPay = 0
        return b
    }

    var body: some View {
        let sekil = RoundedRectangle(cornerRadius: Tema.Kose.yuzey, style: .continuous)
        ScrollView(.vertical) {
            VStack(alignment: .leading, spacing: 28) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(verbatim: "Metnin sonuna geldin")
                        .font(Tema.yazi(.onest, 14, [.wght: 600]))
                        .foregroundStyle(Tema.Renk.sayilabilir)
                    Text(verbatim: o.baslik)
                        .sahneYazisi(30, 700, sikilik: -0.03)
                        .foregroundStyle(Tema.Renk.murekkep)
                        .fixedSize(horizontal: false, vertical: true)
                        .environment(\.locale, ingilizceYerel)
                        .accessibilityAddTraits(.isHeader)
                }
                MetninSonu(o, ust: 0, bicim: Self.bicim)
                HStack(spacing: 10) {
                    Spacer(minLength: 0)
                    Button(action: geri) {
                        HStack(spacing: 7) {
                            Image(systemName: "chevron.left")
                            Text(verbatim: "Son cümle")
                        }
                    }
                    .buttonStyle(SahneDugmesi(tur: .duz, yukseklik: 44))
                    .help("Son cümleye dön (sol ok)")
                    .accessibilityLabel(Text(verbatim: "Son cümle"))
                    OkuSonrakiDugmesi(o: o)
                        .buttonStyle(SahneDugmesi(tur: .koyu, yukseklik: 44))
                }
            }
            .frame(maxWidth: 672, alignment: .leading)
            .padding(.top, 36)
            .padding(.horizontal, 44)
            .padding(.bottom, 28)
            .frame(maxWidth: .infinity)
            .background { Color.clear.okuBosTiklama(o) }
            .kartBulaniklastir()
        }
        .scrollIndicators(.never)
        .scrollBounceBehavior(.basedOnSize)
        .onScrollGeometryChange(for: Bool.self) { $0.visibleRect.maxY < $0.contentSize.height - 2 } action: { _, yeni in
            withAnimation(Tema.Hareket.solma) { asagidaVar = yeni }
        }
        .mask {
            VStack(spacing: 0) {
                Rectangle()
                LinearGradient(colors: [.black, .black.opacity(0)], startPoint: .top, endPoint: .bottom)
                    .frame(height: asagidaVar ? 48 : 0)
            }
        }
        .frame(maxWidth: 760)
        .clipShape(sekil)
        .sahneCam(sekil, .panel)
        .accessibilityElement(children: .contain)
        .accessibilityLabel(Text(verbatim: "Metnin sonu"))
    }
}
#endif
