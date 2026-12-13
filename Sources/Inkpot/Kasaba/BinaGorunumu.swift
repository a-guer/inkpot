#if os(macOS)
import AppKit
import InkpotCore
import SwiftUI

// MARK: - Öğe (ev, vitrin, köşe, tekne, tezgâh)

/// Kasabada görünen tek bir öğe, kendi çerçevesinde (`KasabaOgesi.x/y/genislik/yukseklik`). Bütün ölçüler
/// öğeden gelir; burada yalnız yerleştirme ve biçimler var. Biçimler öğe başına tek bir `Canvas`'ta
/// çizilir (yüzlerce öğede de hafif). Sönük öğenin tamamı `brightness(0.55) saturate(0.55)` ile kısılır;
/// etiket ve iskele bayrağı bu süzgecin dışında kalır (okunaklı kalsın).
struct KasabaOgesiGorunumu: View {
    let oge: KasabaOgesi
    /// Fare üstünde: uzaktaki öğenin etiketi (ve bayrağı) de görünür.
    let uzerinde: Bool
    /// Ad etiketi öğeyle birlikte mi çizilir. Kasaba etiketleri bütün öğelerin üstündeki ayrı katmanda
    /// çizer (`KasabaOgesiEtiketi`): yakın bina uzaktakinin adını örtmesin (12b, "basket" "conquer"ın arkasında).
    var etiketli: Bool = true

    private var sonuk: Bool { oge.kelime.sonuk }
    private var yaziGorunur: Bool { oge.etiketHepGorunur || uzerinde }

    var body: some View {
        govde
            .compositingGroup()
            .saturation(sonuk ? 0.55 : 1)
            .colorMultiply(sonuk ? Color(white: 0.55) : .white)
            .frame(width: oge.genislik, height: oge.yukseklik)
            .overlay(alignment: .topLeading) {
                if oge.tur == .tekne, let iskele = oge.iskele {
                    IskeleBayragi(parcacik: iskele, k: oge.k, sonuk: sonuk)
                        .offset(x: CGFloat(oge.genislik) / 2, y: -TekneGorunumu.direkPayi * CGFloat(oge.resimCapi))
                        .opacity(yaziGorunur ? 1 : 0)
                        .animation(Tema.Hareket.dokunus, value: uzerinde)
                }
            }
            .overlay(alignment: .top) {
                if etiketli { KasabaOgesiEtiketi.etiket(oge, uzerinde: uzerinde) }
            }
    }

    @ViewBuilder
    private var govde: some View {
        switch oge.tur {
        case .ev, .vitrin, .kose: BinaGorunumu(oge: oge, uzerinde: uzerinde)
        case .tekne: TekneGorunumu(oge: oge, uzerinde: uzerinde)
        case .tezgah: TezgahGorunumu(oge: oge, uzerinde: uzerinde)
        }
    }
}

/// Öğenin yalnız ad etiketi, öğenin çerçevesinde (gövdesiz): kasaba bütün etiketleri öğelerin üstündeki
/// ayrı bir katmanda, yine uzaktan yakına çizer. Böylece etiket her binanın önündedir; yakın etiket uzak
/// etiketin önüne geçer.
struct KasabaOgesiEtiketi: View {
    let oge: KasabaOgesi
    let uzerinde: Bool

    var body: some View {
        Color.clear
            .frame(width: oge.genislik, height: oge.yukseklik)
            .overlay(alignment: .top) { Self.etiket(oge, uzerinde: uzerinde) }
    }

    /// Öğenin altında, adı; uzaktaki öğede yalnız fare üstündeyken görünür.
    static func etiket(_ oge: KasabaOgesi, uzerinde: Bool) -> some View {
        // Tekne etiketi su çizgisinin altında.
        let pay: CGFloat = oge.tur == .tekne ? 6 + TekneGorunumu.suCizgisiPayi : 6
        return KasabaEtiketi(lemma: oge.kelime.lemma, k: oge.k, sonuk: oge.kelime.sonuk)
            .offset(y: oge.yukseklik + pay)
            .opacity(oge.etiketHepGorunur || uzerinde ? 1 : 0)
            .animation(Tema.Hareket.dokunus, value: uzerinde)
    }
}

// MARK: - Bina

/// Sıra binası: sol sırada bitişik nizam tuğla ev, sağ sırada vitrinli dükkân, kavşakta iki cepheli köşe
/// binası. Resim dairesi evde üst katın yuvarlak penceresi, dükkânda vitrinin içi, köşede köşe kulesinin
/// madalyonudur. Renk dili (§5.4): evin kapı levhası sayılabilir mavisi ("a/an"), dükkânın tentesi ve
/// tabelası sayılamaz kehribarı ("some"); köşe binasında ikisi birden. Yazılar yeterince büyükken çizilir.
struct BinaGorunumu: View {
    let oge: KasabaOgesi
    let uzerinde: Bool

    var body: some View {
        let g = oge.genislik, h = oge.yukseklik
        ZStack(alignment: .topLeading) {
            Canvas { ctx, b in
                let cizim = BinaCizimi(g: b.width, h: b.height, renk: oge.renk, yanik: !oge.kelime.sonuk,
                                       sagSira: oge.sagSira)
                switch oge.tur {
                case .vitrin: cizim.vitrin(&ctx)
                case .kose: cizim.kose(&ctx)
                default: cizim.ev(&ctx, cati: (oge.cati + oge.renk) % 3)
                }
            }
            .frame(width: g, height: h)

            KasabaResmi(yol: oge.kelime.resim, cap: oge.resimCapi, sonuk: oge.kelime.sonuk, k: oge.k,
                        halka: .ev, uzerinde: uzerinde)
                .position(x: oge.resimMerkezX - oge.x, y: oge.resimMerkezY - oge.y)
        }
        .frame(width: g, height: h, alignment: .topLeading)
    }
}

/// Bina biçimleri (birim koordinatlar: `u` genişliğe, `v` yüksekliğe oranlı). Resim dairesi çekirdeğin
/// yerinde (`v` 0,22'den başlar) ayrı görünüm olarak üstte çizilir; biçimler ona yer bırakır.
@MainActor
private struct BinaCizimi {
    let g: CGFloat
    let h: CGFloat
    let renk: Int
    let yanik: Bool
    let sagSira: Bool

