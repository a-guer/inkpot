#if os(macOS)
import InkpotCore
import SwiftUI

/// Açık kitap temasının kelime kartı: sözlük maddesi gibi karşı sayfaya yazılır. Üstte renkli zeminde büyük resim, altında
/// ortalı kelime, anlamı ve ahası, parçaları, eş ve zıtları, aynı aileden kelimeler; sayfanın ayağında kasabadaki yeri ve küçük
/// düğmeler. Dar pencerede (kipsel) aynı madde iki sütundur: solda resim, sağda yazı.
struct KitapKart: View {
    let k: KartBaglami
    @Environment(\.kitapDuzeni) private var duzen

    var body: some View {
        switch k.yer {
        case .yanda: sayfa
        case .kipsel: kipsel
        }
    }

    // MARK: Karşı sayfa

    private var sayfa: some View {
        KartKaydirma(k) {
            VStack(spacing: 0) {
                // Yazı uzunsa önce levha biraz kısalır (en çok dörtte bir), yetmezse sayfa kayar.
                if k.resimAlani {
                    KitapKartLevhasi(k: k, boyut: duzen.kartResmi, enAz: (duzen.kartResmi.height * 0.76).rounded())
                        .layoutPriority(1)
                }
                // Dikeyde kendi boylarında: uzun maddede yazı sıkışıp küçülmez, sayfa kayar.
                KitapKelimeSatiri(k: k, punto: kitapKelimePuntosu(duzen))
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.top, 16)
                KitapKartYazisi(k: k, genislik: duzen.kartResmi.width, aileli: false)
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 12)
                // Aile satırı taslaktaki gibi sayfanın dibinde, düğmelerin hemen üstünde.
                if k.kart != nil, !k.aile.isEmpty {
                    KitapAile(ogeler: k.aile)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.bottom, 8)
                        .transition(.opacity)
                }
                KitapKartAyagi(k: k, dar: duzen.kartResmi.width < 460)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(.top, duzen.kartIci.ust)
            .padding(.horizontal, duzen.kartIci.yan)
            // Düğmelerin ortası sol sayfanın ayak satırıyla aynı hizada.
            .padding(.bottom, 24)
            // Kısa maddede ayak sayfanın altında durur; uzun madde kayar.
            .frame(minHeight: duzen.solSayfa.height, alignment: .top)
        }
        .overlay(alignment: .topTrailing) {
            Button(action: k.kapat) { Image(systemName: "xmark") }
                .buttonStyle(KitapSimgeBicimi(boyut: 32, simge: 13))
                .help("Kapat (Esc)")
                .accessibilityLabel(Text("Kapat"))
                .padding(.top, 8)
                .padding(.trailing, 10)
        }
    }

    // MARK: Kipsel

    private static let kipselLevha = CGSize(width: 340, height: 320)
    /// Sağ sütun en dar pencerede (900 pt) 404 pt'dir; kapatma düğmesine değmesin diye iki yanından 24 pt içeridedir.
    private static let kipselYazi: CGFloat = 356

    private var kipsel: some View {
        VStack(spacing: 0) {
            HStack(alignment: .top, spacing: 36) {
                if k.resimAlani { KitapKartLevhasi(k: k, boyut: Self.kipselLevha, enAz: Self.kipselLevha.height) }
                VStack(spacing: 0) {
                    KitapKelimeSatiri(k: k, punto: 50)
                    KitapKartYazisi(k: k, genislik: Self.kipselYazi, aileli: true)
                }
                .padding(.horizontal, 24)
                .padding(.top, 22)
                .frame(maxWidth: .infinity)
            }
            KitapKartAyagi(k: k, dar: false)
                .padding(.top, 22)
        }
        .padding(.top, 34)
        .padding(.horizontal, 34)
        .padding(.bottom, 24)
        // Opak sayfa: camın üstünde kartın gölgesi levhanın ve yazıların çevresine de düşüyordu.
        .background(Tema.Renk.sayfa, in: RoundedRectangle(cornerRadius: Tema.Kose.yuzey, style: .continuous))
    }
}

