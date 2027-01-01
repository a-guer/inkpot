#if os(macOS)
import InkpotCore
import SwiftUI

/// Afiş temasının kelime kartı: kelimenin sayılabilirlik renginde bir afiş. Geniş pencerede Oku'nun sol yarısıdır
/// (`AfisOku`), dar pencerede kipsel katmanın bütünü. Sözleşme: `TemaKabugu.swift` (4. bölüm).
///
/// Taslaktaki afişte yeri olmayan içerik (aha, kasaba satırı, eş ve zıtların hepsi, aile, çoğul ve kalıplar, yeniden çiz)
/// şeritteki "Daha fazla" ile resmin yerine açılan kâğıttadır: kelime, anlam ve parçalar yerinde kalır. Resmi hiç gelmeyecek
/// kartta (bağlantısız) kâğıt baştan açıktır.
struct AfisKart: View {
    let k: KartBaglami
    /// Kart içeriği gelene dek bilinenler (sayfadaki sözcükten): renk, ön ek ve resim.
    var on: KelimeOzeti? = nil
    @Environment(\.kartAlani) private var kartAlani

    /// Kipsel katmanda afiş alanı doldurur; içeriği kaymaz.
    private var kipselBoy: CGFloat { kartAlani > 0 ? min(max(kartAlani, 480), 900) : 560 }

    var body: some View {
        switch k.yer {
        case .yanda:
            GeometryReader { g in AfisKartAfisi(k: k, on: on, boyut: g.size) }
        case .kipsel:
            GeometryReader { g in AfisKartAfisi(k: k, on: on, boyut: g.size) }
                .frame(height: kipselBoy)
        }
    }
}

private struct AfisKartAfisi: View {
    let k: KartBaglami
    let on: KelimeOzeti?
    let boyut: CGSize
    @Environment(\.colorSchemeContrast) private var karsitlik

    private var halka: HalkaRengi { k.kart == nil ? (on?.halka ?? k.halka) : k.halka }
    private var onEk: String? { k.kart == nil ? (on?.artikel ?? halka.isaret) : (k.artikel ?? halka.isaret) }
    /// Kâğıda yazılacak bir şey var.
    private var dolacak: Bool { k.kart != nil || !k.ciftler.isEmpty }
    /// İçerik gelmedi: kâğıtta notu ya da sözlükten bilinen eş ve zıtlar durur, kapanmaz.
    private var sabit: Bool { k.hal == .hata || (k.hata != nil && !k.resimAlani && !k.ciftler.isEmpty) }

    var body: some View {
        let p = AfisPosterOlcusu(kelime: k.lemma, onEk: onEk, halka: halka, boyut: boyut, ayri: karsitlik == .increased)
        let kagitli = sabit || (k.fazla.wrappedValue && dolacak)
        ZStack(alignment: .topLeading) {
            AfisZemini(p: p, daire: !kagitli)
            if !kagitli {
                AfisOnEki(p: p)
                    .transition(.opacity)
                AfisKartResmi(k: k, on: on, p: p)
                    .transition(.opacity)
            }
            baslik(p)
            AfisAnlamSatiri(k: k, p: p)
            AfisKartSeridi(k: k, boyut: p.y.serit.size, dugmeli: dolacak && !sabit)
                .afisYeri(p.y.serit)
            if kagitli {
                kagit(p)
                    .transition(.opacity)
            }
            if k.yer == .yanda {
                AfisKapatDugmesi(kapat: k.kapat)
                    .offset(x: boyut.width - 20 - 40, y: 20)
            }
        }
        .frame(width: boyut.width, height: boyut.height, alignment: .topLeading)
        .animation(Tema.Hareket.solma, value: kagitli)
        .animation(Tema.Hareket.solma, value: halka)
    }