    private func r(_ u: CGFloat, _ v: CGFloat, _ du: CGFloat, _ dv: CGFloat) -> CGRect {
        CGRect(x: u * g, y: v * h, width: du * g, height: dv * h)
    }
    private func p(_ u: CGFloat, _ v: CGFloat) -> CGPoint { CGPoint(x: u * g, y: v * h) }
    private func cokgen(_ k: [(CGFloat, CGFloat)]) -> Path {
        var yol = Path()
        yol.addLines(k.map { p($0.0, $0.1) })
        yol.closeSubpath()
        return yol
    }
    /// Ayrıntı eşikleri: uzaktaki küçük binada ince işler çizilmez.
    private var ayrinti: Bool { h > 60 }
    private var inceAyrinti: Bool { h > 110 }

    private var tugla: Color { AksamRenkleri.tuglalar[renk % AksamRenkleri.tuglalar.count] }
    private var boya: Color { AksamRenkleri.dukkanlar[renk % AksamRenkleri.dukkanlar.count] }
    private var cam: GraphicsContext.Shading {
        yanik ? .linearGradient(Gradient(colors: [AksamRenkleri.lambaIsigi, AksamRenkleri.yanik]),
                                startPoint: .zero, endPoint: CGPoint(x: 0, y: h))
              : .color(AksamRenkleri.sonuk)
    }

    // MARK: Ev

    /// Tuğla ev; üç çatı biçimi: 0 beşik (üçgen alınlık), 1 baca (düz saçak ve baca), 2 cumbalı (zemin
    /// katta çıkma pencere).
    func ev(_ ctx: inout GraphicsContext, cati: Int) {
        let ust: CGFloat = cati == 0 ? 0.2 : (cati == 1 ? 0.1 : 0.08)
        ctx.fill(Path(r(0, ust, 1, 1 - ust)), with: .color(tugla))
        tuglaDerzleri(&ctx, ust: ust, u0: 0, u1: 1)
        switch cati {
        case 0:
            ctx.fill(cokgen([(-0.02, 0.215), (0.5, 0.015), (1.02, 0.215)]), with: .color(AksamRenkleri.cati))
            var kenar = Path()
            kenar.addLines([p(-0.02, 0.215), p(0.5, 0.015), p(1.02, 0.215)])
            ctx.stroke(kenar, with: .color(AksamRenkleri.silme), lineWidth: max(1, 0.03 * g))
        case 1:
            ctx.fill(cokgen([(0.03, 0.1), (0.1, 0.05), (0.9, 0.05), (0.97, 0.1)]), with: .color(AksamRenkleri.cati))
            ctx.fill(Path(r(0.64, 0.025, 0.22, 0.075)), with: .color(AksamRenkleri.baca))
            for u in [0.67, 0.735, 0.80] as [CGFloat] {
                ctx.fill(Path(r(u, 0, 0.045, 0.03)), with: .color(AksamRenkleri.bacaUcu))
            }
            ctx.fill(Path(r(-0.01, 0.1, 1.02, 0.035)), with: .color(AksamRenkleri.silme))
        default:
            ctx.fill(cokgen([(0.02, 0.08), (0.08, 0.035), (0.92, 0.035), (0.98, 0.08)]), with: .color(AksamRenkleri.catiAcik))
            ctx.fill(Path(r(-0.01, 0.08, 1.02, 0.03)), with: .color(AksamRenkleri.silme))
        }
        // Katlar arası silme.
        ctx.fill(Path(r(0, 0.535, 1, 0.018)), with: .color(AksamRenkleri.silme.opacity(0.85)))
        // Üst katın yan pencereleri (resim dairesinin iki yanında).
        if ayrinti {
            for u in [0.06, 0.82] as [CGFloat] { pencere(&ctx, r(u, 0.29, 0.12, 0.17)) }
        }
        // Zemin kat: pencere (ya da cumba) ve levhalı kapı.
        if cati == 2 {
            cumba(&ctx)
        } else {
            pencere(&ctx, r(0.1, 0.6, 0.4, 0.25))
        }
        kapi(&ctx, r(0.6, 0.62, 0.25, 0.38))
        icGolge(&ctx)
    }

    /// İki kanatlı sürme pencere: silme çerçeve, yanık ya da sönük cam, kanat kayıtları ve denizlik.
    private func pencere(_ ctx: inout GraphicsContext, _ c: CGRect) {
        let cerceve = max(1, c.width * 0.08)
        ctx.fill(Path(c), with: .color(AksamRenkleri.silme))
        let ic = c.insetBy(dx: cerceve, dy: cerceve)
        ctx.fill(Path(ic), with: cam)
        var kayit = Path()
        kayit.move(to: CGPoint(x: ic.minX, y: ic.midY)); kayit.addLine(to: CGPoint(x: ic.maxX, y: ic.midY))
        if c.height > 24 {
            kayit.move(to: CGPoint(x: ic.midX, y: ic.minY)); kayit.addLine(to: CGPoint(x: ic.midX, y: ic.maxY))
        }
        ctx.stroke(kayit, with: .color(AksamRenkleri.silme), lineWidth: max(0.7, cerceve * 0.6))
        ctx.fill(Path(CGRect(x: c.minX - cerceve * 0.6, y: c.maxY, width: c.width + cerceve * 1.2, height: cerceve)),
                 with: .color(AksamRenkleri.silme))
    }

