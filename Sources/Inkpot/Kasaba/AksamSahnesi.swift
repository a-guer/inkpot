#if os(macOS)
import AppKit
import InkpotCore
import SwiftUI

// MARK: - Ortak akşam parçaları (Kasaba ve Akşam yürüyüşü, R2-17)

/// Akşam renkleri: kasabanın alacakaranlık paleti (§5.5) ve yürüyüşle ortak ışık, cam ve yazı renkleri.
/// Görünümden bağımsızdır: kasaba ve yürüyüş her zaman akşamdır.
@MainActor
enum AksamRenkleri {
    // Gök: koyu çivitten ufuktaki sıcak ışığa.
    static let gok0 = renk(0x141433)
    static let gok24 = renk(0x25265A)
    static let gok37 = renk(0x4A3F78)
    static let gok45 = renk(0x9A6283)
    static let gok50 = renk(0xE08F6E)
    static let gok52 = renk(0xF6C27F)

    // Deniz, liman ve rıhtımlar
    /// Liman ağzının ötesindeki açık deniz: ufukta ışığı yansıtır, yakında morarır.
    static let denizUfuk = renk(0xE9A57E)
    static let denizAlt = renk(0x6C5A88)
    static let ufukCizgisi = renk(0xFFE2B0, 0.75)
    static let rihtimUst = renk(0x5E4E52)
    static let rihtimAlt = renk(0x2B2530)
    static let rihtimDerzi = renk(0x000000, 0.20)
    /// Rıhtım taşlarının ton farkı: bazı taşlar hafif açık, bazıları hafif koyu.
    static let rihtimTasiAcik = renk(0xFFF4D6, 0.045)
    static let rihtimTasiKoyu = renk(0x000000, 0.08)
    static let rihtimKenari = renk(0xB39C87)
    static let rihtimDuvari = renk(0x241F2E)
    static let babaRengi = renk(0x1C1820)
    static let suUst = renk(0x7A6390)
    static let suOrta = renk(0x3B3F70)
    static let suAlt = renk(0x182044)
    static let dalga = renk(0xFFF4D6, 0.16)
    static let isikYolu = renk(0xF6C27F)
    static let siluet = renk(0x2A2446)

    // Işık
    static let yanik = renk(0xFFD37A)
    static let lambaIsigi = renk(0xFFE7AE)
    static let sonuk = renk(0x24222A)
    static let krem = renk(0xFFF4D6)
    static let taramaYesili = renk(0x4F9D69)
    /// Hilal ve ışıltısı.
    static let ay = renk(0xFFF3D2)
    static let ayIsiltisi = renk(0xFFE6B8, 0.30)
    static let fenerDiregi = renk(0x1A1720)
    /// Fener, tezgâh ampulü ve parıltı ışıltısı (`rgba(255,211,122,…)`).
    static func amberIsilti(_ alfa: Double) -> Color { renk(0xFFD37A, alfa) }

    // Binalar
    /// Bitişik nizam evlerin tuğla paleti (dokuz ton); `KasabaOgesi.renk` buna sıradır.
    static let tuglalar: [Color] = ([0x9C4A33, 0x7E3A2C, 0xB0603F, 0x8C5A3C, 0x6B3A30, 0xA8563A, 0x5E4034,
                                     0xB87452, 0x7C4A3E] as [UInt32]).map { renk($0) }
    /// Dükkân cephelerinin boya paleti (dokuz ton).
    static let dukkanlar: [Color] = ([0x2F5E4E, 0x2F3E57, 0x6E2A35, 0x2E5D66, 0x2A2D33, 0x8A6A2E, 0x4E3550,
                                      0x55603A, 0x46505E] as [UInt32]).map { renk($0) }
    static let cati = renk(0x3A3846)
    static let catiAcik = renk(0x55536A)
    static let baca = renk(0x6E3E30)
    static let bacaUcu = renk(0xB0603F)
    static let silme = renk(0xE6DCC8)
    static let kapi = renk(0x221C1A)
    static let vitrinCami = renk(0xFFE3A6)
    static let vitrinCamiSonuk = renk(0x3A3640)
    static let raf = renk(0x7A5236)
    static let kavanozlar: [Color] = ([0xC8553D, 0x5B8E7D, 0xE0B04A, 0x6A7FB5, 0xD98C5F] as [UInt32]).map { renk($0) }
    static let resimZemini = renk(0xF4EFE6)
    static let sonukHalka = renk(0x2E2A2A)
    static let golge = renk(0x000000, 0.22)

