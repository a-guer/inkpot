#if os(macOS)
import AppKit
import InkpotCore
import SwiftUI

// Akşam yürüyüşü (tuvaldeki `Tekrar.dc.html`, §5.6): akşam, üstte bu akşamın lambaları, ortada en çok 560 pt
// açık cam kart, altta her an "Kasabaya dön". Gök ve renkler Kasaba'yla ortak (`AksamRenkleri`, `YildizliGok`,
// R2-17). Bütün kararlar (sıra, yön, soru metinleri, göster adımının çipi ve biçimleri, kalan metni,
// VoiceOver cümlesi) çekirdekten gelir (`AksamYuruyusu`, `yuruyusSorusu`, `yuruyusGosterimi`,
// `lambaErisimMetni`); görünüm yalnız çizer, sesi çalar ve düğme olaylarını `UygulamaDurumu`'na iletir.
//
// Yönler: resimden kelimeye, kelimeden resme, sesten kelimeye (resim ve yazı gizli, büyük ses düğmesi;
// yalnız İngilizce ses yüklüyse seçilir). Kelimelerin arasında eş ve zıt çiftler de sorulur (`CiftKartiGorunumu`). Göster adımında isimde "a/an" / "some" çipi, düzensiz fiilde üç
// biçim yazılı ve (ses yüklüyse) sesli.
//
// Klavye: boşluk "Göster", ↩ ya da → "Hatırladım, lambayı yak" (bitince "Kasabaya dön"), ← "Az sonra
// tekrar", Esc "Kasabaya dön".

extension AksamRenkleri {
    /// Sorudaki resmin halkası (`#3A3430`); cevapta halka yanık amber olur.
    static let resimHalkasi = renk(0x3A3430)
}

/// Kartın ölçüleri. `normal` tuvaldeki değerlerdir (240 pt resim, Fraunces 28/44); `sikisik` kısa
/// pencerede aynı düzeni orantılı küçültür. Hangisinin sığdığına `ViewThatFits` karar verir.
struct YuruyusOlcu: Equatable, Sendable {
    var resim: CGFloat
    /// Çift kartındaki iki fenerin her birinin çapı, halkasıyla.
    var fener: CGFloat
    var kartUst: CGFloat
    var kartAlt: CGFloat
    var aralik: CGFloat
    var soru: CGFloat
    /// Göster adımındaki "a/an" / "some" çipinin yazı boyutu.
    var cip: CGFloat
    var kelime: CGFloat
    /// Düzensiz fiilin üç biçimi (Fraunces italik).
    var bicim: CGFloat
    var anlam: CGFloat
    /// Sesten yönünün düğmesi (çap) ve içindeki simge.
    var sesDugmesi: CGFloat
    var sesSimgesi: CGFloat
    var dikeyPay: CGFloat
    var sutunAraligi: CGFloat

    /// Resmin halkası (her iki ölçüde).
    static let halka: CGFloat = 6
    /// Düğme yüksekliği (her iki ölçüde).
    static let dugme: CGFloat = 52
    /// Kartın en çok genişliği.
    static let enGenis: CGFloat = 560
    static let kose: CGFloat = 36

    var resimAlani: CGFloat { resim + 2 * Self.halka }

    static let normal = YuruyusOlcu(resim: 240, fener: 188, kartUst: 30, kartAlt: 26, aralik: 18, soru: 28, cip: 18,
                                    kelime: 44, bicim: 22, anlam: 19, sesDugmesi: 112, sesSimgesi: 44,
                                    dikeyPay: 40, sutunAraligi: 22)
    static let sikisik = YuruyusOlcu(resim: 176, fener: 156, kartUst: 22, kartAlt: 20, aralik: 12, soru: 24, cip: 16,
                                     kelime: 36, bicim: 19, anlam: 17, sesDugmesi: 84, sesSimgesi: 32,
                                     dikeyPay: 16, sutunAraligi: 14)
}

/// Yer simgesinin rengi (§5.4 renk dili): a/an sırası mavi, some sırası kehribar, köşe başı iki renk
/// (`halkaDolgusu`); liman ve pazar soluk.
private func yerRengi(_ a: Sayilabilirlik?) -> AnyShapeStyle {
    switch a {
    case .c: AnyShapeStyle(Tema.AcikKart.sayilabilir)
    case .u: AnyShapeStyle(Tema.AcikKart.sayilamaz)
    case .cu: Tema.Renk.halkaDolgusu(.ikili, acikKart: true)
    case nil: AnyShapeStyle(Tema.AcikKart.soluk)
    }
}

/// Fare olayı bir çift (ya da üçlü) tıklamanın devamı mı. "Göster"e çift tıklanınca ikinci tıklama
/// yerine gelen "Hatırladım"a; son kartta "Hatırladım"a çift tıklanınca "Kasabaya dön"e düşer. Kullanıcının
/// sistemdeki çift tıklama hızına göre ölçülür. Klavye ve VoiceOver olaylarında her zaman false
/// (`clickCount` yalnız fare olaylarında okunur; başka olayda okumak istisna fırlatır).
@MainActor
private func ciftTiklamaninDevami() -> Bool {
    guard let olay = NSApp.currentEvent, olay.type == .leftMouseUp || olay.type == .leftMouseDown else { return false }
    return olay.clickCount >= 2
}