    /// Cumba: zemin katta dışa çıkan üç camlı pencere, kurşun kaplı küçük çatısıyla. Yan camlar açılı
    /// durduğu için daha koyu.
    private func cumba(_ ctx: inout GraphicsContext) {
        ctx.fill(cokgen([(0.04, 0.6), (0.1, 0.555), (0.5, 0.555), (0.56, 0.6)]), with: .color(AksamRenkleri.cati))
        let govde = r(0.05, 0.6, 0.5, 0.3)
        ctx.fill(Path(govde), with: .color(AksamRenkleri.silme))
        let cerceve = max(1, g * 0.025)
        let ust = govde.minY + cerceve, alt = govde.maxY - govde.height * 0.22
        let x0 = govde.minX + cerceve, x3 = govde.maxX - cerceve
        let x1 = x0 + (x3 - x0) * 0.24, x2 = x3 - (x3 - x0) * 0.24
        ctx.fill(Path(CGRect(x: x0, y: ust, width: x1 - x0 - cerceve / 2, height: alt - ust)), with: cam)
        ctx.fill(Path(CGRect(x: x2 + cerceve / 2, y: ust, width: x3 - x2 - cerceve / 2, height: alt - ust)), with: cam)
        ctx.fill(Path(CGRect(x: x0, y: ust, width: x1 - x0, height: alt - ust)), with: .color(AksamRenkleri.golge))
        ctx.fill(Path(CGRect(x: x2, y: ust, width: x3 - x2, height: alt - ust)), with: .color(AksamRenkleri.golge))
        ctx.fill(Path(CGRect(x: x1 + cerceve / 2, y: ust, width: x2 - x1 - cerceve, height: alt - ust)), with: cam)
        // Alt pano.
        ctx.fill(Path(CGRect(x: govde.minX, y: alt + cerceve, width: govde.width, height: govde.maxY - alt - cerceve)),
                 with: .color(tugla.opacity(0.9)))
    }

    /// Kapı: koyu kanat, üstünde sayılabilir mavisi levha (yeterince büyükse "a/an" yazılı) ve basamak.
    private func kapi(_ ctx: inout GraphicsContext, _ c: CGRect) {
        let levha = CGRect(x: c.minX, y: c.minY, width: c.width, height: c.height * 0.15)
        ctx.fill(Path(levha), with: .color(Tema.Renk.sayilabilir))
        let govde = CGRect(x: c.minX + c.width * 0.08, y: levha.maxY + c.height * 0.03, width: c.width * 0.84,
                           height: c.maxY - levha.maxY - c.height * 0.09)
        ctx.fill(Path(govde), with: .color(AksamRenkleri.kapi))
        if ayrinti {
            // Pano çizgileri ve tokmak.
            var pano = Path()
            pano.addRect(govde.insetBy(dx: govde.width * 0.2, dy: govde.height * 0.12))
            ctx.stroke(pano, with: .color(Color.white.opacity(0.08)), lineWidth: 1)
            let t = max(1.5, govde.width * 0.08)
            ctx.fill(Path(ellipseIn: CGRect(x: govde.maxX - govde.width * 0.24, y: govde.midY, width: t, height: t)),
                     with: .color(AksamRenkleri.yanik.opacity(0.9)))
        }
        ctx.fill(Path(CGRect(x: c.minX - c.width * 0.06, y: c.maxY - c.height * 0.06, width: c.width * 1.12,
                             height: c.height * 0.06)), with: .color(AksamRenkleri.silme))
        levhaYazisi(&ctx, "a/an", levha, renk: AksamRenkleri.murekkep)
    }

    /// Levha ya da tabela yazısı: yalnız okunacak kadar büyükken (≥ 8 pt).
    private func levhaYazisi(_ ctx: inout GraphicsContext, _ metin: String, _ c: CGRect, renk: Color) {
        let boyut = (c.height * 0.72).rounded()
        guard boyut >= 8 else { return }
        let yazi = Text(verbatim: metin)
            .font(Tema.Yazi.baslik(boyut, agirlik: 600, italik: true))
            .foregroundStyle(renk)
        let cozulmus = ctx.resolve(yazi)
        guard cozulmus.measure(in: CGSize(width: CGFloat.infinity, height: CGFloat.infinity)).width <= c.width * 0.94 else { return }
        ctx.draw(cozulmus, at: CGPoint(x: c.midX, y: c.midY), anchor: .center)
    }

    private func tuglaDerzleri(_ ctx: inout GraphicsContext, ust: CGFloat, u0: CGFloat, u1: CGFloat) {
        guard inceAyrinti else { return }
        var derz = Path()
        var v = ust + 0.03
        while v < 1 {
            derz.move(to: p(u0, v)); derz.addLine(to: p(u1, v))
            v += 0.032
        }
        ctx.stroke(derz, with: .color(Color.black.opacity(0.09)), lineWidth: 0.6)
    }

    /// İç yandaki gölge (sol sırada sağda, sağ sırada solda): cephe sokağa doğru kararır.
    private func icGolge(_ ctx: inout GraphicsContext) {
        let w = min(6, g * 0.2)
        ctx.fill(Path(CGRect(x: sagSira ? 0 : g - w, y: 0, width: w, height: h)), with: .color(Color.black.opacity(0.18)))
    }

    // MARK: Vitrin

    /// Dükkân: boyalı cephe ve pilastrlar, kehribar tabela yazısı ("some"), kehribar ve krem çizgili
    /// tente, resmin oturduğu aydınlık vitrin (raflarda kavanozlar) ve alt pano.
    func vitrin(_ ctx: inout GraphicsContext) {
        ctx.fill(Path(r(0, 0.03, 1, 0.97)), with: .color(boya))
        ctx.fill(Path(r(-0.01, 0, 1.02, 0.035)), with: .color(AksamRenkleri.silme))
        // Tabela.
        let tabela = r(0.05, 0.05, 0.9, 0.08)
        ctx.fill(Path(tabela), with: .color(Color.black.opacity(0.35)))
        levhaYazisi(&ctx, "some", tabela, renk: Tema.Renk.sayilamaz)
        tente(&ctx, u0: 0, u1: 1, v0: 0.14, v1: 0.205)
        // Vitrin camı ve içi.
        let camAlani = r(0.08, 0.225, 0.84, 0.6)
        vitrinCami(&ctx, camAlani)
        // Pilastrlar ve alt pano.
        for u in [0, 0.94] as [CGFloat] {
            ctx.fill(Path(r(u, 0.03, 0.06, 0.97)), with: .color(AksamRenkleri.silme.opacity(0.85)))
        }
        ctx.fill(Path(r(0.06, 0.84, 0.88, 0.12)), with: .color(Color.black.opacity(0.22)))
        if ayrinti {
            var pano = Path()
            pano.addRect(r(0.12, 0.865, 0.34, 0.07)); pano.addRect(r(0.54, 0.865, 0.34, 0.07))
            ctx.stroke(pano, with: .color(Color.white.opacity(0.10)), lineWidth: 1)
        }
        icGolge(&ctx)
    }