    // Tekneler ve pazar
    static let tekneHalkasi = renk(0xE9DCC4)
    static let tekneGovdeleri: [Color] = ([0x2F4E6E, 0x8E3B32, 0x2F5E4E, 0xE6DCC8, 0x3A3A48] as [UInt32]).map { renk($0) }
    static let tekneSeridi = renk(0xF4EFE6)
    static let tekneAlti = renk(0x15141C)
    static let direk = renk(0x3A2A22)
    static let yelken = renk(0xEFE6D2)
    static let suCizgisi = renk(0xFFF4D6, 0.28)
    static let tenteler: [Color] = ([0xB8433A, 0x2F6E5A, 0x2F5E8E, 0xC08A2E] as [UInt32]).map { renk($0) }
    static let tezgahTahtasi = renk(0x8C5A3C)
    static let tezgahUstu = renk(0xA47A5E)
    static let tezgahOnu = renk(0x5B3A33)
    static let kasa = renk(0x6E4A30)
    static let iskeleUst = renk(0x9A7458)
    static let iskeleAlt = renk(0x6A4C3A)
    static let iskeleOnu = renk(0x3A2A24)

    // Etiketler
    static let etiketYanikZemin = renk(0xFFF8E8, 0.92)
    static let etiketYanikYazi = renk(0x23302A)
    static let etiketSonukZemin = renk(0x0E121E, 0.72)
    static let etiketSonukYazi = renk(0xCFC8BA)
    /// "Saydamlığı azalt"ta etiket ve bayrak zeminleri opak.
    static let etiketYanikZeminOpak = renk(0xFFF8E8)
    static let etiketSonukZeminOpak = renk(0x1A1E2A)

    // Cam ve yazı
    /// Akşam camı tonu (`rgba(18,24,42,0.45)`): üst çipler.
    static let camTonu = renk(0x12182A, 0.45)
    static let murekkep = renk(0x23302A)
    static let yazi = renk(0xF3EEE4)
    static let soluk = renk(0xE8E2D6)

    /// Kasaba karanlığının örtüsü (`#0A0F1E`, saydamlığı `kasabaKaranligi`).
    static let ortu = renk(0x0A0F1E)

    /// Kasabanın gök degradesi: alacakaranlık ve ufkun (%52,2) altında rıhtım taşı.
    static let kasabaGokDuraklari: [Gradient.Stop] = [
        .init(color: gok0, location: 0), .init(color: gok24, location: 0.24), .init(color: gok37, location: 0.37),
        .init(color: gok45, location: 0.455), .init(color: gok50, location: 0.50), .init(color: gok52, location: 0.522),
        .init(color: rihtimUst, location: 0.523), .init(color: rihtimAlt, location: 1),
    ]

    static func renk(_ h: UInt32, _ alfa: CGFloat = 1) -> Color { Color(nsColor: NSColor(onaltilik: h, alfa: alfa)) }
}

/// Degrade gök, ay ve yıldızlar (tam pencere). Durakları dışarıdan alır: kasaba ufku %52'de rıhtıma
/// geçer, yürüyüş kendi duraklarını verir. Kasaba akşamdır: dolunay yerine hilal ve az yıldız.
struct YildizliGok: View {
    enum AyBicimi { case yok, dolunay, hilal }

    let duraklar: [Gradient.Stop]
    var ay: AyBicimi = .dolunay
    var yildizlar: [CGPoint] = YildizliGok.yildizYerleri
    /// Kabuk ve çipler hilalin yerini belirler (`GecePayi.ayOrtasi`).
    @Environment(\.gecePayi) private var pay

