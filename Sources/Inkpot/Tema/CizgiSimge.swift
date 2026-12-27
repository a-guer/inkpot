#if os(macOS)
import SwiftUI

/// Taslakların kendi çizgi simgeleri (24×24 kutuda, 2 birim yuvarlak uçlu çizgi); beş temada aynıdır. SF Symbols'taki
/// karşılıkları başka biçimdedir. Kabuk, Oku, kart ve Kitaplık düğmeleri bunları kullanır.
enum CizgiSimgesi {
    case oku, kasaba, hikaye, kitaplik, ses, kolay, kapat, sag, sol, baglanti, yapistir, dosya, arti, oyna, duraklat

    /// Bölümün simgesi.
    init(_ oge: DuzenBaglami.Oge) {
        switch oge {
        case .oku: self = .oku
        case .kasaba: self = .kasaba
        case .hikaye: self = .hikaye
        case .kitaplik: self = .kitaplik
        }
    }
}

/// Simge, çevresinin yazı renginde. Süstür: adı düğmenin VoiceOver etiketindedir.
struct CizgiSimge: View {
    let simge: CizgiSimgesi
    let boyut: CGFloat
    /// 24'lük kutudaki çizgi kalınlığı.
    let kalinlik: CGFloat

    init(_ simge: CizgiSimgesi, _ boyut: CGFloat = 18, kalinlik: CGFloat = 2) {
        self.simge = simge
        self.boyut = boyut
        self.kalinlik = kalinlik
    }

    var body: some View {
        CizgiSekli(simge: simge)
            .stroke(style: StrokeStyle(lineWidth: max(kalinlik * boyut / 24, 1), lineCap: .round, lineJoin: .round))
            .frame(width: boyut, height: boyut)
            .accessibilityHidden(true)
    }
}

/// Simgenin çizgileri; 24×24 kutudan çerçeveye ölçeklenir.
struct CizgiSekli: Shape {
    let simge: CizgiSimgesi

    func path(in rect: CGRect) -> Path {
        let k = min(rect.width, rect.height) / 24
        let tasima = CGAffineTransform(translationX: rect.midX - 12 * k, y: rect.midY - 12 * k)
        return cizim.applying(CGAffineTransform(scaleX: k, y: k).concatenating(tasima))
    }