// MARK: - Ölçüler

/// Kelimenin puntosu: taslakta 58; küçük sayfada biraz küçülür.
func kitapKelimePuntosu(_ duzen: KitapDuzeni) -> CGFloat {
    (58 * min(max(duzen.olcek, 0.8), 1.2)).rounded()
}

/// Levhanın içindeki resmin kenarı: 20 pt'lik adımlarla (pencere boyu değişirken çizim her noktada yenilenmesin).
func kitapLevhaResmi(_ levha: CGSize) -> CGFloat {
    let yer: CGFloat = min(levha.width, levha.height) - 8
    return max((yer / 20).rounded(.down) * 20, 80)
}

// MARK: - Levha

/// Kelimenin renginde büyük resim zemini. İçindekiler iki görünümde de açık zemindedir, yazıları da öyle boyanır.
struct KitapLevhaZemini<Icerik: View>: View {
    let halka: HalkaRengi
    let boyut: CGSize
    @ViewBuilder let icerik: Icerik

    init(halka: HalkaRengi, boyut: CGSize, @ViewBuilder icerik: () -> Icerik) {
        self.halka = halka
        self.boyut = boyut
        self.icerik = icerik()
    }

    var body: some View {
        ZStack {
            Rectangle().fill(KitapRenk.levha(halka))
            icerik
                .environment(\.colorScheme, .light)
        }
        .frame(width: boyut.width, height: boyut.height)
        .clipped()
    }
}

/// Kartın resmi: resim, çiziliyor, not; çizilmeyen kelimede büyük italik baş harf.
private struct KitapKartLevhasi: View {
    let k: KartBaglami
    let boyut: CGSize
    /// Levhanın kısalabileceği en az yükseklik.
    let enAz: CGFloat

    var body: some View {
        let resim: CGFloat = kitapLevhaResmi(boyut)
        GeometryReader { g in
            // Resim tam levhaya göre hazırlanır; levha kısalınca yeniden çizilmez, küçülür.
            let oran: CGFloat = min(max((g.size.height - 8) / resim, 0.1), 1)
            KitapLevhaZemini(halka: k.kart == nil ? .notr : k.halka, boyut: g.size) {
                ic(resim, oran)
            }
        }
        .frame(width: boyut.width)
        .frame(minHeight: enAz, idealHeight: boyut.height, maxHeight: boyut.height)
        .animation(Tema.Hareket.solma, value: k.halka)
    }

    @ViewBuilder
    private func ic(_ resim: CGFloat, _ oran: CGFloat) -> some View {
        switch k.resim {
        case .iskelet:
            Rectangle()
                .fill(Tema.Renk.murekkep.opacity(0.03))
                .parilti()
                .accessibilityHidden(true)
                .transition(.opacity)
        case .resimsiz:
            Text(verbatim: String(k.lemma.prefix(1)).uppercased())
                .font(KitapYazi.italik((boyut.height * 0.62).rounded()))
                .foregroundStyle(KitapRenk.yazi(k.halka).opacity(0.4))
                .scaleEffect(oran)
                .accessibilityHidden(true)
                .transition(.opacity)
        case .ciziliyor, .resim, .not:
            KartResmiGorunumu(k: k, boyut: resim,
                              bicim: KartResimBicimi(sekil: .serbest, halka: 0, kagit: Color.clear, golge: false))
                .scaleEffect(oran)
                .transition(.opacity)
        }
    }
}

// MARK: - Kelime

