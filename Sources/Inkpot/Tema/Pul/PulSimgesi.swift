#if os(macOS)
import SwiftUI

/// Pul temasının çizgi simgeleri: taslaktaki çizimlerin aynısı (24 birimlik ızgara, 2 birim yuvarlak uçlu çizgi). SF
/// Symbols'ta karşılıkları daha kalın ya da başka biçimdedir. Rengi çevresinin yazı rengidir. Süstür: adı düğmededir.
struct PulSimgesi: View {
    enum Cizim {
        case oku, kasaba, hikaye, kitaplik, ses, kolay, sag, sol, baglanti, yapistir, dosya
    }

    let cizim: Cizim
    var boyut: CGFloat = 18

    var body: some View {
        PulSimgeSekli(cizim: cizim)
            .stroke(style: StrokeStyle(lineWidth: boyut / 12, lineCap: .round, lineJoin: .round))
            .frame(width: boyut, height: boyut)
            .accessibilityHidden(true)
    }
}

private struct PulSimgeSekli: Shape {
    let cizim: PulSimgesi.Cizim

    func path(in rect: CGRect) -> Path {
        let kat = min(rect.width, rect.height) / 24
        return yol.applying(CGAffineTransform(a: kat, b: 0, c: 0, d: kat, tx: rect.minX, ty: rect.minY))
    }

    private nonisolated var yol: Path {
        var p = Path()
        func n(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: x, y: y) }
        func cizgi(_ noktalar: [CGPoint], kapali: Bool = false) {
            p.addLines(noktalar)
            if kapali { p.closeSubpath() }
        }
        func kutu(_ x: CGFloat, _ y: CGFloat, _ en: CGFloat, _ boy: CGFloat, _ kose: CGFloat) {
            p.addRoundedRect(in: CGRect(x: x, y: y, width: en, height: boy),
                             cornerSize: CGSize(width: kose, height: kose))
        }
        switch cizim {
        case .oku:
            p.move(to: n(2, 5))
            p.addCurve(to: n(12, 6), control1: n(5, 4), control2: n(8, 4))
            p.addCurve(to: n(22, 5), control1: n(16, 4), control2: n(19, 4))
            p.addLine(to: n(22, 19))
            p.addCurve(to: n(12, 20), control1: n(19, 18), control2: n(16, 18))
            p.addCurve(to: n(2, 19), control1: n(8, 18), control2: n(5, 18))
            p.closeSubpath()
            cizgi([n(12, 6), n(12, 20)])
        case .kasaba:
            cizgi([n(3, 11), n(8, 6), n(13, 11), n(13, 20), n(3, 20)], kapali: true)
            cizgi([n(13, 13), n(17, 9), n(21, 13), n(21, 20), n(13, 20)])
        case .hikaye:
            kutu(3, 4, 8, 7, 1.5)
            kutu(13, 4, 8, 7, 1.5)
            kutu(3, 13, 8, 7, 1.5)
            kutu(13, 13, 8, 7, 1.5)
        case .kitaplik:
            cizgi([n(4, 4), n(8, 4), n(8, 20), n(4, 20)], kapali: true)
            cizgi([n(10, 4), n(14, 4), n(14, 20), n(10, 20)], kapali: true)
            cizgi([n(16, 5), n(19.5, 4), n(22.5, 19), n(19, 20)], kapali: true)
        case .ses:
            cizgi([n(11, 5), n(6, 9), n(3, 9), n(3, 15), n(6, 15), n(11, 19)], kapali: true)
            p.move(to: n(15.5, 8.5))
            p.addCurve(to: n(15.5, 15.5), control1: n(17.41, 10.44), control2: n(17.41, 13.56))
        case .kolay:
            cizgi([n(4, 7), n(20, 7)])
            cizgi([n(7, 12), n(17, 12)])
            cizgi([n(10, 17), n(14, 17)])
        case .sag:
            cizgi([n(5, 12), n(19, 12)])
            cizgi([n(13, 6), n(19, 12), n(13, 18)])
        case .sol:
            cizgi([n(19, 12), n(5, 12)])
            cizgi([n(11, 6), n(5, 12), n(11, 18)])
        case .baglanti:
            p.move(to: n(10, 14))
            p.addCurve(to: n(15.7, 14), control1: n(11.57, 15.59), control2: n(14.13, 15.59))
            p.addLine(to: n(18.7, 11))
            p.addCurve(to: n(18.7, 5.3), control1: n(20.27, 9.43), control2: n(20.27, 6.87))
            p.addCurve(to: n(13, 5.3), control1: n(17.13, 3.73), control2: n(14.57, 3.73))
            p.addLine(to: n(12, 6.3))
            // Öbür halka: aynısı, ortanın çevresinde yarım tur dönmüş.
            p.move(to: n(14, 10))
            p.addCurve(to: n(8.3, 10), control1: n(12.43, 8.41), control2: n(9.87, 8.41))
            p.addLine(to: n(5.3, 13))
            p.addCurve(to: n(5.3, 18.7), control1: n(3.73, 14.57), control2: n(3.73, 17.13))
            p.addCurve(to: n(11, 18.7), control1: n(6.87, 20.27), control2: n(9.43, 20.27))
            p.addLine(to: n(12, 17.7))
        case .yapistir:
            kutu(6, 5, 12, 16, 2)
            cizgi([n(9, 5), n(9, 3), n(15, 3), n(15, 5)])
            cizgi([n(9, 11), n(15, 11)])
            cizgi([n(9, 15), n(13, 15)])
        case .dosya:
            cizgi([n(7, 3), n(14, 3), n(19, 8), n(19, 21), n(7, 21)], kapali: true)
            cizgi([n(14, 3), n(14, 8), n(19, 8)])
        }
        return p
    }
}

/// Düğmedeki `Label`: simgesi verilirse taslaktaki çizim, yoksa düğmenin kendi SF simgesi.
struct PulEtiketi: LabelStyle {
    let cizim: PulSimgesi.Cizim?

    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: 9) {
            if let cizim {
                PulSimgesi(cizim: cizim)
            } else {
                configuration.icon.font(.system(size: 15, weight: .semibold))
            }
            configuration.title
        }
    }
}
#endif
