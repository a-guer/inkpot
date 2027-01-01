#if os(macOS)
import InkpotCore
import SwiftUI

// Afişin gövdesi: zemin, açık daire, dev kelime ve ön ek. Kart kapalıyken de açıkken de aynı çerçeveler
// (`afisIcYerlesimi`) kullanılır: kart açılınca kelime ve resim yerinden oynamaz.

/// Bir kelimenin afişi: ölçüler ve renkler bir kez hesaplanır.
struct AfisPosterOlcusu {
    let boyut: CGSize
    let kelime: String
    let onEk: String?
    let renk: AfisRenkleri
    let boy: AfisKelimeBoyu
    let y: AfisIcYerlesimi

    /// `ayri`: sistemin artırılmış kontrastı; açık daire beyaz kelimeye binmez.
    init(kelime: String, onEk: String?, halka: HalkaRengi, boyut: CGSize, ayri: Bool) {
        self.boyut = boyut
        self.kelime = kelime
        self.onEk = onEk
        renk = AfisRenkleri.renkler(halka)
        let boy = AfisYazi.kelimeBoyu(kelime, alan: afisKelimeAlani(boyut: boyut))
        self.boy = boy
        y = afisIcYerlesimi(boyut: boyut, kelimeYuksekligi: boy.yukseklik, onEkEni: onEk.map { AfisYazi.devEni($0) } ?? 0,
                            kelimeSatiri: boy.satir, bindir: !ayri)
    }

    var zemin: Color { Tema.Renk.cift(renk.zemin) }
    var yazi: Color { Tema.Renk.cift(renk.yazi) }
    var dugme: Color { Tema.Renk.cift(renk.dugme) }
    var dugmeYazi: Color { Tema.Renk.cift(renk.dugmeYazi) }
    /// Yazının beyaz olduğu afiş: üstüne konan ortak parçalar koyu görünümle çizilir.
    var yaziBeyaz: Bool { renk.yazi.acik == 0xFFFFFF }
}

/// Düz renk ve taşan açık daire; iki türlü kelimede sağ yarı ikinci renkte.
struct AfisZemini: View {
    let p: AfisPosterOlcusu
    var daire = true

    var body: some View {
        ZStack {
            Rectangle().fill(p.zemin)
            if let ikinci = p.renk.ikinciZemin {
                Path(p.y.sagYari).fill(Tema.Renk.cift(ikinci))
            }
            if daire {
                Path(ellipseIn: p.y.daire).fill(Tema.Renk.cift(p.renk.daire))
                    .transition(.opacity)
                if let ikinci = p.renk.ikinciDaire {
                    Path(ellipseIn: p.y.daire).fill(Tema.Renk.cift(ikinci))
                        .mask { Path(p.y.sagYari).fill(Color.black) }
                        .transition(.opacity)
                }
            }
        }
        .frame(width: p.boyut.width, height: p.boyut.height)
        .clipped()
        .accessibilityHidden(true)
    }
}

/// Sol üstteki dev "a" / "some" / "≠".
struct AfisOnEki: View {
    let p: AfisPosterOlcusu

    var body: some View {
        if let onEk = p.onEk, let yer = p.y.onEk {
            Text(verbatim: onEk)
                .font(AfisYazi.dev(p.y.onEkPuntosu))
                .tracking(AfisYazi.devAralik * p.y.onEkPuntosu)
                .foregroundStyle(Tema.Renk.cift(p.renk.onEk))
                .lineLimit(1)
                .fixedSize()
                .afisYeri(yer, .leading)
                .accessibilityHidden(true)
        }
    }
}

/// Resmi olmayan (ya da çizilmeyen) kelimede dairenin içinde duran baş harf.
struct AfisHarfi: View {
    let metin: String
    let boyut: CGFloat
    let renk: Color

    private var harf: String {
        metin.first { $0.isLetter || $0.isNumber }.map { String($0).uppercased(with: ingilizceYerel) } ?? "?"
    }

    /// Geniş harf (W, M) daireden taşmasın.
    private var punto: CGFloat { min(boyut * 0.78, boyut * 0.66 / max(AfisYazi.devEni(harf), 0.3)).rounded() }