/// "a raincoat": tanımlık italik ve kelimenin renginde, kelime Garamond. İki türlü ve düzensiz kelimede tanımlık yerine
/// yazılı işaret sonra gelir.
struct KitapKelimeYazisi: View {
    let artikel: String?
    let lemma: String
    let halka: HalkaRengi
    let punto: CGFloat

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 12) {
            metin
                .tracking(-0.015 * punto)
                .lineLimit(1)
                .minimumScaleFactor(0.45)
                .environment(\.locale, ingilizceYerel)
            if artikel == nil, halka != .notr {
                HalkaIsareti(halka: halka, boyut: 18)
                    .layoutPriority(1)
            }
        }
        // Garamond'un satır kutusu taslağın 1,05 katlı satırından yüksektir.
        .padding(.vertical, -(punto * 0.12).rounded())
    }

    private var metin: Text {
        let kelime = Text(verbatim: lemma)
            .font(KitapYazi.serif(punto))
            .foregroundStyle(Tema.Renk.murekkep)
        guard let artikel else { return kelime }
        let on = Text(verbatim: artikel + " ")
            .font(KitapYazi.italik(punto))
            .foregroundStyle(KitapRenk.yazi(halka))
        return Text("\(on)\(kelime)")
    }
}

/// Kelime, ses düğmesi ve altında okunuşu.
private struct KitapKelimeSatiri: View {
    let k: KartBaglami
    let punto: CGFloat

    var body: some View {
        // Kelimenin kuyruğu (y, p, g) okunuşa değmez.
        VStack(spacing: 8) {
            HStack(spacing: 10) {
                KitapKelimeYazisi(artikel: k.artikel, lemma: k.lemma, halka: k.halka, punto: punto)
                    .accessibilityElement(children: .combine)
                    .accessibilityAddTraits(.isHeader)
                KartSesDugmesi(k: k, simge: 22, renk: KitapRenk.yazi(k.halka))
                    .buttonStyle(KitapSimgeBicimi(boyut: 44))
            }
            // Satırın yeri kart gelmeden de durur: okunuş gelince yazı kaymaz.
            KartOkunusu(k: k, boyut: 17, renk: Tema.Renk.soluk)
                .frame(minHeight: 22)
        }
    }
}

// MARK: - Anlam, parçalar, aile

/// Maddenin gövdesi: anlam ve aha, parçalar, eş ve zıtlar, aile. Kart gelmediyse yerini tutan çizgiler, gelemediyse sakin not.
private struct KitapKartYazisi: View {
    let k: KartBaglami
    let genislik: CGFloat
    /// Aile satırı parçaların altında (kipsel); sayfada ayrıca dibe yazılır.
    let aileli: Bool

    var body: some View {
        if k.kart != nil || k.hal == .veri {
            VStack(spacing: 0) {
                if let anlam = k.anlam {
                    KitapAnlam(anlam: anlam, aha: k.kart?.aha ?? "")
                        .padding(.top, 4)
                }
                if k.yukleniyor {
                    KitapIskelet(anlamli: k.anlam != nil, parcali: false)
                        .padding(.top, 8)
                }
                if !k.tuglalar.isEmpty {
                    KitapParcalar(k: k, genislik: genislik)
                        .padding(.top, 14)
                }
                if !k.ciftler.isEmpty {
                    KartCiftBolumu(k: k, bicim: Self.ciftBicimi)
                        .padding(.top, 16)
                }
                if aileli, !k.aile.isEmpty {
                    KitapAile(ogeler: k.aile)
                        .padding(.top, 18)
                }
            }
            .transition(.opacity)
        } else if k.hata != nil {
            KartHataGorunumu(k: k, hizalama: .center)
                .padding(.top, 14)
                .transition(.opacity)
        } else {
            KitapIskelet(anlamli: false, parcali: k.kurulusBeklenir)
                .padding(.top, 8)
                .transition(.opacity)
        }
    }

    /// Kitabın yazısıyla; sözcükler fosforlu kalemle üstünden geçilmiş gibi.
    private static var ciftBicimi: KartCiftBicimi {
        var b = KartCiftBicimi()
        b.ortali = true
        b.baslik = KitapYazi.italik(17)
        b.aralik = 8
        b.satirAraligi = 5
        b.ayirici = (KitapRenk.cizgi, 1, 8)
        b.simge = KitapYazi.serif(20, 400)
        b.soz = KitapYazi.serif(20)
        b.sozBoyu = 28
        b.sozPayi = 7
        b.sozKosesi = 3
        b.serit = true
        b.anlam = KitapYazi.duz(16)
        b.not = KitapYazi.duz(15)
        return b
    }
}

