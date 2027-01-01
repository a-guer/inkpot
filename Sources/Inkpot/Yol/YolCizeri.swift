#if os(macOS)
import InkpotCore
import SwiftUI

/// Sahnenin ölçüleri. `sahneEni`: listenin solunda kalan en; `ust`, `alt`, `sol`: kabuğun kapladığı.
struct YolCercevesi: Equatable {
    let boyut: CGSize
    let sahneEni: Double
    let ust: Double
    let alt: Double
    let sol: Double
    /// Yolun sağa kayması (`yolKaymasi`).
    let kay: Double

    var bakis: YolBakisi { YolBakisi(boyut: boyut, sahneEni: sahneEni, ust: ust, alt: alt, sol: sol, kay: kay) }

    func kaymis(_ kay: Double) -> YolCercevesi {
        YolCercevesi(boyut: boyut, sahneEni: sahneEni, ust: ust, alt: alt, sol: sol, kay: kay)
    }
}

/// Yürüyüşün bir karesi. `kamera`: sahnenin adımı; `guc`: lambanın ışığı (0 sönük, 1 yanık; arası yanarken); `oranlar`:
/// durağın okunan metin oranı (pencereleri o kadar yanar); `vurgu`: üstünde durulan lambanın sırası.
struct YolKaresi {
    let dunya: [YolEsyasi]
    let yerler: [Double]
    let boy: Double
    let oranlar: [Double]
    let kamera: Double
    let vurgu: Int?
    let guc: (Int) -> Double
}

/// Kıyı yolunun çizimi: Kasaba'nın akşamı (aynı gök, su, rıhtım taşı ve lamba ışığı), körfezi dönen bir rıhtım, beş durağın
/// köyleri, yolun sonunda deniz feneri. Her metin bir lambadır; okununca yanar, ışığı taşa ve suya düşer.
///
/// İki kat: `zemin` (gök, deniz, tepeler, yolun taşı; yalnız boy değişince) ve `yol` (yürüyünce, her karede). İkinci katta
/// süzgeç ve gölge yoktur: ışıklar hazır lekelerdir (`YolLekeleri`).
@MainActor
enum YolCizeri {
    typealias Nokta = (x: Double, y: Double)
    private typealias Durak = (renk: UInt32, alfa: Double, yer: Double)

    /// Rıhtım duvarının yüksekliği (birimin oranı).
    private static let duvar = 0.13
    private static var boyalar: [UInt64: Color] = [:]

    /// Her karede binlerce kez istenen renk bir kez kurulur.
    private static func boya(_ h: UInt32, _ alfa: Double = 1) -> Color {
        let a = UInt64((min(max(alfa, 0), 1) * 255).rounded()), ad = UInt64(h) << 8 | a
        if let c = boyalar[ad] { return c }
        let c = AksamRenkleri.renk(h, CGFloat(a) / 255)
        boyalar[ad] = c
        return c
    }

    private static func puslu(_ h: UInt32, _ k: Double) -> Color { boya(YolBoyasi.puslu(h, k)) }

    private static func degrade(_ d: [Durak]) -> Gradient {
        Gradient(stops: d.map { .init(color: boya($0.renk, $0.alfa), location: $0.yer) })
    }

    private static func dikey(_ y0: Double, _ y1: Double, _ d: [Durak]) -> GraphicsContext.Shading {
        .linearGradient(degrade(d), startPoint: CGPoint(x: 0, y: y0), endPoint: CGPoint(x: 0, y: y1))
    }

    // MARK: Biçimler

    private static func cokgen(_ n: [Nokta]) -> Path {
        var p = Path()
        p.addLines(n.map { CGPoint(x: $0.x, y: $0.y) })
        p.closeSubpath()
        return p
    }

    private static func cizgi(_ n: [Nokta]) -> Path {
        var p = Path()
        p.addLines(n.map { CGPoint(x: $0.x, y: $0.y) })
        return p
    }

    private static func kutu(_ x: Double, _ y: Double, _ en: Double, _ boy: Double) -> Path {
        Path(CGRect(x: x, y: y, width: en, height: boy))
    }

    private static func elips(_ x: Double, _ y: Double, _ rx: Double, _ ry: Double) -> Path {
        Path(ellipseIn: CGRect(x: x - rx, y: y - ry, width: 2 * rx, height: 2 * ry))
    }