    private func baslik(_ p: AfisPosterOlcusu) -> some View {
        AfisDevKelime(metin: p.kelime, boy: p.boy)
            .foregroundStyle(p.yazi)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text(verbatim: [k.lemma, halka.erisimEtiketi].compactMap { $0 }.joined(separator: ", ")))
            .accessibilityAddTraits(.isHeader)
            .afisYeri(p.y.kelime)
    }

    /// Resmin yerine açılan kâğıt: ayrıntılar ya da gelmeyen içeriğin notu.
    private func kagit(_ p: AfisPosterOlcusu) -> some View {
        let yer = CGRect(x: 20, y: 20, width: boyut.width - 40, height: max(p.y.kelime.minY - 20 - 14, 120))
        return AfisKartKagidi(k: k, dar: boyut.width < 560)
            .frame(width: yer.width, height: yer.height)
            .background(Tema.Renk.sayfa, ignoresSafeAreaEdges: [])
            .afisYeri(yer)
    }
}

/// Afişin sağ üstündeki kapatma düğmesi (yandaki kart; kipselde konağınki vardır).
private struct AfisKapatDugmesi: View {
    let kapat: () -> Void

    var body: some View {
        Button(action: kapat) {
            Image(systemName: "xmark").font(.system(size: 14, weight: .bold))
        }
        .buttonStyle(AfisDugme(zemin: AfisRengi.siyah, yazi: AfisRengi.beyaz, yukseklik: 40, en: 40))
        .help("Kapat (Esc)")
        .accessibilityLabel(Text("Kapat"))
    }
}

// MARK: - Resim

/// Afişin resmi, resim alanının her hâlinde aynı yerde: çizim doğrudan açık dairenin üstünde; çiziliyor ve sakin not
/// beyaz bir dairede; çizilmeyen kelimede dev baş harf.
private struct AfisKartResmi: View {
    let k: KartBaglami
    let on: KelimeOzeti?
    let p: AfisPosterOlcusu

    var body: some View {
        let r = p.y.resim
        switch k.resim {
        case .resim:
            KartResmiGorunumu(k: k, boyut: r.width.rounded(), bicim: Self.serbest)
                .environment(\.okumaResmi, false)
                .afisYeri(r, .center)
        case .ciziliyor, .not:
            KartResmiGorunumu(k: k, boyut: (r.width * 0.72).rounded(), bicim: Self.beyazDaire)
                .environment(\.colorScheme, .light)
                .afisYeri(r, .center)
        case .iskelet:
            if let yol = on?.resim {
                AfisResmi(yol: yol, boyut: r.width)
                    .afisYeri(r, .center)
            } else {
                Circle()
                    .fill(AfisRengi.beyaz.opacity(0.35))
                    .parilti()
                    .frame(width: r.width * 0.72, height: r.width * 0.72)
                    .afisYeri(r, .center)
                    .accessibilityHidden(true)
            }
        case .resimsiz:
            AfisHarfi(metin: k.lemma, boyut: r.width, renk: p.zemin)
                .afisYeri(r, .center)
        }
    }

    private static var serbest: KartResimBicimi {
        KartResimBicimi(sekil: .serbest, halka: 0, bosluk: 0, kagit: .clear, golge: false)
    }
    private static var beyazDaire: KartResimBicimi {
        KartResimBicimi(sekil: .daire, halka: 0, bosluk: 0, kagit: AfisRengi.beyaz, golge: false)
    }
}

// MARK: - Anlam satırı

/// Türkçe anlam, IPA ve sağda Seslendir.
private struct AfisAnlamSatiri: View {
    let k: KartBaglami
    let p: AfisPosterOlcusu

    var body: some View {
        ZStack(alignment: .topLeading) {
            sol
                .foregroundStyle(p.yazi)
                .afisYeri(p.y.anlam, .leading)
            KartSesDugmesi(k: k, etiket: p.y.sesYazili ? "Seslendir" : nil, kalinlik: 2.4)
                .buttonStyle(AfisDugme(zemin: p.dugme, yazi: p.dugmeYazi, yatayPay: 0, en: p.y.sesDugmesi.width))
                .afisYeri(p.y.sesDugmesi)
        }
    }

