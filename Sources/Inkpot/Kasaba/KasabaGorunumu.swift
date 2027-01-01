#if os(macOS)
import AppKit
import InkpotCore
import SwiftUI

/// Kasaba (§5.5): akşam ışığında perspektifte uzaklaşan bir İngiliz sahil kasabası caddesi, ortasında
/// liman. Sol sırada sayılabilir isimler bitişik nizam tuğla evlerde ("a/an"), sağ sırada sayılamaz
/// isimler dükkân vitrinlerinde ("some"), iki türlüler kavşaklarda köşe binalarında; fiiller limanda
/// tekne (düzensizde mor yelken, phrasal verb'de direkte parçacık bayrağı); sıfat ve zarflar caddenin
/// sonunda, iskeledeki pazarda tezgâh. Gök, uzak şehir, deniz ve liman `KasabaSahnesi` olarak pencerenin
/// zemininde (`AnaGorunum`) bir kez çizilir; burada yalnız pazar iskelesi ve görünen öğeler
/// (`KasabaDuzeni.gorunenler`) kurulur ve çekirdeğin verdiği sırayla (uzaktan yakına) çizilir.
///
/// Yürüme (K9): görünmez yükseklikte bir `ScrollView` sistemin kaydırma ivmesini verir;
/// `contentOffset.y / 140` yürüyüştür. ↑ ileri, ↓ geri bir adım. Fare konumu çekirdeğin isabet
/// testiyle üstündeki öğeyi bulur (binalar tıklanmaz, yalnız adları görünür).
struct KasabaGorunumu: View {
    /// Kasabadaki kelimeler (`durum.kasaba`, en yeni önce).
    let kasaba: [KasabaKelimesi]
    /// Yürüyüş caddenin sonundan bu kadar adım önce durur (`GecePayi.yolSonu`).
    let yolSonu: Double

    @Environment(UygulamaDurumu.self) private var durum
    @Environment(BolumOturumu.self) private var oturum
    @Environment(\.accessibilityReduceMotion) private var hareketiAzalt
    /// Kabuğun sahnenin üstünde örttüğü şeritler: çipler ve alt kart arasında kalır.
    @Environment(\.gecePayi) private var pay
    @State private var duzen: KasabaDuzeni
    @State private var yuruyus: Double
    @State private var konum: ScrollPosition
    @State private var fare: CGPoint? = nil
    /// Yay ile yerleşmeyi bekleyen yeni evler (ilk görünüşte).
    @State private var bekleyenler: Set<KelimeAnahtari> = []
    /// Akşam yürüyüşünde yakılıp kasabaya dönünce amber parıltıyla yanan öğeler (0,8 sn).
    @State private var parlayanlar: Set<KelimeAnahtari> = []
    /// Ekran görüntüsü günlüğü için kurulumun başlangıcı.
    @State private var kurulum = ContinuousClock.now
    @FocusState private var odakta: Bool

    /// Son ziyaretin tarihi (`UserDefaults`): sonra eklenen evler kasaba açılınca yerleşir.
    static let sonZiyaretAnahtari = "kasabaSonZiyaret"

    /// `baslangic`: caddede yürünen yer (tema değişince kalınan yer; bölüme girince 0).
    init(kasaba: [KasabaKelimesi], baslangic: Double, yolSonu: Double = 0) {
        self.kasaba = kasaba
        self.yolSonu = yolSonu
        let b = Baslatma.simdiki
        let duzen = KasabaDuzeni(kelimeler: kasaba)
        // Ekran görüntüsü: `--yuruyus <adım>` cadde boyunca o kadar ilerlemiş açılır.
        let y = min(b.ekranModu ? b.kasabaYuruyus ?? 0 : baslangic, max(0, duzen.yuruyusSiniri - yolSonu))
        _duzen = State(initialValue: duzen)
        _yuruyus = State(initialValue: y)
        _konum = State(initialValue: ScrollPosition(idType: Int.self, y: CGFloat(y * KasabaDuzeni.adimYuksekligi)))
    }