/// Şimdiki olay bir sol fare tıklaması mı. Klavye, VoiceOver ve erişilebilirlik eylemleri çift tıklama artığı
/// olamaz: süre emniyeti yalnız fareyle gelen gösterim ve cevaba uygulanır (Plan 2 NB2).
@MainActor
private func fareTiklamasi() -> Bool {
    guard let olay = NSApp.currentEvent else { return false }
    return olay.type == .leftMouseUp || olay.type == .leftMouseDown
}

// MARK: - Zemin

/// Yürüyüşün tam pencere zemini (`AnaGorunum`): kasabanın kendisi, odak dışında. Gök, hilal ve yıldızlar
/// kasabadakiyle aynı ve keskin; ufuktaki şehir (siluet ve yanan pencereleri), açık deniz, rıhtımlar ve
/// liman suyu `KasabaSahnesi`'nin çizimleriyle, üstüne rıhtım boyunca yanık pencereli cepheler ve
/// fenerlerin sudaki yansımaları; bu katman bulanıktır (kart önde, kasaba arkada). Altta hafif koyulaşma
/// kartı ve lamba şeridini öne çıkarır. Tek `Canvas`, girdileri değişmedikçe yeniden çizilmez.
struct YuruyusSahnesi: View {
    /// İçerik alanının pencere solundan uzaklığı (kenar çubuğu ve payları); liman içerik ortasındadır.
    let icerikSolu: CGFloat
    /// Uzak şehrin yanan pencere sayısı (`Sehir.yananSayi`), kasabadakiyle aynı.
    let yananPencere: Int
    /// Odak dışı bulanıklık (pt).
    static let bulaniklik: CGFloat = 7

    var body: some View {
        ZStack(alignment: .topLeading) {
            YildizliGok(duraklar: AksamRenkleri.kasabaGokDuraklari, ay: .hilal, yildizlar: YildizliGok.aksamYildizlari)
            Canvas { ctx, boyut in
                let icerik = CGRect(x: icerikSolu, y: 0, width: max(0, boyut.width - icerikSolu), height: boyut.height)
                KasabaSahnesi.sehir(&ctx, boyut, yanan: yananPencere)
                KasabaSahnesi.deniz(&ctx, boyut, icerik: icerik)
                KasabaSahnesi.liman(ctx, icerik)
                Self.cepheler(ctx, icerik)
                Self.fenerler(ctx, icerik)
            }
            .blur(radius: Self.bulaniklik)
            LinearGradient(stops: [.init(color: AksamRenkleri.ortu.opacity(0), location: 0.3),
                                   .init(color: AksamRenkleri.ortu.opacity(0.38), location: 1)],
                           startPoint: .top, endPoint: .bottom)
        }
        .accessibilityHidden(true)
    }

    /// Derinlik adımları (`0,72^n`): uzaktan yakına çizilir, yakın cephe uzaktakini örter.
    private static let adimlar: [Double] = (0..<10).reversed().map { pow(0.72, Double($0)) }

    /// Rıhtım boyunca bitişik cepheler (kasabanın sıra evlerinin iç kenarında) ve yanık pencereleri.
    /// Tuğla paleti kasabadan; pencerelerin yanıp yanmadığı adım ve yandan kararlı.
    private static func cepheler(_ cizim: GraphicsContext, _ r: CGRect) {
        guard r.width > 0, r.height > 0 else { return }
        var ctx = cizim
        ctx.clip(to: Path(r))
        let L = KasabaDuzeni.liman(genislik: Double(r.width), yukseklik: Double(r.height))
        let sx = Double(r.width) / 1190, sy = Double(r.height) / 900
        let ic = 581 * sx - 162.4 * sy
        let orta = Double(r.midX)
        for (n, k) in adimlar.enumerated() {
            let taban = Double(r.minY) + L.taban(k)
            let w = 168 * sy * k, h = (250 + 40 * Double(n % 3)) * sy * k
            for yon in [-1.0, 1.0] {
                let yakin = orta + yon * ic * k
                let x0 = yon < 0 ? yakin - w : yakin
                let cephe = CGRect(x: x0, y: taban - h, width: w, height: h)
                let renk = AksamRenkleri.tuglalar[(n * 2 + (yon < 0 ? 0 : 5)) % AksamRenkleri.tuglalar.count]
                ctx.fill(Path(cephe), with: .color(renk.opacity(0.92)))
                // İki kat, iki pencere: sıcak amber ya da sönük.
                let pw = w * 0.2, ph = h * 0.16
                for kat in 0..<2 {
                    for sutun in 0..<2 {
                        let yanik = (n + kat + sutun + (yon < 0 ? 0 : 1)) % 3 != 0
                        let px = x0 + w * (sutun == 0 ? 0.2 : 0.6)
                        let py = taban - h + h * (kat == 0 ? 0.2 : 0.5)
                        let pencere = Path(CGRect(x: px, y: py, width: pw, height: ph))
                        ctx.fill(pencere, with: .color(yanik ? AksamRenkleri.yanik : AksamRenkleri.vitrinCamiSonuk))
                    }
                }
            }
        }
    }

