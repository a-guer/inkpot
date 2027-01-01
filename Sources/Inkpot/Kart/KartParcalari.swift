#if os(macOS)
import AppKit
import InkpotCore
import SwiftUI

// Kelime kartının hazır parçaları: her temanın kartı (`XKart`) bunları `KartBaglami` ile çağırıp istediği yere koyar.
// Davranış (ses, yeniden çizim, notlar, VoiceOver) parçanın içindedir; görünüş `biçim` parametresinden ve temadan gelir.

/// İngilizce içeriğin dil etiketi (yazım, tireleme, VoiceOver dili).
let ingilizceYerel = Locale(identifier: "en")

// MARK: - Resim alanı

/// Kart resminin çerçevesi. `kagit` nil: çizimlerin krem kâğıdı; `.clear`: kâğıtsız (resim kartın zemininde durur).
struct KartResimBicimi {
    var sekil: ResimSekli = .daire
    /// Renk halkasının (`halkaRengi`) kalınlığı; 0: halkasız.
    var halka: CGFloat = 6
    /// Halka ile resim arasındaki boşluk (kâğıt renginde).
    var bosluk: CGFloat = 0
    var kagit: Color? = nil
    var golge = true
    /// Verilirse halka bu renkte (ör. renkli afişte beyaz); yoksa kelimenin renk dilinde.
    var halkaRengi: Color? = nil
}

/// Kartın resmi (`boyut` × `boyut`) ve çevresindeki renk halkası; dış ölçü `boyut + 2 × (halka + bosluk)`. Resim, kalem
/// (çiziliyor), sakin not ve eylemi (çizilemedi, yarın, bağlantı), iskelet ya da sessiz boş kâğıt: hepsi aynı yerde ve
/// aynı boyutta; hâl değişince hiçbir şey kaymaz.
struct KartResmiGorunumu: View {
    let k: KartBaglami
    let boyut: CGFloat
    var bicim = KartResimBicimi()
    @Environment(\.accessibilityReduceMotion) private var hareketiAzalt
    @Environment(\.colorScheme) private var renkDuzeni

    /// İçerik yokken (yükleniyor ya da hata) halka renk yerine soluk.
    private var yumusakHalka: Bool { k.kart == nil }
    private var iskelet: Bool { k.yukleniyor }

    private var dolgu: AnyShapeStyle {
        if yumusakHalka { return AnyShapeStyle(Tema.Renk.murekkep.opacity(0.08)) }
        return bicim.halkaRengi.map { AnyShapeStyle($0) } ?? Tema.Renk.halkaDolgusu(k.halka)
    }
    private var golge: Color { yumusakHalka ? Tema.Renk.murekkep.opacity(0.08) : Tema.Renk.halkaTonu(k.halka) }

    /// Resim yerine gösterilen hâllerin (kalem, not, boş) kâğıdı: açıkta krem, koyuda temanın koyu kâğıdı.
    private var bosKagit: Color {
        bicim.kagit ?? (renkDuzeni == .dark ? Tema.Renk.sayfa : Tema.Renk.resimKagidi)
    }

    /// Geçiş kimliği: yalnız hâl türü ya da resim dosyası değişince solarak değişir.
    private var kimlik: String {
        switch k.resim {
        case .iskelet: "iskelet"
        case .ciziliyor: "ciziliyor"
        case .resim(let yol, _): "resim:\(yol)"
        case .not(let n): "not:\(n)"
        case .resimsiz: "resimsiz"
        }
    }

    var body: some View {
        let dis = boyut + 2 * (bicim.halka + bicim.bosluk)
        ZStack {
            if bicim.halka > 0 { bicim.sekil.sekil(pay: bicim.halka + bicim.bosluk).fill(dolgu) }
            if bicim.bosluk > 0 { bicim.sekil.sekil(pay: bicim.bosluk).fill(bosKagit).padding(bicim.halka) }
            ic
                .frame(width: boyut, height: boyut)
                .id(kimlik)
                .transition(.opacity)
        }
        .frame(width: dis, height: dis)
        .compositingGroup()
        .shadow(color: iskelet || !bicim.golge ? .clear : golge.opacity(0.25), radius: 20, y: 18)
        .animation(.easeInOut(duration: hareketiAzalt ? 0.2 : 0.45), value: kimlik)
        .animation(.easeInOut(duration: 0.3), value: iskelet)
        .accessibilityElement(children: .contain)
    }

    /// Ekran modunda kartın resmi yüklenince günlüğe `ekran: kart resmi <yol> <pt> geldi|YOK` (çekimden
    /// önce görünür resmin gerçekten geldiğini kanıtlar; Görev 12b `kart-fiil`). Başka modda nil.
    private static func resimGunlugu(_ yol: String, _ boyut: CGFloat) -> ((Bool) -> Void)? {
        guard Baslatma.simdiki.ekranModu else { return nil }
        return { geldi in
            FileHandle.standardError.write(Data(("ekran: kart resmi \(yol) \(Int(boyut)) pt "
                + "\(geldi ? "geldi" : "YOK")\n").utf8))
        }
    }

    private func kagit<Icerik: View>(@ViewBuilder _ icerik: () -> Icerik) -> some View {
        ZStack {
            bicim.sekil.sekil().fill(bosKagit)
            icerik()
        }
    }

    /// Küçük resimde (Sahne'nin çipi, dar kart) yazı da küçülür.
    private var notYazisi: CGFloat { boyut >= 200 ? 15 : 12.5 }