    var body: some View {
        GeometryReader { g in
            let W = Double(g.size.width), H = Double(g.size.height)
            let ogeler = duzen.gorunenler(yuruyus: yuruyus, genislik: W, yukseklik: H)
            let ustteki = usttekiOge(W, H)
            ZStack(alignment: .topLeading) {
                PazarIskelesi(iskele: duzen.pazarIskelesi, yuruyus: yuruyus)
                ogeKatmani(ogeler, ustteki: ustteki)
                Fenerler(boyut: g.size)
                // Kasaba karanlığı (`kasabaKaranligi`, en çok %25): binaların da üstünde. Kenar çubuğunun
                // arkasındaki şeridi `KasabaSahnesi` örter.
                AksamRenkleri.ortu.opacity(durum.kasabaKaranlik)
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
                yurume(g.size)
                arayuz
            }
            .onAppear { ekranGunlugu(ogeler.count) }
        }
        .focusable()
        .focusEffectDisabled()
        .focused($odakta)
        .onKeyPress(.upArrow) { adim(1) }
        .onKeyPress(.downArrow) { adim(-1) }
        .onChange(of: kasaba) { duzen = KasabaDuzeni(kelimeler: kasaba) }
        .onAppear {
            odakta = true
            yeniEvleriYerlestir()
            yakilanlariParlat()
        }
        // Uygulama günlerce açık kalabilir: Kasaba her açılışta 04:00 sınırını denetler (I1).
        .task { await durum.gunuYenile() }
        .environment(\.colorScheme, .dark)
        .accessibilityElement(children: .contain)
        .accessibilityLabel(Text("Kasaba"))
    }

    // MARK: Öğeler