    /// Çizgili tente: üst kenar içte, alt kenar dışa açılır; altı dilimli. Şeritler sayılamaz kehribarı ve krem.
    private func tente(_ ctx: inout GraphicsContext, u0: CGFloat, u1: CGFloat, v0: CGFloat, v1: CGFloat) {
        let pay = (u1 - u0) * 0.04
        let govde = cokgen([(u0 + pay, v0), (u1 - pay, v0), (u1, v1), (u0, v1)])
        let n = 8
        let w = (u1 - u0) / CGFloat(n)
        let dilim = (v1 - v0) * 0.35
        var serit = ctx
        var kesim = govde
        for i in 0..<n {
            kesim.addEllipse(in: r(u0 + CGFloat(i) * w, v1 - dilim, w, 2 * dilim))
        }
        serit.clip(to: kesim)
        for i in 0..<n {
            serit.fill(Path(r(u0 + CGFloat(i) * w, v0, w, v1 - v0 + dilim)),
                       with: .color(i.isMultiple(of: 2) ? Tema.Renk.sayilamaz : AksamRenkleri.krem))
        }
        // Tentenin altındaki gölge şeridi.
        ctx.fill(Path(r(u0, v1 + dilim, u1 - u0, 0.012)), with: .color(AksamRenkleri.golge))
    }

    private func vitrinCami(_ ctx: inout GraphicsContext, _ c: CGRect) {
        ctx.fill(Path(c), with: yanik
            ? .linearGradient(Gradient(colors: [AksamRenkleri.vitrinCami, AksamRenkleri.yanik]),
                              startPoint: CGPoint(x: 0, y: c.minY), endPoint: CGPoint(x: 0, y: c.maxY))
            : .color(AksamRenkleri.vitrinCamiSonuk))
        if ayrinti {
            // Raflar ve kavanozlar (tartıyla satılan şeyler): resmin altında.
            for (v, sayi) in [(0.66, 5), (0.79, 4)] as [(CGFloat, Int)] {
                let raf = CGRect(x: c.minX, y: v * h, width: c.width, height: max(1, 0.012 * h))
                ctx.fill(Path(raf), with: .color(AksamRenkleri.raf))
                let aralik = c.width / CGFloat(sayi)
                for i in 0..<sayi {
                    let w = aralik * 0.5, kh = 0.06 * h
                    let kutu = CGRect(x: c.minX + aralik * (CGFloat(i) + 0.25), y: raf.minY - kh, width: w, height: kh)
                    ctx.fill(Path(roundedRect: kutu, cornerRadius: w * 0.25),
                             with: .color(AksamRenkleri.kavanozlar[(i + renk) % AksamRenkleri.kavanozlar.count]))
                    ctx.fill(Path(CGRect(x: kutu.minX + w * 0.1, y: kutu.minY - kh * 0.18, width: w * 0.8, height: kh * 0.18)),
                             with: .color(AksamRenkleri.silme))
                }
            }
            // Camdaki yansıma çizgisi.
            var yansima = Path()
            yansima.move(to: CGPoint(x: c.minX + c.width * 0.12, y: c.maxY))
            yansima.addLine(to: CGPoint(x: c.minX + c.width * 0.42, y: c.minY))
            ctx.stroke(yansima, with: .color(Color.white.opacity(0.14)), lineWidth: max(1, c.width * 0.05))
        }
        var cerceve = Path()
        cerceve.addRect(c)
        cerceve.move(to: CGPoint(x: c.midX, y: c.minY + c.height * 0.55)); cerceve.addLine(to: CGPoint(x: c.midX, y: c.maxY))
        ctx.stroke(cerceve, with: .color(AksamRenkleri.silme), lineWidth: max(1, g * 0.02))
    }

    // MARK: Köşe

    /// Köşe binası: dış yanda tuğla cephe (levhalı kapı, mavi), iç yanda (limana bakan) dükkân cephesi
    /// (tente ve tabela, kehribar), aralarında madalyonlu köşe kulesi. Sağ sırada aynalanır.
    func kose(_ ctx: inout GraphicsContext) {
        var c = ctx
        if sagSira {
            c.translateBy(x: g, y: 0)
            c.scaleBy(x: -1, y: 1)
        }
        // Tuğla yan (u 0…0,44).
        c.fill(cokgen([(0.0, 0.1), (0.05, 0.055), (0.44, 0.055), (0.44, 0.1)]), with: .color(AksamRenkleri.cati))
        c.fill(Path(r(0, 0.1, 0.44, 0.9)), with: .color(tugla))
        tuglaDerzleri(&c, ust: 0.1, u0: 0, u1: 0.44)
        c.fill(Path(r(-0.01, 0.1, 0.45, 0.03)), with: .color(AksamRenkleri.silme))
        c.fill(Path(r(0, 0.535, 0.44, 0.016)), with: .color(AksamRenkleri.silme.opacity(0.85)))
        if ayrinti { pencere(&c, r(0.05, 0.29, 0.13, 0.17)) }
        pencere(&c, r(0.26, 0.6, 0.15, 0.24))
        kapiAynali(&c, r(0.05, 0.62, 0.17, 0.38))

        // Dükkân yanı (u 0,56…1): gölgede, biraz koyu.
        c.fill(cokgen([(0.56, 0.055), (0.95, 0.055), (1.0, 0.1), (0.56, 0.1)]), with: .color(AksamRenkleri.cati))
        c.fill(Path(r(0.56, 0.1, 0.44, 0.9)), with: .color(boya))
        c.fill(Path(r(0.56, 0.1, 0.44, 0.9)), with: .color(Color.black.opacity(0.12)))
        c.fill(Path(r(0.56, 0.1, 0.45, 0.03)), with: .color(AksamRenkleri.silme))
        if ayrinti { pencere(&c, r(0.76, 0.24, 0.14, 0.15)) }
        let tabela = r(0.70, 0.43, 0.27, 0.07)
        c.fill(Path(tabela), with: .color(Color.black.opacity(0.35)))
        levhaYazisiAynali(&c, "some", tabela, renk: Tema.Renk.sayilamaz)
        tente(&c, u0: 0.56, u1: 1, v0: 0.52, v1: 0.58)
        vitrinCami(&c, r(0.6, 0.6, 0.37, 0.26))
        c.fill(Path(r(0.58, 0.87, 0.41, 0.13)), with: .color(Color.black.opacity(0.22)))

        // Köşe kulesi: taş köşe şeridi ve sivri küçük çatı.
        c.fill(Path(r(0.44, 0.1, 0.12, 0.9)), with: .color(AksamRenkleri.silme.opacity(0.9)))
        if ayrinti {
            var tas = Path()
            var v: CGFloat = 0.58
            while v < 0.98 {
                tas.addRect(r(0.44, v, 0.12, 0.035))
                v += 0.07
            }
            c.fill(tas, with: .color(Color.black.opacity(0.10)))
        }
        c.fill(cokgen([(0.4, 0.11), (0.5, 0.0), (0.6, 0.11)]), with: .color(AksamRenkleri.catiAcik))
        // Kuleden sokağa düşen hafif gölge (iki cephenin birleştiği köşe).
        c.fill(Path(r(0.555, 0.13, 0.025, 0.87)), with: .color(Color.black.opacity(0.18)))
    }