    @ViewBuilder
    private var ic: some View {
        switch k.resim {
        case .resim(let yol, _):
            SVGResmi(yol, boyut: boyut, cerceve: false, solarak: true, sekil: bicim.sekil, kagit: bicim.kagit,
                     bitti: Self.resimGunlugu(yol, boyut))
                .accessibilityElement()
                .accessibilityLabel(Text(KartMantigi.resimEtiketi(k.lemma)))
                .accessibilityAddTraits(.isImage)
        case .ciziliyor:
            kagit {
                VStack(spacing: boyut * 0.06) {
                    KalemCizgisi()
                        .frame(width: boyut * 0.52, height: boyut * 0.22)
                    if boyut >= 130 {
                        Text(KartMantigi.ciziliyorMetni)
                            .font(Tema.Yazi.arayuz(notYazisi, .medium))
                            .foregroundStyle(Tema.Renk.soluk)
                            .multilineTextAlignment(.center)
                            .frame(maxWidth: boyut * 0.66)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .offset(y: boyut * 0.03)
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text("\(KartMantigi.resimEtiketi(k.lemma)): \(KartMantigi.ciziliyorMetni)"))
        case .not(let not):
            kagit {
                VStack(spacing: boyut >= 200 ? 12 : 7) {
                    Image(systemName: not.simge)
                        .font(.system(size: boyut >= 200 ? 30 : 20, weight: .regular))
                        .symbolRenderingMode(.hierarchical)
                        .foregroundStyle(Tema.Renk.soluk)
                    if boyut >= 130 {
                        Text(not.metin)
                            .font(Tema.Yazi.arayuz(notYazisi, .medium))
                            .foregroundStyle(Tema.Renk.murekkep)
                            .multilineTextAlignment(.center)
                            .lineSpacing(2)
                            .frame(maxWidth: boyut * 0.68)
                            .fixedSize(horizontal: false, vertical: true)
                        if let eylem = not.eylem {
                            EylemDugmesi(eylem: eylem, k: k)
                                .padding(.top, 4)
                        }
                    }
                }
            }
            .help(not.metin)
            .accessibilityElement(children: .contain)
            .accessibilityLabel(Text(KartMantigi.resimEtiketi(k.lemma)))
        case .iskelet:
            bicim.sekil.sekil()
                .fill(Tema.Renk.murekkep.opacity(0.06))
                .parilti()
                .accessibilityHidden(true)
        case .resimsiz:
            // Çizilmeyen kelime (işlev sözcüğü, özel ad): boş kâğıt.
            kagit { EmptyView() }
                .accessibilityHidden(true)
        }
    }
}

// MARK: - Kalem

/// Kâğıt dairede yavaş nefes alan kurşun kalem çizgisi: el yazısı halkaları yavaşça çizilir, kalem
/// ucunu izler, çizgi bekler ve solar; döngü yeniden başlar. "Hareketi azalt" açıkken durağan. Hikâye
/// karelerinde ve hazırlanıyor durumunda da kullanılır.
struct KalemCizgisi: View {
    @Environment(\.accessibilityReduceMotion) private var hareketiAzalt

    private static let dongu: Double = 4.2
    private static let cizim: Double = 2.8
    private static let bekleme: Double = 0.6

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30, paused: hareketiAzalt)) { baglam in
            let z = hareketiAzalt ? Self.cizim : baglam.date.timeIntervalSinceReferenceDate
                .truncatingRemainder(dividingBy: Self.dongu)
            let ilerleme = Self.yumusak(min(z / Self.cizim, 1))
            let solma = z > Self.cizim + Self.bekleme
                ? max(0, 1 - (z - Self.cizim - Self.bekleme) / (Self.dongu - Self.cizim - Self.bekleme)) : 1
            let kalkma = z > Self.cizim ? min((z - Self.cizim) / 0.5, 1) : 0
            GeometryReader { g in
                let r = CGRect(origin: .zero, size: g.size)
                let uc = KalemYolu().path(in: r).trimmedPath(from: 0, to: max(ilerleme, 0.001)).currentPoint
                    ?? CGPoint(x: r.minX, y: r.maxY)
                ZStack {
                    KalemYolu()
                        .trim(from: 0, to: ilerleme)
                        .stroke(Tema.Renk.murekkep.opacity(0.55),
                                style: StrokeStyle(lineWidth: 3.2, lineCap: .round, lineJoin: .round))
                        .opacity(solma)
                    Image(systemName: "pencil")
                        .font(.system(size: 30, weight: .regular))
                        .foregroundStyle(Tema.Renk.murekkep.opacity(0.85))
                        // Kalemin ucu (simgenin sol altı) çizginin ucunda.
                        .position(x: uc.x + 12, y: uc.y - 12 - 6 * kalkma)
                        .opacity(1 - 0.5 * kalkma * (1 - solma))
                }
            }
        }
        .accessibilityHidden(true)
    }

    private static func yumusak(_ t: Double) -> Double { t * t * (3 - 2 * t) }
}

/// Üç el yazısı halkası (uzamış sikloit: x = t − b·sin t, y = −b·cos t), çerçeveye ölçeklenir.
private struct KalemYolu: Shape {
    func path(in r: CGRect) -> Path {
        let b = 1.7
        let bas = Double.pi, son = 7 * Double.pi
        let n = 150
        var noktalar: [CGPoint] = []
        noktalar.reserveCapacity(n + 1)
        for i in 0...n {
            let t = bas + (son - bas) * Double(i) / Double(n)
            noktalar.append(CGPoint(x: t - b * sin(t), y: -b * cos(t)))
        }
        let xs = noktalar.map(\.x), ys = noktalar.map(\.y)
        let x0 = xs.min()!, x1 = xs.max()!, y0 = ys.min()!, y1 = ys.max()!
        var p = Path()
        p.addLines(noktalar.map {
            CGPoint(x: r.minX + ($0.x - x0) / (x1 - x0) * r.width,
                    y: r.minY + ($0.y - y0) / (y1 - y0) * r.height)
        })
        return p
    }
}

/// Parça simgesi gelene kadar: kâğıt daire ve hafifçe nefes alan kalem ucu (kartın kalem dili).
private struct ParcaYerTutucu: View {
    let nefes: Bool
    var sekil: ResimSekli = .daire
    var kagit: Color? = nil
    @Environment(\.colorScheme) private var renkDuzeni
    @Environment(\.accessibilityReduceMotion) private var hareketiAzalt

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 20, paused: !nefes || hareketiAzalt)) { baglam in
            let s = nefes && !hareketiAzalt
                ? 0.5 + 0.5 * sin(baglam.date.timeIntervalSinceReferenceDate * 2 * .pi / 2.4) : 0.5
            ZStack {
                sekil.sekil().fill(kagit ?? (renkDuzeni == .dark ? Tema.Renk.sayfa : Tema.Renk.resimKagidi))
                Image(systemName: "pencil.tip")
                    .font(.system(size: 20, weight: .regular))
                    .symbolRenderingMode(.hierarchical)
                    .foregroundStyle(Tema.Renk.soluk.opacity(0.35 + 0.3 * s))
                    .offset(x: 1.5 * s, y: -1.5 * s)
            }
        }
        .accessibilityHidden(true)
    }
}

// MARK: - Parıltı

/// İskelet çizgilerinde yavaş kayan ince parıltı; "Hareketi azalt" açıkken durağan iskelet. Çeviri
/// baloncuğunun iskeleti de bunu kullanır.
struct Parilti: ViewModifier {
    @Environment(\.accessibilityReduceMotion) private var hareketiAzalt
    @Environment(\.colorScheme) private var renkDuzeni

    func body(content: Content) -> some View {
        content.overlay {
            if !hareketiAzalt {
                TimelineView(.animation(minimumInterval: 1.0 / 30)) { baglam in
                    let faz = baglam.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 1.8) / 1.8
                    GeometryReader { g in
                        let w = max(g.size.width, 120)
                        LinearGradient(colors: [.clear, Color.white.opacity(renkDuzeni == .dark ? 0.10 : 0.55), .clear],
                                       startPoint: .leading, endPoint: .trailing)
                            .frame(width: w * 0.5)
                            .offset(x: -w * 0.5 + CGFloat(faz) * w * 1.5)
                    }
                }
                .mask(content)
                .allowsHitTesting(false)
                .accessibilityHidden(true)
            }
        }
    }
}