    /// Tuvaldeki on bir yıldız (1440×900 pencerede: sol 380, üst 46 ve gölge kaydırmaları), oran olarak.
    static let yildizYerleri: [CGPoint] = ([
        (380, 46), (520, 98), (680, 60), (800, 142), (940, 76), (1070, 166), (1140, 54), (1280, 116),
        (440, 196), (610, 236), (1360, 206),
    ] as [(CGFloat, CGFloat)]).map { CGPoint(x: $0.0 / 1440, y: $0.1 / 900) }
    /// Alacakaranlıkta yalnız göğün koyu üst kısmındaki birkaç yıldız.
    static let aksamYildizlari: [CGPoint] = ([
        (420, 40), (610, 92), (760, 34), (930, 70), (1110, 118), (1250, 44), (1370, 150),
    ] as [(CGFloat, CGFloat)]).map { CGPoint(x: $0.0 / 1440, y: $0.1 / 900) }
    /// Ay: 58 pt, pencerenin sağından 150, üstünden 74 pt.
    static let ayCapi: CGFloat = 58
    static let aySagi: CGFloat = 150
    static let ayUstu: CGFloat = 74

    var body: some View {
        ZStack(alignment: .topLeading) {
            LinearGradient(stops: duraklar, startPoint: .top, endPoint: .bottom)
            if !yildizlar.isEmpty {
                Canvas { ctx, boyut in
                    for (i, p) in yildizlar.enumerated() {
                        // Hafif boy ve parlaklık farkı: düz bir ızgara gibi durmasın.
                        let c: CGFloat = i.isMultiple(of: 3) ? 2.5 : 2
                        let r = CGRect(x: p.x * boyut.width, y: p.y * boyut.height, width: c, height: c)
                        ctx.fill(Path(ellipseIn: r), with: .color(AksamRenkleri.krem.opacity(i.isMultiple(of: 2) ? 1 : 0.7)))
                    }
                }
            }
            switch ay {
            case .yok: EmptyView()
            case .dolunay:
                GeometryReader { g in
                    Dolunay().position(x: g.size.width - Self.aySagi - Self.ayCapi / 2, y: Self.ayUstu + Self.ayCapi / 2)
                }
            case .hilal:
                GeometryReader { g in
                    Hilal().position(x: g.size.width - Self.aySagi - 10, y: pay.ayOrtasi)
                }
            }
        }
        .accessibilityHidden(true)
    }
}

/// Krem dolunay ve geniş, yumuşak ışıltısı (yürüyüş; `box-shadow: 0 0 70px 24px`).
private struct Dolunay: View {
    var body: some View {
        let c = YildizliGok.ayCapi
        ZStack {
            Circle()
                .fill(AksamRenkleri.renk(0xFFECBE, 0.28))
                .frame(width: c + 48, height: c + 48)
                .blur(radius: 35)
            Circle()
                .fill(RadialGradient(colors: [AksamRenkleri.renk(0xFFFBEA), AksamRenkleri.renk(0xF6E7B8)],
                                     center: UnitPoint(x: 0.38, y: 0.38), startRadius: 0, endRadius: c * 0.62))
                .frame(width: c, height: c)
        }
    }
}

/// İnce akşam hilali (30 pt) ve hafif ışıltısı.
private struct Hilal: View {
    static let cap: CGFloat = 30

    var body: some View {
        let c = Self.cap
        ZStack {
            Circle()
                .fill(AksamRenkleri.ayIsiltisi)
                .frame(width: c + 30, height: c + 30)
                .blur(radius: 18)
            Canvas { ctx, b in
                let dis = Path(ellipseIn: CGRect(origin: .zero, size: b))
                let ic = Path(ellipseIn: CGRect(x: b.width * 0.3, y: -b.height * 0.12, width: b.width, height: b.height))
                ctx.fill(dis.subtracting(ic), with: .color(AksamRenkleri.ay))
            }
            .frame(width: c, height: c)
            .rotationEffect(.degrees(-18))
        }
    }
}

// MARK: - Fener yerleri

/// Rıhtım fenerleri: her rıhtımda üç fener, su kenarının biraz gerisinde (rıhtımda), sabit derinliklerde.
/// Yerleri liman geometrisinden (`KasabaLimani`): içerik alanına göre.
enum RihtimFenerleri {
    /// Fenerlerin ölçeği (`k`); tabanları `liman.taban(k)`.
    static let olcekler: [Double] = [1.02, 0.64, 0.33]

