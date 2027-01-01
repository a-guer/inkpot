#if os(macOS)
import InkpotCore
import SwiftUI

/// Hazır metnin kapağı: metnin içindeki ilk çift iki renkte yan yana, tek sözcükse dairenin içinde. Renkler ve desen
/// kimliğinden çıkar; yan yana sığmayan uzun çift alt alta yazılır (`KapakYerlesimi`). Yalnız renk ve yazıdır; yüzlercesi
/// aynı rafta durur.
struct HazirKapak: View {
    /// Sözcüklerin ölçüldüğü punto.
    private static let olcuPuntosu: CGFloat = 20
    let sozcukler: [String]
    let bir, iki: Color
    let zemin: Color
    let yazi: Color
    let desen: Int
    let kose: CGFloat

    /// `renkler`: altı renklik palet; verilmezse temanın kapak renkleri. `zemin`: solan renklerin karıştığı kâğıt.
    init(id: String, k: [String], renkler: [Color]? = nil, zemin: Color = Tema.Renk.kartYuzeyi,
         yazi: Color = Tema.Renk.murekkep, kose: CGFloat = min(Tema.Kose.cip, 12)) {
        let d = kapakDeseni(id)
        sozcukler = k.first.map { ciftYanlari($0) }.map { [$0.a, $0.b].compactMap { $0 } } ?? []
        bir = renkler?[d.renk] ?? Tema.Renk.kapak(d.renk)
        iki = renkler?[d.oteki] ?? Tema.Renk.kapak(d.oteki)
        self.zemin = zemin
        self.yazi = yazi
        self.kose = kose
        desen = d.desen
    }

    var body: some View {
        GeometryReader { g in
            let ct = Tema.Yazi.baslikCT(Self.olcuPuntosu, dar: true)
            let y = KapakYerlesimi(desen: desen, sozcukler: sozcukler, boyut: g.size) {
                Double(Tema.Yazi.en($0, ct, boyut: Self.olcuPuntosu) / Self.olcuPuntosu)
            }
            ZStack(alignment: .topLeading) {
                zeminRengi(y.yuz)
                if y.yuz == .ikiDaire { KapakSekli(yuz: y.yuz, ikinci: false).fill(bir) }
                KapakSekli(yuz: y.yuz, ikinci: true).fill(iki)
                ForEach(Array(zip(sozcukler, y.yerler).enumerated()), id: \.offset) { _, s in
                    sozcuk(s.0, CGFloat(y.punto))
                        .frame(width: s.1.width, height: s.1.height)
                        .offset(x: s.1.minX, y: s.1.minY)
                }
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: kose, style: .continuous))
        .environment(\.locale, ingilizceYerel)
        .accessibilityHidden(true)
    }

    @ViewBuilder private func zeminRengi(_ yuz: KapakYuzu) -> some View {
        if yuz == .ikiDaire {
            zemin
            bir.opacity(0.45)
        } else {
            bir
        }
    }

    private func sozcuk(_ s: String, _ boy: CGFloat) -> some View {
        Text(verbatim: s)
            .font(Tema.Yazi.baslik(boy, dar: true))
            .tracking(-0.01 * boy)
            .foregroundStyle(yazi)
            .multilineTextAlignment(.center)
            .lineLimit(s.contains(" ") ? 2 : 1)
            // Ölçü ile çizim arasındaki küçük fark için; asıl boyu `KapakYerlesimi` seçer.
            .minimumScaleFactor(0.7)
    }
}

private struct KapakSekli: Shape {
    let yuz: KapakYuzu
    /// Çiftin öbür yanının rengi; `ikiDaire`de ilk daire de çizilir.
    let ikinci: Bool

    func path(in r: CGRect) -> Path {
        func daire(_ x: CGFloat, _ y: CGFloat, _ cap: CGFloat) -> Path {
            Path(ellipseIn: CGRect(x: r.minX + x, y: r.minY + y, width: cap, height: cap))
        }
        let (w, h) = (r.width, r.height)
        switch yuz {
        case .yanYana:
            return Path(CGRect(x: r.midX, y: r.minY, width: w / 2, height: h))
        case .capraz:
            var p = Path()
            p.addLines([CGPoint(x: r.maxX, y: r.minY), CGPoint(x: r.maxX, y: r.maxY), CGPoint(x: r.minX, y: r.maxY)])
            p.closeSubpath()
            return p
        case .ufuk:
            return daire(w * (0.5 - 0.95), h * 0.52, w * 1.9)
        case .ikiDaire:
            let cap = w * 0.62
            return daire(ikinci ? w * 1.07 - cap : w * -0.07, (h - cap) / 2, cap)
        case .tek:
            let cap = w * 0.76
            return daire((w - cap) / 2, h / 2 - cap * 0.34, cap)
        }
    }
}
#endif