    /// Rıhtım fenerleri (kasabadaki yerlerinde): direk, sıcak ışık halesi ve suda aşağı uzanan yansıma.
    private static func fenerler(_ cizim: GraphicsContext, _ r: CGRect) {
        guard r.width > 0, r.height > 0 else { return }
        var ctx = cizim
        ctx.clip(to: Path(r))
        let L = KasabaDuzeni.liman(genislik: Double(r.width), yukseklik: Double(r.height))
        let sy = r.height / 900
        for f in RihtimFenerleri.yerler(L) {
            let x = r.minX + f.x, taban = r.minY + f.taban
            let boy = 130 * sy * f.s
            ctx.fill(Path(CGRect(x: x - 1.2 * f.s, y: taban - boy, width: 2.4 * f.s, height: boy)),
                     with: .color(AksamRenkleri.fenerDiregi))
            let hale = 26 * sy * f.s
            ctx.fill(Path(ellipseIn: CGRect(x: x - hale, y: taban - boy - hale, width: 2 * hale, height: 2 * hale)),
                     with: .radialGradient(Gradient(colors: [AksamRenkleri.amberIsilti(0.85), AksamRenkleri.amberIsilti(0)]),
                                           center: CGPoint(x: x, y: taban - boy), startRadius: 0, endRadius: hale))
            // Yansıma: rıhtım kenarından suya doğru, fenerin su kenarındaki izdüşümünde dikey ışık sütunu.
            let suX = r.midX + (x < r.midX ? -1 : 1) * CGFloat(L.kenar(Double(f.s) / 0.93)) * 0.86
            let ust = taban + 16 * sy * f.s, uzunluk = 70 * sy * f.s
            ctx.fill(Path(ellipseIn: CGRect(x: suX - 5 * f.s, y: ust, width: 10 * f.s, height: uzunluk)),
                     with: .linearGradient(Gradient(colors: [AksamRenkleri.amberIsilti(0.55), AksamRenkleri.amberIsilti(0)]),
                                           startPoint: CGPoint(x: suX, y: ust), endPoint: CGPoint(x: suX, y: ust + uzunluk)))
        }
    }
}

// MARK: - Yürüyüş

struct YuruyusGorunumu: View {
    @Environment(UygulamaDurumu.self) private var durum
    @Environment(BolumOturumu.self) private var oturum
    @Environment(\.accessibilityReduceMotion) private var hareketiAzalt
    @FocusState private var odakta: Bool

    /// Yürüyüş yalnız `yuruyusuBaslat` ile açılır; yine de yoksa bitmiş, boş bir yürüyüş çizilir.
    private var yuruyus: AksamYuruyusu { durum.yuruyus ?? AksamYuruyusu(kartlar: []) }