    /// İçerik alanında fener yerleri: (x, taban, ölçek), önce sol rıhtım.
    static func yerler(_ liman: KasabaLimani) -> [(x: CGFloat, taban: CGFloat, s: CGFloat)] {
        let orta = liman.genislik / 2
        let pay = 0.012 * liman.genislik
        var l: [(x: CGFloat, taban: CGFloat, s: CGFloat)] = []
        for yon in [-1.0, 1.0] {
            for k in olcekler {
                l.append((CGFloat(orta + yon * (liman.kenar(k) + pay * k)), CGFloat(liman.taban(k)), CGFloat(0.93 * k)))
            }
        }
        return l
    }
}

// MARK: - Kasaba sahnesi (hareketsiz katman)

/// Kasabanın tam pencere zemini: alacakaranlık göğü, hilal, birkaç yıldız, ufuktaki şehir (siluet ve
/// yanan pencereler), liman ağzının ötesinde açık deniz, iki rıhtım (taş derzleri, rıhtım duvarı, kenar
/// taşı, babalar) ve aralarındaki liman suyu (perspektif dalgaları, akşam ışığının yolu, yanık
/// pencerelerin yansıması). Binalar, tekneler ve pazar iskelesi bunun önünde `KasabaGorunumu`'nde
/// çizilir. Tek bir `Canvas`: girdileri değişmedikçe yeniden çizilmez (yürürken değişmez).
///
/// Liman geometrisi çekirdekten (`KasabaDuzeni.liman`): bütün yanal ölçüler tek kaçış noktasına
/// (`ufuk`, içerik ortası) orantılıdır; tekneler suda, binalar rıhtımda kalır. Kasaba karanlığının
/// örtüsünü yalnız kenar çubuğunun arkasındaki şeride çizer; içerik alanının örtüsü binaların üstünde
/// `KasabaGorunumu`'ndedir.
struct KasabaSahnesi: View {
    /// İçerik alanının pencere solundan uzaklığı (kenar çubuğu ve payları).
    let icerikSolu: CGFloat
    /// Uzak şehrin yanan pencere sayısı (`Sehir.yananSayi`).
    let yananPencere: Int
    /// Kasaba karanlığı (`kasabaKaranligi`, en çok 0,25).
    let karanlik: Double

    var body: some View {
        ZStack(alignment: .topLeading) {
            YildizliGok(duraklar: AksamRenkleri.kasabaGokDuraklari, ay: .hilal, yildizlar: YildizliGok.aksamYildizlari)
            Canvas { ctx, boyut in
                let t0 = ContinuousClock.now
                Self.sehir(&ctx, boyut, yanan: yananPencere)
                let icerik = CGRect(x: icerikSolu, y: 0, width: max(0, boyut.width - icerikSolu), height: boyut.height)
                Self.deniz(&ctx, boyut, icerik: icerik)
                Self.liman(ctx, icerik)
                if karanlik > 0 {
                    ctx.fill(Path(CGRect(x: 0, y: 0, width: icerikSolu, height: boyut.height)),
                             with: .color(AksamRenkleri.ortu.opacity(karanlik)))
                }
                // Taş döşeme ve fener haleleri eklendi (12b): sahnenin çizim süresi ekran günlüğünde.
                if Baslatma.simdiki.ekranModu {
                    FileHandle.standardError.write(Data(("ekran: kasaba sahnesi çizim "
                        + "\(CizimOlcumu.ms(ContinuousClock.now - t0)) ms \(Int(boyut.width))×\(Int(boyut.height))\n").utf8))
                }
            }
        }
        .accessibilityHidden(true)
    }

    // MARK: Uzak şehir