    /// Aynalı bağlamda kapı: levha yazısı ayna dışında doğru okunur.
    private func kapiAynali(_ ctx: inout GraphicsContext, _ c: CGRect) {
        let levha = CGRect(x: c.minX, y: c.minY, width: c.width, height: c.height * 0.15)
        ctx.fill(Path(levha), with: .color(Tema.Renk.sayilabilir))
        let govde = CGRect(x: c.minX + c.width * 0.08, y: levha.maxY + c.height * 0.03, width: c.width * 0.84,
                           height: c.maxY - levha.maxY - c.height * 0.09)
        ctx.fill(Path(govde), with: .color(AksamRenkleri.kapi))
        ctx.fill(Path(CGRect(x: c.minX - c.width * 0.06, y: c.maxY - c.height * 0.06, width: c.width * 1.12,
                             height: c.height * 0.06)), with: .color(AksamRenkleri.silme))
        levhaYazisiAynali(&ctx, "a/an", levha, renk: AksamRenkleri.murekkep)
    }

    /// Aynalı bağlamda yazı: aynayı yazının merkezinde geri çevirir.
    private func levhaYazisiAynali(_ ctx: inout GraphicsContext, _ metin: String, _ c: CGRect, renk: Color) {
        guard sagSira else { return levhaYazisi(&ctx, metin, c, renk: renk) }
        var duz = ctx
        duz.translateBy(x: c.midX, y: 0)
        duz.scaleBy(x: -1, y: 1)
        duz.translateBy(x: -c.midX, y: 0)
        levhaYazisi(&duz, metin, c, renk: renk)
    }
}

// MARK: - Tekne

/// Fiil teknesi: resim dairesi (3 pt `#E9DCC4` halka, amber ışık) direğin önünde; arkasında flok ve ana
/// yelken (düzensiz fiilde mor), altında boyalı gövde, su çizgisi ve sudaki yansıma. Çerçeve = resim ∪
/// gövde (`KasabaDuzeni`); direk ve yelken çerçevenin üstüne taşar (isabet testi çerçeveyle kalır).
/// Phrasal verb'ün iskele bayrağı direğin tepesindedir (`KasabaOgesiGorunumu`).
struct TekneGorunumu: View {
    let oge: KasabaOgesi
    let uzerinde: Bool

    /// Su çizgisinin gövdenin altına uzaklığı ve kalınlığı (4 + 3).
    static let suCizgisiPayi: CGFloat = 7
    /// Direk tepesinin çerçeve üstüne taşması, resim çapına oranla.
    static let direkPayi: CGFloat = 0.58

    var body: some View {
        let c = CGFloat(oge.resimCapi)
        let ust = Self.direkPayi * c
        let g = CGFloat(oge.genislik), h = CGFloat(oge.yukseklik)
        ZStack(alignment: .topLeading) {
            Canvas { ctx, _ in
                ctx.translateBy(x: 0, y: ust)
                Self.ciz(&ctx, g: g, h: h, c: c, renk: oge.renk, mor: oge.morYelken)
            }
            // Altta su çizgisi ve yansıma için pay.
            .frame(width: g, height: h + ust + max(Self.suCizgisiPayi + 6, 0.2 * c + 4))
            .offset(y: -ust)

            KasabaResmi(yol: oge.kelime.resim, cap: c, sonuk: oge.kelime.sonuk, k: oge.k, halka: .tekne,
                        uzerinde: uzerinde)
                .position(x: oge.resimMerkezX - oge.x, y: oge.resimMerkezY - oge.y)
        }
        .frame(width: g, height: h, alignment: .topLeading)
    }

