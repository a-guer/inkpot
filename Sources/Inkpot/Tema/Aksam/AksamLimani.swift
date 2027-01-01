#if os(macOS)
import InkpotCore
import SwiftUI

// Akşam'ın gece limanı: geometri çekirdekte (`AksamSahnesi`, `AksamSokagi`, `AksamEvi`), burada yalnız boyanır. Her
// görünüm tek bir `Canvas`'tır ve yalnız değer taşır: kaydırma ve üstüne gelme onları yeniden çizdirmez.

extension AksamYolu {
    /// Çekirdeğin yolu, SwiftUI yolu olarak.
    var cizgisi: Path {
        var p = Path()
        for parca in parcalar {
            switch parca {
            case .basla(let a): p.move(to: a)
            case .cizgi(let a): p.addLine(to: a)
            case .egri(let kontrol, let son): p.addQuadCurve(to: son, control: kontrol)
            case .kubik(let k1, let k2, let son): p.addCurve(to: son, control1: k1, control2: k2)
            case .kapat: p.closeSubpath()
            }
        }
        return p
    }
}

/// Bütün pencerenin arkasındaki liman: gök, yıldızlar, tepe ve fener, evler, su, yansıma, rıhtım, dalgalar.
struct AksamLimani: View {
    enum Tur: Hashable {
        /// Oku ve Hikâye: solda dükkânlar.
        case sokak
        /// Kitaplık: evler metinlerdir, onları `AksamKitaplik` çizer; burada yalnız manzara.
        case kitaplik
    }

    let tur: Tur

    var body: some View {
        let tur = self.tur
        Canvas(opaque: true) { ctx, boyut in
            switch tur {
            case .sokak: AksamFircasi.liman(&ctx, .oku(boyut: boyut))
            // Ufuk ve ölçek metin sayısına bağlı değildir.
            case .kitaplik: AksamFircasi.liman(&ctx, .kitaplik(sokak: AksamSokagi(metinSayisi: 0, boyut: boyut)))
            }
        }
        .accessibilityHidden(true)
    }
}

/// Kitaplık'ta bir metnin evi (`ev.cerceve` boyunda); yanan pencereler yüzdeden.
struct AksamEvCizimi: View {
    let ev: AksamSokakEvi
    let yuzde: Int?