extension View {
    func parilti() -> some View { modifier(Parilti()) }
}

// MARK: - İskelet

/// İçerik gelmeden önce son düzenle aynı yükseklikte çizgiler (anlam, iki satır aha, kasaba satırı).
struct KartIskeletSatirlari: View {
    var kasabaSatiri = false
    /// Anlam sözlük verisinden zaten yazılı: yalnız kalanının yeri tutulur.
    var anlamli = false
    @Environment(\.kartOlcu) private var olcu

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            if !anlamli { cizgi(genislik: 150, yukseklik: olcu.anlam * 0.9, satir: (olcu.anlam * 1.22).rounded()) }
            // Satır aralıkları CI görüntüsünde ölçüldü (aha satırları 26 pt arayla; yaka 36 pt aşağıda):
            // iskelet sütunu gerçek sütunla aynı yükseklikte, kelime aynı yerde durur.
            VStack(alignment: .leading, spacing: 0) {
                cizgi(genislik: 420, yukseklik: 13, satir: olcu.aha + olcu.ahaSatirAraligi)
                cizgi(genislik: 300, yukseklik: 13, satir: olcu.aha + olcu.ahaSatirAraligi)
            }
            .padding(.top, 2)
            if kasabaSatiri {
                cizgi(genislik: 112, yukseklik: 11, satir: 18)
                    .padding(.top, 4)
            }
        }
        .parilti()
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("Anlam geliyor"))
    }

    private func cizgi(genislik: CGFloat, yukseklik: CGFloat, satir: CGFloat) -> some View {
        Capsule()
            .fill(Tema.Renk.murekkep.opacity(0.08))
            .frame(maxWidth: genislik)
            .frame(height: yukseklik)
            .frame(height: satir, alignment: .center)
    }
}

// MARK: - Nasıl kurulmuş?

/// Bileşik isim gelirken "Nasıl kurulmuş?" panelinin yeri: başlık, üç tuğla, sonuç ve çip satırı
/// yaklaşık aynı yükseklikte (kart içerik gelince aşağı doğru zıplamaz).
struct KartIskeletPaneli: View {
    @Environment(\.kartOlcu) private var olcu

    private var tuglaYuksekligi: CGFloat {
        olcu.tuglaUst + olcu.parcaSimgesi + olcu.tuglaAraligi + (olcu.tuglaMetin * 1.25).rounded(.up)
            + olcu.tuglaAraligi + 16 + olcu.tuglaAlt
    }

    var body: some View {
        let dolgu = Tema.Renk.murekkep.opacity(0.06)
        VStack(alignment: .leading, spacing: olcu.panelAraligi) {
            Capsule().fill(dolgu).frame(width: 120, height: 12).frame(height: 16)
            // Panel gibi sarar: yandaki kartta sonuç tuğlaların altına iner.
            SarmaDuzeni(yatay: olcu.tuglaArasi, dikey: 14) {
                ForEach(0..<2, id: \.self) { _ in
                    RoundedRectangle(cornerRadius: Tema.Kose.kart, style: .continuous)
                        .fill(dolgu)
                        .frame(width: olcu.tuglaGenisligi, height: tuglaYuksekligi)
                        .padding(.top, KartOlcu.cikinti)
                }
                VStack(alignment: .leading, spacing: 10) {
                    Capsule().fill(dolgu).frame(width: 170, height: olcu.sonuc * 0.8)
                    Capsule().fill(dolgu).frame(width: 130, height: 13)
                }
            }
            SarmaDuzeni(yatay: 10, dikey: 10) {
                Capsule().fill(dolgu).frame(width: 150, height: 12)
                ForEach(0..<2, id: \.self) { _ in
                    RoundedRectangle(cornerRadius: Tema.Kose.cip, style: .continuous)
                        .fill(dolgu)
                        .frame(width: 104, height: olcu.cipYuksekligi)
                }
            }
            .padding(.top, olcu.cipUstPay)
        }
        .parilti()
        .padding(.top, olcu.panelUst)
        .padding(.horizontal, olcu.panelYatay)
        .padding(.bottom, olcu.panelAlt)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Tema.Renk.kartYuzeyi, in: RoundedRectangle(cornerRadius: Tema.Kose.kart, style: .continuous))
        .accessibilityHidden(true)
    }
}

/// "Nasıl kurulmuş?" paneli: tuğlalar, sonuç ve aile çipleri. Parçasız kelimede boştur.
struct KartKurulusPaneli: View {
    let k: KartBaglami
    @Environment(\.kartOlcu) private var olcu

    var body: some View {
        if let kart = k.kart, !k.tuglalar.isEmpty { panel(kart) }
    }

    private func panel(_ kart: KartIcerigi) -> some View {
        let tuglalar = k.tuglalar
        let renk = k.halka == .notr ? Tema.Renk.ikincil : Tema.Renk.halkaTonu(k.halka)
        let sonuc = KartMantigi.sonucSatiri(kart)
        return VStack(alignment: .leading, spacing: olcu.panelAraligi) {
            Text("Nasıl kurulmuş?")
                .font(Tema.Yazi.arayuz(13, .semibold))
                .foregroundStyle(Tema.Renk.soluk)
                .accessibilityAddTraits(.isHeader)

            SarmaDuzeni(yatay: olcu.tuglaArasi, dikey: 14) {
                ForEach(tuglalar) { t in
                    HStack(spacing: olcu.tuglaArasi) {
                        TuglaGorunumu(k: k, tugla: t)
                        Text(verbatim: t.id == tuglalar.count - 1 ? "=" : "+")
                            .font(Tema.Yazi.baslik(olcu.isaret, agirlik: 500))
                            .foregroundStyle(renk)
                            .accessibilityHidden(true)
                    }
                }
                VStack(alignment: .leading, spacing: 4) {
                    Text(k.lemma)
                        .font(Tema.Yazi.baslik(olcu.sonuc, agirlik: 650))
                        .foregroundStyle(Tema.Renk.murekkep)
                        .environment(\.locale, ingilizceYerel)
                    Text("\(sonuc.sol) → \(Text(sonuc.anlam).font(Tema.Yazi.arayuz(15, .semibold)).foregroundStyle(Tema.Renk.murekkep))")
                        .font(Tema.Yazi.arayuz(15))
                        .foregroundStyle(Tema.Renk.ikincil)
                }
                .accessibilityElement(children: .combine)
            }

            if !k.aile.isEmpty {
                SarmaDuzeni(yatay: 10, dikey: 10) {
                    Text("Aynı parçalar başka yerde:")
                        .font(Tema.Yazi.arayuz(13))
                        .foregroundStyle(Tema.Renk.soluk)
                        .padding(.trailing, 4)
                        .frame(height: olcu.cipYuksekligi)
                    ForEach(k.aile) { AileCipi(oge: $0) }
                }
                .padding(.top, olcu.cipUstPay)
                // Ayırıcı panelin iç genişliği boyunca uzanır (yalnız çip satırı kadar değil).
                .frame(maxWidth: .infinity, alignment: .leading)
                .overlay(alignment: .top) {
                    Rectangle().fill(Tema.Renk.ayirici).frame(height: 0.5)
                }
            }
        }
        .padding(.top, olcu.panelUst)
        .padding(.horizontal, olcu.panelYatay)
        .padding(.bottom, olcu.panelAlt)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Tema.Renk.kartYuzeyi, in: RoundedRectangle(cornerRadius: Tema.Kose.kart, style: .continuous))
        .accessibilityElement(children: .contain)
        .accessibilityLabel(Text("Nasıl kurulmuş?"))
    }
}