    var body: some View {
        ViewThatFits(in: .vertical) {
            sutun(.normal)
            sutun(.sikisik)
            ScrollView(.vertical) { sutun(.sikisik) }
                .scrollIndicators(.never)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .focusable()
        .focusEffectDisabled()
        .focused($odakta)
        .onKeyPress(.space) { gosterTusu() }
        .onKeyPress(.return) { hatirladimTusu() }
        .onKeyPress(.rightArrow) { hatirladimTusu() }
        .onKeyPress(.leftArrow) { azSonraTusu() }
        .onKeyPress(.escape) {
            don()
            return .handled
        }
        .onAppear {
            odakta = true
            sestenKendiliginden()
        }
        .onChange(of: oturum.kartSirasi) { sestenKendiliginden() }
        .environment(\.colorScheme, .dark)
        .accessibilityElement(children: .contain)
        .accessibilityLabel(Text("Akşam yürüyüşü"))
        .accessibilityAction(.escape) { don() }
    }

    private func sutun(_ o: YuruyusOlcu) -> some View {
        VStack(spacing: o.sutunAraligi) {
            LambaSeridi(lambalar: yuruyus.lambalar, kalan: yuruyus.kalanMetni)
            kartAlani(o)
            // Bitince "kalanlar yarına kalır" yanlış olur ve kartın kendi "Kasabaya dön"üyle yinelenir: yalnız
            // yürüyüş sürerken (Esc her hâlde döner, `onKeyPress(.escape)`).
            if !yuruyus.bitti {
                KasabayaDonBaglantisi(eylem: don)
            }
        }
        .padding(.vertical, o.dikeyPay)
        .padding(.horizontal, 24)
    }

    private func kartAlani(_ o: YuruyusOlcu) -> some View {
        ZStack {
            switch yuruyus.simdikiOge {
            case .kelime(let kart)?:
                YuruyusKartiGorunumu(kart: kart, gosterildi: yuruyus.gosterildi, olcu: o,
                                     goster: goster, cevapla: dugmeyleCevapla, sesCal: sesCal,
                                     sesVar: durum.seslendirici.rehber != .sesYok)
                    .id(oturum.kartSirasi)
                    .transition(kartGecisi)
            case .cift(let cift)?:
                CiftKartiGorunumu(cift: cift, gosterildi: yuruyus.gosterildi, olcu: o, goster: goster, cevapla: dugmeyleCevapla)
                    .id(oturum.kartSirasi)
                    .transition(kartGecisi)
            case nil:
                BittiKarti(metin: yuruyus.kalanMetni, olcu: o, don: don)
                    .transition(hareketiAzalt ? .opacity : .opacity.combined(with: .scale(scale: 0.96)))
            }
        }
        .frame(maxWidth: YuruyusOlcu.enGenis)
    }

    /// Giden kart sola kayıp solar, gelen sağdan gelir (yay); "Hareketi azalt"ta yalnız solma.
    private var kartGecisi: AnyTransition {
        hareketiAzalt ? .opacity : .asymmetric(insertion: .offset(x: 72).combined(with: .opacity),
                                               removal: .offset(x: -72).combined(with: .opacity))
    }

    // MARK: Olaylar

    private func goster() {
        // Yalnız fareyle gösterim bir çift tıklamanın ilki olabilir (klavye ya da VoiceOver gösterimi değil).
        oturum.gosterimAni = fareTiklamasi() ? ProcessInfo.processInfo.systemUptime : nil
        withAnimation(Tema.Hareket.uygun(hareketiAzalt)) { durum.yuruyusGoster() }
        guard yuruyus.gosterildi else { return }
        switch yuruyus.simdikiOge {
        case .kelime(let kart)?:
            // Düzensiz fiilde göster adımı üç biçimi sesli okur (§5.6); İngilizce ses yoksa sessiz kalır.
            if let okunacak = yuruyusGosterimi(kart).okunacak { _ = sesCal(okunacak) }
        case .cift(let cift)?:
            AccessibilityNotification.Announcement(AttributedString(cift.okunan)).post()
        case nil:
            break
        }
    }

    /// Kartın tek atımlık sesi (sesten yönü ve düzensiz fiilin biçimleri). İngilizce ses yoksa false;
    /// yürüyüşte ses rehberi açılmaz (sesten yönü zaten ancak ses varken seçilir).
    private func sesCal(_ metin: String) -> Bool {
        durum.seslendirici.kelimeyiOku(metin) != .sesYok
    }

    /// Sesten yönündeki kart gelince kelimesi bir kez çalınır (kart başına bir kez, `calinanKart`). Çift kartı sessizdir.
    private func sestenKendiliginden() {
        guard let kart = yuruyus.simdiki, kart.yon == .sesten, !yuruyus.gosterildi,
              oturum.calinanKart != oturum.kartSirasi else { return }
        oturum.calinanKart = oturum.kartSirasi
        _ = sesCal(kart.lemma)
    }

    /// Cevap düğmeleri: çift tıklamanın ikincisi (`clickCount`) ve fareyle "Göster"den sonraki çift tıklama
    /// süresi (en çok 0,5 sn) içindeki fare basışı yok sayılır (`AksamYuruyusu.dugmeCevabiKabul`, ikinci
    /// emniyet). VoiceOver ve klavyeyle düğme etkinleştirmesi hiç yutulmaz (Plan 2 NB2). Klavye kısayolları
    /// buradan geçmez.
    private func dugmeyleCevapla(_ hatirladi: Bool) {
        guard !ciftTiklamaninDevami(),
              !fareTiklamasi() || AksamYuruyusu.dugmeCevabiKabul(oturum.gosterimAni, ProcessInfo.processInfo.systemUptime,
                                                                 NSEvent.doubleClickInterval) else { return }
        cevapla(hatirladi)
    }

    /// Yalnız kart gerçekten ilerlediyse yeni kart kimliği (yok sayılan cevapta kart kaymaz).
    private func cevapla(_ hatirladi: Bool) {
        withAnimation(Tema.Hareket.uygun(hareketiAzalt)) {
            if durum.yuruyusCevapla(hatirladi: hatirladi) { oturum.kartSirasi &+= 1 }
        }
    }

    /// Kasabaya dön: Esc (bağlantının kısayolu ya da `onKeyPress`), bağlantı, bitiş kartı ya da VoiceOver.
    /// Bölüm artık yürüyüş değilse hiçbir şey yapmaz: aynı Esc iki yoldan gelse de yalnız bir kez döner.
    private func don() {
        guard durum.bolum == .yuruyus else { return }
        withAnimation(Tema.Hareket.uygun(hareketiAzalt)) { durum.yuruyustenDon() }
    }

    private func gosterTusu() -> KeyPress.Result {
        guard yuruyus.simdikiOge != nil, !yuruyus.gosterildi else { return .ignored }
        goster()
        return .handled
    }

    private func hatirladimTusu() -> KeyPress.Result {
        if yuruyus.bitti {
            don()
            return .handled
        }
        guard yuruyus.gosterildi else { return .ignored }
        cevapla(true)
        return .handled
    }

    private func azSonraTusu() -> KeyPress.Result {
        guard yuruyus.gosterildi else { return .ignored }
        cevapla(false)
        return .handled
    }
}

// MARK: - Lamba şeridi

/// Tuvaldeki üst cam şerit: her kart için 22 pt lamba (yanık `#FFD37A` dolu, sönük krem %60 çizgi) ve
/// yanında 13 pt kalan metni. VoiceOver için tek öğe: "Yanan lamba: 2 / 6".
private struct LambaSeridi: View {
    let lambalar: [Bool]
    let kalan: String