    private func ogeKatmani(_ ogeler: [KasabaOgesi], ustteki: KelimeAnahtari?) -> some View {
        ZStack(alignment: .topLeading) {
            // Dizi sırası çizim sırasıdır: çekirdek uzaktan yakına verir, sonraki öndedir.
            ForEach(ogeler) { o in
                let bekliyor = bekleyenler.contains(o.id)
                let hareketli = bekliyor && !hareketiAzalt
                KasabaOgesiGorunumu(oge: o, uzerinde: o.id == ustteki, etiketli: false)
                    .background {
                        // Yürüyüşte yakılan öğe: arkasında amber hale (0,8 sn'de söner).
                        if parlayanlar.contains(o.id) {
                            Ellipse()
                                .fill(AksamRenkleri.amberIsilti(0.75))
                                .padding(-(6 + 14 * CGFloat(o.k)))
                                .blur(radius: 8 + 16 * CGFloat(o.k))
                                .transition(.opacity)
                        }
                    }
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(Text(ogeErisimMetni(o)))
                    .modifier(OgeYeri(oge: o, bekliyor: bekliyor, hareketli: hareketli))
            }
            // Ad etiketleri bütün öğelerin üstünde, yine uzaktan yakına: yakın bina uzaktaki öğenin adını
            // örtmez, yakın etiket uzak etiketin önündedir (12b).
            ForEach(ogeler) { o in
                let bekliyor = bekleyenler.contains(o.id)
                KasabaOgesiEtiketi(oge: o, uzerinde: o.id == ustteki)
                    .accessibilityHidden(true)
                    .modifier(OgeYeri(oge: o, bekliyor: bekliyor, hareketli: bekliyor && !hareketiAzalt))
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .allowsHitTesting(false)
        .accessibilityElement(children: .contain)
        .accessibilityAdjustableAction { yon in
            switch yon {
            case .increment: _ = adim(1)
            case .decrement: _ = adim(-1)
            @unknown default: break
            }
        }
    }

    /// Öğenin (ve ayrı katmandaki etiketinin) yeri: yerleşme hareketi, saydamlık ve çerçevenin konumu.
    private struct OgeYeri: ViewModifier {
        let oge: KasabaOgesi
        let bekliyor: Bool
        let hareketli: Bool

        func body(content: Content) -> some View {
            content
                .scaleEffect(hareketli ? 0.6 : 1, anchor: .bottom)
                .offset(y: hareketli ? 18 : 0)
                .opacity(bekliyor ? 0 : oge.saydamlik)
                .position(x: oge.x + oge.genislik / 2, y: oge.y + oge.yukseklik / 2)
        }
    }

    /// Fare altındaki en öndeki öğe (çekirdeğin isabet testi). Ekran görüntüsünde `--kasaba-fare`.
    private func usttekiOge(_ W: Double, _ H: Double) -> KelimeAnahtari? {
        if durum.ekranModu, let lemma = Baslatma.simdiki.kasabaFare { return KelimeAnahtari(lemma: lemma, anlamNo: 1) }
        guard let fare else { return nil }
        return duzen.oge(x: Double(fare.x), y: Double(fare.y), yuruyus: yuruyus, genislik: W, yukseklik: H)?.id
    }

    // MARK: Yürüme

    /// Yürünebilecek en uzak yer.
    private var sinir: Double { max(0, duzen.yuruyusSiniri - yolSonu) }

    /// Görünmez içerik: pencere yüksekliği + yürünebilecek derinlik × 140.
    private func yurume(_ boyut: CGSize) -> some View {
        ScrollView(.vertical) {
            Color.clear
                .frame(maxWidth: .infinity)
                .frame(height: boyut.height + CGFloat(sinir * KasabaDuzeni.adimYuksekligi))
                .contentShape(Rectangle())
        }
        .scrollIndicators(.never)
        .scrollPosition($konum)
        .ignoresSafeArea()
        .onScrollGeometryChange(for: Double.self) { g in
            Double(g.contentOffset.y + g.contentInsets.top) / KasabaDuzeni.adimYuksekligi
        } action: { _, yeni in
            yuruyus = yeni
            if durum.bolum == .kasaba { oturum.kasabaYuruyus = max(0, yeni) }
        }
        .onContinuousHover { faz in
            switch faz {
            case .active(let nokta): fare = nokta
            case .ended: fare = nil
            }
        }
        .accessibilityHidden(true)
    }

    /// Bir derinlik adımı ileri (+1) ya da geri (−1); yürüyüş sınırında durur.
    private func adim(_ yon: Double) -> KeyPress.Result {
        let hedef = min(max(0, yuruyus.rounded() + yon), sinir)
        withAnimation(Tema.Hareket.uygun(hareketiAzalt)) {
            konum.scrollTo(y: CGFloat(hedef * KasabaDuzeni.adimYuksekligi))
        }
        return .handled
    }

    // MARK: Çipler ve alt kart

    private var arayuz: some View {
        VStack(spacing: 0) {
            if !kasaba.isEmpty {
                KasabaCipleri(cipler: kasabaCipleri(duzen.sayilar))
                    .padding(.top, 22 + pay.cip)
                    .padding(.horizontal, 22)
                    .transition(.opacity)
            }
            Spacer(minLength: 0)
            let ozet = durum.tekrarOzeti
            KasabaAltKartiGorunumu(
                kart: kasabaAltKarti(sonuk: durum.anlik.sonukler.count, evSayisi: kasaba.count, cift: durum.aksamCiftleri.count,
                                     tekrarda: ozet.tekrarda, yarin: ozet.yarin, cizilebilir: durum.ayarlarTamam),
                yuruyus: yuruyuseCik,
                okumayaGit: { withAnimation(Tema.Hareket.uygun(hareketiAzalt)) { durum.okuyaGit() } })
                .padding(.horizontal, 24)
                .padding(.bottom, 24)
        }
        .padding(.top, pay.ust)
        .padding(.bottom, pay.alt)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    /// "Akşam yürüyüşü": anlık görüntü önce tazelenir (gün sınırı geçtiyse bugünün lambaları), sonra
    /// yürüyüş yay ile açılır.
    private func yuruyuseCik() {
        let hareket = Tema.Hareket.uygun(hareketiAzalt)
        Task { @MainActor in
            guard let taze = await durum.yuruyusIcinTazele() else { return }
            withAnimation(hareket) { durum.yuruyusuBaslat(taze) }
        }
    }

    // MARK: Yeni evler ve ziyaret

    /// Son ziyaretten sonra eklenen evler (en çok 12) 0,06 sn arayla yay ile yerleşir; "Hareketi
    /// azalt"ta yalnız solar. Ekran görüntüsünde yerleşme yok (görüntü kararlı olsun).
    private func yeniEvleriYerlestir() {
        guard !durum.ekranModu, !oturum.kasabaYerlesti else { return }
        oturum.kasabaYerlesti = true
        let son = UserDefaults.standard.object(forKey: Self.sonZiyaretAnahtari) as? Date
        let yeniler = kasabaYeniEvleri(kasaba, sonZiyaret: son).map(\.anahtar)
        guard !yeniler.isEmpty else { return }
        bekleyenler = Set(yeniler)
        let hareket = Tema.Hareket.uygun(hareketiAzalt)
        Task { @MainActor in
            // Bekleyen hâl bir kez çizilsin; sonra sırayla yerleşir.
            try? await Task.sleep(for: .milliseconds(80))
            for (n, a) in yeniler.enumerated() {
                withAnimation(hareket.delay(0.06 * Double(n))) { _ = bekleyenler.remove(a) }
            }
        }
    }

    /// Akşam yürüyüşünden dönüş: o yürüyüşte yakılan öğeler amber parıltıyla belirir ve 0,8 sn'de
    /// söner (yalnız ışık; "Hareketi azalt"ta da aynı, hareket yok).
    private func yakilanlariParlat() {
        let yananlar = durum.yuruyusteYananlariAl()
        guard !yananlar.isEmpty else { return }
        parlayanlar = yananlar
        Task { @MainActor in
            // Parlak hâl bir kez çizilsin; sonra söner.
            try? await Task.sleep(for: .milliseconds(80))
            withAnimation(.easeOut(duration: 0.8)) { parlayanlar = [] }
        }
    }

    /// Bölümden çıkınca (`BolumSurucusu`) ziyaret tarihi yazılır (ekran ve örnek modunda yazılmaz: gerçek ayara dokunulmaz).
    static func ziyaretiYaz(_ durum: UygulamaDurumu) {
        guard !durum.ekranModu, !durum.ornekModu else { return }
        UserDefaults.standard.set(Date(), forKey: sonZiyaretAnahtari)
    }

    private func ekranGunlugu(_ ogeSayisi: Int) {
        guard durum.ekranModu else { return }
        let ms = CizimOlcumu.ms(ContinuousClock.now - kurulum)
        FileHandle.standardError.write(Data(("ekran: kasaba öğe \(ogeSayisi) kurulum \(ms) ms "
            + "(ev \(kasaba.count), yürüyüş \(yuruyus))\n").utf8))
    }
}

// MARK: - Pazar iskelesi

/// Caddenin sonunda limanı enine kesen ahşap iskele: pazar tezgâhları üstündedir. Derinlik aralığı
/// çekirdekten (`KasabaDuzeni.pazarIskelesi`); yürüdükçe yaklaşır. Güverte tahtaları kaçış noktasına koşar,
/// ön yüzünde kazıklar suya iner. Tezgâh yoksa çizilmez.
private struct PazarIskelesi: View {
    let iskele: ClosedRange<Double>?
    let yuruyus: Double

    var body: some View {
        if let iskele {
            Canvas { ctx, b in
                let L = KasabaDuzeni.liman(genislik: Double(b.width), yukseklik: Double(b.height))
                // Geride kalan iskele çizilmez; ön kenar pencerenin çok altındaysa ölçek sınırlanır (çizim
                // pencere dışında kalır, sayılar büyümez).
                guard iskele.upperBound - yuruyus > -0.7 else { return }
                let kOn = pow(0.72, max(-3, iskele.lowerBound - yuruyus))
                let kArka = max(KasabaLimani.agizOlcegi, pow(0.72, iskele.upperBound - yuruyus))
                guard kOn > kArka else { return }
                let orta = b.width / 2
                // Tezgâh sıralarından biraz geniş, su şeridinden dar olmayan güverte.
                let yari = max(L.yariGenislik * 1.12, 0.33 * Double(b.width))
                func p(_ yon: Double, _ k: Double) -> CGPoint {
                    CGPoint(x: orta + CGFloat(yon * yari * k), y: CGFloat(L.taban(k)))
                }
                var guverte = Path()
                guverte.addLines([p(-1, kArka), p(1, kArka), p(1, kOn), p(-1, kOn)])
                guverte.closeSubpath()
                ctx.fill(guverte, with: .linearGradient(
                    Gradient(colors: [AksamRenkleri.iskeleUst, AksamRenkleri.iskeleAlt]),
                    startPoint: p(0, kArka), endPoint: p(0, kOn)))
                // Boyuna tahtalar.
                var tahta = Path()
                for i in 1..<12 {
                    let t = -1 + 2 * Double(i) / 12
                    tahta.move(to: p(t, kArka)); tahta.addLine(to: p(t, kOn))
                }
                ctx.stroke(tahta, with: .color(Color.black.opacity(0.16)), lineWidth: max(0.5, CGFloat(kOn) * 1.2))
                // Ön yüz ve kazıklar.
                let sy = b.height / 900
                let onYuz = CGFloat(12 * kOn) * sy
                let sol = p(-1, kOn), sag = p(1, kOn)
                ctx.fill(Path(CGRect(x: sol.x, y: sol.y, width: sag.x - sol.x, height: onYuz)),
                         with: .color(AksamRenkleri.iskeleOnu))
                var kazik = Path()
                let w = max(1.5, CGFloat(5 * kOn) * sy)
                for i in 0...8 {
                    let x = sol.x + (sag.x - sol.x) * CGFloat(i) / 8
                    kazik.addRect(CGRect(x: x - w / 2, y: sol.y + onYuz, width: w, height: onYuz * 1.6))
                }
                ctx.fill(kazik, with: .color(AksamRenkleri.iskeleOnu.opacity(0.85)))
                // Güvertenin ön kenarındaki ışık.
                var kenar = Path()
                kenar.move(to: sol); kenar.addLine(to: sag)
                ctx.stroke(kenar, with: .color(AksamRenkleri.isikYolu.opacity(0.35)), lineWidth: max(0.8, CGFloat(kOn) * 2))
            }
            .allowsHitTesting(false)
            .accessibilityHidden(true)
        }
    }
}

// MARK: - Fenerler

/// Altı rıhtım feneri: her rıhtımda üç, su kenarının hemen gerisinde (`RihtimFenerleri`, liman
/// geometrisinden; tekneler ve binalar arasında kalır). "Hareketi azalt" kapalıyken ışıltı 4 sn'de bir
/// %6 nefes alır.
private struct Fenerler: View {
    let boyut: CGSize

    var body: some View {
        let sy = boyut.height / 900
        let yerler = RihtimFenerleri.yerler(KasabaDuzeni.liman(genislik: Double(max(1, boyut.width)),
                                                               yukseklik: Double(max(1, boyut.height))))
        ZStack(alignment: .topLeading) {
            ForEach(yerler.indices, id: \.self) { i in
                let f = yerler[i]
                let direk = 130 * f.s * sy
                let bas = (12 * f.s + 4) * sy
                let yukseklik = direk + 8 * sy
                Fener(direk: direk, bas: bas, kalinlik: max(1.5, 3.2 * f.s))
                    .frame(width: max(bas, 3), height: yukseklik)
                    .position(x: f.x, y: f.taban - yukseklik / 2)
            }
        }
        .frame(width: boyut.width, height: boyut.height, alignment: .topLeading)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

private struct Fener: View {
    let direk: CGFloat
    let bas: CGFloat
    let kalinlik: CGFloat
    @State private var nefes = false
    @Environment(\.accessibilityReduceMotion) private var hareketiAzalt

    var body: some View {
        ZStack {
            Rectangle()
                .fill(AksamRenkleri.fenerDiregi)
                .frame(width: kalinlik, height: direk)
                .frame(maxHeight: .infinity, alignment: .bottom)
            ZStack {
                // `0 0 22px 10px rgba(255,211,122,0.5)`
                Circle()
                    .fill(AksamRenkleri.amberIsilti(0.5))
                    .frame(width: bas + 20, height: bas + 20)
                    .blur(radius: 11)
                    .opacity(nefes ? 0.94 : 1)
                Circle()
                    .fill(AksamRenkleri.lambaIsigi)
                    .frame(width: bas, height: bas)
                // Fener başlığı: ışığın üstünde koyu küçük şapka.
                Capsule()
                    .fill(AksamRenkleri.fenerDiregi)
                    .frame(width: bas * 1.15, height: max(1.5, bas * 0.28))
                    .offset(y: -bas * 0.55)
            }
            .frame(maxHeight: .infinity, alignment: .top)
        }
        .onAppear {
            guard !hareketiAzalt else { return }
            withAnimation(.easeInOut(duration: 4).repeatForever(autoreverses: true)) { nefes = true }
        }
        .onChange(of: hareketiAzalt) { _, azalt in
            if azalt { withAnimation(Tema.Hareket.solma) { nefes = false } }
        }
    }
}

// MARK: - Üst çipler

/// 40 pt akşam camı kapsülleri: a/an sırası solda, some sırası sağda, liman (köşe başı ve pazar) ortada.
/// Sığmazsa iki sıra.
private struct KasabaCipleri: View {
    let cipler: [String]

    var body: some View {
        if cipler.count >= 3 {
            let orta = [cipler[1]] + cipler.dropFirst(3)
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 12) {
                    KasabaCipi(metin: cipler[0])
                    Spacer(minLength: 12)
                    ForEach(orta, id: \.self) { KasabaCipi(metin: $0) }
                    Spacer(minLength: 12)
                    KasabaCipi(metin: cipler[2])
                }
                VStack(spacing: 10) {
                    HStack(spacing: 12) {
                        KasabaCipi(metin: cipler[0])
                        Spacer(minLength: 12)
                        KasabaCipi(metin: cipler[2])
                    }
                    HStack(spacing: 12) {
                        ForEach(orta, id: \.self) { KasabaCipi(metin: $0) }
                    }
                }
            }
        } else {
            HStack(spacing: 12) { ForEach(cipler, id: \.self) { KasabaCipi(metin: $0) } }
        }
    }
}

/// Bir çip: baştaki "a/an"/"some" italik Fraunces 20 (a/an sayılabilir mavisi, some sayılamaz
/// kehribarı), kalanı 14 pt yarı kalın.
private struct KasabaCipi: View {
    let metin: String

    var body: some View {
        let parca = Self.ayir(metin)
        HStack(spacing: 8) {
            if let isaret = parca.isaret {
                Text(verbatim: isaret)
                    .font(Tema.Yazi.baslik(20, agirlik: 600, italik: true))
                    .foregroundStyle(isaret == "some" ? Tema.Renk.sayilamaz : Tema.Renk.sayilabilir)
                    .environment(\.locale, Locale(identifier: "en"))
            }
            Text(verbatim: parca.kalan)
                .font(Tema.Yazi.arayuz(14, .semibold))
                .foregroundStyle(AksamRenkleri.yazi)
        }
        .lineLimit(1)
        .fixedSize()
        .padding(.horizontal, 16)
        .frame(height: 40)
        .camYuzey(Capsule(), ton: AksamRenkleri.camTonu)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(metin))
    }

    /// Çip metninin başındaki işaret ("a/an sırası · 9 ev" → "a/an", "sırası · 9 ev").
    static func ayir(_ m: String) -> (isaret: String?, kalan: String) {
        for a in ["a/an", "some"] where m.hasPrefix(a + " ") { return (a, String(m.dropFirst(a.count + 1))) }
        return (nil, m)
    }
}

// MARK: - Alt cam kart

/// Tuvaldeki açık cam kart: en çok 560 pt, 28 pt köşe. Başlık Fraunces 20, açıklama 13 pt; sağda
/// mürekkep kapsül düğme ("Akşam yürüyüşü" ya da "Okumaya git"). Akşam sahnesinde açık görünümle
/// çizilir; "Saydamlığı azalt"ta opak kâğıt.
private struct KasabaAltKartiGorunumu: View {
    let kart: KasabaAltKarti
    let yuruyus: () -> Void
    let okumayaGit: () -> Void
    @Environment(\.accessibilityReduceMotion) private var hareketiAzalt

    var body: some View {
        HStack(spacing: 14) {
            VStack(alignment: .leading, spacing: 2) {
                Text(kart.baslik)
                    .font(Tema.Yazi.baslik(20, agirlik: 600))
                    .foregroundStyle(Tema.AcikKart.murekkep)
                    .contentTransition(.opacity)
                Text(kart.aciklama)
                    .font(Tema.Yazi.arayuz(13))
                    .foregroundStyle(Tema.AcikKart.ikincil)
                    .contentTransition(.opacity)
            }
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityElement(children: .combine)

            switch kart.dugme {
            case .yuruyus?:
                KasabaDugmesi(baslik: "Akşam yürüyüşü", simge: "lightbulb.fill", simgeRengi: AksamRenkleri.yanik,
                           eylem: yuruyus)
                    .transition(.opacity)
            case .okumayaGit?:
                KasabaDugmesi(baslik: "Okumaya git", simge: "book.pages", simgeRengi: AksamRenkleri.krem,
                           eylem: okumayaGit)
                    .transition(.opacity)
            case nil:
                EmptyView()
            }
        }
        .padding(.vertical, 14)
        .padding(.leading, 22)
        .padding(.trailing, kart.dugme == nil ? 22 : 14)
        .frame(maxWidth: 560)
        .camYuzey(RoundedRectangle(cornerRadius: 28, style: .continuous), ton: Color.white.opacity(0.55),
                  opak: Tema.AcikKart.kagit)
        .shadow(color: Color.black.opacity(0.35), radius: 30, y: 20)
        .animation(Tema.Hareket.uygun(hareketiAzalt), value: kart)
        .environment(\.colorScheme, .light)
    }
}

/// 48 pt mürekkep kapsül: fareyle üstünde hafif açılır, basılınca küçülür ("Hareketi azalt"ta yalnız ton).
private struct KasabaDugmesi: View {
    let baslik: String
    let simge: String
    let simgeRengi: Color
    let eylem: () -> Void

    var body: some View {
        Button(action: eylem) {
            HStack(spacing: 10) {
                Image(systemName: simge)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(simgeRengi)
                Text(baslik)
                    .font(Tema.Yazi.arayuz(15, .semibold))
                    .foregroundStyle(AksamRenkleri.krem)
                    .lineLimit(1)
                    .fixedSize()
            }
            .padding(.horizontal, 22)
            .frame(height: 48)
        }
        .buttonStyle(MurekkepKapsul())
    }
}

private struct MurekkepKapsul: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        Govde(etiket: configuration.label, basili: configuration.isPressed)
    }

    private struct Govde<Etiket: View>: View {
        let etiket: Etiket
        let basili: Bool
        @State private var uzerinde = false
        @Environment(\.accessibilityReduceMotion) private var hareketiAzalt

        var body: some View {
            etiket
                .background(AksamRenkleri.murekkep, in: Capsule())
                .overlay(Capsule().fill(Color.white.opacity(basili ? 0.1 : (uzerinde ? 0.06 : 0))))
                .contentShape(Capsule())
                .scaleEffect(basili && !hareketiAzalt ? 0.97 : 1)
                .onHover { uzerinde = $0 }
                .animation(Tema.Hareket.dokunus, value: uzerinde)
                .animation(Tema.Hareket.dokunus, value: basili)
        }
    }
}
#endif