/// Bir parçanın simgesi: gelene dek kâğıtta nefes alan kalem ucu, çizilince solarak gelir.
struct KartParcaSimgesi: View {
    let k: KartBaglami
    let tugla: Tugla
    let boyut: CGFloat
    var sekil: ResimSekli = .daire
    /// nil: çizimlerin krem kâğıdı; `.clear`: kâğıtsız.
    var kagit: Color? = nil
    /// nil: yükleniyor; false: simge (henüz) yok; true: simge gösteriliyor.
    @State private var yuklendi: Bool? = nil

    var body: some View {
        let durum = k.parcaDurumu(tugla)
        ZStack {
            if yuklendi != true {
                ParcaYerTutucu(nefes: !Self.basarisiz(durum), sekil: sekil, kagit: kagit)
                    .transition(.opacity)
            }
            SVGResmi(tugla.simge, boyut: boyut, cerceve: false, yerTutucu: false, sekil: sekil, kagit: kagit,
                     bitti: { yuklendi = $0 })
                // Simge sonradan çizilince aynı yol yeniden yüklensin.
                .id("\(tugla.simge)|\(Self.hazir(durum))")
        }
        .frame(width: boyut, height: boyut)
        .animation(.easeOut(duration: 0.25), value: yuklendi)
        .accessibilityHidden(true)
    }

    private static func hazir(_ d: CizimDurumu) -> Bool {
        if case .hazir = d { return true }
        return false
    }

    /// Simge çizilemedi: yer tutucu durağan kalır (nefes almaz).
    private static func basarisiz(_ d: CizimDurumu) -> Bool {
        switch d {
        case .baglantiYok, .anahtarHatali, .ayarHatali, .yogun, .yarin, .cizilemedi: true
        default: false
        }
    }
}

/// Lego tuğlası: pastel gövde, üstte iki çıkıntı, içinde parça simgesi, altında metin ve anlam.
private struct TuglaGorunumu: View {
    let k: KartBaglami
    let tugla: Tugla
    @Environment(\.colorScheme) private var renkDuzeni
    @Environment(\.kartOlcu) private var olcu

    var body: some View {
        VStack(spacing: olcu.tuglaAraligi) {
            KartParcaSimgesi(k: k, tugla: tugla, boyut: olcu.parcaSimgesi)
            Text(tugla.metin)
                .font(Tema.Yazi.baslik(olcu.tuglaMetin, agirlik: 600))
                .foregroundStyle(Tema.Renk.murekkep)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .environment(\.locale, ingilizceYerel)
            Text(tugla.anlam)
                .font(Tema.Yazi.arayuz(13))
                .foregroundStyle(Tema.Renk.soluk)
                .multilineTextAlignment(.center)
                .lineLimit(2)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.top, olcu.tuglaUst)
        .padding(.horizontal, 12)
        .padding(.bottom, olcu.tuglaAlt)
        .frame(width: olcu.tuglaGenisligi)
        .background {
            ZStack {
                TuglaSekli()
                    .fill(Tema.Renk.kapak(tugla.ton))
                    .shadow(color: Color.black.opacity(renkDuzeni == .dark ? 0.30 : 0.10), radius: 9, y: 6)
                // Çıkıntıların üst ışığı (tuvaldeki inset beyaz çizgi).
                CikintiSekli()
                    .fill(LinearGradient(colors: [Color.white.opacity(renkDuzeni == .dark ? 0.12 : 0.45), .clear],
                                         startPoint: .top, endPoint: UnitPoint(x: 0.5, y: 0.35)))
                TuglaSekli()
                    .stroke(Tema.Renk.murekkep.opacity(renkDuzeni == .dark ? 0.10 : 0.05), lineWidth: 0.5)
            }
        }
        .padding(.top, TuglaSekli.cikintiYuksekligi)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("\(tugla.metin), \(tugla.anlam)"))
    }
}

/// Tuğla gövdesi (18 pt kart köşesi) ve üstteki iki çıkıntı tek şekil: dolgu ve gölge birlikte.
/// Çıkıntılar çerçevenin üstüne taşar (yer `padding(.top, cikintiYuksekligi)` ile açılır).
private struct TuglaSekli: Shape {
    static let cikintiYuksekligi: CGFloat = KartOlcu.cikinti

    func path(in r: CGRect) -> Path {
        var p = RoundedRectangle(cornerRadius: Tema.Kose.kart, style: .continuous).path(in: r)
        p.addPath(CikintiSekli().path(in: r))
        return p
    }
}

/// Tuvaldeki çıkıntılar: 18 × 8, üst köşeleri 5, kenarlardan %28 içeride, gövdeye 1 pt biner.
private struct CikintiSekli: Shape {
    func path(in r: CGRect) -> Path {
        let w: CGFloat = 18, h: CGFloat = TuglaSekli.cikintiYuksekligi + 1
        let sekil = UnevenRoundedRectangle(topLeadingRadius: 5, bottomLeadingRadius: 0, bottomTrailingRadius: 0,
                                           topTrailingRadius: 5, style: .continuous)
        var p = Path()
        p.addPath(sekil.path(in: CGRect(x: r.minX + r.width * 0.28,
                                        y: r.minY - TuglaSekli.cikintiYuksekligi, width: w, height: h)))
        p.addPath(sekil.path(in: CGRect(x: r.maxX - r.width * 0.28 - w,
                                        y: r.minY - TuglaSekli.cikintiYuksekligi, width: w, height: h)))
        return p
    }
}

/// "Aynı parçalar başka yerde" çipi: 12 pt köşe, parça simgesi (varsa) ve kalın İngilizce kelime.
private struct AileCipi: View {
    let oge: KartBaglami.AileOgesi
    @Environment(\.kartOlcu) private var olcu

