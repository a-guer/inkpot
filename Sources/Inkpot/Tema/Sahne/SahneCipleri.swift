#if os(macOS)
import InkpotCore
import SwiftUI

// Cümlenin altındaki çipler. Kart açıkken kelimenin anlamı, parçaları ("a raincoat / yağmurluk = rain + coat") ve eş, zıt
// sözcükleri; kart kapalıyken öne çıkan kelime, Türkçesi olmadan. Sığmayan sıra yana kayar.

struct SahneCipSirasi: View {
    let o: OkuBaglami
    let parcalar: [OkumaParcasi]
    let boyut: CGSize

    /// Taslaktaki 88 pt çipe göre.
    private var olcek: CGFloat { boyut.height / 88 }

    var body: some View {
        ScrollView(.horizontal) {
            icerik
                .kartBulaniklastir()
                .frame(minWidth: boyut.width, minHeight: boyut.height)
        }
        .scrollIndicators(.never)
        .scrollBounceBehavior(.basedOnSize, axes: .horizontal)
        // Çiplerin gölgesi kesilmesin.
        .scrollClipDisabled()
    }

    @ViewBuilder
    private var icerik: some View {
        if o.model.metinGizli {
            Color.clear.frame(width: 1, height: 1)
        } else if o.kartYanda {
            OkuKarti(o) { k in SahneKartCipleri(k: k, olcek: olcek) }
        } else if let ozet = o.oneCikan(icinde: parcalar), let parca = ozet.parca {
            SahneKelimeCipi(ozet: ozet, olcek: olcek, ac: { o.kartAc(parca) })
                .id(ozet.anahtar)
                .transition(.opacity)
        } else if parcalar.contains(where: \.kelimeMi) {
            Text("Bir kelimeye tıkla, kartı açılsın.")
                .sahneYazisi(15, 500)
                .foregroundStyle(Tema.Renk.zeminIkincil)
                .transition(.opacity)
        }
    }
}

/// Kart kapalıyken öne çıkan kelime: İngilizcesi ve kartını açan düğme. Anlam burada yazmaz.
private struct SahneKelimeCipi: View {
    let ozet: KelimeOzeti
    let olcek: CGFloat
    let ac: () -> Void

    var body: some View {
        Button(action: ac) {
            HStack(spacing: 16 * olcek) {
                VStack(alignment: .leading, spacing: 0) {
                    SahneArtikelli(lemma: ozet.lemma, artikel: ozet.artikel, halka: ozet.halka)
                        .sahneYazisi((26 * olcek).rounded(), 700, sikilik: -0.02)
                        .foregroundStyle(Tema.Renk.murekkep)
                    Text("Anlamına bak")
                        .sahneYazisi(max((15 * olcek).rounded(), 12), 600)
                        .foregroundStyle(SahneRenk.vurgu)
                }
                .lineLimit(1)
                .fixedSize()
                Image(systemName: "character.book.closed")
                    .font(.system(size: 21 * olcek, weight: .medium))
                    .foregroundStyle(SahneRenk.vurguYazi)
                    .frame(width: 56 * olcek, height: 56 * olcek)
                    .background(SahneRenk.vurgu, in: Circle())
            }
            .padding(.leading, 26 * olcek)
            .padding(.trailing, 14 * olcek)
            .frame(height: 88 * olcek)
            .contentShape(Capsule(style: .circular))
            .sahneCam(Capsule(style: .circular))
        }
        .buttonStyle(SahneBasma())
        .help("Kartını aç")
        .accessibilityLabel(Text(verbatim: "\(ozet.lemma), anlamına bak"))
    }
}

/// "a raincoat": artikel kelimenin renk dilinde.
struct SahneArtikelli: View {
    let lemma: String
    let artikel: String?
    let halka: HalkaRengi

    var body: some View {
        metin.environment(\.locale, ingilizceYerel)
    }

    private var metin: Text {
        guard let artikel else { return Text(verbatim: lemma) }
        let a = Text(verbatim: artikel).foregroundStyle(Tema.Renk.halkaTonu(halka))
        return Text("\(a) \(Text(verbatim: lemma))")
    }
}

