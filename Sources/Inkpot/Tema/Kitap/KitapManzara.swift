#if os(macOS)
import InkpotCore
import SwiftUI

/// "Yeni bir sayfa aç"ın üstündeki resim: okurun son hikâyesinin ilk karesi; hikâye yoksa çizilmiş bir kıyı manzarası.
struct KitapKapakResmi: View {
    let durum: UygulamaDurumu
    let boyut: CGSize
    /// Kare 4:3 çizilir ve kareye ortalanır; taslağın sayfasında (528 pt) keskin duracak boyda hazırlanır.
    private static let raster: CGFloat = 540

    private var yol: String? {
        if case .hazir(let y) = durum.kareDurumu(1) { return y }
        return nil
    }

    var body: some View {
        ZStack {
            if let yol {
                SVGResmi(yol, boyut: Self.raster, daire: false, cerceve: false, solarak: true, sekil: .serbest,
                         kagit: Tema.Renk.resimKagidi)
                    .scaleEffect(boyut.width / Self.raster)
                    .frame(width: boyut.width, height: boyut.height)
                    .environment(\.okumaResmi, true)
                    .transition(.opacity)
            } else {
                KitapManzara()
                    .transition(.opacity)
            }
        }
        .frame(width: boyut.width, height: boyut.height)
        .clipped()
        .accessibilityHidden(true)
    }
}

/// Kıyıda ev, deniz feneri, bulut ve yağmur. Durağandır; 528 × 352'lik tasarım çerçeveyi doldurur, taşan kırpılır.
private struct KitapManzara: View {
    @Environment(\.colorScheme) private var renkDuzeni

    var body: some View {
        let koyu: Bool = renkDuzeni == .dark
        Canvas { baglam, boyut in
            var c = baglam
            let olcek: CGFloat = max(boyut.width / 528, boyut.height / 352)
            c.translateBy(x: (boyut.width - 528 * olcek) / 2, y: (boyut.height - 352 * olcek) / 2)
            c.scaleBy(x: olcek, y: olcek)
            KitapManzaraCizimi.ciz(c)
        }
        // Koyu sayfada göz almasın.
        .brightness(koyu ? -0.12 : 0)
        .saturation(koyu ? 0.85 : 1)
    }
}

/// Manzaranın parçaları, 528 × 352'lik tasarım koordinatlarında.
private enum KitapManzaraCizimi {
    static func ciz(_ c: GraphicsContext) {
        gok(c)
        kiyi(c)
        fener(c)
        ev(c)
        yagmur(c)
    }

    private static func renk(_ h: UInt32) -> GraphicsContext.Shading { .color(Tema.Renk.sabit(h)) }

    private static func dikdortgen(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat) -> Path {
        Path(CGRect(x: x, y: y, width: w, height: h))
    }

    /// Köşeler x, y, x, y… sırasıyla.
    private static func cokgen(_ n: [CGFloat]) -> Path {
        var p = Path()
        var i = 0
        while i + 1 < n.count {
            let nokta = CGPoint(x: n[i], y: n[i + 1])
            if i == 0 { p.move(to: nokta) } else { p.addLine(to: nokta) }
            i += 2
        }
        p.closeSubpath()
        return p
    }

    private static func gok(_ c: GraphicsContext) {
        c.fill(dikdortgen(-200, -200, 928, 752), with: renk(0xE3ECF2))
        c.fill(Path(ellipseIn: CGRect(x: 58, y: 40, width: 62, height: 62)), with: renk(0xF4D58A))
        // Bulut: üç daire ve düz taban.
        let bulut = renk(0xB9C6D1)
        c.fill(Path(ellipseIn: CGRect(x: 226, y: 52, width: 74, height: 60)), with: bulut)
        c.fill(Path(ellipseIn: CGRect(x: 268, y: 30, width: 92, height: 84)), with: bulut)
        c.fill(Path(ellipseIn: CGRect(x: 334, y: 56, width: 70, height: 56)), with: bulut)
        c.fill(Path(roundedRect: CGRect(x: 226, y: 80, width: 178, height: 34), cornerRadius: 17), with: bulut)
    }