    var body: some View {
        HStack(spacing: 8) {
            if let simge = oge.simge {
                SVGResmi(simge, boyut: 28, cerceve: false)
            }
            Text(oge.kelime)
                .font(Tema.Yazi.arayuz(14, .semibold))
                .foregroundStyle(Tema.Renk.murekkep)
                .environment(\.locale, ingilizceYerel)
        }
        .padding(.leading, oge.simge == nil ? 14 : 6)
        .padding(.trailing, 14)
        .frame(height: olcu.cipYuksekligi)
        .background(Tema.Renk.secili, in: RoundedRectangle(cornerRadius: Tema.Kose.cip, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: Tema.Kose.cip, style: .continuous)
                .strokeBorder(Tema.Renk.ayirici, lineWidth: 0.5)
        }
        .help(oge.anlam ?? "")
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(oge.kelime))
    }
}

// MARK: - Daha fazla

/// "Daha fazla" bölümü: çekirdeğin satırları (`kartSatirlari`) sırasıyla; çoğul, biçimler, kalıplar,
/// örnek ve yanlış dost. Düzensiz çoğul ve düzensiz fiil biçimleri mor; renk körlüğü için çoğulun başlığı
/// "(düzensiz)" der, biçimlerin yanında "≠ düzensiz" işareti durur.
struct DahaFazlaBolumu: View {
    let kart: KartIcerigi
    /// Kendi panel zemini; temanın kartı kendi yüzeyini veriyorsa kapatılır.
    var zeminli = true
    /// Dar kartta başlıklar değerin üstünde durur.
    var dar = false

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            ForEach(kartSatirlari(kart), id: \.tur) { s in
                satir(s.baslik) { deger(s) }
            }
        }
        .padding(.vertical, zeminli ? 18 : 0)
        .padding(.horizontal, zeminli ? (dar ? 18 : 24) : 0)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background {
            if zeminli {
                RoundedRectangle(cornerRadius: Tema.Kose.kart, style: .continuous).fill(Tema.Renk.kartYuzeyi)
            }
        }
        .accessibilityElement(children: .contain)
    }

    @ViewBuilder
    private func deger(_ s: KartSatiri) -> some View {
        switch s.tur {
        case .cogul, .bicimler:
            HStack(alignment: .firstTextBaseline, spacing: 10) {
                Text(verbatim: s.ogeler.joined(separator: " · "))
                    .font(Tema.Yazi.baslik(19, agirlik: 600))
                    .foregroundStyle(s.duzensiz ? Tema.Renk.duzensiz : Tema.Renk.murekkep)
                    .environment(\.locale, ingilizceYerel)
                    .fixedSize(horizontal: false, vertical: true)
                // Çoğulun başlığı zaten "(düzensiz)" der; biçimlerde işaret yanda.
                if s.duzensiz && s.tur == .bicimler {
                    HalkaIsareti(halka: .duzensiz, boyut: 14)
                }
            }
        case .kaliplar:
            SarmaDuzeni(yatay: 8, dikey: 8) {
                ForEach(Array(s.ogeler.enumerated()), id: \.offset) { _, kalip in
                    Text(verbatim: kalip)
                        .font(Tema.Yazi.arayuz(14, .semibold))
                        .foregroundStyle(Tema.Renk.murekkep)
                        .padding(.horizontal, 12)
                        .frame(height: 32)
                        .background(Tema.Renk.secili,
                                    in: RoundedRectangle(cornerRadius: Tema.Kose.cip, style: .continuous))
                        .environment(\.locale, ingilizceYerel)
                }
            }
        case .ornek:
            VStack(alignment: .leading, spacing: 4) {
                Text(verbatim: s.ogeler.joined(separator: " "))
                    .font(Tema.Yazi.okuma(18))
                    .foregroundStyle(Tema.Renk.murekkep)
                    .environment(\.locale, ingilizceYerel)
                if let ceviri = s.ceviri {
                    Text(verbatim: ceviri)
                        .font(Tema.Yazi.arayuz(13))
                        .foregroundStyle(Tema.Renk.ikincil)
                }
            }
            .textSelection(.enabled)
            .fixedSize(horizontal: false, vertical: true)
        case .dikkat:
            Label {
                Text(verbatim: s.ogeler.joined(separator: " "))
                    .font(Tema.Yazi.arayuz(14))
                    .foregroundStyle(Tema.Renk.murekkep)
                    .fixedSize(horizontal: false, vertical: true)
            } icon: {
                Image(systemName: "exclamationmark.triangle")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(Tema.Renk.soluk)
                    .accessibilityHidden(true)
            }
            .symbolRenderingMode(.hierarchical)
        }
    }

    private func satir<Icerik: View>(_ ad: String, @ViewBuilder _ icerik: () -> Icerik) -> some View {
        let duzen = dar ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4))
            : AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: 16))
        return duzen {
            Text(ad)
                .font(Tema.Yazi.arayuz(13, .semibold))
                .foregroundStyle(Tema.Renk.soluk)
                .frame(width: dar ? nil : 112, alignment: .leading)
                .fixedSize(horizontal: false, vertical: true)
            icerik()
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .accessibilityElement(children: .combine)
    }
}

// MARK: - Kasaba satırı

/// Kartın "kasabada nerede" satırı (metin çekirdekten, `kartYeriSatiri`): 13 pt soluk yazı, vurgu ("a/an",
/// "some" ya da parçacık) Fraunces italik ve yerin renginde (köşe başında "a/an" mavi, "some" kehribar);
/// simge SF Symbol, yerin renginde (köşe başında iki renk).
private struct KasabaSatiriGovdesi: View {
    let satir: KartYeriSatiri
    /// Yerin rengi: sıralarda ve köşe başında sayılabilirlik, limanda düzensiz fiilin moru; yoksa soluk.
    let renk: HalkaRengi?