/// Kart açıkken: anlam çipi, "=" ve parçalar, sonra eş ve zıt sözcükler.
private struct SahneKartCipleri: View {
    let k: KartBaglami
    let olcek: CGFloat

    var body: some View {
        HStack(spacing: 14 * olcek) {
            SahneAnlamCipi(k: k, olcek: olcek)
            ForEach(k.tuglalar) { t in
                isaret(t.id == k.tuglalar.first?.id ? "=" : "+")
                SahneParcaCipi(k: k, tugla: t, olcek: olcek)
            }
            if let g = k.ciftler.first(where: { !$0.es.isEmpty || !$0.zit.isEmpty }) {
                SahneCiftCipi(k: k, grup: g, olcek: olcek)
                    .transition(.opacity)
            }
        }
        .fixedSize()
    }

    private func isaret(_ s: String) -> some View {
        Text(verbatim: s)
            .sahneYazisi((28 * olcek).rounded(), 600)
            .foregroundStyle(SahneRenk.vurgu)
            .accessibilityHidden(true)
    }
}

private struct SahneAnlamCipi: View {
    let k: KartBaglami
    let olcek: CGFloat

    var body: some View {
        HStack(spacing: 16 * olcek) {
            yazi
            if k.hal == .hata { eylem } else { ses }
        }
        .padding(.leading, 26 * olcek)
        .padding(.trailing, 14 * olcek)
        .frame(height: 88 * olcek)
        .sahneCam(Capsule(style: .circular))
    }

    private var yazi: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 8) {
                SahneArtikelli(lemma: k.lemma, artikel: k.artikel, halka: k.halka)
                    .sahneYazisi(max((15 * olcek).rounded(), 12), 600)
                    .foregroundStyle(SahneRenk.vurgu)
                if k.artikel == nil, k.halka != .notr {
                    HalkaIsareti(halka: k.halka, boyut: 12)
                }
            }
            .lineLimit(1)
            anlam
        }
    }

    @ViewBuilder
    private var anlam: some View {
        if let anlam = k.anlam {
            SahneAnlamYazisi(anlam: anlam, olcek: olcek)
                .transition(.opacity)
        } else if k.hal == .hata, let hata = k.hata {
            Text(hata.baslik(ayarlarTamam: k.ayarlarTamam))
                .sahneYazisi((19 * olcek).rounded(), 600, sikilik: -0.01)
                .foregroundStyle(Tema.Renk.murekkep)
                .lineLimit(1)
                .help(hata.metin(ayarlarTamam: k.ayarlarTamam))
                .transition(.opacity)
        } else if k.yukleniyor {
            Capsule(style: .circular)
                .fill(Tema.Renk.murekkep.opacity(0.10))
                .frame(width: 130 * olcek, height: 18 * olcek)
                .frame(height: 34 * olcek)
                .parilti()
                .accessibilityElement()
                .accessibilityLabel(Text("Anlam geliyor"))
                .transition(.opacity)
        }
    }

    private var ses: some View {
        KartSesDugmesi(k: k, simge: (22 * olcek).rounded())
            .buttonStyle(SahneDugmesi(tur: .vurgu, yukseklik: 56 * olcek, daire: true))
    }

    @ViewBuilder
    private var eylem: some View {
        switch k.hata?.eylem {
        case .ayarlariAc:
            SettingsLink { Text(KartEylemi.ayarlariAc.metin) }
                .buttonStyle(SahneDugmesi(tur: .vurgu, yukseklik: 48 * olcek, yazi: 13))
        case .yenidenDene:
            Button(KartEylemi.yenidenDene.metin, action: k.yenidenDene)
                .buttonStyle(SahneDugmesi(tur: .vurgu, yukseklik: 48 * olcek, yazi: 13))
        case nil:
            EmptyView()
        }
    }
}

/// Eş ve zıt sözcükler (en yakın anlam grubu), metindeki fosforlu izin renklerinde; basılanın kartı açılır. Bütün gruplar
/// "Ayrıntılar"dadır.
private struct SahneCiftCipi: View {
    let k: KartBaglami
    let grup: KartCiftGrubu
    let olcek: CGFloat