/// "**yağmurluk**. rain (yağmur) + coat (mont): …" tek paragraf, ortalı. Tırnak içi kalın.
private struct KitapAnlam: View {
    let anlam: String
    let aha: String

    var body: some View {
        metin
            .font(KitapYazi.duz(20))
            .foregroundStyle(Tema.Renk.murekkep)
            .multilineTextAlignment(.center)
            .lineSpacing(3)
            .fixedSize(horizontal: false, vertical: true)
            .textSelection(.enabled)
    }

    private var metin: Text {
        let bas = Text(verbatim: anlam).font(KitapYazi.kalin(20))
        guard !aha.isEmpty else { return bas }
        // Anlam noktalamayla bitiyorsa ikinci bir nokta konmaz.
        let bitti: Bool = anlam.last.map { ".!?…".contains($0) } ?? true
        let nokta = Text(verbatim: bitti ? " " : ". ")
        var sonuc = Text("\(bas)\(nokta)")
        for p in KartMantigi.ahaParcalari(aha) {
            let parca = Text(verbatim: p.metin).font(p.vurgu ? KitapYazi.kalin(20) : KitapYazi.duz(20))
            sonuc = Text("\(sonuc)\(parca)")
        }
        return sonuc
    }
}

/// Kelimenin parçaları, aralarında "+": resim, parça ve anlamı. Sayfaya sığan en büyük ölçü seçilir (`KitapParcaOlcusu`).
private struct KitapParcalar: View {
    let k: KartBaglami
    let genislik: CGFloat

    var body: some View {
        let olcu = KitapParcaOlcusu(adet: k.tuglalar.count, genislik: genislik)
        Group {
            if olcu.tekSatir {
                HStack(alignment: .center, spacing: olcu.ara) { ogeler(olcu) }
            } else {
                SarmaDuzeni(yatay: olcu.ara, dikey: 12) { ogeler(olcu) }
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel(Text("Nasıl kurulmuş?"))
    }

    private func ogeler(_ olcu: KitapParcaOlcusu) -> some View {
        ForEach(k.tuglalar) { t in
            if t.id > 0 {
                Text(verbatim: "+")
                    .font(KitapYazi.serif((olcu.simge * 0.38).rounded(), 400))
                    .foregroundStyle(KitapRenk.yazi(k.halka))
                    .frame(width: olcu.arti)
                    .accessibilityHidden(true)
            }
            KitapParca(k: k, tugla: t, olcu: olcu)
        }
    }
}

private struct KitapParca: View {
    let k: KartBaglami
    let tugla: Tugla
    let olcu: KitapParcaOlcusu
    @Environment(\.colorScheme) private var renkDuzeni

    var body: some View {
        let koyu: Bool = renkDuzeni == .dark
        let kagit: Color? = koyu ? nil : Color.clear
        VStack(spacing: 0) {
            KartParcaSimgesi(k: k, tugla: tugla, boyut: olcu.simge, sekil: koyu ? .daire : .serbest, kagit: kagit)
            Text(verbatim: tugla.metin)
                .font(KitapYazi.serif(olcu.simge > 80 ? 25 : 21))
                .foregroundStyle(Tema.Renk.murekkep)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .environment(\.locale, ingilizceYerel)
            Text(verbatim: tugla.anlam)
                .font(KitapYazi.duz(olcu.simge > 80 ? 17 : 15))
                .foregroundStyle(Tema.Renk.soluk)
                .multilineTextAlignment(.center)
                .lineLimit(2)
                .minimumScaleFactor(0.8)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(width: olcu.birim)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("\(tugla.metin), \(tugla.anlam)"))
    }
}

/// Aynı parçalardan kurulan başka kelimeler; kartı daha önce açılmış olanın yanında anlamı.
private struct KitapAile: View {
    let ogeler: [KartBaglami.AileOgesi]

    var body: some View {
        metin
            .font(KitapYazi.duz(17))
            .foregroundStyle(Tema.Renk.soluk)
            .multilineTextAlignment(.center)
            .lineSpacing(2)
            .fixedSize(horizontal: false, vertical: true)
            .accessibilityLabel(Text("Aynı aileden: \(ogeler.map(\.kelime).joined(separator: ", "))"))
    }

    private var metin: Text {
        var sonuc = Text(verbatim: "")
        for (i, oge) in ogeler.enumerated() {
            let ara = Text(verbatim: i == 0 ? "" : " · ")
            let kelime = Text(verbatim: oge.kelime).font(KitapYazi.italik(20)).foregroundStyle(Tema.Renk.ikincil)
            let anlam = Text(verbatim: oge.anlam.map { " " + $0 } ?? "")
            sonuc = Text("\(sonuc)\(ara)\(kelime)\(anlam)")
        }
        return sonuc
    }
}

/// Kart gelene dek gövdenin yerini tutan ortalı çizgiler.
private struct KitapIskelet: View {
    /// Anlam zaten yazılı: yalnız kalanının yeri tutulur.
    let anlamli: Bool
    let parcali: Bool

    var body: some View {
        VStack(spacing: 12) {
            if !anlamli { cizgi(340) }
            cizgi(260)
            if parcali {
                HStack(spacing: 56) {
                    daire
                    daire
                }
                .padding(.top, 12)
            }
        }
        .parilti()
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("Anlam geliyor"))
    }

    private func cizgi(_ genislik: CGFloat) -> some View {
        Capsule()
            .fill(Tema.Renk.murekkep.opacity(0.08))
            .frame(maxWidth: genislik)
            .frame(height: 14)
    }

    private var daire: some View {
        Circle()
            .fill(Tema.Renk.murekkep.opacity(0.06))
            .frame(width: 96, height: 96)
    }
}

// MARK: - Ayak

/// Maddenin altı: kasabadaki yeri, "Daha fazla", "Resmi yeniden çiz" ve varsa çizim notu; açılınca çoğul, biçimler,
/// kalıplar ve örnek. Sayfanın dikkatini kelimeden almasın diye küçük ve soluktur.
private struct KitapKartAyagi: View {
    let k: KartBaglami
    let dar: Bool