    var body: some View {
        HStack(spacing: 10) {
            ForEach(lambalar.indices, id: \.self) { i in
                LambaSimgesi(yanik: lambalar[i])
            }
            Text(kalan)
                .font(Tema.Yazi.arayuz(13))
                .foregroundStyle(AksamRenkleri.yazi)
                .contentTransition(.opacity)
                .padding(.leading, 6)
        }
        .lineLimit(1)
        .fixedSize()
        .padding(.vertical, 8)
        .padding(.horizontal, 16)
        .camYuzey(Capsule(), ton: Color.white.opacity(0.16))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(lambaErisimMetni(yanan: lambalar.filter { $0 }.count, toplam: lambalar.count)))
    }
}

/// Lambanın yanış karesi: ölçek ve amber ışıltı.
private struct LambaKaresi: Sendable {
    var olcek: CGFloat = 1
    var isilti: Double = 0
}

/// Bir lamba. Yanınca yay: ölçek 0,7 → 1,15 → 1 ve 0,6 sn amber parıltı; "Hareketi azalt"ta yalnız
/// renk geçişi.
private struct LambaSimgesi: View {
    let yanik: Bool
    @State private var tetik = 0
    @Environment(\.accessibilityReduceMotion) private var hareketiAzalt

    var body: some View {
        // Animasyon kapanışı `@Sendable`: renk önceden alınır.
        let isik = AksamRenkleri.yanik
        let simgeGecisi: ContentTransition = hareketiAzalt ? .opacity : .symbolEffect(.replace)
        Image(systemName: yanik ? "lightbulb.fill" : "lightbulb")
            .font(.system(size: 18, weight: .medium))
            .foregroundStyle(yanik ? AksamRenkleri.yanik : AksamRenkleri.krem.opacity(0.6))
            .contentTransition(simgeGecisi)
            .frame(width: 22, height: 22)
            .keyframeAnimator(initialValue: LambaKaresi(), trigger: tetik) { icerik, kare in
                icerik
                    .scaleEffect(kare.olcek)
                    .shadow(color: isik.opacity(0.95 * kare.isilti), radius: 9)
            } keyframes: { _ in
                KeyframeTrack(\.olcek) {
                    MoveKeyframe(0.7)
                    SpringKeyframe(1.15, duration: 0.2, spring: .snappy)
                    SpringKeyframe(1, duration: 0.4, spring: .bouncy)
                }
                KeyframeTrack(\.isilti) {
                    MoveKeyframe(0)
                    LinearKeyframe(1, duration: 0.12)
                    LinearKeyframe(1, duration: 0.13)
                    CubicKeyframe(0, duration: 0.35)
                }
            }
            .animation(Tema.Hareket.solma, value: yanik)
            .onChange(of: yanik) { eski, yeni in
                if yeni && !eski && !hareketiAzalt { tetik &+= 1 }
            }
    }
}

// MARK: - Kart

/// Açık cam kart (36 pt köşe, büyük gölge): akşam sahnesinde açık görünümle çizilir; "Saydamlığı
/// azalt"ta opak kâğıt.
struct YuruyusCami: ViewModifier {
    @ViewBuilder
    func body(content: Content) -> some View {
        let sekil = RoundedRectangle(cornerRadius: YuruyusOlcu.kose, style: .continuous)
        content
            // Sistem camı arkasındaki göğün rengini doyurur: ton, kart kâğıt kalacak kadar yoğundur.
            .camYuzey(sekil, ton: Color.white.opacity(0.84), opak: Tema.AcikKart.kagit)
            .overlay {
                sekil.strokeBorder(Color.white.opacity(0.6), lineWidth: 0.5)
                    .allowsHitTesting(false)
            }
            .shadow(color: Color.black.opacity(0.45), radius: 45, y: 30)
            .environment(\.colorScheme, .light)
            .environment(\.acikKart, true)
    }
}

/// Bir kart: yer satırı, resim (ya da kelime dairesi, ya da ses düğmesi), soru ve "Göster"; cevapta kelime
/// ve isimde "a/an" / "some" çipi, düzensiz fiilde üç biçim, anlam (Türkçe yalnız burada) ve iki cevap düğmesi.
private struct YuruyusKartiGorunumu: View {
    let kart: YuruyusKarti
    let gosterildi: Bool
    let olcu: YuruyusOlcu
    let goster: () -> Void
    let cevapla: (Bool) -> Void
    /// Tek atımlık ses; ses yoksa false.
    let sesCal: (String) -> Bool
    /// İngilizce ses yüklü mü (sesten yönünün düğmesi).
    let sesVar: Bool
    @Environment(\.accessibilityReduceMotion) private var hareketiAzalt