    /// Bir satırda en çok bu kadar sözcük.
    private static let enCok = 3

    var body: some View {
        VStack(alignment: .leading, spacing: 6 * olcek) {
            if !grup.es.isEmpty { satir(grup.es, "≈", "Eş anlamlısı", grup.yan) }
            if !grup.zit.isEmpty { satir(grup.zit, "↔", "Zıddı", grup.yan.karsi) }
        }
        .padding(.leading, 20 * olcek)
        .padding(.trailing, 26 * olcek)
        .frame(height: 88 * olcek)
        .sahneCam(Capsule(style: .circular))
        .accessibilityElement(children: .contain)
        .accessibilityLabel(Text(verbatim: "Eş ve zıt"))
    }

    private func satir(_ sozler: [String], _ simge: String, _ ad: String, _ yan: CiftYani) -> some View {
        let boy = max((30 * olcek).rounded(), 23)
        let bicim = KartCiftBicimi(soz: Tema.yazi(.onest, max((16 * olcek).rounded(), 13), [.wght: 600]), sozBoyu: boy,
                                   sozPayi: 10, sozKosesi: 999)
        return HStack(spacing: 6) {
            Text(verbatim: simge)
                .sahneYazisi((17 * olcek).rounded(), 600)
                .foregroundStyle(Tema.Renk.ikincil)
                .frame(width: 18)
                .help(ad)
                .accessibilityHidden(true)
            ForEach(Array(sozler.prefix(Self.enCok).enumerated()), id: \.offset) { _, s in
                Button { k.ciftAc(s, grup) } label: { Text(verbatim: s).lineLimit(1).fixedSize() }
                    .buttonStyle(KartCiftSozu(yan: yan, b: bicim))
                    .frame(height: boy)
                    .help("\(s) kartını aç")
                    .accessibilityHint(Text(verbatim: "Kartını açar"))
                    .environment(\.locale, ingilizceYerel)
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel(Text(verbatim: ad))
    }
}

/// Anlam tek satırda büyük; uzunsa küçülür, çok uzunsa iki satır.
private struct SahneAnlamYazisi: View {
    let anlam: String
    let olcek: CGFloat

    var body: some View {
        if anlam.count > 34 {
            yazi(17)
                .lineLimit(2)
                .minimumScaleFactor(0.75)
                .frame(width: 300, alignment: .leading)
                .help(anlam)
        } else {
            yazi(anlam.count > 20 ? 21 : 26)
                .lineLimit(1)
                .fixedSize()
        }
    }

    private func yazi(_ boy: CGFloat) -> some View {
        Text(verbatim: anlam)
            .sahneYazisi((boy * olcek).rounded(), 700, sikilik: -0.02)
            .foregroundStyle(Tema.Renk.murekkep)
    }
}

/// Kelimenin bir parçası: simge dairesi, İngilizcesi ve anlamı.
struct SahneParcaCipi: View {
    let k: KartBaglami
    let tugla: Tugla
    let olcek: CGFloat
    @Environment(\.colorScheme) private var renkDuzeni

    var body: some View {
        HStack(spacing: 12 * olcek) {
            KartParcaSimgesi(k: k, tugla: tugla, boyut: 72 * olcek,
                             kagit: renkDuzeni == .dark ? nil : SahneRenk.simgeZemini)
            VStack(alignment: .leading, spacing: 0) {
                Text(verbatim: tugla.metin)
                    .sahneYazisi(max((20 * olcek).rounded(), 15), 700, sikilik: -0.02)
                    .foregroundStyle(Tema.Renk.murekkep)
                    .environment(\.locale, ingilizceYerel)
                Text(verbatim: tugla.anlam)
                    .sahneYazisi(max((15 * olcek).rounded(), 12), 400)
                    .foregroundStyle(Tema.Renk.murekkep)
            }
            .lineLimit(1)
            .fixedSize()
        }
        .padding(8 * olcek)
        .padding(.trailing, 16 * olcek)
        .sahneCam(Capsule(style: .circular))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: "\(tugla.metin), \(tugla.anlam)"))
    }
}
#endif