    @MainActor
    private static func ciz(_ ctx: inout GraphicsContext, g: CGFloat, h: CGFloat, c: CGFloat, renk: Int, mor: Bool) {
        let mx = g / 2
        let tepe = -direkPayi * c
        let bom = c * 0.93
        let ince = max(1, 0.035 * c)
        // Yelkenler (direğin iki yanında; resim ortalarını örter).
        let yelken: Color = mor ? Tema.Renk.duzensiz : AksamRenkleri.yelken
        var ana = Path()
        ana.addLines([CGPoint(x: mx + ince, y: tepe + 0.06 * c), CGPoint(x: mx + ince, y: bom),
                      CGPoint(x: mx + 0.7 * c, y: bom)])
        ana.closeSubpath()
        var flok = Path()
        flok.addLines([CGPoint(x: mx - ince, y: tepe + 0.14 * c), CGPoint(x: mx - ince, y: bom),
                       CGPoint(x: mx - 0.62 * c, y: bom)])
        flok.closeSubpath()
        ctx.fill(flok, with: .color(yelken))
        ctx.fill(flok, with: .color(Color.black.opacity(0.14)))
        ctx.fill(ana, with: .color(yelken))
        if c > 50 {
            // Yelken dikişleri.
            var dikis = Path()
            for t in [0.35, 0.6, 0.82] as [CGFloat] {
                let y = tepe + (bom - tepe) * t
                dikis.move(to: CGPoint(x: mx + ince, y: y))
                dikis.addLine(to: CGPoint(x: mx + ince + 0.7 * c * t, y: y + 0.04 * c))
            }
            ctx.stroke(dikis, with: .color(Color.black.opacity(0.12)), lineWidth: 0.8)
        }
        // Direk ve bumba.
        ctx.fill(Path(CGRect(x: mx - ince / 2, y: tepe, width: ince, height: c - tepe)), with: .color(AksamRenkleri.direk))
        ctx.fill(Path(CGRect(x: mx, y: bom, width: 0.72 * c, height: max(1, ince * 0.8))), with: .color(AksamRenkleri.direk))

        // Gövde: kıç düz, pruva yükselir; ortada şerit, altta koyu karina.
        let ust = c, alt = h
        var govde = Path()
        govde.move(to: CGPoint(x: 0, y: ust - 0.03 * c))
        govde.addQuadCurve(to: CGPoint(x: g, y: ust - 0.11 * c), control: CGPoint(x: g * 0.55, y: ust + 0.07 * c))
        govde.addLine(to: CGPoint(x: g * 0.85, y: alt))
        govde.addQuadCurve(to: CGPoint(x: g * 0.1, y: alt), control: CGPoint(x: g * 0.48, y: alt + 0.05 * c))
        govde.closeSubpath()
        let renkler = AksamRenkleri.tekneGovdeleri
        let govdeRengi = renkler[renk % renkler.count]
        ctx.fill(govde, with: .color(govdeRengi))
        var ic = ctx
        ic.clip(to: govde)
        ic.fill(Path(CGRect(x: 0, y: alt - (alt - ust) * 0.28, width: g, height: (alt - ust) * 0.4)),
                with: .color(AksamRenkleri.tekneAlti.opacity(0.85)))
        var serit = Path()
        serit.move(to: CGPoint(x: 0, y: ust + (alt - ust) * 0.3))
        serit.addQuadCurve(to: CGPoint(x: g, y: ust + (alt - ust) * 0.18),
                           control: CGPoint(x: g * 0.55, y: ust + (alt - ust) * 0.46))
        ic.stroke(serit, with: .color(renk % renkler.count == 3 ? AksamRenkleri.tekneAlti : AksamRenkleri.tekneSeridi),
                  lineWidth: max(1, (alt - ust) * 0.1))
        // Küpeşte ışığı.
        var kupeste = Path()
        kupeste.move(to: CGPoint(x: 0, y: ust - 0.03 * c))
        kupeste.addQuadCurve(to: CGPoint(x: g, y: ust - 0.11 * c), control: CGPoint(x: g * 0.55, y: ust + 0.07 * c))
        ctx.stroke(kupeste, with: .color(Color.white.opacity(0.25)), lineWidth: max(0.8, 0.02 * c))
        // Düzensiz fiil: pruvada "≠" (renk körlüğü için renge ek işaret), yeterince büyükse.
        let boyut = ((alt - ust) * 0.55).rounded()
        if mor, boyut >= 8 {
            let isaret = ctx.resolve(Text(verbatim: "≠").font(.system(size: boyut, weight: .bold))
                .foregroundStyle(AksamRenkleri.krem))
            ctx.draw(isaret, at: CGPoint(x: g * 0.8, y: ust + (alt - ust) * 0.42), anchor: .center)
        }

        // Su çizgisi ve gövdenin sudaki soluk yansıması.
        ctx.fill(Path(ellipseIn: CGRect(x: g * 0.08, y: alt + 1, width: g * 0.8, height: max(2, (alt - ust) * 0.5))),
                 with: .color(govdeRengi.opacity(0.18)))
        ctx.fill(Path(roundedRect: CGRect(x: 0, y: alt + 4, width: g, height: 3), cornerRadius: 1.5),
                 with: .color(AksamRenkleri.suCizgisi))
    }
}

// MARK: - İskele bayrağı

/// Phrasal verb'ün parçacığı, teknenin direk tepesinde kırlangıç kuyruklu bayrakta ("up", "out" …). SF Pro
/// yarı kalın, en az 9 pt; etiket gibi uzakta yalnız fareyle görünür. Yanıkta krem, sönükte koyu zemin.
struct IskeleBayragi: View {
    let parcacik: String
    let k: Double
    let sonuk: Bool
    @Environment(\.colorSchemeContrast) private var karsitlik
    @Environment(\.accessibilityReduceTransparency) private var saydamligiAzalt

    var body: some View {
        let boyut = CGFloat(max(9, (13 * k + 1).rounded()))
        Text(verbatim: parcacik)
            .font(.system(size: boyut, weight: .semibold))
            .foregroundStyle(sonuk ? AksamRenkleri.etiketSonukYazi : AksamRenkleri.etiketYanikYazi)
            .lineLimit(1)
            .fixedSize()
            .padding(.leading, 6)
            .padding(.trailing, 6 + boyut * 0.45)
            .padding(.vertical, 2)
            .background(zemin, in: BayrakSekli(kertik: boyut * 0.45))
            .overlay {
                if karsitlik == .increased {
                    BayrakSekli(kertik: boyut * 0.45).stroke(AksamRenkleri.murekkep, lineWidth: 1)
                }
            }
            .environment(\.locale, Locale(identifier: "en"))
            .accessibilityHidden(true)
    }

    private var zemin: Color {
        if saydamligiAzalt { return sonuk ? AksamRenkleri.etiketSonukZeminOpak : AksamRenkleri.etiketYanikZeminOpak }
        return sonuk ? AksamRenkleri.etiketSonukZemin : AksamRenkleri.etiketYanikZemin
    }
}

/// Kırlangıç kuyruklu bayrak: sol kenar direğe bağlı, sağda üçgen kertik.
private struct BayrakSekli: Shape {
    let kertik: CGFloat

    func path(in r: CGRect) -> Path {
        var yol = Path()
        yol.addLines([CGPoint(x: r.minX, y: r.minY), CGPoint(x: r.maxX, y: r.minY),
                      CGPoint(x: r.maxX - kertik, y: r.midY), CGPoint(x: r.maxX, y: r.maxY),
                      CGPoint(x: r.minX, y: r.maxY)])
        yol.closeSubpath()
        return yol
    }
}

// MARK: - Tezgâh

