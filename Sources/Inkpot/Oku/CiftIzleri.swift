#if os(macOS)
import InkpotCore
import SwiftUI

/// İşaretli sözcüklerin sınırları (akıştaki sıra → yer).
struct CiftIzCapalari: PreferenceKey {
    static var defaultValue: [Int: Anchor<CGRect>] { [:] }
    static func reduce(value: inout [Int: Anchor<CGRect>], nextValue: () -> [Int: Anchor<CGRect>]) {
        value.merge(nextValue()) { ilk, _ in ilk }
    }
}

/// Metnin eş ve zıt izleri: hangi sözcükler boyanır, hangisi öne çıkar.
struct SayfaIzleri: Equatable {
    var kosular: [CiftKosusu] = []
    /// Yalnız notu olan sözcükler (akıştaki sıra).
    var notlar: [Int] = []
    /// Kartı açık sözcüğün çiftleri: iki yanları da belirginleşir.
    var acik: Set<Int> = []
    /// Kartı açık sözcük (akıştaki sıra); izinin çevresi çizilir. Tema seçili sözcüğü kendisi boyuyorsa nil.
    var secili: Int? = nil

    var bos: Bool { kosular.isEmpty && notlar.isEmpty }

    /// İzin üstünde duran sözcükler.
    var izliler: Set<Int> { Set(kosular.flatMap(\.ogeler)) }
}

func sayfaIzleri(_ ogeler: [AkisOgesi], parcalar: [OkumaParcasi], isaretler: [Int: CiftIsareti], acik: Set<Int>,
                 secili: Int?) -> SayfaIzleri {
    guard !isaretler.isEmpty else { return SayfaIzleri() }
    func belirtec(_ i: Int) -> Int? {
        ogeler[i].parca.flatMap { parcalar.indices.contains($0) ? parcalar[$0].id : nil }
    }
    let notlar = ogeler.indices.filter { i in
        guard let b = belirtec(i), case .not? = isaretler[b] else { return false }
        return true
    }
    return SayfaIzleri(kosular: ciftKosulari(ogeler, parcalar: parcalar, isaretler: isaretler), notlar: notlar, acik: acik,
                       secili: secili.flatMap { s in ogeler.indices.first { belirtec($0) == s } })
}

/// Eş ve zıt anlamlıların fosforlu kalem izi, metnin arkasında tek katman: bir yan sıcak, öbürü serin. Sözcükleri itmez,
/// satırların yüksekliğini değiştirmez; yerlerini çapalardan alır. Renk tek taşıyıcı değildir: kartın bölümü hangi yan
/// olduğunu simge ve sözle söyler, "Karşıtlığı artır"da izin altında çizgi de vardır.
struct CiftIzleri: View {
    let capalar: [Int: Anchor<CGRect>]
    let izler: SayfaIzleri
    /// `OkuMetniBicimi.satirSonu`: iz satırıyla birlikte belirir.
    let satirSonu: CGFloat?
    @Environment(\.okumaOlculeri) private var olcu
    @Environment(\.acikKart) private var acikKart
    @Environment(\.colorSchemeContrast) private var karsitlik

    /// İzin sözcüğün iki yanına taşması.
    private static let tasma: CGFloat = 2

    private struct Parca: Identifiable {
        let id: Int
        let yer: CGRect
        let yan: CiftYani
        let acik: Bool
        let secili: Bool
    }

    var body: some View {
        GeometryReader { g in
            ZStack(alignment: .topLeading) {
                ForEach(parcalar(g)) { p in
                    iz(p)
                        .frame(width: p.yer.width, height: p.yer.height)
                        .bitenSatir(satirSonu.map { $0 + olcu.izAlt })
                        .offset(x: p.yer.minX, y: p.yer.minY)
                        .transition(.opacity)
                }
                ForEach(izler.notlar, id: \.self) { i in
                    if let capa = capalar[i] {
                        let r = g[capa]
                        NoktaliCizgi()
                            .stroke(Tema.Renk.soluk, style: StrokeStyle(lineWidth: 1.5, lineCap: .round, dash: [0, 3.5]))
                            .frame(width: r.width, height: 2)
                            .bitenSatir(satirSonu.map { $0 + olcu.altBosluk })
                            .offset(x: r.minX, y: r.maxY - max(olcu.altBosluk, 2))
                            .transition(.opacity)
                    }
                }
            }
        }
        .animation(Tema.Hareket.solma, value: izler)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private func parcalar(_ g: GeometryProxy) -> [Parca] {
        izler.kosular.flatMap { k in
            izKutulari(k.ogeler.compactMap { capalar[$0].map { g[$0] } }).enumerated().map { n, r in
                let yer = CGRect(x: r.minX - Self.tasma, y: r.minY + olcu.izUst, width: r.width + 2 * Self.tasma,
                                 height: max(r.height - olcu.izUst - olcu.izAlt, 0))
                return Parca(id: (k.ogeler.first ?? 0) * 64 + n, yer: yer, yan: k.yan, acik: izler.acik.contains(k.cift),
                             secili: izler.secili.map { k.ogeler.contains($0) } ?? false)
            }
        }
    }

    private func iz(_ p: Parca) -> some View {
        // Kalemin ucu yumuşaktır: köşeler birbirinin aynı değil.
        let sekil = UnevenRoundedRectangle(topLeadingRadius: 5, bottomLeadingRadius: 4, bottomTrailingRadius: 6,
                                           topTrailingRadius: 4)
        let renk = Tema.Renk.ciftRengi(p.yan, acikKart: acikKart)
        let artik = karsitlik == .increased
        let cizgi: CGFloat = p.acik ? (artik ? 4 : 3) : (artik ? 2 : 0)
        return ZStack(alignment: .bottom) {
            sekil.fill(renk.opacity(TemaPaleti.ciftIzi))
            Rectangle().fill(renk).frame(height: cizgi)
        }
        .clipShape(sekil)
        .overlay {
            if p.secili {
                sekil.inset(by: -0.75)
                    .stroke(renk.mix(with: acikKart ? Tema.AcikKart.murekkep : Tema.Renk.murekkep, by: 0.45), lineWidth: 1.5)
            }
        }
    }
}
#endif