    var body: some View {
        let soru = yuruyusSorusu(yer: kart.yer, sayilabilirlik: kart.sayilabilirlik, yon: kart.yon)
        VStack(spacing: olcu.aralik) {
            YerSatiri(soru: soru)
            ResimAlani(kart: kart, gosterildi: gosterildi, olcu: olcu, resimEtiketi: soru.resimEtiketi,
                       sesCal: sesCal, sesVar: sesVar)
            if gosterildi {
                cevap(yuruyusGosterimi(kart))
                    .transition(hareketiAzalt ? .opacity : .opacity.combined(with: .offset(y: 10)))
            } else {
                YuruyusSoruBlogu(soru: soru.soru, ipucu: soru.ipucu, olcu: olcu, goster: goster)
                    .transition(.opacity)
            }
        }
        .multilineTextAlignment(.center)
        .padding(.top, olcu.kartUst)
        .padding(.horizontal, 30)
        .padding(.bottom, olcu.kartAlt)
        .frame(maxWidth: .infinity)
        .modifier(YuruyusCami())
        .accessibilityElement(children: .contain)
    }

    /// Göster adımı: kelime ve yanında (isimde) "a/an mı some mı?" yanıtı renkli çipte (`HalkaIsareti`, kartla
    /// aynı); düzensiz fiilde altında mor üç biçim ("go – went – gone") ve "≠ düzensiz" işareti.
    private func cevap(_ ek: YuruyusGosterimi) -> some View {
        VStack(spacing: olcu.aralik) {
            VStack(spacing: 6) {
                HStack(alignment: .firstTextBaseline, spacing: 14) {
                    Text(verbatim: kart.lemma)
                        .font(Tema.Yazi.baslik(olcu.kelime, agirlik: 650))
                        .foregroundStyle(Tema.AcikKart.murekkep)
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                    if let cip = ek.cip {
                        HalkaIsareti(halka: cip, boyut: olcu.cip)
                            .layoutPriority(1)
                    }
                }
                .environment(\.locale, ingilizceYerel)
                // VoiceOver: "bicycle, sayılabilir" tek öğe.
                .accessibilityElement(children: .combine)
                if let bicim = ek.bicimMetni {
                    HStack(alignment: .firstTextBaseline, spacing: 10) {
                        Text(verbatim: bicim)
                            .font(Tema.Yazi.baslik(olcu.bicim, agirlik: 600, italik: true))
                            .foregroundStyle(Tema.AcikKart.duzensiz)
                            .lineLimit(1)
                            .minimumScaleFactor(0.6)
                            .environment(\.locale, ingilizceYerel)
                        HalkaIsareti(halka: .duzensiz, boyut: 14)
                            .layoutPriority(1)
                    }
                    .accessibilityElement(children: .combine)
                }
                Text(kart.anlam)
                    .font(Tema.Yazi.arayuz(olcu.anlam))
                    .foregroundStyle(Tema.AcikKart.murekkep)
                    .fixedSize(horizontal: false, vertical: true)
            }
            YuruyusCevapDugmeleri(cevapla: cevapla)
        }
    }
}

/// Soru adımı: soru, ipucu ve "Göster".
struct YuruyusSoruBlogu: View {
    let soru: String
    let ipucu: String
    let olcu: YuruyusOlcu
    let goster: () -> Void

    var body: some View {
        VStack(spacing: olcu.aralik) {
            VStack(spacing: 10) {
                Text(soru)
                    .font(Tema.Yazi.baslik(olcu.soru, agirlik: 600))
                    .foregroundStyle(Tema.AcikKart.murekkep)
                Text(ipucu)
                    .font(Tema.Yazi.arayuz(14))
                    .foregroundStyle(Tema.AcikKart.soluk)
            }
            .fixedSize(horizontal: false, vertical: true)
            .accessibilityElement(children: .combine)
            YuruyusDugmesi(baslik: "Göster", tur: .murekkep, yaziBoyutu: 16, yatayPay: 30, eylem: goster)
                .help("Göster (boşluk)")
        }
    }
}

/// Cevabın iki düğmesi; sığmazsa alt alta.
struct YuruyusCevapDugmeleri: View {
    let cevapla: (Bool) -> Void

    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 10) { dugmeler }
            VStack(spacing: 10) { dugmeler }
        }
    }

    @ViewBuilder
    private var dugmeler: some View {
        // Çift tıklamanın ikincisi cevap sayılmaz: "Göster"in yerine gelen düğmeye düşmüştür
        // (süzgeç `YuruyusGorunumu.dugmeyleCevapla`'da).
        YuruyusDugmesi(baslik: "Az sonra tekrar", tur: .acik, yatayPay: 22) {
            cevapla(false)
        }
        .help("Az sonra tekrar (←)")
        YuruyusDugmesi(baslik: "Hatırladım, lambayı yak", simge: "lightbulb.fill", simgeRengi: AksamRenkleri.yanik,
                       tur: .murekkep) {
            cevapla(true)
        }
        .help("Hatırladım, lambayı yak (↩ ya da →)")
    }
}

/// Kartın üstündeki 13 pt yarı kalın yer satırı ("a/an sırasında bir ev"); solunda yer simgesi
/// (sıralarda ve köşe başında renk dilinde).
private struct YerSatiri: View {
    let soru: YuruyusSorusu

    var body: some View {
        HStack(spacing: 6) {
            Image(systemName: soru.yerSimgesi)
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(yerRengi(soru.yerVurgusu))
                .accessibilityHidden(true)
            Text(soru.yerSatiri)
                .font(Tema.Yazi.arayuz(13, .semibold))
                .foregroundStyle(Tema.AcikKart.soluk)
        }
        .accessibilityElement(children: .combine)
    }
}