    var body: some View {
        Label {
            metin
        } icon: {
            Image(systemName: satir.simge)
                .font(.system(size: 16))
                .foregroundStyle(renk.map { Tema.Renk.halkaDolgusu($0) } ?? AnyShapeStyle(Tema.Renk.soluk))
        }
        .font(Tema.Yazi.arayuz(13))
        .foregroundStyle(Tema.Renk.soluk)
        .symbolRenderingMode(.hierarchical)
        .fixedSize(horizontal: false, vertical: true)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: satir.onEk + (satir.vurgu ?? "") + satir.sonEk))
    }

    private var metin: Text {
        // Köşe başı (iki türlü): satırdaki "a/an" ve "some" kendi renginde (`HalkaIsareti` gibi).
        if renk == .ikili { return Self.ikiRenkli(satir.onEk + (satir.vurgu ?? "") + satir.sonEk) }
        guard let vurgu = satir.vurgu else { return Text(verbatim: satir.onEk + satir.sonEk) }
        let v = Self.vurgulu(vurgu, renk.map { Tema.Renk.halkaTonu($0) } ?? Tema.Renk.murekkep)
        return Text("\(Text(verbatim: satir.onEk))\(v)\(Text(verbatim: satir.sonEk))")
    }

    private static func vurgulu(_ metin: String, _ renk: Color) -> Text {
        Text(verbatim: metin)
            .font(Tema.Yazi.baslik(15, agirlik: 500, italik: true))
            .foregroundStyle(renk)
    }

    /// "a/an" sayılabilir mavisinde, "some" sayılamaz kehribarında vurgulu; gerisi düz.
    private static func ikiRenkli(_ metin: String) -> Text {
        let isaretler: [(String, Color)] = [("a/an", Tema.Renk.sayilabilir), ("some", Tema.Renk.sayilamaz)]
        var sonuc = Text(verbatim: "")
        var kalan = metin[...]
        while true {
            let adaylar = isaretler.compactMap { aday in kalan.range(of: aday.0).map { ($0, aday.1) } }
            guard let ilk = adaylar.min(by: { $0.0.lowerBound < $1.0.lowerBound }) else { break }
            let duz = Text(verbatim: String(kalan[..<ilk.0.lowerBound]))
            sonuc = Text("\(sonuc)\(duz)\(vurgulu(String(kalan[ilk.0]), ilk.1))")
            kalan = kalan[ilk.0.upperBound...]
        }
        return Text("\(sonuc)\(Text(verbatim: String(kalan)))")
    }
}

// MARK: - Halka işareti ve ölçün çipi

/// Halka renginin yazılı işareti (§5.4, renk tek başına bilgi taşımaz): "a/an", "some", iki türlüde
/// ikisi kendi renginde, düzensizde "≠ düzensiz". Fraunces italik, rengin %12'si zeminli kapsül;
/// VoiceOver Türkçe adını okur. Nötrde görünmez.
struct HalkaIsareti: View {
    let halka: HalkaRengi
    var boyut: CGFloat = 17
    @Environment(\.acikKart) private var acikKart

    private func ton(_ h: HalkaRengi) -> Color { Tema.Renk.halkaTonu(h, acikKart: acikKart) }

    var body: some View {
        if halka.isaret != nil {
            metin
                .font(Tema.Yazi.baslik(boyut, agirlik: 500, italik: true))
                .foregroundStyle(Tema.Renk.soluk)
                .lineLimit(1)
                .fixedSize()
                .padding(.horizontal, (boyut * 0.6).rounded())
                .padding(.vertical, (boyut * 0.16).rounded())
                .background(ton(halka).opacity(0.12), in: Capsule())
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(Text(halka.erisimEtiketi ?? ""))
        }
    }

    private var metin: Text {
        switch halka {
        case .ikili:
            let a = Text(verbatim: "a/an").foregroundStyle(ton(.sayilabilir))
            let b = Text(verbatim: "some").foregroundStyle(ton(.sayilamaz))
            return Text("\(a) · \(b)")
        case .duzensiz:
            return Text(verbatim: "≠ düzensiz").foregroundStyle(ton(.duzensiz))
        case .sayilabilir, .sayilamaz, .notr:
            return Text(verbatim: halka.isaret ?? "").foregroundStyle(ton(halka))
        }
    }
}

/// Öbür ölçünün okunuşu: küçük "US" / "GB" kapsülü ve yanında soluk IPA. İpucu ölçünün adını söyler.
struct OlcunCipi: View {
    let olcun: Olcun
    let okunus: String
    let boyut: CGFloat

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 6) {
            Text(verbatim: olcun.kisaAd)
                .font(Tema.Yazi.arayuz(10.5, .semibold))
                .tracking(0.4)
                .foregroundStyle(Tema.Renk.soluk)
                .padding(.horizontal, 6)
                .padding(.vertical, 2)
                .background(Tema.Renk.murekkep.opacity(0.07), in: Capsule())
            Text(verbatim: okunus)
                .font(Tema.Yazi.okunus((boyut * 0.85).rounded()))
                .foregroundStyle(Tema.Renk.soluk)
        }
        .help("\(olcun.ad) okunuşu")
    }
}

// MARK: - Hata ve notlar

/// Kart içeriği gelmediğinde anlam ve aha satırlarının yerinde sakin not ve tek eylem.
struct KartHataGorunumu: View {
    let k: KartBaglami
    var hizalama: HorizontalAlignment = .leading

    var body: some View {
        if let hata = k.hata { icerik(hata) }
    }

    private func icerik(_ hata: KartHatasi) -> some View {
        VStack(alignment: hizalama, spacing: 10) {
            Label {
                Text(hata.baslik(ayarlarTamam: k.ayarlarTamam))
            } icon: {
                Image(systemName: hata.simge)
                    .foregroundStyle(Tema.Renk.soluk)
            }
            .font(Tema.Yazi.arayuz(20, .medium))
            .foregroundStyle(Tema.Renk.murekkep)
            .symbolRenderingMode(.hierarchical)
            Text(hata.metin(ayarlarTamam: k.ayarlarTamam))
                .font(Tema.Yazi.arayuz(15))
                .foregroundStyle(Tema.Renk.ikincil)
                .multilineTextAlignment(hizalama == .center ? .center : .leading)
                .fixedSize(horizontal: false, vertical: true)
            Group {
                switch hata.eylem {
                case .ayarlariAc:
                    SettingsLink {
                        Label(KartEylemi.ayarlariAc.metin, systemImage: "gearshape")
                    }
                case .yenidenDene:
                    Button(action: k.yenidenDene) {
                        Label(KartEylemi.yenidenDene.metin, systemImage: "arrow.clockwise")
                    }
                }
            }
            .buttonStyle(.tema(.cam(), yukseklik: 36, yatayPay: 14, yazi: 13))
            .padding(.top, 6)
        }
        .accessibilityElement(children: .contain)
    }
}

/// Resim dairesindeki not eylemi: Ayarlar'ı açan bağlantı ya da yeniden çizim.
private struct EylemDugmesi: View {
    let eylem: KartEylemi
    let k: KartBaglami

    var body: some View {
        Group {
            switch eylem {
            case .ayarlariAc:
                SettingsLink {
                    Label(eylem.metin, systemImage: "gearshape")
                }
            case .yenidenDene:
                Button(action: k.yenidenCiz) {
                    Label(eylem.metin, systemImage: "arrow.clockwise")
                }
            }
        }
        .buttonStyle(.tema(.cam(), yukseklik: 34, yatayPay: 14, yazi: 13))
    }
}

/// Eski resim dururken yeni çizim başarısızsa düğme satırındaki küçük not (ve varsa eylemi).
struct KartNotSatiri: View {
    let k: KartBaglami