    @ViewBuilder
    private var sol: some View {
        if let turkce = k.anlam {
            // Sığıyorsa taslaktaki tek satır; uzun anlamda IPA altına iner.
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 16) {
                    anlam(turkce, p.y.anlamPuntosu).fixedSize()
                    okunus(p.y.anlamPuntosu * 0.625).fixedSize()
                }
                VStack(alignment: .leading, spacing: 1) {
                    anlam(turkce, p.y.anlamPuntosu * 0.75)
                        .minimumScaleFactor(0.55)
                    okunus(14)
                        .minimumScaleFactor(0.7)
                }
            }
        } else if k.hata == nil {
            HStack(spacing: 16) {
                Rectangle().fill(p.yazi.opacity(0.35)).frame(width: 170, height: 24)
                Rectangle().fill(p.yazi.opacity(0.25)).frame(width: 90, height: 16)
            }
            .parilti()
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text("Anlam geliyor"))
        }
    }

    private func anlam(_ metin: String, _ punto: CGFloat) -> some View {
        Text(verbatim: metin)
            .font(AfisYazi.metin(punto, 750))
            .lineLimit(1)
            .textSelection(.enabled)
    }

    @ViewBuilder
    private func okunus(_ punto: CGFloat) -> some View {
        if let ipa = k.okunus.ana ?? k.okunus.diger?.ipa {
            Text(verbatim: ipa)
                .font(Tema.Yazi.okunus(punto, agirlik: .medium))
                .lineLimit(1)
                .environment(\.locale, ingilizceYerel)
                .accessibilityLabel(Text("Okunuş"))
                .accessibilityValue(Text(verbatim: ipa))
        }
    }
}

// MARK: - Şerit

/// Alttaki siyah şerit: "rain + coat". Parçasız kelimede eş ve zıddı ("large ↔ small"); o da yoksa aha ya da kasaba satırı.
/// Bağlantı yokken ne eksik olduğunu söyler. Sağda "Daha fazla".
private struct AfisKartSeridi: View {
    let k: KartBaglami
    let boyut: CGSize
    /// "Daha fazla" görünür.
    let dugmeli: Bool

    private var yazili: Bool { boyut.width >= 560 && k.tuglalar.count <= 2 }
    private var dugmeEni: CGFloat { yazili ? 128 : 44 }
    private var kenar: CGFloat { boyut.width >= 560 ? 24 : 14 }
    /// Parçalara kalan en.
    private var parcaEni: CGFloat { dugmeli ? boyut.width - dugmeEni - kenar : boyut.width }

    var body: some View {
        ZStack(alignment: .leading) {
            AfisRengi.siyah
            icerik
                .frame(width: parcaEni, height: boyut.height, alignment: .leading)
                .clipped()
            if dugmeli {
                dahaFazla
                    .frame(width: boyut.width - kenar, alignment: .trailing)
                    .transition(.opacity)
            }
        }
        .frame(width: boyut.width, height: boyut.height)
    }

    @ViewBuilder
    private var icerik: some View {
        if k.veriNotu != nil {
            KartVeriNotu(k: k, yazi: AfisYazi.metin(16, 550), eylemYazisi: AfisYazi.metin(16, 750), renk: AfisRengi.beyaz,
                         eylemRengi: AfisRengi.beyaz)
                .padding(.leading, solPay)
                .padding(.trailing, 36)
        } else if !k.tuglalar.isEmpty {
            parcalar
        } else if let g = k.ciftler.first(where: { !$0.es.isEmpty || !$0.zit.isEmpty }) {
            AfisSeritCifti(k: k, grup: g, alan: CGSize(width: parcaEni, height: boyut.height), solPay: solPay)
        } else if k.kart != nil {
            notlar
        } else if k.yukleniyor && k.kurulusBeklenir {
            iskelet
        }
    }

    /// Dev kelimeyle aynı sol pay (`afisSeridi`).
    private var solPay: CGFloat { 36 * min(max(boyut.width / 676, 0.75), 1.6) }