/// Pazar tezgâhı (iskelede): iki direk, çizgili tente (dört renkten biri ve krem, dilimli alt kenar),
/// tentenin altında akşam ampulleri, kasalarda ürün, tezgâh tahtası ve en önde resim dairesi (merkezi
/// tabandan `0,55·h` yukarıda).
struct TezgahGorunumu: View {
    let oge: KasabaOgesi
    let uzerinde: Bool

    var body: some View {
        let g = oge.genislik, h = oge.yukseklik
        ZStack(alignment: .topLeading) {
            Canvas { ctx, b in
                Self.ciz(&ctx, g: b.width, h: b.height, renk: oge.renk, yanik: !oge.kelime.sonuk)
            }
            .frame(width: g, height: h)
            // Resim en önde: tentenin altından ve tahtanın üstünden bütünüyle görünür.
            KasabaResmi(yol: oge.kelime.resim, cap: oge.resimCapi, sonuk: oge.kelime.sonuk, k: oge.k, halka: .tekne,
                        uzerinde: uzerinde)
                .position(x: oge.resimMerkezX - oge.x, y: oge.resimMerkezY - oge.y)
        }
        .frame(width: g, height: h, alignment: .topLeading)
    }

    @MainActor
    private static func ciz(_ ctx: inout GraphicsContext, g: CGFloat, h: CGFloat, renk: Int, yanik: Bool) {
        // Direkler.
        for x in [0.06, 0.9] as [CGFloat] {
            ctx.fill(Path(CGRect(x: g * x, y: h * 0.1, width: max(1, g * 0.04), height: h * 0.9)),
                     with: .color(AksamRenkleri.direk))
        }
        // Tente: altı şerit, alt kenarı yarım daire dilimli.
        let n = 6
        let w = g / CGFloat(n)
        let govde = h * 0.17
        let dilim = min(w / 2, h * 0.07)
        let tenteRengi = AksamRenkleri.tenteler[renk % AksamRenkleri.tenteler.count]
        for i in 0..<n {
            var yol = Path()
            let x = CGFloat(i) * w
            yol.addRect(CGRect(x: x, y: 0, width: w, height: govde))
            yol.addEllipse(in: CGRect(x: x, y: govde - dilim, width: w, height: 2 * dilim))
            ctx.fill(yol, with: .color(i.isMultiple(of: 2) ? tenteRengi : AksamRenkleri.krem))
        }
        // Akşam ampulleri: tentenin altında bir dizi.
        let ampulY = govde + dilim + h * 0.03
        let r = max(1, g * 0.018)
        var tel = Path()
        tel.move(to: CGPoint(x: g * 0.04, y: ampulY - r))
        tel.addQuadCurve(to: CGPoint(x: g * 0.96, y: ampulY - r), control: CGPoint(x: g / 2, y: ampulY + r * 2))
        ctx.stroke(tel, with: .color(AksamRenkleri.direk), lineWidth: max(0.5, r * 0.4))
        if yanik, g > 40 {
            var isilti = ctx
            isilti.addFilter(.blur(radius: r * 2))
            for i in 0..<7 {
                let t = CGFloat(i) / 6
                let x = g * (0.06 + 0.88 * t)
                let y = ampulY - r + 4 * r * t * (1 - t) * 0.75
                isilti.fill(Path(ellipseIn: CGRect(x: x - r * 2.5, y: y - r * 2.5, width: r * 5, height: r * 5)),
                            with: .color(AksamRenkleri.amberIsilti(0.5)))
            }
        }
        for i in 0..<7 {
            let t = CGFloat(i) / 6
            let x = g * (0.06 + 0.88 * t)
            let y = ampulY - r + 4 * r * t * (1 - t) * 0.75
            ctx.fill(Path(ellipseIn: CGRect(x: x - r, y: y - r, width: 2 * r, height: 2 * r)),
                     with: .color(yanik ? AksamRenkleri.lambaIsigi : AksamRenkleri.sonuk))
        }
        // Kasalar ve ürünler (resmin iki yanında, tahtanın üstünde).
        let urunler = AksamRenkleri.kavanozlar
        for (j, x) in ([0.04, 0.74] as [CGFloat]).enumerated() {
            let kasa = CGRect(x: g * x, y: h * 0.6, width: g * 0.22, height: h * 0.08)
            ctx.fill(Path(kasa), with: .color(AksamRenkleri.kasa))
            if g > 30 {
                let urun = urunler[(renk + j * 2) % urunler.count]
                for m in 0..<3 {
                    let d = kasa.width / 3.2
                    ctx.fill(Path(ellipseIn: CGRect(x: kasa.minX + d * (CGFloat(m) + 0.1), y: kasa.minY - d * 0.6,
                                                    width: d, height: d)), with: .color(urun))
                }
            }
        }
        // Tezgâh tahtası (üst kenarı açık) ve ön yüzü.
        ctx.fill(Path(CGRect(x: 0, y: h * 0.68, width: g, height: h * 0.1)), with: .color(AksamRenkleri.tezgahTahtasi))
        ctx.fill(Path(CGRect(x: 0, y: h * 0.68, width: g, height: max(1, h * 0.02))), with: .color(AksamRenkleri.tezgahUstu))
        ctx.fill(Path(CGRect(x: g * 0.04, y: h * 0.78, width: g * 0.92, height: h * 0.22)), with: .color(AksamRenkleri.tezgahOnu))
        if g > 40 {
            var tahta = Path()
            for t in [0.33, 0.66] as [CGFloat] {
                tahta.move(to: CGPoint(x: g * 0.04, y: h * (0.78 + 0.22 * t)))
                tahta.addLine(to: CGPoint(x: g * 0.96, y: h * (0.78 + 0.22 * t)))
            }
            ctx.stroke(tahta, with: .color(Color.black.opacity(0.18)), lineWidth: 0.8)
        }
    }
}

// MARK: - Resim dairesi

/// Öğenin resmi: krem zeminli daire. Bina yanıkken `#FFD37A` halka ve amber ışık, sönükken `#2E2A2A`
/// halka; tekne ve tezgâhta 3 pt `#E9DCC4` halka ve amber ışık. Sönük resim gri tonlu ve %60 parlak.
/// Resim `SVGRasterlestirici`'nin boyutlarından gerekenin bir üstüyle istenir; boyut değişirken eski
/// resim yerinde kalır (yürürken titremez).
struct KasabaResmi: View {
    enum Halka { case ev, tekne }