    var body: some View {
        let ev = self.ev
        let yuzde = self.yuzde
        Canvas { ctx, _ in
            ctx.translateBy(x: -ev.cerceve.minX, y: -ev.cerceve.minY)
            AksamFircasi.ev(&ctx, ev.ev(yuzde: yuzde), renk: ev.renk)
        }
        .frame(width: ev.cerceve.width, height: ev.cerceve.height)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

/// Aynı evin sudaki yansıması: rıhtımın altından pencerenin altına.
struct AksamEvYansimasi: View {
    let ev: AksamSokakEvi
    let yuzde: Int?
    /// Evlerin bastığı çizgi, rıhtımın yüksekliği ve pencerenin yüksekliği.
    let taban: CGFloat
    let rihtim: CGFloat
    let alt: CGFloat

    static let yanPay: CGFloat = 20

    var body: some View {
        let ev = self.ev
        let yuzde = self.yuzde
        let taban = self.taban
        let rihtim = self.rihtim
        Canvas { ctx, _ in
            ctx.translateBy(x: Self.yanPay - ev.cerceve.minX, y: -(taban + rihtim))
            AksamFircasi.yansima(&ctx, eksen: 2 * taban + rihtim, olcek: ev.olcek) { k in
                AksamFircasi.ev(&k, ev.ev(yuzde: yuzde), renk: ev.renk)
            }
        }
        .frame(width: ev.cerceve.width + 2 * Self.yanPay, height: max(0, alt - taban - rihtim))
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

/// Sokağın sonundaki kitapçı (`d.cerceve` boyunda): geniş, düz çatılı; önündeki levha vitrinidir.
struct AksamKitapciCizimi: View {
    let d: AksamKitapci

    var body: some View {
        let d = self.d
        Canvas { ctx, _ in
            ctx.translateBy(x: -d.cerceve.minX, y: -d.cerceve.minY)
            AksamFircasi.kitapci(&ctx, d)
        }
        .frame(width: d.cerceve.width, height: d.cerceve.height)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

/// Kitapçının sudaki yansıması; evlerinki gibi rıhtımın altından pencerenin altına.
struct AksamKitapciYansimasi: View {
    let d: AksamKitapci
    let taban: CGFloat
    let rihtim: CGFloat
    let alt: CGFloat

    static let yanPay: CGFloat = AksamEvYansimasi.yanPay

    var body: some View {
        let d = self.d
        let taban = self.taban
        let rihtim = self.rihtim
        Canvas { ctx, _ in
            ctx.translateBy(x: Self.yanPay - d.cerceve.minX, y: -(taban + rihtim))
            AksamFircasi.yansima(&ctx, eksen: 2 * taban + rihtim, olcek: d.ev.olcek) { k in
                AksamFircasi.kitapci(&k, d)
            }
        }
        .frame(width: d.cerceve.width + 2 * Self.yanPay, height: max(0, alt - taban - rihtim))
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

// MARK: - Fırça

/// Sahnenin boyası; sıra taslaktaki gibidir.
enum AksamFircasi {
    private static func boya(_ h: UInt32, _ alfa: CGFloat = 1) -> GraphicsContext.Shading {
        .color(Tema.Renk.sabit(h, alfa))
    }

    private static func gecis(_ duraklar: [AksamDurak], _ r: CGRect) -> GraphicsContext.Shading {
        let g = Gradient(stops: duraklar.map { Gradient.Stop(color: Tema.Renk.sabit($0.renk), location: $0.konum) })
        return .linearGradient(g, startPoint: CGPoint(x: 0, y: r.minY), endPoint: CGPoint(x: 0, y: r.maxY))
    }

    static func liman(_ ctx: inout GraphicsContext, _ s: AksamSahnesi) {
        ctx.fill(Path(s.gok), with: gecis(s.gokDuraklari, s.gok))
        for y in s.yildizlar {
            let kutu = CGRect(x: y.merkez.x - y.yaricap, y: y.merkez.y - y.yaricap,
                              width: 2 * y.yaricap, height: 2 * y.yaricap)
            ctx.fill(Path(ellipseIn: kutu), with: .color(Color.white.opacity(y.saydamlik)))
        }
        ctx.fill(s.tepe.cizgisi, with: boya(AksamBoya.tepe))
        fener(&ctx, s.fener)
        dukkanlar(&ctx, s)
        ctx.fill(Path(s.su), with: gecis(s.suDuraklari, s.su))
        if !s.dukkanlar.isEmpty {
            var su = ctx
            su.clip(to: Path(s.su))
            yansima(&su, eksen: 2 * s.ufuk + s.rihtim.height, olcek: s.olcek) { k in dukkanlar(&k, s) }
        }
        ctx.fill(Path(s.rihtim), with: boya(AksamBoya.rihtim))
        ctx.fill(Path(CGRect(x: 0, y: s.ufuk, width: s.boyut.width, height: 3 * s.olcek)),
                 with: boya(AksamBoya.krem, 0.35))
        for d in s.dalgalar {
            ctx.fill(Path(roundedRect: d.cerceve, cornerRadius: 1),
                     with: boya(AksamBoya.acikIsik, CGFloat(d.saydamlik)))
        }
    }

    /// `eksen`: yansıtılan `y` → `eksen − y`. Yansıma tek katmandır: önce çizilir, sonra bulanıklaşır ve solar.
    static func yansima(_ ctx: inout GraphicsContext, eksen: CGFloat, olcek: CGFloat,
                        _ ciz: (inout GraphicsContext) -> Void) {
        var su = ctx
        su.opacity = AksamSahnesi.yansimaSaydamligi
        let b = AksamSahnesi.yansimaBulanikligi
        su.addFilter(.blur(radius: (b.width + b.height) / 2 * olcek))
        su.drawLayer { k in
            k.translateBy(x: 0, y: eksen)
            k.scaleBy(x: 1, y: -1)
            ciz(&k)
        }
    }

    private static func dukkanlar(_ ctx: inout GraphicsContext, _ s: AksamSahnesi) {
        for d in s.dukkanlar { ev(&ctx, d.ev, renk: d.renk) }
    }

    private static func fener(_ ctx: inout GraphicsContext, _ f: AksamFeneri) {
        ctx.fill(f.govde.cizgisi, with: boya(AksamBoya.krem))
        for b in f.bantlar { ctx.fill(b.cizgisi, with: boya(AksamBoya.kirmizi)) }
        ctx.fill(Path(f.lamba), with: boya(AksamBoya.isik))
        ctx.fill(f.kulah.cizgisi, with: boya(AksamBoya.kirmizi))
        for (h, a) in zip(f.isikHuzmeleri, AksamFeneri.huzmeSaydamliklari) {
            ctx.fill(h.cizgisi, with: boya(AksamBoya.acikIsik, CGFloat(a)))
        }
    }

    // MARK: Ev

    static func ev(_ ctx: inout GraphicsContext, _ e: AksamEvi, renk: UInt32) {
        let s = e.olcek
        cati(&ctx, e.cati, renk: renk)
        ctx.fill(Path(e.govde), with: boya(renk))
        ctx.fill(Path(e.sacakBandi), with: boya(AksamBoya.krem, 0.5))
        for p in e.pencereler { pencere(&ctx, p, s) }
        ctx.fill(e.kapiYolu.cizgisi, with: boya(AksamBoya.karanlik))
        ctx.stroke(e.kapiYolu.cizgisi, with: boya(AksamBoya.krem, 0.6), lineWidth: 2.5 * s)
        let r = 2.5 * s
        ctx.fill(Path(ellipseIn: CGRect(x: e.tokmak.x - r, y: e.tokmak.y - r, width: 2 * r, height: 2 * r)),
                 with: boya(AksamBoya.isik))
        for v in e.vitrinler {
            let yol = Path(roundedRect: v, cornerRadius: 2 * s)
            ctx.fill(yol, with: boya(AksamBoya.isik, 0.92))
            ctx.stroke(yol, with: boya(AksamBoya.krem, 0.7), lineWidth: 2 * s)
        }
        tente(&ctx, e.tente)
    }

    /// Kapısı ve vitrini levhanın arkasında kalır, çizilmez.
    static func kitapci(_ ctx: inout GraphicsContext, _ d: AksamKitapci) {
        cati(&ctx, d.ev.cati, renk: d.renk)
        ctx.fill(Path(d.govde), with: boya(d.renk))
        ctx.fill(Path(d.ev.sacakBandi), with: boya(AksamBoya.krem, 0.5))
        for p in d.ev.pencereler { pencere(&ctx, p, d.ev.olcek) }
        tente(&ctx, d.tente)
    }

    private static func tente(_ ctx: inout GraphicsContext, _ seritler: [AksamEvi.TenteSeridi]) {
        for t in seritler { ctx.fill(t.yol.cizgisi, with: boya(t.kirmizi ? AksamBoya.kirmizi : AksamBoya.krem)) }
    }

    private static func cati(_ ctx: inout GraphicsContext, _ c: AksamEvi.Cati, renk: UInt32) {
        switch c {
        case .uc(let sol, let tepe, let sag, let baca):
            var p = Path()
            p.move(to: sol)
            p.addLine(to: tepe)
            p.addLine(to: sag)
            p.closeSubpath()
            ctx.fill(p, with: boya(AksamBoya.cati))
            ctx.fill(Path(baca), with: boya(AksamBoya.cati))
        case .duz(let kornis, let ustKat):
            ctx.fill(Path(ustKat), with: boya(renk))
            // Yarı saydam kornişin altı duvar: yoksa arkadaki fener içinden görünür.
            ctx.fill(Path(kornis), with: boya(renk))
            ctx.fill(Path(kornis), with: boya(AksamBoya.krem, 0.9))
        }
    }

    private static func pencere(_ ctx: inout GraphicsContext, _ p: AksamEvi.Pencere, _ s: CGFloat) {
        if p.yanik {
            ctx.fill(Path(roundedRect: p.isilti, cornerRadius: 8 * s), with: boya(AksamBoya.isik, 0.16))
        }
        let r = p.cerceve
        let cam = Path(roundedRect: r, cornerRadius: 2 * s)
        ctx.fill(cam, with: boya(p.renk))
        var cita = Path()
        cita.move(to: CGPoint(x: p.cita.x, y: r.minY))
        cita.addLine(to: CGPoint(x: p.cita.x, y: r.maxY))
        cita.move(to: CGPoint(x: r.minX, y: p.cita.y))
        cita.addLine(to: CGPoint(x: r.maxX, y: p.cita.y))
        ctx.stroke(cita, with: boya(AksamBoya.krem, 0.6), lineWidth: 2 * s)
        ctx.stroke(cam, with: boya(AksamBoya.krem, 0.7), lineWidth: 2.5 * s)
    }
}
#endif