    private var cizim: Path {
        var p = Path()
        switch simge {
        case .oku:
            p.move(to: n(2, 5))
            p.addCurve(to: n(12, 6), control1: n(5, 4), control2: n(8, 4))
            p.addCurve(to: n(22, 5), control1: n(16, 4), control2: n(19, 4))
            p.addLine(to: n(22, 19))
            p.addCurve(to: n(12, 20), control1: n(19, 18), control2: n(16, 18))
            p.addCurve(to: n(2, 19), control1: n(8, 18), control2: n(5, 18))
            p.closeSubpath()
            cizgi(&p, [n(12, 6), n(12, 20)])
        case .kasaba:
            cizgi(&p, [n(3, 11), n(8, 6), n(13, 11), n(13, 20), n(3, 20)], kapali: true)
            cizgi(&p, [n(13, 13), n(17, 9), n(21, 13), n(21, 20), n(13, 20)])
        case .hikaye:
            kutu(&p, 3, 4, 8, 7, 1.5)
            kutu(&p, 13, 4, 8, 7, 1.5)
            kutu(&p, 3, 13, 8, 7, 1.5)
            kutu(&p, 13, 13, 8, 7, 1.5)
        case .kitaplik:
            kutu(&p, 4, 4, 4, 16, 0)
            kutu(&p, 10, 4, 4, 16, 0)
            cizgi(&p, [n(16, 5), n(19.5, 4), n(22.5, 19), n(19, 20)], kapali: true)
        case .ses:
            cizgi(&p, [n(11, 5), n(6, 9), n(3, 9), n(3, 15), n(6, 15), n(11, 19)], kapali: true)
            yay(&p, n(11.93, 12), 5, -44.4, 44.4)
        case .kolay:
            cizgi(&p, [n(4, 7), n(20, 7)])
            cizgi(&p, [n(7, 12), n(17, 12)])
            cizgi(&p, [n(10, 17), n(14, 17)])
        case .kapat:
            cizgi(&p, [n(6, 6), n(18, 18)])
            cizgi(&p, [n(18, 6), n(6, 18)])
        case .sag:
            cizgi(&p, [n(5, 12), n(19, 12)])
            cizgi(&p, [n(13, 6), n(19, 12), n(13, 18)])
        case .sol:
            cizgi(&p, [n(19, 12), n(5, 12)])
            cizgi(&p, [n(11, 6), n(5, 12), n(11, 18)])
        case .baglanti:
            // Birbirine geçen iki halka; her biri iki yaydan.
            yay(&p, n(12.85, 11.19), 4, 135.4, 44.6)
            p.addLine(to: n(18.7, 11))
            yay(&p, n(15.85, 8.15), 4.03, 45, -135, tasi: false)
            p.addLine(to: n(12, 6.3))
            yay(&p, n(11.15, 12.81), 4, -44.6, -135.4)
            p.addLine(to: n(5.3, 13))
            yay(&p, n(8.15, 15.85), 4.03, 225, 45, tasi: false)
            p.addLine(to: n(12, 17.7))
        case .yapistir:
            kutu(&p, 6, 5, 12, 16, 2)
            cizgi(&p, [n(9, 5), n(9, 3), n(15, 3), n(15, 5)])
            cizgi(&p, [n(9, 11), n(15, 11)])
            cizgi(&p, [n(9, 15), n(13, 15)])
        case .dosya:
            cizgi(&p, [n(7, 3), n(14, 3), n(19, 8), n(19, 21), n(7, 21)], kapali: true)
            cizgi(&p, [n(14, 3), n(14, 8), n(19, 8)])
        case .arti:
            cizgi(&p, [n(12, 5), n(12, 19)])
            cizgi(&p, [n(5, 12), n(19, 12)])
        case .oyna:
            cizgi(&p, [n(8, 5), n(19, 12), n(8, 19)], kapali: true)
        case .duraklat:
            cizgi(&p, [n(9, 6), n(9, 18)])
            cizgi(&p, [n(15, 6), n(15, 18)])
        }
        return p
    }

    private func n(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: x, y: y) }

    private func cizgi(_ p: inout Path, _ noktalar: [CGPoint], kapali: Bool = false) {
        p.addLines(noktalar)
        if kapali { p.closeSubpath() }
    }

    private func kutu(_ p: inout Path, _ x: CGFloat, _ y: CGFloat, _ en: CGFloat, _ boy: CGFloat, _ kose: CGFloat) {
        p.addRoundedRect(in: CGRect(x: x, y: y, width: en, height: boy), cornerSize: CGSize(width: kose, height: kose))
    }

    /// Derece; açı artıyorsa ekranda saat yönünde. `tasi`: yeni çizgi başlatır, yoksa öncekinden sürer.
    private func yay(_ p: inout Path, _ merkez: CGPoint, _ yaricap: CGFloat, _ bas: Double, _ son: Double,
                     tasi: Bool = true) {
        if tasi {
            let a = CGFloat(bas * .pi / 180)
            p.move(to: CGPoint(x: merkez.x + yaricap * cos(a), y: merkez.y + yaricap * sin(a)))
        }
        p.addArc(center: merkez, radius: yaricap, startAngle: .degrees(bas), endAngle: .degrees(son), clockwise: son < bas)
    }
}

@MainActor
extension Label where Title == Text, Icon == CizgiSimge {
    /// Taslağın çizgi simgesiyle etiket.
    init(_ ad: String, cizgi: CizgiSimgesi, boyut: CGFloat = 18) {
        self.init { Text(ad) } icon: { CizgiSimge(cizgi, boyut) }
    }
}

/// Simge ve ad ortalı, taslaktaki 9 pt aralıkla (`Label`in kendi düzeni simgeyi yazının tabanına oturtur).
struct CizgiEtiketi: LabelStyle {
    var aralik: CGFloat = 9

    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: aralik) {
            configuration.icon
            configuration.title
        }
    }
}
#endif