    private var dugmeVar: Bool { k.dahaFazlaBasligi != nil || k.yenidenCizGorunur }

    var body: some View {
        VStack(spacing: 6) {
            // Sığarsa tek satır, dar sayfada iki.
            ViewThatFits(in: .horizontal) {
                HStack(alignment: .firstTextBaseline, spacing: 12) {
                    KartKasabaSatiri(k: k)
                    if dugmeVar { dugmeler }
                }
                VStack(spacing: 4) {
                    KartKasabaSatiri(k: k)
                    if dugmeVar { dugmeler }
                }
            }
            KartNotSatiri(k: k)
            KartVeriNotu(k: k, yazi: KitapYazi.duz(15), eylemYazisi: KitapYazi.kalin(15))
            if k.fazla.wrappedValue, let kart = k.kart {
                fazla(kart)
                    .transition(.opacity)
            }
        }
        .frame(maxWidth: .infinity)
    }

    private var dugmeler: some View {
        HStack(spacing: 2) {
            KartDahaFazlaDugmesi(k: k, kisa: "Daha fazla")
            KartYenidenCizDugmesi(k: k)
        }
        .buttonStyle(KitapDugmesi(tur: .sade, yazi: 15, yukseklik: 32, yatayPay: 10))
    }

    private func fazla(_ kart: KartIcerigi) -> some View {
        VStack(spacing: 16) {
            Rectangle()
                .fill(KitapRenk.cizgi)
                .frame(height: 1)
                .accessibilityHidden(true)
            DahaFazlaBolumu(kart: kart, zeminli: false, dar: dar)
        }
        .padding(.top, 8)
        .padding(.bottom, 12)
        .kartFazlaBasi()
    }
}
#endif