    /// Tuvaldeki siluet yolunun köşeleri (`viewBox 0 0 1440 120`).
    static let siluetKoseleri: [CGPoint] = ([
        (0, 120), (0, 92), (60, 92), (60, 78), (80, 66), (100, 78), (100, 96), (150, 96), (150, 70), (170, 70),
        (170, 58), (190, 58), (190, 70), (210, 70), (210, 100), (280, 100), (280, 84), (300, 72), (320, 84),
        (320, 104), (420, 104), (420, 88), (440, 88), (440, 76), (452, 64), (464, 76), (464, 92), (520, 92),
        (520, 96), (600, 96), (600, 60), (612, 60), (612, 30), (620, 4), (628, 30), (628, 60), (640, 60),
        (640, 96), (700, 96), (700, 80), (720, 66), (740, 80), (740, 98), (820, 98), (820, 86), (840, 86),
        (840, 74), (860, 74), (860, 86), (880, 86), (880, 102), (980, 102), (980, 82), (1000, 70), (1020, 82),
        (1020, 100), (1100, 100), (1100, 74), (1116, 74), (1116, 62), (1132, 62), (1132, 74), (1148, 74),
        (1148, 98), (1240, 98), (1240, 86), (1260, 72), (1280, 86), (1280, 104), (1360, 104), (1360, 90),
        (1440, 90), (1440, 120),
    ] as [(CGFloat, CGFloat)]).map { CGPoint(x: $0.0, y: $0.1) }

    /// Körfezin karşı kıyısındaki şehir: siluet ufka oturur; ilk taramada bilinen kelimeler yanan pencereleridir.
    static func sehir(_ ctx: inout GraphicsContext, _ b: CGSize, yanan: Int) {
        // Siluet pencerede üst 352, yükseklik 120 (900'lük pencereye oranlı), tam genişlik.
        let sx = b.width / 1440, sy = b.height / 900
        var yol = Path()
        yol.addLines(siluetKoseleri.map { CGPoint(x: $0.x * sx, y: (352 + $0.y) * sy) })
        yol.closeSubpath()
        ctx.fill(yol, with: .color(AksamRenkleri.siluet))
        // Yanan pencereler: `SehirPenceresi` bütün pencereye oranlıdır (merkez); tuvaldeki 4×5'lik kare.
        guard yanan > 0 else { return }
        let w = 4 * sx, h = 5 * sy
        var pencereler = Path()
        for p in Sehir.pencereler().prefix(yanan) {
            pencereler.addRect(CGRect(x: p.x * b.width - w / 2, y: p.y * b.height - h / 2, width: w, height: h))
        }
        ctx.fill(pencereler, with: .color(AksamRenkleri.yanik.opacity(0.8)))
    }

    // MARK: Deniz

    /// Ufuktan liman ağzına açık deniz (tam pencere genişliği): ışığı yansıtan degrade ve ince ufuk çizgisi.
    static func deniz(_ ctx: inout GraphicsContext, _ b: CGSize, icerik r: CGRect) {
        let liman = KasabaDuzeni.liman(genislik: Double(max(1, r.width)), yukseklik: Double(max(1, r.height)))
        let ufuk = CGFloat(liman.ufuk), agiz = CGFloat(liman.taban(KasabaLimani.agizOlcegi))
        // Rıhtımlar ağızda başlar: deniz bir nokta altına taşar, arada boşluk kalmasın.
        ctx.fill(Path(CGRect(x: 0, y: ufuk - 0.5, width: b.width, height: agiz - ufuk + 1.5)),
                 with: .linearGradient(Gradient(colors: [AksamRenkleri.denizUfuk, AksamRenkleri.denizAlt]),
                                       startPoint: CGPoint(x: 0, y: ufuk), endPoint: CGPoint(x: 0, y: agiz)))
        var cizgi = Path()
        cizgi.move(to: CGPoint(x: 0, y: ufuk)); cizgi.addLine(to: CGPoint(x: b.width, y: ufuk))
        ctx.stroke(cizgi, with: .color(AksamRenkleri.ufukCizgisi), lineWidth: 1)
        // Batan güneşin denizdeki ışığı: içerik ortasında, ufka yapışık geniş parıltı.
        let orta = r.midX
        var parilti = ctx
        parilti.addFilter(.blur(radius: 6))
        parilti.fill(Path(ellipseIn: CGRect(x: orta - 0.16 * r.width, y: ufuk - 2, width: 0.32 * r.width, height: agiz - ufuk + 3)),
                     with: .color(AksamRenkleri.isikYolu.opacity(0.35)))
    }

    // MARK: Liman