    var body: some View {
        if case .resim(_, let not?) = k.resim { satir(not) }
    }

    private func satir(_ not: KartNotu) -> some View {
        HStack(spacing: 8) {
            Label(not.metin, systemImage: not.simge)
                .font(Tema.Yazi.arayuz(12.5, .medium))
                .foregroundStyle(Tema.Renk.soluk)
                .lineLimit(1)
                .minimumScaleFactor(0.85)
            switch not.eylem {
            case .ayarlariAc:
                SettingsLink { Text(KartEylemi.ayarlariAc.metin) }
                    .buttonStyle(.link)
                    .foregroundStyle(Tema.Renk.de)
                    .font(Tema.Yazi.arayuz(12.5, .semibold))
            case .yenidenDene:
                Button(KartEylemi.yenidenDene.metin, action: k.yenidenCiz)
                .buttonStyle(.link)
                .foregroundStyle(Tema.Renk.de)
                .font(Tema.Yazi.arayuz(12.5, .semibold))
            case nil:
                EmptyView()
            }
        }
        .symbolRenderingMode(.hierarchical)
        .accessibilityElement(children: .combine)
    }
}

/// Kart sözlük verisiyle doluyken (`k.hal == .veri`) en altta duran tek satır: ne eksik ve varsa tek eylem.
struct KartVeriNotu: View {
    let k: KartBaglami
    var yazi: Font = Tema.Yazi.arayuz(13)
    var eylemYazisi: Font = Tema.Yazi.arayuz(13, .semibold)
    var renk: Color = Tema.Renk.ikincil
    var eylemRengi: Color = Tema.Renk.sayilabilir

    var body: some View {
        if let not = k.veriNotu {
            // Dar kartta eylem yazının altına iner.
            SarmaDuzeni(yatay: 10, dikey: 4) {
                HStack(alignment: .firstTextBaseline, spacing: 7) {
                    Image(systemName: not.simge)
                        .symbolRenderingMode(.hierarchical)
                        .accessibilityHidden(true)
                    Text(verbatim: not.metin)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .font(yazi)
                .foregroundStyle(renk)
                switch not.eylem {
                case .ayarlariAc:
                    SettingsLink { eylem(KartEylemi.ayarlariAc.metin) }
                        .buttonStyle(.plain)
                case .yenidenDene:
                    Button(action: k.yenidenDene) { eylem(KartEylemi.yenidenDene.metin) }
                        .buttonStyle(.plain)
                case nil:
                    EmptyView()
                }
            }
            .accessibilityElement(children: .contain)
            .transition(.opacity)
        }
    }

    private func eylem(_ ad: String) -> some View {
        Text(verbatim: ad)
            .font(eylemYazisi)
            .foregroundStyle(eylemRengi)
            .underline()
            .fixedSize()
            .padding(.vertical, 3)
            .contentShape(Rectangle())
            .pointerStyle(.link)
    }
}

// MARK: - Küçük denetimler

/// Kapatma düğmesi: 40 pt etkileşimli cam daire. Esc kısayolu kartın kendisindedir (`KelimeKarti`).
struct KartKapatDugmesi: View {
    let k: KartBaglami
    var boyut: CGFloat = 40

    var body: some View {
        Button(action: k.kapat) {
            Image(systemName: "xmark")
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(Tema.Renk.murekkep)
                .frame(width: boyut, height: boyut)
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .camDenetim(Circle())
        .help("Kapat (Esc)")
        .accessibilityLabel(Text("Kapat"))
    }
}

/// "Sesli oku". Yalnız lemmayı okur (`KartMantigi.sesliMetin`); sayfa okunuyorsa duraklatır (R3-30). Okurken hoparlör
/// hafifçe büyür. Ses yoksa rehber bu düğmeye çapalı açılır. Biçimi temanın `ButtonStyle`'ıyla değişir; `etiket` verilirse
/// simgenin yanında yazı da durur ("Seslendir").
struct KartSesDugmesi: View {
    let k: KartBaglami
    var etiket: String? = nil
    var simge: CGFloat = 19
    var kalinlik: CGFloat = 2
    /// Dolu verilirse simge ve yazı bu renkte; yoksa düğme biçiminin rengi.
    var renk: Color? = nil
    @Environment(\.accessibilityReduceMotion) private var hareketiAzalt

    var body: some View {
        Button(action: k.seslendir) {
            HStack(spacing: 8) {
                CizgiSimge(.ses, simge, kalinlik: kalinlik)
                    .scaleEffect(k.okunuyor && !hareketiAzalt ? 1.14 : 1)
                    .animation(Tema.Hareket.uygun(hareketiAzalt), value: k.okunuyor)
                if let etiket { Text(etiket).lineLimit(1).fixedSize() }
            }
            .modifier(IstegeBagliRenk(renk: renk))
        }
        .anchorPreference(key: SesRehberiCapasi.self, value: .bounds) { [.kart: $0] }
        .help("Sesli oku")
        .accessibilityLabel(Text("Sesli oku"))
    }
}

/// Rengi yalnız verilince uygular. `.foregroundStyle(.foreground)` yazılmaz: düğme biçiminin verdiği rengi değil
/// görünümün varsayılan mürekkebini getirir (mavi düğmede koyu, beyaz düğmede beyaz simge).
private struct IstegeBagliRenk: ViewModifier {
    let renk: Color?

    func body(content: Content) -> some View {
        if let renk { content.foregroundStyle(renk) } else { content }
    }
}

/// Küçük yuvarlak cam düğme biçimi (kartın ses düğmesi, Oku'nun simge düğmeleri).
struct CamDaireBicimi: ButtonStyle {
    var boyut: CGFloat = 44

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .foregroundStyle(Tema.Renk.murekkep)
            .frame(width: boyut, height: boyut)
            .contentShape(Circle())
            .camDenetim(Circle())
            .opacity(configuration.isPressed ? 0.8 : 1)
    }
}

/// Okunuş satırı: seçili ölçünün IPA'sı çipsiz, öbür ölçünün IPA'sı küçük "US"/"GB" çipiyle. Hangi IPA'nın hangi ölçünün
/// olduğunu çekirdek seçer (`okunuslar`): kart başka ölçünde yapılmışsa saklı IPA kendi çipini taşır. Okunuş yoksa boş;
/// kart yüklenirken iskelet çizgisi.
struct KartOkunusu: View {
    let k: KartBaglami
    var boyut: CGFloat = 20
    var renk: Color? = nil
    /// Öbür ölçünün okunuşu da gösterilsin (dar yerde kapatılır).
    var digeri = true