    private static func kiyi(_ c: GraphicsContext) {
        c.fill(dikdortgen(-200, 214, 928, 400), with: renk(0x8DB3C9))
        let dalgalar: [CGPoint] = [CGPoint(x: 300, y: 236), CGPoint(x: 392, y: 250), CGPoint(x: 486, y: 236),
                                   CGPoint(x: 344, y: 268), CGPoint(x: 494, y: 272)]
        var dalga = Path()
        for d in dalgalar {
            dalga.move(to: d)
            dalga.addQuadCurve(to: CGPoint(x: d.x + 34, y: d.y), control: CGPoint(x: d.x + 17, y: d.y - 9))
        }
        c.stroke(dalga, with: renk(0xDCEAF2), style: StrokeStyle(lineWidth: 3, lineCap: .round))
        var tepe = Path()
        tepe.move(to: CGPoint(x: -200, y: 212))
        tepe.addCurve(to: CGPoint(x: 330, y: 300), control1: CGPoint(x: 60, y: 186), control2: CGPoint(x: 230, y: 216))
        tepe.addLine(to: CGPoint(x: 728, y: 316))
        tepe.addLine(to: CGPoint(x: 728, y: 600))
        tepe.addLine(to: CGPoint(x: -200, y: 600))
        tepe.closeSubpath()
        c.fill(tepe, with: renk(0x8FAE84))
        var patika = Path()
        patika.move(to: CGPoint(x: 138, y: 252))
        patika.addCurve(to: CGPoint(x: 300, y: 372), control1: CGPoint(x: 150, y: 300), control2: CGPoint(x: 250, y: 300))
        c.stroke(patika, with: renk(0xE9DCC0), style: StrokeStyle(lineWidth: 20, lineCap: .round))
    }

    private static func fener(_ c: GraphicsContext) {
        let kirmizi = renk(0xC8442B), koyu = renk(0x3A404A)
        c.fill(Path(ellipseIn: CGRect(x: 398, y: 288, width: 108, height: 40)), with: renk(0x7B756C))
        c.fill(cokgen([430, 306, 437, 150, 467, 150, 474, 306]), with: renk(0xFBF7EE))
        c.fill(cokgen([435, 196, 436, 172, 468, 172, 469, 196]), with: kirmizi)
        c.fill(cokgen([432, 252, 433.5, 224, 470.5, 224, 472, 252]), with: kirmizi)
        c.fill(dikdortgen(430, 144, 44, 8), with: koyu)
        c.fill(dikdortgen(439, 120, 26, 24), with: renk(0xF4D58A))
        c.fill(cokgen([434, 120, 452, 102, 470, 120]), with: koyu)
    }

    private static func ev(_ c: GraphicsContext) {
        let cam = renk(0x8DB3C9)
        c.fill(dikdortgen(150, 116, 16, 40), with: renk(0x8A5A44))
        c.fill(dikdortgen(74, 160, 116, 92), with: renk(0xFBF1DC))
        c.fill(cokgen([58, 164, 132, 104, 206, 164]), with: renk(0xB4482F))
        c.fill(dikdortgen(122, 204, 28, 48), with: renk(0x2F7D5B))
        c.fill(dikdortgen(88, 184, 24, 26), with: cam)
        c.fill(dikdortgen(160, 184, 20, 26), with: cam)
    }

    private static func yagmur(_ c: GraphicsContext) {
        var damlalar = Path()
        for i in 0..<9 {
            let x: CGFloat = 240 + CGFloat(i) * 19
            let y: CGFloat = 128 + CGFloat((i * 37) % 46)
            damlalar.move(to: CGPoint(x: x, y: y))
            damlalar.addLine(to: CGPoint(x: x - 6, y: y + 20))
        }
        c.stroke(damlalar, with: renk(0x5B87A6), style: StrokeStyle(lineWidth: 3.5, lineCap: .round))
    }
}
#endif