    static func liman(_ cizim: GraphicsContext, _ r: CGRect) {
        guard r.width > 0, r.height > 0 else { return }
        // Kopya bağlam içerik alanına kırpılır: derzler kenar çubuğunun arkasına taşmaz.
        var ctx = cizim
        ctx.clip(to: Path(r))
        let L = KasabaDuzeni.liman(genislik: Double(r.width), yukseklik: Double(r.height))
        let orta = r.midX
        let sy = r.height / 900
        let olcek = min(r.width / 1190, sy)
        let ufuk = r.minY + CGFloat(L.ufuk)
        let kAgiz = KasabaLimani.agizOlcegi
        let kAlt = L.olcek(y: Double(r.height)) + 0.02
        func y(_ k: Double) -> CGFloat { r.minY + CGFloat(L.taban(k)) }
        func x(_ yon: CGFloat, _ k: Double, ek: Double = 0) -> CGFloat { orta + yon * CGFloat((L.yariGenislik + ek) * k) }
        /// Rıhtım duvarının su çizgisi: kenarın `duvar·k` altında (yine kaçış noktasından geçen bir doğru).
        let duvar = 14 * Double(sy)
        func suY(_ k: Double) -> CGFloat { y(k) + CGFloat(duvar * k) }

        // Rıhtımlar: içerik kenarından su kenarına, ağızdan pencerenin altına.
        let rihtim = GraphicsContext.Shading.linearGradient(
            Gradient(colors: [AksamRenkleri.rihtimUst, AksamRenkleri.rihtimAlt]),
            startPoint: CGPoint(x: 0, y: ufuk), endPoint: CGPoint(x: 0, y: r.maxY))
        var rihtimlar = Path()
        for yon in [-1, 1] as [CGFloat] {
            let dis = yon < 0 ? r.minX : r.maxX
            var p = Path()
            p.addLines([CGPoint(x: dis, y: y(kAgiz)), CGPoint(x: x(yon, kAgiz), y: y(kAgiz)),
                        CGPoint(x: x(yon, kAlt), y: y(kAlt)), CGPoint(x: dis, y: y(kAlt))])
            p.closeSubpath()
            ctx.fill(p, with: rihtim)
            rihtimlar.addPath(p)
        }

        // Taş döşeme: rıhtım kenarından sıra evlerinin cephe çizgisine (`(581·sx − 162,4·sy)·k`; ötesi
        // binaların arkası, çizilmez). Derinlik adımlarında enine derzler; her sırada kaçış noktasına koşan
        // taş derzleri, sıralar şaşırtmalı (yarım taş kayar). Bazı taşlar hafif açık ya da koyu (kararlı).
        // Sıra yüksekliği 3 pt'nin altına inince (ufka yakın) yalnız enine derz. Taşlar ve derzler doğrudan
        // üç ortak yola eklenir.
        var derz = Path(), acik = Path(), koyu = Path()
        let tasEni = 0.34
        let sxSahne = Double(r.width) / 1190
        let cephe = max(0, (581 * sxSahne - 162.4 * Double(sy)) / L.yariGenislik - 1)
        func tasKosesi(_ yon: CGFloat, _ k: Double, _ u: Double) -> CGPoint {
            CGPoint(x: x(yon, k, ek: L.yariGenislik * u), y: y(k))
        }
        /// Bir taşın dörtgeni ortak yola doğrudan eklenir (taş başına geçici yol yok).
        func tasEkle(_ yol: inout Path, _ yon: CGFloat, _ yakin: Double, _ uzak: Double, _ u0: Double, _ u1: Double) {
            yol.move(to: tasKosesi(yon, yakin, u0))
            yol.addLine(to: tasKosesi(yon, yakin, u1))
            yol.addLine(to: tasKosesi(yon, uzak, u1))
            yol.addLine(to: tasKosesi(yon, uzak, u0))
            yol.closeSubpath()
        }
        var k = kAlt
        var sira = 0
        while k > kAgiz {
            let kUzak = max(kAgiz, k * 0.84)
            for yon in [-1, 1] as [CGFloat] {
                derz.move(to: tasKosesi(yon, k, 0))
                derz.addLine(to: tasKosesi(yon, k, cephe))
                guard y(k) - y(kUzak) >= 3 else { continue }
                var u = sira.isMultiple(of: 2) ? 0 : -tasEni / 2
                var j = 0
                while u < cephe {
                    let u0 = max(0, u), u1 = min(cephe, u + tasEni)
                    if u > 0 {
                        derz.move(to: tasKosesi(yon, k, u))
                        derz.addLine(to: tasKosesi(yon, kUzak, u))
                    }
                    let ton = (sira * 31 + j * 17 + (yon < 0 ? 0 : 7)) % 9
                    if ton == 0 {
                        tasEkle(&acik, yon, k, kUzak, u0, u1)
                    } else if ton == 4 {
                        tasEkle(&koyu, yon, k, kUzak, u0, u1)
                    }
                    u += tasEni
                    j += 1
                }
            }
            k = kUzak
            sira += 1
            if kUzak <= kAgiz { break }
        }
        ctx.fill(acik, with: .color(AksamRenkleri.rihtimTasiAcik))
        ctx.fill(koyu, with: .color(AksamRenkleri.rihtimTasiKoyu))
        ctx.stroke(derz, with: .color(AksamRenkleri.rihtimDerzi), lineWidth: max(0.5, 1.1 * olcek))

        // Fenerlerin dibinde taşa düşen sıcak ışık (fenerler `KasabaGorunumu`'nde, aynı yerlerde): basık
        // radyal hale, yalnız rıhtımın üstünde.
        var havuz = ctx
        havuz.clip(to: rihtimlar)
        for f in RihtimFenerleri.yerler(L) {
            let R = 78 * sy * f.s
            var c = havuz
            c.translateBy(x: r.minX + f.x, y: r.minY + f.taban)
            c.scaleBy(x: 1, y: 0.3)
            c.fill(Path(ellipseIn: CGRect(x: -R, y: -R, width: 2 * R, height: 2 * R)),
                   with: .radialGradient(Gradient(colors: [AksamRenkleri.amberIsilti(0.34), AksamRenkleri.amberIsilti(0)]),
                                         center: .zero, startRadius: 0, endRadius: R))
        }

        // Su: iki duvarın su çizgileri arasında.
        var su = Path()
        su.addLines([CGPoint(x: x(-1, kAgiz), y: suY(kAgiz)), CGPoint(x: x(1, kAgiz), y: suY(kAgiz)),
                     CGPoint(x: x(1, kAlt), y: suY(kAlt)), CGPoint(x: x(-1, kAlt), y: suY(kAlt))])
        su.closeSubpath()
        ctx.fill(su, with: .linearGradient(
            Gradient(stops: [.init(color: AksamRenkleri.suUst, location: 0), .init(color: AksamRenkleri.suOrta, location: 0.35),
                             .init(color: AksamRenkleri.suAlt, location: 1)]),
            startPoint: CGPoint(x: 0, y: ufuk), endPoint: CGPoint(x: 0, y: r.maxY)))

        // Ağızdan gelen akşam ışığının yolu: ortada, uzakta sık ve parlak, yakında seyrek ve soluk.
        var isik = Path()
        var i = 0
        k = kAgiz * 1.15
        while k < kAlt {
            let boy = CGFloat(L.yariGenislik * k) * (0.5 - 0.25 * CGFloat(min(1, k)))
            let kay = CGFloat(L.yariGenislik * k) * 0.12 * CGFloat((i % 3) - 1)
            isik.move(to: CGPoint(x: orta + kay - boy / 2, y: suY(k)))
            isik.addLine(to: CGPoint(x: orta + kay + boy / 2, y: suY(k)))
            k *= 1.22
            i += 1
        }
        ctx.stroke(isik, with: .linearGradient(
            Gradient(colors: [AksamRenkleri.isikYolu.opacity(0.55), AksamRenkleri.isikYolu.opacity(0.08)]),
            startPoint: CGPoint(x: 0, y: ufuk), endPoint: CGPoint(x: 0, y: r.maxY)),
            style: StrokeStyle(lineWidth: max(1, 2.4 * olcek), lineCap: .round))

        // Hafif dalgalar: perspektifte sıklaşan kısa çizgiler (kararlı yerler).
        var dalga = Path()
        k = kAgiz * 1.4
        i = 0
        while k < kAlt {
            for j in 0..<3 {
                let oran: Double = ([-0.62, 0.18, 0.7] as [Double])[(i + j) % 3] + 0.1 * Double((i * 7 + j * 3) % 5 - 2)
                let cx = orta + CGFloat(L.yariGenislik * k * oran)
                let boy = CGFloat(0.09 * L.yariGenislik * k + 2)
                let yy = suY(k) + CGFloat(j) * CGFloat(9 * k) * sy
                dalga.move(to: CGPoint(x: cx - boy / 2, y: yy))
                dalga.addQuadCurve(to: CGPoint(x: cx + boy / 2, y: yy), control: CGPoint(x: cx, y: yy - 2 * CGFloat(k) * sy))
            }
            k *= 1.3
            i += 1
        }
        ctx.stroke(dalga, with: .color(AksamRenkleri.dalga), style: StrokeStyle(lineWidth: max(0.8, 1.6 * olcek), lineCap: .round))

        // Yanık pencerelerin duvar dibindeki yansıması (iki yakada, derinlik adımlarında).
        var yansima = Path()
        k = 0.95
        i = 0
        while k > kAgiz * 2 {
            for yon in [-1, 1] as [CGFloat] where (i + (yon < 0 ? 0 : 1)).isMultiple(of: 2) || k > 0.3 {
                let ic = x(yon, k) - yon * CGFloat(L.yariGenislik * k * 0.08)
                let boy = CGFloat(L.yariGenislik * k * 0.14)
                let yy = suY(k) + CGFloat(6 * k) * sy
                yansima.move(to: CGPoint(x: ic, y: yy)); yansima.addLine(to: CGPoint(x: ic - yon * boy, y: yy))
            }
            k *= 0.8
            i += 1
        }
        ctx.stroke(yansima, with: .color(AksamRenkleri.yanik.opacity(0.4)),
                   style: StrokeStyle(lineWidth: max(1, 2.6 * olcek), lineCap: .round))

        // Rıhtım duvarları (kenardan su çizgisine) ve üstlerindeki kenar taşı (genişliği k ile).
        let kenarTasi = 7 * Double(sy)
        for yon in [-1, 1] as [CGFloat] {
            var d = Path()
            d.addLines([CGPoint(x: x(yon, kAgiz), y: y(kAgiz)), CGPoint(x: x(yon, kAlt), y: y(kAlt)),
                        CGPoint(x: x(yon, kAlt), y: suY(kAlt)), CGPoint(x: x(yon, kAgiz), y: suY(kAgiz))])
            d.closeSubpath()
            ctx.fill(d, with: .color(AksamRenkleri.rihtimDuvari))
            var t = Path()
            t.addLines([CGPoint(x: x(yon, kAgiz, ek: kenarTasi), y: y(kAgiz)), CGPoint(x: x(yon, kAgiz), y: y(kAgiz)),
                        CGPoint(x: x(yon, kAlt), y: y(kAlt)), CGPoint(x: x(yon, kAlt, ek: kenarTasi), y: y(kAlt))])
            t.closeSubpath()
            ctx.fill(t, with: .linearGradient(
                Gradient(colors: [AksamRenkleri.rihtimKenari.opacity(0.75), AksamRenkleri.rihtimKenari]),
                startPoint: CGPoint(x: 0, y: ufuk), endPoint: CGPoint(x: 0, y: r.maxY)))
        }

        // Babalar: kenar taşının hemen gerisinde kısa koyu dikmeler.
        var babalar = Path()
        for kb in [0.84, 0.47, 0.26, 0.145] {
            for yon in [-1, 1] as [CGFloat] {
                let w = CGFloat(9 * kb) * sy, h = CGFloat(13 * kb) * sy
                let cx = x(yon, kb, ek: kenarTasi * 2.2)
                babalar.addRoundedRect(in: CGRect(x: cx - w / 2, y: y(kb) - h, width: w, height: h),
                                       cornerSize: CGSize(width: w / 2, height: w / 2))
            }
        }
        ctx.fill(babalar, with: .color(AksamRenkleri.babaRengi))
    }
}
#endif