/// 240 pt resim, 6 pt halka (`#3A3430`). Kelimeden yönünde soru sırasında resmin yerinde aynı boyutta
/// krem daire içinde kelime, sesten yönünde büyük ses düğmesi durur. Cevapta resim (yay ile) belirir, halka
/// yanık amber olur ve arkasında 50 pt amber ışık yanar.
private struct ResimAlani: View {
    let kart: YuruyusKarti
    let gosterildi: Bool
    let olcu: YuruyusOlcu
    /// Resmin VoiceOver adı ("Bu teknenin resmi").
    let resimEtiketi: String
    let sesCal: (String) -> Bool
    let sesVar: Bool
    @Environment(\.accessibilityReduceMotion) private var hareketiAzalt

    var body: some View {
        let alan = olcu.resimAlani
        ZStack {
            // `0 0 50px 12px rgba(255,211,122,0.6)`
            Circle()
                .fill(AksamRenkleri.amberIsilti(0.6))
                .frame(width: alan + 24, height: alan + 24)
                .blur(radius: 25)
                .opacity(gosterildi ? 1 : 0)
                .accessibilityHidden(true)
            Circle()
                .fill(gosterildi ? AksamRenkleri.yanik : AksamRenkleri.resimHalkasi)
                .frame(width: alan, height: alan)
                .accessibilityHidden(true)
            ic
                .frame(width: olcu.resim, height: olcu.resim)
        }
        .frame(width: alan, height: alan)
    }

    @ViewBuilder
    private var ic: some View {
        if kart.yon == .resimden || gosterildi {
            SVGResmi(kart.resim, boyut: olcu.resim, cerceve: false)
                .accessibilityElement()
                .accessibilityLabel(Text(resimEtiketi))
                .accessibilityAddTraits(.isImage)
                .transition(hareketiAzalt ? .opacity : .scale(scale: 0.6).combined(with: .opacity))
        } else if kart.yon == .sesten {
            SesDairesi(kart: kart, olcu: olcu, sesVar: sesVar, sesCal: sesCal)
                .transition(.opacity)
        } else {
            KelimeDairesi(kart: kart, olcu: olcu)
                .transition(.opacity)
        }
    }
}

/// Kelimeden yönünün sorusu: krem daire içinde kelime (Fraunces 44). "a/an" / "some" çipi burada yok:
/// o, göster adımının yanıtıdır.
private struct KelimeDairesi: View {
    let kart: YuruyusKarti
    let olcu: YuruyusOlcu

    var body: some View {
        ZStack {
            Circle().fill(AksamRenkleri.krem)
            Text(verbatim: kart.lemma)
                .font(Tema.Yazi.baslik(olcu.kelime, agirlik: 650))
                .foregroundStyle(Tema.AcikKart.murekkep)
                .lineLimit(1)
                .minimumScaleFactor(0.5)
                .frame(width: olcu.resim * 0.82)
                .environment(\.locale, ingilizceYerel)
        }
        .accessibilityElement(children: .combine)
    }
}

/// Sesten yönünün sorusu (§5.6): resmin yerinde krem daire, ortasında büyük mürekkep ses düğmesi; resim de
/// yazı da gizli. Kelime kart gelince bir kez kendiliğinden çalınır (`YuruyusGorunumu.sestenKendiliginden`:
/// durum `ViewThatFits`'in üstünde, düzen değişince yeniden çalmaz); düğme yeniden okur. Ses bu arada
/// kaldırıldıysa simge susar ve "Göster" yine açıktır. Kart ilerleyince ya da yürüyüşten çıkınca ses
/// `UygulamaDurumu`'nda kesilir; burada `onDisappear` yok (düzen değişiminde süren sesi kesmesin).
private struct SesDairesi: View {
    let kart: YuruyusKarti
    let olcu: YuruyusOlcu
    let sesVar: Bool
    let sesCal: (String) -> Bool
    @State private var tetik = 0
    @Environment(\.accessibilityReduceMotion) private var hareketiAzalt

