#if os(macOS)
import InkpotCore
import SwiftUI

/// Hazır metnin kapağı: metnin içindeki ilk çift iki renkte yan yana, tek sözcükse dairenin içinde. Desen ve renkler
/// kimliğinden çıkar: aynı metin her yerde aynı kapaktadır. Yalnız renk ve yazıdır; yüzlercesi aynı rafta durur.
struct HazirKapak: View {
    let sozcukler: (a: String, b: String?)?
    let bir, iki: Color
    let zemin: Color
    let yazi: Color
    let desen: KapakYuzu
    let kose: CGFloat

    /// `renkler`: altı renklik palet; verilmezse temanın kapak renkleri. `zemin`: solan renklerin karıştığı kâğıt.
    init(id: String, k: [String], renkler: [Color]? = nil, zemin: Color = Tema.Renk.kartYuzeyi,
         yazi: Color = Tema.Renk.murekkep, kose: CGFloat = min(Tema.Kose.cip, 12)) {
        let d = kapakDeseni(id)
        sozcukler = k.first.map { ciftYanlari($0) }
        bir = renkler?[d.renk] ?? Tema.Renk.kapak(d.renk)
        iki = renkler?[d.oteki] ?? Tema.Renk.kapak(d.oteki)
        self.zemin = zemin
        self.yazi = yazi
        self.kose = kose
        desen = sozcukler?.b == nil ? .tek : KapakYuzu(rawValue: d.desen) ?? .yanYana
    }

    var body: some View {
        ZStack {
            zeminRengi
            if desen == .ikiDaire { KapakSekli(yuz: desen, ikinci: false).fill(bir) }
            KapakSekli(yuz: desen, ikinci: true).fill(iki)
            if let sozcukler {
                KapakYazisi(yuz: desen) {
                    sozcuk(sozcukler.a)
                    if let b = sozcukler.b { sozcuk(b) }
                }
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: kose, style: .continuous))
        .environment(\.locale, ingilizceYerel)
        .accessibilityHidden(true)
    }

    @ViewBuilder private var zeminRengi: some View {
        if desen == .ikiDaire {
            zemin
            bir.opacity(0.45)
        } else {
            bir
        }
    }

    private func sozcuk(_ s: String) -> some View {
        let boy: CGFloat = switch s.count {
        case ...6: 25
        case ...9: 21
        case ...13: 17
        default: 14
        }
        return Text(verbatim: s)
            .font(Tema.Yazi.baslik(boy))
            .tracking(-0.01 * boy)
            .foregroundStyle(yazi)
            .multilineTextAlignment(.center)
            .lineLimit(s.contains(" ") ? 2 : 1)
            .minimumScaleFactor(0.5)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

/// Kapağın deseni (`KapakDeseni.desen`); `tek`, zıddı olmayan sözcüğün dairesi.
enum KapakYuzu: Int {
    case yanYana, capraz, ufuk, ikiDaire, tek

    /// Sözcüklerin yeri.
    func yerler(_ r: CGRect) -> [CGRect] {
        func pay(_ ust: CGFloat, _ sag: CGFloat, _ alt: CGFloat, _ sol: CGFloat) -> CGRect {
            CGRect(x: r.minX + sol, y: r.minY + ust, width: max(r.width - sol - sag, 0), height: max(r.height - ust - alt, 0))
        }
        let (w, h) = (r.width, r.height)
        return switch self {
        case .yanYana: [pay(14, w * 0.5, 0, 6), pay(14, 6, 0, w * 0.5)]
        case .capraz: [pay(24, w * 0.34, 34, 8), pay(56, 8, 6, w * 0.34)]
        case .ufuk: [pay(14, 30, h * 0.48, 34), pay(h * 0.56, 24, 4, 24)]
        case .ikiDaire: [pay(12, w * 0.51, 0, 4), pay(12, 4, 0, w * 0.51)]
        case .tek: [pay(22, w * 0.14, 2, w * 0.14)]
        }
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

/// Sözcükleri desenin boş yerlerine koyar.
private struct KapakYazisi: Layout {
    let yuz: KapakYuzu

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        proposal.replacingUnspecifiedDimensions(by: CGSize(width: 184, height: 104))
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        for (alt, yer) in zip(subviews, yuz.yerler(bounds)) {
            alt.place(at: yer.origin, proposal: ProposedViewSize(yer.size))
        }
    }
}
#endif