    private var parcalar: some View {
        let t = k.tuglalar
        let enler: [CGFloat] = t.map { AfisSeritYazisi.en($0.metin, $0.anlam) }
        let serit = afisSeridi(boyut: CGSize(width: parcaEni, height: boyut.height), metinEnleri: enler,
                               afisEni: boyut.width)
        return AfisSeritDizisi(serit: serit, yukseklik: boyut.height) { i in
            parca(t[i], serit)
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel(Text("Nasıl kurulmuş?"))
    }

    private func parca(_ t: Tugla, _ serit: AfisSeridi) -> some View {
        HStack(spacing: 12) {
            KartParcaSimgesi(k: k, tugla: t, boyut: serit.resim.rounded(), sekil: .daire, kagit: AfisRengi.beyaz)
                // Taslaktaki gibi beyaz daire çizimden biraz küçüktür: küçük simge dairesini doldurur.
                .clipShape(Circle().inset(by: (serit.resim * 0.08).rounded()))
                .environment(\.colorScheme, .light)
                .environment(\.okumaResmi, false)
            AfisSeritMetni(ust: t.metin, alt: t.anlam, punto: serit.sozcukPuntosu)
        }
        .help(Text(verbatim: "\(t.metin): \(t.anlam)"))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: "\(t.metin), \(t.anlam)"))
    }

    /// Parçasız ve çiftsiz kelime: aha, yoksa kasabadaki yeri, o da yoksa sayılabilirliği.
    @ViewBuilder
    private var notlar: some View {
        Group {
            if let aha = k.kart?.aha, !aha.isEmpty {
                KartAha(k: k, yazi: AfisYazi.metin(17, 550), vurgu: AfisYazi.metin(17, 800),
                        renk: AfisRengi.beyaz, vurguRengi: AfisRengi.beyaz)
                    .lineLimit(4)
            } else if k.kasaba != nil {
                KartKasabaSatiri(k: k)
            } else if let ad = k.halka.erisimEtiketi {
                Text(verbatim: ad)
                    .font(AfisYazi.metin(17, 550))
                    .foregroundStyle(AfisRengi.beyaz)
            }
        }
        .environment(\.colorScheme, .dark)
        .padding(.leading, 36)
        .padding(.trailing, 16)
    }

    private var iskelet: some View {
        HStack(spacing: 26) {
            ForEach(0..<2, id: \.self) { _ in
                HStack(spacing: 12) {
                    Circle().fill(AfisRengi.beyaz.opacity(0.16)).frame(width: 70, height: 70).padding(7)
                    Rectangle().fill(AfisRengi.beyaz.opacity(0.16)).frame(width: 64, height: 18)
                }
            }
        }
        .padding(.leading, 36)
        .environment(\.colorScheme, .dark)
        .parilti()
        .accessibilityHidden(true)
    }

    private var dahaFazla: some View {
        let acik = k.fazla.wrappedValue
        let baslik: String = k.dahaFazlaBasligi ?? "Daha fazla"
        return Button { k.fazla.wrappedValue.toggle() } label: {
            HStack(spacing: 8) {
                if yazili { Text(acik ? "Resme dön" : "Daha fazla").fixedSize() }
                Image(systemName: acik ? "chevron.down" : "chevron.up")
                    .font(.system(size: 14, weight: .bold))
            }
        }
        .buttonStyle(AfisDugme(zemin: AfisRengi.beyaz.opacity(0.12), yazi: AfisRengi.beyaz, punto: 14, en: dugmeEni))
        .help(acik ? "Resme dön" : baslik)
        .accessibilityLabel(Text(verbatim: baslik))
        .accessibilityValue(Text(acik ? "açık" : "kapalı"))
    }
}

extension AfisRengi {
    /// Eş/zıt çiftin iki yanı: metindeki fosforlu izin renkleri, düz ve opak. Üstündeki yazı siyahtır.
    static func yan(_ y: CiftYani) -> Color {
        switch y {
        case .a: Tema.Renk.ikili(0xFFDB1F, 0xF2C628)
        case .b: Tema.Renk.ikili(0x35DCC8, 0x2CC6B3)
        }
    }
}

/// "≈ large  ↔ small": kelimenin ilk eş/zıt grubu, metindeki izle aynı iki renkte. Sözcüğe basınca onun kartı açılır. Her
/// yandan en az bir sözcük, sonra sığdıkça sırayla ötekiler; hepsi kâğıttadır. Yine de sığmazsa yana kayar.
private struct AfisSeritCifti: View {
    let k: KartBaglami
    let grup: KartCiftGrubu
    let alan: CGSize
    let solPay: CGFloat