    var body: some View {
        Text(verbatim: harf)
            .font(AfisYazi.dev(punto))
            .foregroundStyle(renk)
            .lineLimit(1)
            .fixedSize()
            .frame(width: boyut, height: boyut)
            .accessibilityHidden(true)
    }
}

/// Afişin büyük resmi: çizimin kendi renkli dairesi açık dairenin üstünde, kâğıtsız.
struct AfisResmi: View {
    let yol: String?
    let boyut: CGFloat

    var body: some View {
        SVGResmi(yol, boyut: boyut.rounded(), cerceve: false, yerTutucu: false, solarak: true, sekil: .serbest,
                 kagit: .clear)
            .environment(\.okumaResmi, false)
    }
}

// MARK: - Şerit

/// Siyah şeritteki bir yazının ölçüsü ve çizimi: üstte sözcük, altında ikinci satır.
enum AfisSeritYazisi {
    static func en(_ ust: String, _ alt: String) -> CGFloat {
        max(AfisYazi.metinEni(ust, 22, 800, en: 112, aralik: -0.02), AfisYazi.metinEni(alt, 16, 550)).rounded(.up) + 2
    }
}

struct AfisSeritMetni: View {
    let ust: String
    let alt: String
    /// Sözcüğün puntosu (`AfisSeridi.sozcukPuntosu`).
    let punto: CGFloat
    var yazi: Color = AfisRengi.beyaz

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(verbatim: ust)
                .font(AfisYazi.metin(punto, 800, en: 112))
                .tracking(-0.02 * punto)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .environment(\.locale, ingilizceYerel)
            if !alt.isEmpty {
                Text(verbatim: alt)
                    .font(AfisYazi.metin(punto * 16 / 22, 550))
                    .lineLimit(2)
                    .minimumScaleFactor(0.75)
                    .multilineTextAlignment(.leading)
            }
        }
        .foregroundStyle(yazi)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// Şeridin yerleşimi: parçalar ve aralarında "+"; sığmazsa yatay kayar.
struct AfisSeritDizisi<Oge: View>: View {
    let serit: AfisSeridi
    let yukseklik: CGFloat
    @ViewBuilder let oge: (Int) -> Oge

    var body: some View {
        if serit.kayar {
            ScrollView(.horizontal) { dizi }
                .scrollIndicators(.never)
        } else {
            dizi
        }
    }

    private var dizi: some View {
        ZStack(alignment: .topLeading) {
            ForEach(serit.parcalar.indices, id: \.self) { i in
                oge(i).afisYeri(serit.parcalar[i], .leading)
            }
            ForEach(serit.artilar.indices, id: \.self) { i in
                Text(verbatim: "+")
                    .font(AfisYazi.dev(34 * serit.sozcukPuntosu / 22))
                    .foregroundStyle(AfisRengi.beyaz)
                    .fixedSize()
                    .afisYeri(serit.artilar[i], .center)
                    .accessibilityHidden(true)
            }
        }
        .frame(width: serit.icerikEni, height: yukseklik, alignment: .topLeading)
    }
}

// MARK: - Kart kapalıyken

/// Oku'nun afiş yarısı, kart kapalıyken: öne çıkan kelime (Türkçesi yok, tıklayınca kartı açılır) ve şeritte sayfanın
/// öbür resimli kelimeleri. Sayfada resimli kelime yoksa metnin adı ve sayfadaki eş ve zıtlar.
struct AfisKapaliPoster: View {
    let o: OkuBaglami
    let ozet: KelimeOzeti?
    let boyut: CGSize

    var body: some View {
        ZStack {
            if let ozet {
                AfisKelimeAfisi(o: o, ozet: ozet, boyut: boyut)
                    .id(ozet.anahtar)
                    .transition(.opacity)
            } else {
                AfisMetinAfisi(o: o, boyut: boyut)
                    .transition(.opacity)
            }
        }
        .animation(Tema.Hareket.solma, value: ozet)
    }
}

private struct AfisKelimeAfisi: View {
    let o: OkuBaglami
    let ozet: KelimeOzeti
    let boyut: CGSize
    @Environment(\.colorSchemeContrast) private var karsitlik