    private static func egri(_ bas: Nokta, _ kontrol: Nokta, _ son: Nokta) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: bas.x, y: bas.y))
        p.addQuadCurve(to: CGPoint(x: son.x, y: son.y), control: CGPoint(x: kontrol.x, y: kontrol.y))
        return p
    }

    /// Tepelerin sırtı, `x0`…`x1` arasında eşit aralıklı yüksekliklerden yumuşak eğriyle.
    private static func sirt(_ x0: Double, _ x1: Double, _ taban: Double, _ boy: Double, _ tepeler: [Double]) -> Path {
        let adim = (x1 - x0) / Double(tepeler.count - 1)
        func n(_ i: Int) -> CGPoint { CGPoint(x: x0 + adim * Double(i), y: taban - boy * tepeler[i]) }
        var p = Path()
        p.move(to: CGPoint(x: x0, y: taban))
        p.addLine(to: n(0))
        for i in 1..<tepeler.count {
            let (a, b) = (n(i - 1), n(i))
            p.addCurve(to: b, control1: CGPoint(x: a.x + adim * 0.45, y: a.y), control2: CGPoint(x: b.x - adim * 0.45, y: b.y))
        }
        p.addLine(to: CGPoint(x: x1, y: taban))
        p.closeSubpath()
        return p
    }

    /// Yolun kenarının noktaları, uzaktan yakına. `inis`: taşın altına inen pay (birimin oranı).
    private static func kenar(_ b: YolBakisi, _ yan: Double, inis: Double = 0) -> [Nokta] {
        (0...90).map { i in
            let k = 0.012 + pow(Double(i) / 90, 2.2) * 1.9
            return (b.yatay(k) + yan * b.yariEn * k, b.ufuk + (b.derin + inis * b.birim) * k)
        }
    }

    /// Suyun alanı: rıhtım duvarının solunda kalan.
    private static func suAlani(_ b: YolBakisi, _ boyut: CGSize) -> Path {
        let (w, h) = (Double(boyut.width), Double(boyut.height))
        return cokgen([(0, b.ufuk)] + kenar(b, -1, inis: duvar) + [(w, h + 400), (0, h + 400)])
    }

    /// Kenarı bulanık dairenin kesiti, süzgeçsiz: `sigma` ile yumuşatılmış ışıltı.
    private static func isilti(_ ctx: GraphicsContext, _ x: Double, _ y: Double, _ yaricap: Double, sigma: Double, _ renk: UInt32, _ alfa: Double) {
        let dis = yaricap + 2.5 * sigma, ic = yaricap - 2.5 * sigma
        let doluluk = 1 - exp(-(yaricap * yaricap) / (2 * sigma * sigma))
        let duraklar: [Durak] = (0...10).compactMap { i in
            let t = Double(i) / 10, r = ic + t * (dis - ic), a = i == 10 ? 0 : erfc((-2.5 + 5 * t) / 2.squareRoot()) / 2
            return r < 0 ? nil : (renk, a * alfa * doluluk, r / dis)
        }
        ctx.fill(elips(x, y, dis, dis), with: .radialGradient(degrade(duraklar), center: CGPoint(x: x, y: y), startRadius: 0, endRadius: dis))
    }

    // MARK: Zemin

    /// Hilalin ortası: körfezin üstünde.
    private static func ayYeri(_ c: YolCercevesi) -> Nokta {
        let sol = c.sol * 0.8
        return (sol + (c.sahneEni - sol) * 0.27, c.ust + (c.bakis.ufuk - c.ust) * 0.56)
    }

    /// Hilal ve ışıltısı.
    static func ay(_ ctx: GraphicsContext, _ c: YolCercevesi) {
        let n = ayYeri(c), boy = max(9, min(15, (c.sahneEni - c.sol * 0.8) * 0.0155))
        isilti(ctx, n.x, n.y, boy * 1.4, sigma: boy * 1.5, YolBoyasi.ay, 0.3)
        var hilal = ctx
        hilal.translateBy(x: n.x, y: n.y)
        hilal.rotate(by: .radians(-0.32))
        hilal.scaleBy(x: boy, y: boy)
        hilal.fill(hilalYolu, with: .color(boya(YolBoyasi.ay)))
    }

    /// Gök, tepeler, deniz, kara ve taş yol.
    static func zemin(_ ctx: GraphicsContext, _ c: YolCercevesi) {
        let b = c.bakis, w = Double(c.boyut.width), h = Double(c.boyut.height), ufuk = b.ufuk, s = c.sahneEni
        let gokBoyu = max(ufuk, 1), burun = b.yatay(0)
        gok(ctx, w: w, ufuk: ufuk)

        // Batan ışık: fenerin burnunun ardında.
        var batis = ctx
        batis.translateBy(x: burun, y: ufuk)
        batis.scaleBy(x: 1, y: 0.34)
        let r = s * 0.55
        batis.fill(kutu(-r, -r, 2 * r, r), with: .radialGradient(degrade([(0xFFD9A0, 0.62, 0), (0xF6B27A, 0.24, 0.45), (0xF6B27A, 0, 1)]),
                                                                 center: .zero, startRadius: 0, endRadius: r))

        // Karşı kıyı; yamacında birkaç uzak pencere.
        ctx.fill(sirt(-10, s * 0.56, ufuk + 1, gokBoyu * 0.15, [0.5, 0.86, 0.62, 0.95, 0.44, 0.3, 0.12, 0]), with: .color(boya(0x6D5480, 0.9)))
        ctx.fill(sirt(-10, s * 0.4, ufuk + 1, gokBoyu * 0.095, [0.95, 0.62, 0.9, 0.5, 0.56, 0.22, 0]), with: .color(boya(0x46395F)))
        var pencereler = Path()
        for i in 0..<26 {
            let n = Double(i), x = pow(yolRasgelesi(n + 700), 1.2) * s * 0.33
            pencereler.addRect(CGRect(x: x, y: ufuk - 2.5 - yolRasgelesi(n + 740) * gokBoyu * 0.032 * (1 - x / (s * 0.42)), width: 1.5, height: 1.5))
        }
        ctx.fill(pencereler, with: .color(boya(YolBoyasi.yanik, 0.75)))

        deniz(ctx, w: w, h: h, ufuk: ufuk, ay: ayYeri(c).x)

        // Kara: yolun sağında ufka uzanan yamaç.
        let sag = kenar(b, 1)
        ctx.fill(sirt(burun - s * 0.05, w + 10, ufuk + 2, gokBoyu * 0.2, [0, 0.16, 0.3, 0.26, 0.5, 0.62, 0.55, 0.85, 1, 0.9]), with: .color(boya(0x51436A)))
        ctx.fill(sirt(burun - s * 0.012, w + 10, ufuk + 2, gokBoyu * 0.11, [0, 0.4, 0.3, 0.62, 0.5, 0.8, 0.95, 0.7, 1]), with: .color(boya(0x3A3154)))
        ctx.fill(cokgen([(burun - s * 0.012, ufuk)] + sag + [(w + 10, h + 300), (w + 10, ufuk)]),
                 with: dikey(ufuk, h, [(0x43375C, 1, 0), (0x2F3050, 1, 0.12), (0x20283F, 1, 0.4), (0x141C2C, 1, 1)]))

        // Rıhtım: duvar, taş, kenar taşı. Taşın boyuna derzleri yolla birlikte kıvrılır.
        let denizde = kenar(b, -1)
        ctx.fill(cokgen(denizde + kenar(b, -1, inis: duvar).reversed()), with: dikey(ufuk, h, [(0x4A3C56, 1, 0), (0x262038, 1, 0.5), (0x1B1729, 1, 1)]))
        ctx.fill(cokgen(denizde + sag.reversed()),
                 with: dikey(ufuk, h, [(0xB58A7E, 1, 0), (0x7D6470, 1, 0.1), (0x5A4B5C, 1, 0.32), (0x3C3447, 1, 0.7), (0x2A2536, 1, 1)]))
        for yan in [-0.55, -0.1, 0.35, 0.78] {
            let n = kenar(b, yan)
            for i in 8..<(n.count - 1) {
                ctx.stroke(cizgi([n[i], n[i + 1]]), with: .color(boya(0x000000, 0.17)), lineWidth: max(0.35, 1.7 * (n[i].y - ufuk) / b.derin))
            }
        }
        // Kenar taşı ve kara yanının alçak duvarı
        ctx.fill(cokgen(kenar(b, -1) + kenar(b, -0.94).reversed()), with: dikey(ufuk, h, [(0xB39C87, 0.85, 0), (0x8D7B7A, 1, 0.5), (0x6D6070, 1, 1)]))
        ctx.fill(cokgen(kenar(b, 0.96) + kenar(b, 1.03).reversed()), with: dikey(ufuk, h, [(0x6A5668, 1, 0), (0x4A4056, 1, 0.5), (0x39334A, 1, 1)]))
    }

    /// Merkezi başlangıçta, yarıçapı 1 olan hilal.
    private static let hilalYolu: Path = {
        var p = Path()
        p.addRelativeArc(center: .zero, radius: 1, startAngle: .degrees(-92.9), delta: .degrees(-217.8))
        p.addRelativeArc(center: CGPoint(x: 0.6, y: -0.24), radius: 1, startAngle: .degrees(87.1), delta: .degrees(142.3))
        p.closeSubpath()
        return p
    }()

    private static func gok(_ ctx: GraphicsContext, w: Double, ufuk: Double) {
        ctx.fill(kutu(0, 0, w, ufuk + 1), with: dikey(0, ufuk, [(0x141433, 1, 0), (0x25265A, 1, 0.42), (0x4A3F78, 1, 0.68), (0x9A6283, 1, 0.86),
                                                                (0xE08F6E, 1, 0.955), (0xF6C27F, 1, 1)]))
        // Yıldızlar: göğün koyu yarısında.
        for i in 0..<70 {
            let n = Double(i), y = pow(yolRasgelesi(n + 300), 1.4) * 0.66, r = i % 9 == 0 ? 1.25 : 0.75
            ctx.fill(elips(yolRasgelesi(n + 100) * w, y * max(ufuk, 1), r, r), with: .color(boya(YolBoyasi.krem, (1 - y / 0.7) * (i % 3 == 0 ? 0.9 : 0.55))))
        }
    }

    private static func deniz(_ ctx: GraphicsContext, w: Double, h: Double, ufuk: Double, ay: Double) {
        ctx.fill(kutu(0, ufuk, w, h - ufuk), with: dikey(ufuk, h, [(0xE2A07F, 1, 0), (0x9A6D88, 1, 0.055), (0x7A6390, 1, 0.13), (0x4B4779, 1, 0.3),
                                                                  (0x3B3F70, 1, 0.46), (0x182044, 1, 0.82), (0x10163A, 1, 1)]))
        ctx.fill(kutu(0, ufuk - 0.5, w, 1), with: .color(AksamRenkleri.ufukCizgisi))
        for i in 0..<150 {
            let n = Double(i), t = pow(yolRasgelesi(n + 900), 1.7), y = ufuk + 4 + t * (h - ufuk), x = yolRasgelesi(n + 1000) * w
            let yari = (5 + 46 * t * (0.5 + yolRasgelesi(n + 1200))) / 2
            ctx.stroke(egri((x - yari, y), (x, y - 2 * t - 0.6), (x + yari, y)), with: .color(boya(YolBoyasi.krem, 0.05 + 0.08 * (1 - t))),
                       style: StrokeStyle(lineWidth: 0.7 + 1.1 * t, lineCap: .round))
        }
        // Ayın sudaki izi
        for i in 0..<30 {
            let n = Double(i), t = n / 30, y = ufuk + 5 + (h - ufuk) * 0.52 * pow(t, 1.3), yari = (5 + 30 * t) * (0.55 + 0.9 * yolRasgelesi(n + 60)) / 2
            let x = ay + (yolRasgelesi(n + 90) - 0.5) * 34 * t
            ctx.stroke(cizgi([(x - yari, y), (x + yari, y)]), with: .color(boya(YolBoyasi.ay, 0.42 * (1 - t))),
                       style: StrokeStyle(lineWidth: 1 + 1.3 * t, lineCap: .round))
        }
    }

    // MARK: Yol

    static func yol(_ ctx: GraphicsContext, _ c: YolCercevesi, _ kare: YolKaresi) {
        let b = c.bakis, h = Double(c.boyut.height), kamera = kare.kamera

        /// Yanan lambalar, uzaktan yakına.
        func yananlar(_ taban: GraphicsContext, _ ciz: (GraphicsContext, YolLambaYeri, Int) -> Void) {
            for i in kare.yerler.indices.reversed() {
                let guc = kare.guc(i)
                guard guc > 0 else { continue }
                guard let l = b.lamba(kare.yerler[i] - kamera) else { break }
                var k = taban
                k.opacity = min(1, guc)
                ciz(k, l, i)
            }
        }

        // Suya düşen ışık
        var suda = ctx
        suda.clip(to: suAlani(b, c.boyut))
        let su = ctx.resolve(YolLekeleri.su)
        yananlar(suda) { k, l, i in
            if l.k < 0.05, i % 3 != 0 { return }
            let en = max(3, l.r * 4.6), uzun = max(7, 0.713 * b.birim * l.k), y = l.taban + duvar * b.birim * l.k * 0.8
            guard y < h else { return }
            k.draw(su, in: CGRect(x: l.x - en / 2 - l.r * 0.4, y: y, width: en, height: uzun))
        }
        derzler(ctx, b, kamera: kamera, h: h)
        // Taşa düşen ışık
        let tas = ctx.resolve(YolLekeleri.tas)
        yananlar(ctx) { k, l, _ in
            guard l.k >= 0.05 else { return }
            let g = max(4, b.yariEn * l.k * 1.15)
            k.draw(tas, in: CGRect(x: l.x - g * 0.8, y: l.taban - g * 0.42, width: 2 * g, height: g * 0.84))
        }

        fener(ctx, b, varis: min(1, max(0, kamera / max(1, kare.boy))))
        let sag = Double(c.boyut.width)
        for o in kare.dunya {
            let d = o.yer - kamera
            if d < YolBakisi.enYakin { break }
            if o.tur == .lamba {
                if let l = b.lamba(d) { lamba(ctx, l, yanik: kare.guc(o.sira) > 0.4, vurgu: o.sira == kare.vurgu) }
                continue
            }
            let n = b.nokta(d, yan: o.yan)
            guard n.k >= 0.022 else { continue }
            switch o.tur {
            case .tekne: tekne(ctx, b, o, n)
            case .servi, .cam: agac(ctx, b, o, n, sag: sag)
            case .ev, .dukkan, .kulube: yapi(ctx, b, o, n, yanan: 0.16 + 0.84 * kare.oranlar[o.sira], sag: sag)
            case .lamba: break
            }
        }

        // Işık halkaları en üstte
        let isik = ctx.resolve(YolLekeleri.isik)
        yananlar(ctx) { k, l, _ in
            let g = l.r < 1.1 ? 4 + 55 * l.k : l.r * 5
            k.draw(isik, in: CGRect(x: l.x - g, y: l.y - g, width: 2 * g, height: 2 * g))
        }
    }

    /// Taşın enine derzleri: yürüyünce akar. Birkaç taş hafif açık ya da koyudur.
    private static func derzler(_ ctx: GraphicsContext, _ b: YolBakisi, kamera: Double, h: Double) {
        var acik = Path(), koyu = Path(), n = (kamera + YolBakisi.enYakin).rounded(.up)
        while true {
            defer { n += 1 }
            let d = n - kamera, sol = b.nokta(d, yan: -0.94)
            if sol.k < 0.1 { break }
            if sol.y > h + 4 { continue }
            ctx.stroke(cizgi([(sol.x, sol.y), (b.nokta(d, yan: 0.96).x, sol.y)]), with: .color(boya(0x000000, 0.2 * min(1, sol.k * 2.2))),
                       lineWidth: max(0.5, 1.7 * sol.k))
            for j in 0..<4 {
                let s = yolRasgelesi(n * 5 + Double(j))
                if s > 0.36 { continue }
                let y0 = -0.94 + Double(j) * 0.475, y1 = y0 + 0.475
                let tas = cokgen([(d, y0), (d, y1), (d + 1, y1), (d + 1, y0)].map { let p = b.nokta($0.0, yan: $0.1); return (p.x, p.y) })
                if s < 0.18 { acik.addPath(tas) } else { koyu.addPath(tas) }
            }
        }
        ctx.fill(acik, with: .color(boya(0xFFEED2, 0.045)))
        ctx.fill(koyu, with: .color(boya(0x000000, 0.09)))
    }

    private static func yapi(_ ctx: GraphicsContext, _ b: YolBakisi, _ o: YolEsyasi, _ n: YolNoktasi, yanan: Double, sag: Double) {
        let k = n.k, x = n.x, birim = b.birim * k, y = n.y - o.kaldir * birim, w = o.en * birim, h = o.boy * birim
        let x0 = x - w / 2, x1 = x + w / 2, ust = y - h
        if x0 > sag || w < 1.2 { return }
        let dukkan = o.tur == .dukkan, kulube = o.tur == .kulube, govde = puslu(o.govde, k)
        let cati = dukkan ? 0.05 * birim : (kulube ? 0.62 : 0.52) * w * 0.62
        // Yola bakan yan yüz ve çatının yan eğimi, sonra ön yüz.
        let kacis: Nokta = (b.yatay(0), b.ufuk)
        if x0 > kacis.x || x1 < kacis.x, k > 0.045 {
            func kac(_ px: Double, _ py: Double) -> Nokta { (px + (kacis.x - px) * 0.2, py + (kacis.y - py) * 0.2) }
            let sagda = x0 > kacis.x, kx = sagda ? x0 : x1, yuz = cokgen([(kx, y), kac(kx, y), kac(kx, ust), (kx, ust)])
            ctx.fill(yuz, with: .color(govde))
            ctx.fill(yuz, with: .color(boya(0x0C0A20, 0.42)))
            if !dukkan {
                let sx = sagda ? x0 - 0.05 * w : x1 + 0.05 * w, sy = ust + 0.03 * w
                ctx.fill(cokgen([(sx, sy), (x, ust - cati), kac(x, ust - cati), kac(sx, sy)]), with: .color(puslu(YolBoyasi.catiAcik, k)))
            }
        }
        ctx.fill(kutu(x0, ust, w, h), with: .color(govde))
        if k > 0.1 { ctx.fill(kutu(x0, ust, w, h), with: .color(boya(0x100C28, 0.2))) }
        if dukkan {
            ctx.fill(kutu(x0 - 0.03 * w, ust - cati, w * 1.06, cati * 1.6), with: .color(puslu(YolBoyasi.silme, k * 0.8)))
        } else {
            ctx.fill(cokgen([(x0, ust), (x, ust - cati), (x1, ust)]), with: .color(govde))
            ctx.stroke(cizgi([(x0 - 0.06 * w, ust + 0.03 * w), (x, ust - cati), (x1 + 0.06 * w, ust + 0.03 * w)]),
                       with: .color(puslu(YolBoyasi.cati, k)), style: StrokeStyle(lineWidth: max(1, 0.055 * w), lineJoin: .round))
        }
        if w < 7 {
            if yolRasgelesi(Double(o.tohum)) < yanan {
                ctx.fill(kutu(x - w * 0.14, y - h * 0.62, max(1.2, w * 0.3), max(1.2, w * 0.3)), with: .color(boya(YolBoyasi.yanik, 0.95)))
            }
            return
        }

        // Pencereler renk renk toplanır: cam, çıta, denizlik.
        var camlar = (acik: Path(), koyu: Path()), citalar = (acik: Path(), koyu: Path()), denizlikler = Path()
        func pencere(_ px: Double, _ py: Double, _ pw: Double, _ ph: Double, _ i: Int) {
            let acik = yolRasgelesi(Double(o.tohum) * 7 + Double(i) * 3.3) < yanan, cam = CGRect(x: px, y: py, width: pw, height: ph)
            if acik { camlar.acik.addRect(cam) } else { camlar.koyu.addRect(cam) }
            guard w > 34 else { return }
            for r in [CGRect(x: px + pw / 2 - 0.5, y: py, width: 1, height: ph), CGRect(x: px, y: py + ph * 0.42, width: pw, height: 1)] {
                if acik { citalar.acik.addRect(r) } else { citalar.koyu.addRect(r) }
            }
            denizlikler.addRect(CGRect(x: px - 0.08 * pw, y: py + ph, width: pw * 1.16, height: max(1, 0.012 * birim)))
        }
        let kat = kulube ? 1 : max(2, Int((o.boy / 0.42).rounded())), zeminPayi = dukkan ? 0.44 : 1 / Double(kat)
        let ustKat = dukkan ? 2 : kat - 1, katBoyu = h * (1 - zeminPayi) / Double(max(1, ustKat))
        for s in 0..<ustKat {
            for j in 0..<2 {
                pencere(x0 + w * (0.17 + Double(j) * 0.42), ust + katBoyu * (Double(s) + 0.22), w * 0.24, katBoyu * 0.56, s * 2 + j)
            }
        }
        let zh = h * zeminPayi, zy = y - zh
        if dukkan {
            pencere(x0 + w * 0.09, zy + zh * 0.34, w * 0.52, zh * 0.5, 90)
            ctx.fill(kutu(x0 + w * 0.7, zy + zh * 0.36, w * 0.2, zh * 0.64), with: .color(puslu(YolBoyasi.kapi, k)))
        } else {
            pencere(x0 + w * 0.15, y - zh * 0.68, w * 0.27, zh * 0.38, 91)
            ctx.fill(kutu(x0 + w * 0.6, y - zh * 0.68, w * 0.21, zh * 0.68), with: .color(puslu(YolBoyasi.kapi, k)))
        }
        ctx.fill(camlar.acik, with: .color(boya(YolBoyasi.vitrin)))
        ctx.fill(camlar.koyu, with: .color(puslu(YolBoyasi.karanlikCam, k)))
        if w > 34 {
            ctx.fill(citalar.acik, with: .color(boya(0x78461E, 0.5)))
            ctx.fill(citalar.koyu, with: .color(boya(0x9691BE, 0.18)))
            ctx.fill(denizlikler, with: .color(puslu(YolBoyasi.silme, k)))
        }
        if dukkan {
            // Çizgili tente
            let ty = zy + zh * 0.06, tb = zh * 0.24, dilim = w * 0.94 / 8 + 0.5
            for j in 0..<8 {
                let a = x0 + w * (0.03 + 0.94 * Double(j) / 8), ac = Double(j - 4) * 0.008 * w
                ctx.fill(cokgen([(a, ty), (a + dilim, ty), (a + dilim + ac + 0.008 * w, ty + tb), (a + ac, ty + tb)]),
                         with: .color(puslu(j % 2 == 1 ? YolBoyasi.krem : o.tente, k * 0.85)))
            }
        }
    }

    private static func tekne(_ ctx: GraphicsContext, _ b: YolBakisi, _ o: YolEsyasi, _ n: YolNoktasi) {
        let k = n.k, x = n.x, birim = b.birim * k, y = n.y + duvar * birim, w = 0.62 * birim, g = 0.13 * birim
        if x + w < 0 || w < 2 || k > 1.12 { return }
        // Sudaki gölgesi
        ctx.fill(elips(x, y + g * 0.35, w * 0.52, g * 0.42), with: .color(boya(0x0A0C28, 0.35)))
        ctx.stroke(cizgi([(x, y - g), (x, y - 0.78 * birim)]), with: .color(puslu(YolBoyasi.direk, k)), lineWidth: max(0.8, 0.018 * birim))
        if o.yelkenli {
            ctx.fill(cokgen([(x + 0.02 * birim, y - 0.75 * birim), (x + 0.02 * birim, y - g * 1.4), (x + 0.27 * birim, y - g * 1.4)]),
                     with: .color(puslu(YolBoyasi.yelken, k * 0.8)))
            ctx.fill(cokgen([(x - 0.02 * birim, y - 0.66 * birim), (x - 0.02 * birim, y - g * 1.4), (x - 0.18 * birim, y - g * 1.4)]),
                     with: .color(puslu(0xC9BFB4, k * 0.8)))
        } else if w > 12 {
            ctx.fill(kutu(x - w * 0.02, y - g * 1.95, w * 0.26, g), with: .color(puslu(YolBoyasi.yelken, k * 0.8)))
            ctx.fill(kutu(x + w * 0.05, y - g * 1.75, w * 0.07, g * 0.42), with: .color(boya(YolBoyasi.yanik)))
        }
        var govde = Path()
        govde.move(to: CGPoint(x: x - w * 0.5, y: y - g))
        govde.addQuadCurve(to: CGPoint(x: x - w * 0.2, y: y + g * 0.3), control: CGPoint(x: x - w * 0.36, y: y + g * 0.35))
        govde.addLine(to: CGPoint(x: x + w * 0.3, y: y + g * 0.3))
        govde.addQuadCurve(to: CGPoint(x: x + w * 0.52, y: y - g * 1.25), control: CGPoint(x: x + w * 0.45, y: y + g * 0.1))
        govde.addQuadCurve(to: CGPoint(x: x - w * 0.5, y: y - g), control: CGPoint(x: x, y: y - g * 0.75))
        ctx.fill(govde, with: .color(puslu(o.govde, k)))
        if w > 9 {
            ctx.stroke(egri((x - w * 0.49, y - g * 0.9), (x, y - g * 0.62), (x + w * 0.51, y - g * 1.13)),
                       with: .color(puslu(YolBoyasi.tekneSeridi, k)), lineWidth: max(0.8, 0.02 * birim))
        }
    }

    private static func agac(_ ctx: GraphicsContext, _ b: YolBakisi, _ o: YolEsyasi, _ n: YolNoktasi, sag: Double) {
        let x = n.x, y = n.y, h = o.boy * b.birim * n.k
        if x > sag + h || h < 2 { return }
        let renk = puslu(o.tohum % 2 == 1 ? 0x1C3038 : 0x22343A, n.k)
        if o.tur == .servi {
            var p = Path()
            p.move(to: CGPoint(x: x, y: y - h * 1.25))
            p.addQuadCurve(to: CGPoint(x: x + h * 0.09, y: y), control: CGPoint(x: x + h * 0.2, y: y - h * 0.45))
            p.addLine(to: CGPoint(x: x - h * 0.09, y: y))
            p.addQuadCurve(to: CGPoint(x: x, y: y - h * 1.25), control: CGPoint(x: x - h * 0.2, y: y - h * 0.45))
            ctx.fill(p, with: .color(renk))
        } else {
            for p in [kutu(x - h * 0.035, y - h * 0.45, h * 0.07, h * 0.45), elips(x, y - h * 0.66, h * 0.4, h * 0.2),
                      elips(x + h * 0.12, y - h * 0.8, h * 0.25, h * 0.15)] { ctx.fill(p, with: .color(renk)) }
        }
    }

    /// Yolun vardığı fener: hep ufuktaki burundadır, `varis` (0…1) arttıkça büyür.
    private static func fener(_ ctx: GraphicsContext, _ b: YolBakisi, varis: Double) {
        let birim = b.birim * (0.1 + 0.3 * pow(varis, 1.6)), x = b.yatay(0) + 0.1 * birim, y = b.ufuk + 0.07 * birim, w = 0.27 * birim
        let kayalik: [Nokta] = [(-0.62, 0.05), (-0.4, -0.1), (-0.16, -0.17), (0.24, -0.15), (0.5, -0.06), (0.7, 0.05)]
        ctx.fill(cokgen(kayalik.map { (x + $0.x * birim, y + $0.y * birim) }), with: .color(puslu(YolBoyasi.karanlikCam, 0.16 + 0.2 * varis)))
        let taban = y - 0.15 * birim, tepe = taban - 1.1076 * birim
        // Işık huzmeleri
        for (uzun, a) in [(-3.4, 0.32), (2.2, 0.192)] {
            let u = x + uzun * birim
            ctx.fill(cokgen([(x, tepe - 0.05 * birim), (u, tepe - 0.34 * birim), (u, tepe + 0.1 * birim), (x, tepe + 0.03 * birim)]),
                     with: .linearGradient(degrade([(0xFFE7AE, a, 0), (0xFFE7AE, 0, 1)]), startPoint: CGPoint(x: x, y: 0), endPoint: CGPoint(x: u, y: 0)))
        }
        // Gövde: üç kırmızı kuşak, sağ yanı gölgede.
        func en(_ s: Double) -> Double { w * (0.5 - 0.17 * s) }
        func yer(_ s: Double) -> Double { taban - (taban - tepe) * s }
        func kusak(_ s0: Double, _ s1: Double, solu: Double = -1) -> Path {
            cokgen([(x + solu * en(s0), yer(s0)), (x + solu * en(s1), yer(s1)), (x + en(s1), yer(s1)), (x + en(s0), yer(s0))])
        }
        ctx.fill(kusak(0, 1), with: .color(boya(0xE9DDCC)))
        for s in [0.14, 0.45, 0.76] { ctx.fill(kusak(s, s + 0.15), with: .color(boya(0xB8493F))) }
        ctx.fill(kusak(0, 1, solu: 0.1), with: .color(boya(0x181234, 0.32)))
        let e = en(1)
        ctx.fill(kutu(x - e * 1.45, tepe - 0.025 * birim, e * 2.9, 0.035 * birim), with: .color(boya(0x2A2446)))
        ctx.fill(kutu(x - e * 0.8, tepe - 0.15 * birim, e * 1.6, 0.125 * birim), with: .color(AksamRenkleri.lambaIsigi))
        ctx.fill(cokgen([(x - e * 1.05, tepe - 0.15 * birim), (x, tepe - 0.25 * birim), (x + e * 1.05, tepe - 0.15 * birim)]), with: .color(boya(0x8E3B36)))
        let g = 0.75 * birim
        ctx.draw(YolLekeleri.isik, in: CGRect(x: x - g, y: tepe - 0.09 * birim - g, width: 2 * g, height: 2 * g))
    }

    private static func lamba(_ ctx: GraphicsContext, _ l: YolLambaYeri, yanik: Bool, vurgu: Bool) {
        let x = l.x, y = l.y, r = l.r, demir: UInt32 = 0x171428
        if r < 1.1 {
            // Uzaktaki lambalar bir ışık dizisidir.
            let c = yanik ? 1.5 + 7 * l.k : 1 + 4 * l.k
            ctx.fill(elips(x, y, c, c), with: .color(yanik ? boya(0xFFDF9C) : boya(0xA8ACDC, 0.62)))
        } else {
            ctx.stroke(cizgi([(x, l.taban), (x, y + r * 0.9)]), with: .color(puslu(demir, l.k + 0.1)),
                       style: StrokeStyle(lineWidth: max(0.9, r * 0.32), lineCap: .round))
            if r > 4 {
                // Ayak, bilezik ve direğin ışık alan kenarı
                let ayak: [Nokta] = [(-0.52, 0.1), (-0.34, -0.55), (-0.2, -1.5), (0.2, -1.5), (0.34, -0.55), (0.52, 0.1)]
                ctx.fill(cokgen(ayak.map { (x + $0.x * r, l.taban + $0.y * r) }), with: .color(boya(demir)))
                ctx.fill(kutu(x - r * 0.3, y + r * 1.75, r * 0.6, r * 0.2), with: .color(boya(demir)))
                ctx.fill(kutu(x - r * 0.15, y + r * 1.1, max(0.8, r * 0.09), l.taban - y - r * 2.4),
                         with: .color(yanik ? boya(0xFFD68A, 0.42) : boya(0xAAB0E2, 0.3)))
            }
            // Fener camı yukarı doğru açılır, üstünde küçük çatı.
            let cam = cokgen([(x - r * 0.5, y + r * 0.92), (x - r * 0.78, y - r * 0.55), (x + r * 0.78, y - r * 0.55), (x + r * 0.5, y + r * 0.92)])
            ctx.fill(cam, with: .color(yanik ? boya(0xFFF0C4) : boya(0x454A78)))
            if r > 3 {
                let bicim = StrokeStyle(lineWidth: max(0.7, r * 0.09), lineJoin: .round), renk = boya(yanik ? demir : 0x8D93C4)
                ctx.stroke(cam, with: .color(renk), style: bicim)
                ctx.stroke(cizgi([(x, y - r * 0.5), (x, y + r * 0.9)]), with: .color(renk), style: bicim)
            }
            ctx.fill(cokgen([(x - r * 1.02, y - r * 0.5), (x - r * 0.3, y - r * 1.2), (x + r * 0.3, y - r * 1.2), (x + r * 1.02, y - r * 0.5)]),
                     with: .color(boya(demir)))
            if r > 4 {
                ctx.stroke(cizgi([(x - r * 1.02, y - r * 0.5), (x + r * 1.02, y - r * 0.5)]),
                           with: .color(yanik ? boya(0xFFDC96, 0.6) : boya(0x969CD0, 0.65)), lineWidth: max(0.7, r * 0.07))
                ctx.fill(elips(x, y - r * 1.32, r * 0.17, r * 0.17), with: .color(boya(demir)))
            }
        }
        if vurgu {
            let halka = max(9, r * 1.75)
            ctx.stroke(elips(x, y, halka, halka), with: .color(boya(0xFFE7AE, 0.95)), lineWidth: 2)
        }
    }
}
#endif
