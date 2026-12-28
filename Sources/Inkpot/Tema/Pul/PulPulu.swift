#if os(macOS)
import InkpotCore
import SwiftUI

// Posta pulu: delikli kenar, dikiş, renkli yüz, resim, kelime ve öğrenilen kelimede damga. Geometri çekirdektedir
// (`PulKenari`, `PulDamgasi`); burada bir ölçü için bir kez yola çevrilir (`PulKalibi`) ve bütün pullar onu paylaşır.

/// Tek ölçüdeki bütün pulların ortak yolları.
struct PulKalibi: Equatable {
    let olcu: CGSize
    let kenar: PulKenari
    let dis: Path
    let dikis: Path
    let damga: Path
    let damgaKalinligi: CGFloat
    /// Resmin çizildiği boy: 4'ün katı. Pencere sürüklenirken her noktada yeni resim üretilmez.
    let resimBoyu: CGFloat

    init(olcu: CGSize) {
        self.olcu = olcu
        let k = PulKenari(olcu: olcu)
        kenar = k
        dis = PulKalibi.yol(k.yol)
        var d = Path()
        d.addRects(k.dikisler)
        dikis = d
        let m = PulDamgasi(pul: olcu)
        damga = PulKalibi.damgaYolu(m)
        damgaKalinligi = m.cizgiKalinligi
        resimBoyu = max((k.resim.width / 4).rounded(.down) * 4, 0)
    }

    private static func yol(_ adimlar: [PulYolu]) -> Path {
        var p = Path()
        for adim in adimlar {
            switch adim {
            case .tasi(let n): p.move(to: n)
            case .cizgi(let n): p.addLine(to: n)
            case .egri(let n, let k1, let k2): p.addCurve(to: n, control1: k1, control2: k2)
            case .kapat: p.closeSubpath()
            }
        }
        return p
    }

    private static func damgaYolu(_ d: PulDamgasi) -> Path {
        var p = Path()
        for r in [d.disYaricap, d.icYaricap] where r > 0 {
            p.addEllipse(in: CGRect(x: d.merkez.x - r, y: d.merkez.y - r, width: 2 * r, height: 2 * r))
        }
        for dalga in d.dalgalar {
            p.move(to: dalga.baslangic)
            for e in dalga.egriler { p.addQuadCurve(to: e.bitis, control: e.kontrol) }
        }
        return p
    }
}

/// Bir pul. Süstür: VoiceOver etiketi onu saran düğmededir.
struct PulPulu: View {
    let kalip: PulKalibi
    let resim: String?
    let etiket: String
    let yuz: HalkaRengi
    let damgali: Bool
    var dikis: Color = PulRenk.dikis

    var body: some View {
        ZStack(alignment: .topLeading) {
            kalip.dis
                .fill(PulRenk.pul)
                .shadow(color: Color.black.opacity(0.3), radius: 1.5, y: 2)
            kalip.dikis.fill(dikis)
            yuzey
            yazi
            if damgali { damga }
        }
        .frame(width: kalip.olcu.width, height: kalip.olcu.height, alignment: .topLeading)
        .accessibilityHidden(true)
    }

    private var yuzey: some View {
        let r = kalip.kenar.yuzey
        let resimUstu = kalip.kenar.resim.minY - r.minY + (kalip.kenar.resim.height - kalip.resimBoyu) / 2
        return Rectangle()
            .fill(PulRenk.yuz(yuz))
            .overlay(alignment: .top) {
                if kalip.resimBoyu >= 8 {
                    SVGResmi(resim, boyut: kalip.resimBoyu, cerceve: false, yerTutucu: false, solarak: true,
                             sekil: .serbest, kagit: .clear)
                        .padding(.top, resimUstu)
                }
            }
            .frame(width: r.width, height: r.height)
            .offset(x: r.minX, y: r.minY)
    }

    @ViewBuilder
    private var yazi: some View {
        if let e = kalip.kenar.etiket, !etiket.isEmpty {
            Text(verbatim: etiket)
                .font(PulYazi.baslik(kalip.kenar.yaziBoyu, 700))
                .foregroundStyle(PulRenk.murekkep)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .environment(\.locale, ingilizceYerel)
                .frame(width: e.width, height: e.height, alignment: .leading)
                .offset(x: e.minX, y: e.minY)
        }
    }

    /// Damganın dalgaları pulun kenarında kesilir.
    private var damga: some View {
        kalip.damga
            .stroke(PulRenk.murekkep.opacity(0.5), lineWidth: kalip.damgaKalinligi)
            .clipShape(kalip.dis)
            .transition(.opacity)
    }
}

extension PulPulu {
    init(kalip: PulKalibi, oge: PulOgesi, dikis: Color = PulRenk.dikis) {
        self.init(kalip: kalip, resim: oge.resim, etiket: oge.id.lemma, yuz: .pul(oge), damgali: oge.damgali,
                  dikis: dikis)
    }
}

/// Albümde boş pul yeri: soluk delikli çerçeve. `yerler` verilen her köşeye bir yer çizer (tek `Canvas`).
struct PulBosYerler: View {
    let kalip: PulKalibi
    let yerler: [CGPoint]
    let renk: Color

    var body: some View {
        let yol = kalip.dis, dolgu = renk.opacity(0.05), cizgi = renk.opacity(0.26)
        Canvas { cizim, _ in
            for yer in yerler {
                var c = cizim
                c.translateBy(x: yer.x, y: yer.y)
                c.fill(yol, with: .color(dolgu))
                c.stroke(yol, with: .color(cizgi), lineWidth: 1)
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

/// Kelime defterinden pul listesi. Defter ya da öğrenme durumu değişmedikçe yeniden kurulmaz: sayfa okunurken ve fare
/// gezerken görünüm sık çizilir. Gözlenmez; gözlenen sürüm sayılarıdır.
@MainActor
final class PulDefteri {
    private struct Anahtar: Equatable {
        let kelimeler: Int
        let ogrenme: Int
        let siklikVar: Bool
    }

    private var anahtar: Anahtar? = nil
    private(set) var pullar: [PulOgesi] = []
    private(set) var resimden: [String: PulOgesi] = [:]
    private(set) var birikmis = 0

    func guncel(_ durum: UygulamaDurumu) -> PulDefteri {
        let siklik = durum.siklik
        let yeni = Anahtar(kelimeler: durum.kelimelerSurumu, ogrenme: durum.ogrenmeSurumu, siklikVar: siklik != nil)
        guard yeni != anahtar else { return self }
        anahtar = yeni
        let anlik = durum.anlik
        pullar = pulDizisi(durum.kelimeler.values) { pulDamgali(anlik.durum($0, siklik: siklik)) }
        resimden = Dictionary(pullar.map { ($0.resim, $0) }, uniquingKeysWith: { ilk, _ in ilk })
        birikmis = birikenPul(pullar)
        return self
    }
}
#endif