    var body: some View {
        if k.okunus.ana != nil || k.okunus.diger != nil {
            HStack(alignment: .firstTextBaseline, spacing: 10) {
                if let ana = k.okunus.ana {
                    Text(verbatim: ana)
                        .font(Tema.Yazi.okunus(boyut))
                        .foregroundStyle(renk ?? Tema.Renk.ikincil)
                }
                if let diger = k.okunus.diger, digeri || k.okunus.ana == nil {
                    OlcunCipi(olcun: diger.olcun, okunus: diger.ipa, boyut: boyut)
                }
            }
            .lineLimit(1)
            .minimumScaleFactor(0.7)
            .textSelection(.enabled)
            .environment(\.locale, ingilizceYerel)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text("Okunuş"))
            .accessibilityValue(Text(verbatim: [k.okunus.ana ?? "",
                                                k.okunus.diger.map { "\($0.olcun.ad) okunuşu \($0.ipa)" } ?? ""]
                .filter { !$0.isEmpty }.joined(separator: ", ")))
            .transition(.opacity)
        } else if k.yukleniyor {
            Capsule()
                .fill(Tema.Renk.murekkep.opacity(0.08))
                .frame(width: 120, height: 14)
                .parilti()
                .accessibilityHidden(true)
                .transition(.opacity)
        }
    }
}

/// Aha satırı: tırnak içi kalın ve mürekkep renginde ("hastalar evi"). Aha yoksa boş.
struct KartAha: View {
    let k: KartBaglami
    /// Sıradan parçanın yazısı ve rengi; `vurgu` tırnak içinin yazısı.
    var yazi: Font? = nil
    var vurgu: Font? = nil
    var boyut: CGFloat = 19
    var renk: Color? = nil
    var vurguRengi: Color? = nil

    var body: some View {
        if let aha = k.kart?.aha, !aha.isEmpty {
            metin(aha)
                .font(yazi ?? Tema.Yazi.okuma(boyut, italik: true))
                .foregroundStyle(renk ?? Tema.Renk.ikincil)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private func metin(_ aha: String) -> Text {
        KartMantigi.ahaParcalari(aha).reduce(Text(verbatim: "")) { onceki, p in
            let parca = p.vurgu
                ? Text(verbatim: p.metin).font(vurgu ?? Tema.Yazi.okuma(boyut, agirlik: 600, italik: true))
                    .foregroundStyle(vurguRengi ?? Tema.Renk.murekkep)
                : Text(verbatim: p.metin)
            return Text("\(onceki)\(parca)")
        }
    }
}

/// "Daha fazla" düğmesi (`dahaFazlaBasligi`: ör. "Çoğul, kalıplar ve örnek"); gösterilecek bir şey yoksa boş. Bölümün
/// kendisi `DahaFazlaBolumu`: tema onu `k.fazla` açıkken istediği yere koyar.
struct KartDahaFazlaDugmesi: View {
    let k: KartBaglami
    /// Verilirse uzun başlığın yerine (dar kart); VoiceOver yine uzun başlığı okur.
    var kisa: String? = nil

    var body: some View {
        if let baslik = k.dahaFazlaBasligi {
            Button {
                k.fazla.wrappedValue.toggle()
            } label: {
                Label {
                    Text(kisa ?? baslik)
                } icon: {
                    Image(systemName: "chevron.down")
                        .rotationEffect(.degrees(k.fazla.wrappedValue ? 180 : 0))
                }
            }
            .help(baslik)
            .accessibilityLabel(Text(baslik))
            .accessibilityValue(Text(k.fazla.wrappedValue ? "açık" : "kapalı"))
        }
    }
}

/// "Resmi yeniden çiz"; çizilmeyen kelimede boş. Kapalıysa nedeni ipucunda (bağlantı, anahtar, adres, günlük sınır,
/// yoğunluk ya da süren çizim).
struct KartYenidenCizDugmesi: View {
    let k: KartBaglami
    var etiket = "Resmi yeniden çiz"

    var body: some View {
        if k.yenidenCizGorunur {
            Button(etiket, action: k.yenidenCiz)
                .disabled(k.yenidenCizEngeli != nil)
                .help(k.yenidenCizEngeli ?? "Bu anlam için yeni bir resim çizilir; eskisi kaybolmaz")
                .accessibilityHint(Text(k.yenidenCizEngeli ?? ""))
        }
    }
}

/// Kasaba satırı ("kasabada nerede"); kasabaya girmeyen kelimede boş.
struct KartKasabaSatiri: View {
    let k: KartBaglami

    var body: some View {
        if let s = k.kasaba { KasabaSatiriGovdesi(satir: s.satir, renk: s.renk) }
    }
}

// MARK: - Sarma düzeni

/// Soldan sağa dizer, sığmayınca alt satıra geçer (tuvaldeki flex-wrap); satırdaki öğeler dikeyde
/// ortalanır.
struct SarmaDuzeni: Layout {
    var yatay: CGFloat
    var dikey: CGFloat
    /// Satırlar sola değil ortaya dizilir.
    var ortala = false

    private struct Satir {
        var ogeler: [Int] = []
        var genislik: CGFloat = 0
        var yukseklik: CGFloat = 0
    }

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let (satirlar, _) = diz(proposal.width ?? .infinity, subviews)
        let w = satirlar.map(\.genislik).max() ?? 0
        let h = satirlar.map(\.yukseklik).reduce(0, +) + dikey * CGFloat(max(satirlar.count - 1, 0))
        return CGSize(width: w, height: h)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let (satirlar, boyutlar) = diz(bounds.width, subviews)
        var y = bounds.minY
        for s in satirlar {
            var x = bounds.minX + (ortala ? max(bounds.width - s.genislik, 0) / 2 : 0)
            for i in s.ogeler {
                let b = boyutlar[i]
                subviews[i].place(at: CGPoint(x: x, y: y + (s.yukseklik - b.height) / 2),
                                  proposal: ProposedViewSize(b))
                x += b.width + yatay
            }
            y += s.yukseklik + dikey
        }
    }

    private func diz(_ enGenis: CGFloat, _ subviews: Subviews) -> ([Satir], [CGSize]) {
        var boyutlar: [CGSize] = []
        var satirlar: [Satir] = []
        var s = Satir()
        for (i, alt) in subviews.enumerated() {
            var b = alt.sizeThatFits(.unspecified)
            if b.width > enGenis { b = alt.sizeThatFits(ProposedViewSize(width: enGenis, height: nil)) }
            boyutlar.append(b)
            let gerek = s.ogeler.isEmpty ? b.width : s.genislik + yatay + b.width
            if !s.ogeler.isEmpty && gerek > enGenis {
                satirlar.append(s)
                s = Satir()
            }
            s.genislik = s.ogeler.isEmpty ? b.width : s.genislik + yatay + b.width
            s.yukseklik = max(s.yukseklik, b.height)
            s.ogeler.append(i)
        }
        if !s.ogeler.isEmpty { satirlar.append(s) }
        return (satirlar, boyutlar)
    }
}
#endif