    private struct Yan: Identifiable {
        let simge, ad: String
        let yan: CiftYani
        let hepsi: [String]
        let anlam: String?
        var sozler: [String]
        var id: String { simge }
    }

    private static let yanArasi: CGFloat = 26

    private var olcek: CGFloat { min(1, alan.height / 140) }
    private var punto: CGFloat { 22 * olcek }

    private func en(_ s: String) -> CGFloat {
        AfisYazi.metinEni(s, punto, 800, en: 112, aralik: -0.02).rounded(.up) + 24 * olcek + 8
    }

    private var yanlar: [Yan] {
        var sonuc: [Yan] = []
        if let ilk = grup.es.first {
            sonuc.append(Yan(simge: "≈", ad: "Eş anlamlısı", yan: grup.yan, hepsi: grup.es, anlam: grup.esAnlam, sozler: [ilk]))
        }
        if let ilk = grup.zit.first {
            sonuc.append(Yan(simge: "↔", ad: "Zıddı", yan: grup.yan.karsi, hepsi: grup.zit, anlam: grup.zitAnlam, sozler: [ilk]))
        }
        let dolu: CGFloat = sonuc.reduce(0) { $0 + 30 * olcek + 12 + en($1.sozler[0]) }
        var kalan: CGFloat = alan.width - solPay - 8 - dolu - Self.yanArasi * CGFloat(max(sonuc.count - 1, 0))
        for i in 1..<4 {
            for j in sonuc.indices where sonuc[j].hepsi.count > i && sonuc[j].sozler.count == i {
                let s = sonuc[j].hepsi[i]
                guard en(s) <= kalan else { continue }
                sonuc[j].sozler.append(s)
                kalan -= en(s)
            }
        }
        return sonuc
    }

    var body: some View {
        ScrollView(.horizontal) {
            HStack(alignment: .top, spacing: Self.yanArasi) {
                ForEach(yanlar) { y in yan(y) }
            }
            .padding(.leading, solPay)
            .padding(.trailing, 8)
            .frame(height: alan.height)
        }
        .scrollIndicators(.never)
        .scrollBounceBehavior(.basedOnSize, axes: .horizontal)
        .accessibilityElement(children: .contain)
        .accessibilityLabel(Text(verbatim: "Eş ve zıt"))
    }

    private func yan(_ y: Yan) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Text(verbatim: y.simge)
                .font(AfisYazi.metin(30 * olcek, 850))
                .foregroundStyle(AfisRengi.beyaz)
                .frame(width: 30 * olcek, height: 42 * olcek)
                .help(y.ad)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 8 * olcek) {
                HStack(spacing: 8) {
                    ForEach(Array(y.sozler.enumerated()), id: \.offset) { _, s in dugme(s, y.yan) }
                }
                if let anlam = y.anlam {
                    Text(verbatim: anlam)
                        .font(AfisYazi.metin(punto * 16 / 22, 550))
                        .foregroundStyle(AfisRengi.beyaz)
                        .lineLimit(1)
                        .fixedSize()
                }
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel(Text(verbatim: y.ad))
    }

    private func dugme(_ s: String, _ yan: CiftYani) -> some View {
        Button { k.ciftAc(s, grup) } label: {
            Text(verbatim: s)
                .font(AfisYazi.metin(punto, 800, en: 112))
                .tracking(-0.02 * punto)
                .foregroundStyle(AfisRengi.siyah)
                .lineLimit(1)
                .fixedSize()
                .padding(.horizontal, 12 * olcek)
                .frame(height: 42 * olcek)
                .background(AfisRengi.yan(yan))
                .environment(\.locale, ingilizceYerel)
        }
        .buttonStyle(AfisAlanBicimi())
        .help("\(s) kartını aç")
        .accessibilityHint(Text(verbatim: "Kartını açar"))
    }
}

// MARK: - Kâğıt