    var body: some View {
        ZStack {
            Circle().fill(AksamRenkleri.krem)
                .accessibilityHidden(true)
            Button(action: cal) {
                Image(systemName: sesVar ? "speaker.wave.2.fill" : "speaker.slash.fill")
                    .font(.system(size: olcu.sesSimgesi, weight: .semibold))
                    .foregroundStyle(AksamRenkleri.krem)
                    .symbolEffect(.bounce, value: tetik)
                    .frame(width: olcu.sesDugmesi, height: olcu.sesDugmesi)
                    .background(Tema.AcikKart.murekkep, in: Circle())
                    .shadow(color: Color.black.opacity(0.25), radius: 10, y: 6)
                    .contentShape(Circle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(Text(sesVar ? "Kelimeyi dinle" : "İngilizce ses yok"))
            .help(sesVar ? "Kelimeyi yeniden dinle" : "İngilizce ses yüklü değil")
        }
    }

    private func cal() {
        if sesCal(kart.lemma) && !hareketiAzalt { tetik &+= 1 }
    }
}

/// Yürüyüş bitti: kartın yerinde Fraunces 28 kalan metni ve "Kasabaya dön" mürekkep kapsül.
private struct BittiKarti: View {
    let metin: String
    let olcu: YuruyusOlcu
    let don: () -> Void

    var body: some View {
        VStack(spacing: 22) {
            Text(metin)
                .font(Tema.Yazi.baslik(28, agirlik: 600))
                .foregroundStyle(Tema.AcikKart.murekkep)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
            // Son karttaki "Hatırladım"a çift tıklamanın ikincisi buraya düşer: yürüyüşten çıkarmaz.
            YuruyusDugmesi(baslik: "Kasabaya dön", simge: "house.fill", simgeRengi: AksamRenkleri.krem,
                           tur: .murekkep) {
                if !ciftTiklamaninDevami() { don() }
            }
            .help("Kasabaya dön (↩)")
        }
        .padding(.vertical, 40)
        .padding(.horizontal, 30)
        .frame(maxWidth: .infinity)
        .modifier(YuruyusCami())
        .accessibilityElement(children: .contain)
    }
}

// MARK: - Düğmeler

/// 52 pt kapsül: mürekkep (krem yazı) ya da açık (beyaz %90, mürekkep yazı). Fareyle üstünde hafif
/// açılır, basılınca küçülür ("Hareketi azalt"ta yalnız ton).
struct YuruyusDugmesi: View {
    enum Tur { case murekkep, acik }

    let baslik: String
    var simge: String? = nil
    var simgeRengi: Color = .clear
    let tur: Tur
    var yaziBoyutu: CGFloat = 15
    var yatayPay: CGFloat = 26
    let eylem: () -> Void

    var body: some View {
        Button(action: eylem) {
            HStack(spacing: 8) {
                if let simge {
                    Image(systemName: simge)
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(simgeRengi)
                        .accessibilityHidden(true)
                }
                Text(baslik)
                    .font(Tema.Yazi.arayuz(yaziBoyutu, tur == .murekkep ? .semibold : .medium))
                    .foregroundStyle(tur == .murekkep ? AksamRenkleri.krem : Tema.AcikKart.murekkep)
                    .lineLimit(1)
                    .fixedSize()
            }
            .padding(.horizontal, yatayPay)
            .frame(height: YuruyusOlcu.dugme)
        }
        .buttonStyle(KapsulBicimi(tur: tur))
    }
}

private struct KapsulBicimi: ButtonStyle {
    let tur: YuruyusDugmesi.Tur

    func makeBody(configuration: Configuration) -> some View {
        KapsulGovdesi(configuration: configuration, tur: tur)
    }

    private struct KapsulGovdesi: View {
        let configuration: ButtonStyleConfiguration
        let tur: YuruyusDugmesi.Tur
        @State private var ustunde = false
        @Environment(\.accessibilityReduceMotion) private var hareketiAzalt

        var body: some View {
            let basili = configuration.isPressed
            configuration.label
                .background(tur == .murekkep ? Tema.AcikKart.murekkep : Color.white.opacity(0.9), in: Capsule())
                .overlay {
                    Capsule()
                        .fill((tur == .murekkep ? Color.white : Tema.AcikKart.murekkep)
                            .opacity(basili ? 0.1 : (ustunde ? 0.06 : 0)))
                        .allowsHitTesting(false)
                }
                .contentShape(Capsule())
                .scaleEffect(basili && !hareketiAzalt ? 0.97 : 1)
                .onHover { ustunde = $0 }
                .animation(Tema.Hareket.dokunus, value: ustunde)
                .animation(Tema.Hareket.dokunus, value: basili)
        }
    }
}

/// Yürüyüş sürerken altta: 14 pt amber bağlantı (üstüne gelince `#FFE7AE`); Esc aynı işi yapar.
private struct KasabayaDonBaglantisi: View {
    let eylem: () -> Void

    var body: some View {
        Button(action: eylem) {
            Text("Kasabaya dön · kalanlar yarına kalır, sorun değil")
                .font(Tema.Yazi.arayuz(14))
                .underline()
        }
        .buttonStyle(BaglantiBicimi())
        // Odak nerede olursa olsun Esc; görünümün `onKeyPress(.escape)`'i de (bitiş ekranında bağlantı yok)
        // aynı tuşu alabilir: `don` en çok bir kez çalışır.
        .keyboardShortcut(.cancelAction)
        .help("Kasabaya dön (Esc)")
    }
}

private struct BaglantiBicimi: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        BaglantiGovdesi(configuration: configuration)
    }

    private struct BaglantiGovdesi: View {
        let configuration: ButtonStyleConfiguration
        @State private var ustunde = false

        var body: some View {
            configuration.label
                .foregroundStyle(ustunde || configuration.isPressed ? AksamRenkleri.lambaIsigi : AksamRenkleri.yanik)
                .opacity(configuration.isPressed ? 0.8 : 1)
                .padding(.vertical, 4)
                .contentShape(Rectangle())
                .onHover { ustunde = $0 }
                .animation(Tema.Hareket.dokunus, value: ustunde)
                .animation(Tema.Hareket.dokunus, value: configuration.isPressed)
        }
    }
}
#endif