    var body: some View {
        let p = AfisPosterOlcusu(kelime: ozet.lemma, onEk: ozet.artikel ?? ozet.halka.isaret, halka: ozet.halka,
                                 boyut: boyut, ayri: karsitlik == .increased)
        ZStack(alignment: .topLeading) {
            Button { if let parca = ozet.parca { o.kartAc(parca) } } label: { govde(p) }
                .buttonStyle(AfisAlanBicimi())
                .help("Kartı aç")
                .accessibilityLabel(Text(verbatim: erisim))
                .accessibilityHint(Text("Kartı açar"))
            AfisSayfaKelimeleri(o: o, haric: ozet.anahtar, boyut: p.y.serit.size)
                .afisYeri(p.y.serit)
        }
        .frame(width: boyut.width, height: boyut.height, alignment: .topLeading)
    }

    private var erisim: String { [ozet.lemma, ozet.halka.erisimEtiketi].compactMap { $0 }.joined(separator: ", ") }

    private func govde(_ p: AfisPosterOlcusu) -> some View {
        ZStack(alignment: .topLeading) {
            AfisZemini(p: p)
            AfisOnEki(p: p)
            Group {
                if ozet.resim != nil {
                    AfisResmi(yol: ozet.resim, boyut: p.y.resim.width)
                } else {
                    AfisHarfi(metin: ozet.lemma, boyut: p.y.resim.width, renk: p.zemin)
                }
            }
            .afisYeri(p.y.resim, .center)
            AfisDevKelime(metin: p.kelime, boy: p.boy)
                .foregroundStyle(p.yazi)
                .afisYeri(p.y.kelime)
            if let okunus = ozet.okunus {
                Text(verbatim: okunus)
                    .font(Tema.Yazi.okunus(22, agirlik: .medium))
                    .foregroundStyle(p.yazi)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                    .afisYeri(p.y.anlam, .leading)
            }
            acIsareti(p)
                .afisYeri(p.y.sesDugmesi)
        }
        .frame(width: boyut.width, height: boyut.height, alignment: .topLeading)
    }

    /// Açık kartta Seslendir'in durduğu yerde: bütün afiş düğmedir, bu onun görünen yüzü.
    private func acIsareti(_ p: AfisPosterOlcusu) -> some View {
        HStack(spacing: 9) {
            if p.y.sesYazili { Text("Kartı aç").fixedSize() }
            CizgiSimge(.sag)
        }
        .font(AfisYazi.metin(15))
        .foregroundStyle(p.dugmeYazi)
        .frame(width: p.y.sesDugmesi.width, height: p.y.sesDugmesi.height)
        .background(p.dugme)
    }
}

/// Siyah şeritte sayfanın öbür resimli kelimeleri; her biri kartını açan ayrı bir düğmedir. Kartın parça şeridine
/// ("rain + coat") benzemez: üstünde adı yazar, öğeler kendi kutusundadır. Resimli kelime yoksa kısa ipucu.
private struct AfisSayfaKelimeleri: View {
    let o: OkuBaglami
    let haric: KelimeAnahtari
    let boyut: CGSize

    private static let aralik: CGFloat = 10

    private var olcek: CGFloat { min(1, boyut.height / 140) }
    /// Dev kelimeyle aynı sol pay (`afisSeridi`).
    private var kenar: CGFloat { 36 * min(max(boyut.width / 676, 0.75), 1.6) }
    private var resim: CGFloat { (44 * olcek).rounded() }
    private var punto: CGFloat { 17 * olcek }

    /// Sığan en çok beş kelime, sayfadaki sırayla.
    private var kelimeler: [OkumaParcasi] {
        var gorulen: Set<KelimeAnahtari> = [haric]
        var sonuc: [OkumaParcasi] = []
        var kalan: CGFloat = boyut.width - 2 * kenar
        for p in o.govde {
            guard let a = p.anahtar, p.resim != nil, gorulen.insert(a).inserted else { continue }
            let en: CGFloat = 8 + resim + 10 + AfisYazi.metinEni(a.lemma, punto, 750, en: 112).rounded(.up) + 18
            guard en <= kalan else { break }
            sonuc.append(p)
            kalan -= en + Self.aralik
            if sonuc.count == 5 { break }
        }
        return sonuc
    }