/// Resmin yerine açılan kâğıdın içi; sığmazsa kayar.
private struct AfisKartKagidi: View {
    let k: KartBaglami
    let dar: Bool

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                if k.hal == .hata {
                    KartHataGorunumu(k: k)
                } else if k.kart == nil {
                    ciftler
                } else if let kart = k.kart {
                    ust
                    if !k.aile.isEmpty { aile }
                    if !k.ciftler.isEmpty {
                        cizgi
                        ciftler
                    }
                    if !k.satirlar.isEmpty {
                        cizgi
                        DahaFazlaBolumu(kart: kart, zeminli: false, dar: dar)
                    }
                    if k.yenidenCizGorunur {
                        cizgi
                        SarmaDuzeni(yatay: 14, dikey: 10) {
                            KartYenidenCizDugmesi(k: k)
                                .buttonStyle(AfisDugme(zemin: AfisRengi.gri, yazi: Tema.Renk.murekkep, yukseklik: 38,
                                                       yatayPay: 14, punto: 14))
                            KartNotSatiri(k: k)
                        }
                    }
                }
            }
            .padding(.vertical, 24)
            .padding(.leading, 26)
            // Kapatma düğmesinin altından geçmesin.
            .padding(.trailing, 56)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .scrollBounceBehavior(.basedOnSize)
        .accessibilityElement(children: .contain)
    }

    /// Sayılabilirlik, iki ölçünün okunuşu, aha ve kasabadaki yeri.
    private var ust: some View {
        VStack(alignment: .leading, spacing: 12) {
            SarmaDuzeni(yatay: 14, dikey: 8) {
                HalkaIsareti(halka: k.halka, boyut: 17)
                KartOkunusu(k: k, boyut: 17)
            }
            KartAha(k: k, boyut: 21)
            KartKasabaSatiri(k: k)
        }
    }

    /// Eş ve zıtlar: iri, köşesiz bloklar.
    private var ciftler: some View {
        var b = KartCiftBicimi()
        b.baslik = AfisYazi.dev(24)
        b.baslikAraligi = AfisYazi.devAralik * 24
        b.baslikRengi = Tema.Renk.murekkep
        b.aralik = 16
        b.satirAraligi = 10
        b.ayirici = (Tema.Renk.murekkep.opacity(0.16), 2, 16)
        b.simge = AfisYazi.metin(24, 800)
        b.simgeRengi = Tema.Renk.murekkep
        b.simgeEni = 26
        b.simgeArasi = 10
        b.soz = AfisYazi.metin(18, 750, en: 112)
        b.sozRengi = AfisRengi.siyah
        b.sozBoyu = 36
        b.sozPayi = 12
        b.sozKosesi = 0
        b.dolgu = { AfisRengi.yan($0) }
        b.anlam = AfisYazi.metin(15, 500)
        return KartCiftBolumu(k: k, bicim: b)
    }

    private var cizgi: some View {
        Rectangle().fill(Tema.Renk.murekkep).frame(height: 2).accessibilityHidden(true)
    }

    private var aile: some View {
        SarmaDuzeni(yatay: 8, dikey: 8) {
            Text("Aynı parçalar başka yerde:")
                .font(AfisYazi.metin(13, 550))
                .foregroundStyle(Tema.Renk.soluk)
                .frame(height: 38)
            ForEach(k.aile) { oge in AfisAileCipi(oge: oge) }
        }
    }
}

private struct AfisAileCipi: View {
    let oge: KartBaglami.AileOgesi

    var body: some View {
        HStack(spacing: 8) {
            if let simge = oge.simge {
                SVGResmi(simge, boyut: 28, cerceve: false, sekil: .daire, kagit: AfisRengi.beyaz)
                    .environment(\.okumaResmi, false)
            }
            Text(verbatim: oge.kelime)
                .font(AfisYazi.metin(15, 750, en: 112))
                .foregroundStyle(Tema.Renk.murekkep)
                .environment(\.locale, ingilizceYerel)
        }
        .padding(.leading, oge.simge == nil ? 12 : 6)
        .padding(.trailing, 12)
        .frame(height: 38)
        .background(AfisRengi.gri)
        .help(Text(verbatim: oge.anlam ?? ""))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: oge.kelime))
    }
}
#endif