    let yol: String
    let cap: CGFloat
    let sonuk: Bool
    let k: Double
    let halka: Halka
    let uzerinde: Bool

    @State private var resim: NSImage?
    @State private var yuklenen: String?
    @Environment(\.accessibilityReduceMotion) private var hareketiAzalt

    init(yol: String, cap: CGFloat, sonuk: Bool, k: Double, halka: Halka, uzerinde: Bool) {
        self.yol = yol; self.cap = cap; self.sonuk = sonuk; self.k = k; self.halka = halka; self.uzerinde = uzerinde
        let boyut = Self.istek(cap)
        let hazir = SVGRasterlestirici.ortak.bellekte(goreliYol: yol, nokta: boyut)
        _resim = State(initialValue: hazir)
        _yuklenen = State(initialValue: hazir == nil ? nil : Self.anahtar(yol, boyut))
    }

    /// Gereken çaptan büyük ya da eşit en küçük boyut; hiçbiri yetmezse en büyüğü.
    static func istek(_ cap: CGFloat) -> CGFloat {
        SVGRasterlestirici.boyutlar.first { $0 >= cap } ?? SVGRasterlestirici.boyutlar.last ?? cap
    }

    private static func anahtar(_ yol: String, _ boyut: CGFloat) -> String { "\(yol)|\(SVGOnbellek.sayi(boyut))" }

    private var halkaKalinligi: CGFloat {
        switch halka {
        case .ev: sonuk ? 3 : CGFloat(max(2, (4 * k).rounded()))
        case .tekne: 3
        }
    }

    private var halkaRengi: Color {
        switch halka {
        case .ev: sonuk ? AksamRenkleri.sonukHalka : AksamRenkleri.yanik
        case .tekne: sonuk ? AksamRenkleri.sonukHalka : AksamRenkleri.tekneHalkasi
        }
    }

    /// Işık: bina `0 0 (30k+8)px (8k)px rgba(255,211,122,0.7)`, tekne `0 0 22px rgba(255,211,122,0.45)`.
    /// Fare üstündeyken biraz güçlenir.
    private var isik: (yayilma: CGFloat, bulaniklik: CGFloat, alfa: Double)? {
        guard !sonuk else { return nil }
        let artis: CGFloat = uzerinde ? 1.25 : 1
        switch halka {
        case .ev: return (CGFloat(8 * k), CGFloat(30 * k + 8) / 2 * artis, 0.7)
        case .tekne: return (0, 11 * artis, 0.45)
        }
    }

    var body: some View {
        let boyut = Self.istek(cap)
        ZStack {
            if let isik {
                Circle()
                    .fill(AksamRenkleri.amberIsilti(isik.alfa))
                    .frame(width: cap + 2 * (halkaKalinligi + isik.yayilma), height: cap + 2 * (halkaKalinligi + isik.yayilma))
                    .blur(radius: isik.bulaniklik)
            }
            Circle()
                .fill(halkaRengi)
                .frame(width: cap + 2 * halkaKalinligi, height: cap + 2 * halkaKalinligi)
            ZStack {
                AksamRenkleri.resimZemini
                if let resim {
                    Image(nsImage: resim)
                        .resizable()
                        .interpolation(.high)
                        .aspectRatio(contentMode: .fill)
                        .grayscale(sonuk ? 1 : 0)
                        .colorMultiply(sonuk ? Color(white: 0.6) : .white)
                        .transition(.opacity)
                }
            }
            .frame(width: cap, height: cap)
            .clipShape(Circle())
        }
        .scaleEffect(uzerinde && !hareketiAzalt ? 1.04 : 1)
        .animation(Tema.Hareket.uygun(hareketiAzalt), value: uzerinde)
        .task(id: Self.anahtar(yol, boyut)) { await yukle(boyut) }
    }

    private func yukle(_ boyut: CGFloat) async {
        let anahtar = Self.anahtar(yol, boyut)
        guard yuklenen != anahtar else { return }
        let yeni = await SVGRasterlestirici.ortak.resim(goreliYol: yol, nokta: boyut)
        guard !Task.isCancelled else { return }
        // İlk yükleme solarak gelir; boyut değişimi (yürürken) sessizce yerine geçer.
        if resim == nil {
            withAnimation(Tema.Hareket.solma) { resim = yeni }
        } else if let yeni {
            resim = yeni
        }
        yuklenen = anahtar
    }
}

// MARK: - Etiket

/// Öğenin İngilizce adı: yanıkta krem zemin ve mürekkep, sönükte koyu zemin ve açık yazı; boyut
/// `max(11, 15k + 1)`. "Saydamlığı azalt"ta zemin opak, "Karşıtlığı artır"da ince kenarlı.
struct KasabaEtiketi: View {
    let lemma: String
    let k: Double
    let sonuk: Bool
    @Environment(\.colorSchemeContrast) private var karsitlik
    @Environment(\.accessibilityReduceTransparency) private var saydamligiAzalt

    var body: some View {
        let sekil = RoundedRectangle(cornerRadius: 9, style: .continuous)
        Text(verbatim: lemma)
            .font(.system(size: CGFloat(max(11, (15 * k + 1).rounded())), weight: .semibold))
            .foregroundStyle(sonuk ? AksamRenkleri.etiketSonukYazi : AksamRenkleri.etiketYanikYazi)
            .lineLimit(1)
            .fixedSize()
            .padding(.horizontal, 9)
            .padding(.vertical, 2)
            .background(zemin, in: sekil)
            .overlay {
                if karsitlik == .increased {
                    sekil.stroke(sonuk ? AksamRenkleri.etiketSonukYazi : AksamRenkleri.murekkep, lineWidth: 1)
                }
            }
            .environment(\.locale, Locale(identifier: "en"))
    }

    private var zemin: Color {
        if saydamligiAzalt { return sonuk ? AksamRenkleri.etiketSonukZeminOpak : AksamRenkleri.etiketYanikZeminOpak }
        return sonuk ? AksamRenkleri.etiketSonukZemin : AksamRenkleri.etiketYanikZemin
    }
}
#endif