    var body: some View {
        let hepsi = kelimeler
        ZStack(alignment: .leading) {
            AfisRengi.siyah
            if hepsi.isEmpty {
                AfisIpucu(metin: "Bir kelimeye tıkla, kartı burada açılsın.")
            } else {
                VStack(alignment: .leading, spacing: 10 * olcek) {
                    Text("Bu sayfadaki kelimeler")
                        .font(AfisYazi.metin(14, 600))
                        .foregroundStyle(AfisRengi.beyaz.opacity(0.72))
                    HStack(spacing: Self.aralik) {
                        ForEach(hepsi, id: \.id) { p in dugme(p) }
                    }
                }
                .padding(.leading, kenar)
            }
        }
        .frame(width: boyut.width, height: boyut.height)
        .accessibilityElement(children: .contain)
    }

    private func dugme(_ p: OkumaParcasi) -> some View {
        let ad: String = p.anahtar?.lemma ?? p.metin
        return Button { o.kartAc(p) } label: {
            HStack(spacing: 10) {
                SVGResmi(p.resim, boyut: resim, cerceve: false, sekil: .daire, kagit: AfisRengi.beyaz)
                    .environment(\.okumaResmi, false)
                Text(verbatim: ad)
                    .font(AfisYazi.metin(punto, 750, en: 112))
                    .foregroundStyle(AfisRengi.beyaz)
                    .lineLimit(1)
                    .fixedSize()
                    .environment(\.locale, ingilizceYerel)
            }
            .padding(.leading, 8)
            .padding(.trailing, 18)
            .frame(height: resim + 16)
            .background(AfisRengi.beyaz.opacity(0.12))
        }
        .buttonStyle(AfisAlanBicimi(ton: AfisRengi.beyaz))
        .help("Kartı aç")
        .accessibilityLabel(Text(verbatim: ad))
        .accessibilityHint(Text("Kartı açar"))
    }
}

/// Şeritteki kısa ipucu.
struct AfisIpucu: View {
    let metin: String

    var body: some View {
        Text(metin)
            .font(AfisYazi.metin(17, 600))
            .foregroundStyle(AfisRengi.beyaz)
            .fixedSize(horizontal: false, vertical: true)
            .padding(.horizontal, 36)
    }
}

/// Resimli kelimesi olmayan sayfada (bağlantısız hazır metin) şerit, sayfadaki eş ve zıtlardır: "little big" metindeki izin
/// iki renginde. Sayfada geçen sözcüğün kartını açar; çift yoksa (ya da izler kapalıysa) kısa ipucu.
private struct AfisSayfaCiftleri: View {
    let o: OkuBaglami
    let boyut: CGSize

    private struct Cift: Identifiable {
        let id: Int
        let yanlar: [(yan: CiftYani, soz: String)]
        /// Sayfada ilk geçen yanı.
        let parca: OkumaParcasi
    }

    private static let aralik: CGFloat = 10

    private var olcek: CGFloat { min(1, boyut.height / 140) }
    private var kenar: CGFloat { 36 * min(max(boyut.width / 676, 0.75), 1.6) }
    private var punto: CGFloat { 17 * olcek }

    /// Sığan çiftler, sayfadaki sırayla.
    private var ciftler: [Cift] {
        let isaretler = o.isaretler, gruplar = o.icerik.ciftler.ciftler
        guard !isaretler.isEmpty else { return [] }
        var sira: [Int] = []
        var bulunan: [Int: [CiftYani: OkumaParcasi]] = [:]
        var ilk: [Int: CiftYani] = [:]
        for p in o.govde {
            guard case .cift(let cift, let yan)? = isaretler[p.id], gruplar.indices.contains(cift), p.kartAnahtari != nil,
                  bulunan[cift]?[yan] == nil else { continue }
            if ilk[cift] == nil {
                ilk[cift] = yan
                sira.append(cift)
            }
            bulunan[cift, default: [:]][yan] = p
        }
        var sonuc: [Cift] = []
        var kalan: CGFloat = boyut.width - 2 * kenar
        for c in sira {
            guard let bas = ilk[c], let parca = bulunan[c]?[bas] else { continue }
            let yanlar: [(yan: CiftYani, soz: String)] = [bas, bas.karsi].compactMap { yan in
                soz(gruplar[c], yan, bulunan[c]?[yan]).map { (yan, $0) }
            }
            let en: CGFloat = yanlar.reduce(0) { $0 + AfisYazi.metinEni($1.soz, punto, 750, en: 112).rounded(.up) + 28 }
            guard en <= kalan else { break }
            sonuc.append(Cift(id: c, yanlar: yanlar, parca: parca))
            kalan -= en + Self.aralik
        }
        return sonuc
    }

    /// Sayfadaki sözcük verideki yazımıyla ("Little" değil "little"); sayfada geçmeyen yan verinin ilk sözcüğüdür.
    private func soz(_ g: MetinGrubu, _ yan: CiftYani, _ parca: OkumaParcasi?) -> String? {
        let sozler = g.sozler(yan)
        guard let metin = parca?.metin.lowercased(with: ingilizceYerel) else { return sozler.first }
        return sozler.first { $0.lowercased(with: ingilizceYerel) == metin } ?? metin
    }

    var body: some View {
        let hepsi = ciftler
        ZStack(alignment: .leading) {
            AfisRengi.siyah
            if hepsi.isEmpty {
                AfisIpucu(metin: "Bir kelimeye tıkla, kartı burada açılsın.")
            } else {
                VStack(alignment: .leading, spacing: 10 * olcek) {
                    Text(verbatim: "Bu sayfadaki eş ve zıtlar")
                        .font(AfisYazi.metin(14, 600))
                        .foregroundStyle(AfisRengi.beyaz.opacity(0.72))
                    HStack(spacing: Self.aralik) {
                        ForEach(hepsi) { c in dugme(c) }
                    }
                }
                .padding(.leading, kenar)
            }
        }
        .frame(width: boyut.width, height: boyut.height)
        .accessibilityElement(children: .contain)
    }

    private func dugme(_ c: Cift) -> some View {
        Button { o.kartAc(c.parca) } label: {
            HStack(spacing: 0) {
                ForEach(Array(c.yanlar.enumerated()), id: \.offset) { _, y in
                    Text(verbatim: y.soz)
                        .font(AfisYazi.metin(punto, 750, en: 112))
                        .foregroundStyle(AfisRengi.siyah)
                        .lineLimit(1)
                        .fixedSize()
                        .padding(.horizontal, 14)
                        .frame(height: 48 * olcek)
                        .background(AfisRengi.yan(y.yan))
                }
            }
            .environment(\.locale, ingilizceYerel)
        }
        .buttonStyle(AfisAlanBicimi())
        .help("Kartı aç")
        .accessibilityLabel(Text(verbatim: c.yanlar.map { $0.soz }.joined(separator: " ↔ ")))
        .accessibilityHint(Text("Kartı açar"))
    }
}

/// Sayfada resimli kelime yokken: metnin adı afiş olur, şeritte sayfadaki eş ve zıtlar.
private struct AfisMetinAfisi: View {
    let o: OkuBaglami
    let boyut: CGSize
    @Environment(\.colorSchemeContrast) private var karsitlik

    private var baslik: String { o.baslik }

    /// Uzun başlık okunur boyda kalsın diye sözcük sınırında kesilir.
    private var kisa: String {
        var s = ""
        for sozcuk in AfisYazi.sozcukler(baslik) {
            if !s.isEmpty, s.count + sozcuk.count > 36 { return s + "…" }
            s += (s.isEmpty ? "" : " ") + sozcuk
        }
        return s.count > 40 ? String(s.prefix(38)) + "…" : s
    }

    var body: some View {
        let p = AfisPosterOlcusu(kelime: kisa, onEk: nil, halka: .sayilabilir, boyut: boyut, ayri: karsitlik == .increased)
        ZStack(alignment: .topLeading) {
            AfisZemini(p: p)
            AfisHarfi(metin: baslik, boyut: p.y.resim.width, renk: p.zemin)
                .afisYeri(p.y.resim, .center)
            AfisDevKelime(metin: p.kelime, boy: p.boy)
                .foregroundStyle(p.yazi)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(Text(verbatim: baslik))
                .afisYeri(p.y.kelime)
            AfisSayfaCiftleri(o: o, boyut: p.y.serit.size)
                .afisYeri(p.y.serit)
        }
        .frame(width: boyut.width, height: boyut.height, alignment: .topLeading)
    }
}
#endif
