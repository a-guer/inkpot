#if os(macOS)
import InkpotCore
import SwiftUI

/// Akşam yolu temasının kelime kartı: resim yanan bir pencere gibi parlar; altında kelime, sarı ışıkta anlamı, kısa
/// açıklaması, parçaları, aynı parçayı taşıyan kelimeler, eş ve zıtları; en altta kasabadaki yeri.
///
/// Yanda (geniş pencere) her şey tek sütunda ortalıdır; kipselde (dar pencere, camı konak verir) resim solda, yazı sağda.
struct AksamKart: View {
    let k: KartBaglami

    var body: some View {
        Group {
            switch k.yer {
            case .yanda: AksamYandaKart(k: k)
            case .kipsel: AksamKipselKart(k: k)
            }
        }
        // Resim taslaktaki gibi kısılmadan, pencere ışığında.
        .environment(\.okumaResmi, false)
    }
}

// MARK: - Yanda

private struct AksamYandaKart: View {
    let k: KartBaglami

    var body: some View {
        let sekil = RoundedRectangle(cornerRadius: AksamOlcu.panelKosesi, style: .continuous)
        GeometryReader { g in
            KartKaydirma(k) {
                icerik(g.size)
                    .frame(maxWidth: .infinity, minHeight: g.size.height, alignment: .top)
            }
        }
        .clipShape(sekil)
        .aksamCam(sekil, .panel)
        .overlay(alignment: .topTrailing) { kapat.padding(20) }
        .background { AksamGolgesi(kose: AksamOlcu.panelKosesi) }
    }

    private var kurulus: AksamKurulus {
        if !k.tuglalar.isEmpty || (k.hal == .iskelet && k.kurulusBeklenir) { return .parcalar }
        return k.aile.isEmpty ? .yok : .aile(min(k.aile.count, AksamKartKurulusu.enCokAile))
    }

    private func resimCapi(_ alan: CGSize) -> CGFloat {
        CGFloat(aksamKartResmi(kart: alan, kurulus: kurulus, ciftSatiri: ciftSatirSayisi(k.ciftler)))
    }

    private func icerik(_ alan: CGSize) -> some View {
        let dar = alan.width < 470
        let sikisik = alan.height < 700
        return VStack(spacing: 0) {
            VStack(spacing: sikisik ? 12 : 16) {
                if k.resimAlani { AksamKartResmi(k: k, cap: resimCapi(alan)) }
                AksamKartYazisi(k: k, punto: dar ? 38 : (sikisik ? 42 : 46), ortala: true, sikisik: sikisik)
                AksamKartKurulusu(k: k, dar: dar, aralik: sikisik ? 12 : 16)
                AksamCiftler(k: k)
                    .frame(maxWidth: 520)
            }
            // Resim hiç gelmeyecekse kelime kapatma düğmesinin altından başlar.
            .padding(.top, k.resimAlani ? 0 : 40)
            Spacer(minLength: sikisik ? 10 : 14)
            AksamKartAyagi(k: k)
        }
        .padding(.top, sikisik ? 20 : 24)
        .padding(.horizontal, dar ? 24 : 34)
        .padding(.bottom, sikisik ? 18 : 22)
    }

    private var kapat: some View {
        Button(action: k.kapat) {
            CizgiSimge(.kapat, 18)
        }
        .buttonStyle(AksamDaireBicimi())
        .help("Kapat (Esc)")
        .accessibilityLabel(Text("Kapat"))
    }
}

// MARK: - Kipsel

private struct AksamKipselKart: View {
    let k: KartBaglami
    @Environment(\.kartOlcu) private var olcu

    var body: some View {
        VStack(spacing: olcu.bolumAraligi) {
            HStack(alignment: .center, spacing: olcu.ustAralik) {
                if k.resimAlani { AksamKartResmi(k: k, cap: olcu.resim - 24) }
                AksamKartYazisi(k: k, punto: olcu.baslik - 8, ortala: false)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(.trailing, 40)   // konağın kapatma düğmesine değmesin
            AksamKartKurulusu(k: k, dar: false)
            AksamCiftler(k: k)
            AksamKartAyagi(k: k)
        }
        .frame(maxWidth: .infinity)
        .padding(olcu.icPay)
    }
}

// MARK: - Resim

/// Kelimenin renginde ince halkalı resim ve çevresine yayılan pencere ışığı. Resim beklenirken ışık yanmaz.
private struct AksamKartResmi: View {
    let k: KartBaglami
    let cap: CGFloat
    @Environment(\.accessibilityReduceMotion) private var hareketiAzalt

    private var isikli: Bool { k.resimYolu != nil }

    var body: some View {
        KartResmiGorunumu(k: k, boyut: cap, bicim: KartResimBicimi(halka: 5, golge: false))
            .background {
                Circle()
                    .fill(AksamTon.sari.opacity(isikli ? 0.35 : 0))
                    .blur(radius: 35)
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
            }
            .animation(Tema.Hareket.uygun(hareketiAzalt), value: isikli)
    }
}

// MARK: - Yazı

/// Kelime ve önünde kendi renginde "a", "an" ya da "some" (kart ve önizleme).
struct AksamKelimeYazisi: View {
    let artikel: String?
    let lemma: String
    let halka: HalkaRengi
    let punto: CGFloat

    /// Literata'nın satır payı büyüktür: satır taslaktaki gibi 1,1 punto.
    static func satir(_ punto: CGFloat) -> CGFloat { max(44, (punto * 1.12).rounded()) }

    var body: some View {
        // Taslakta arada küçük yazının tek boşluğu var.
        HStack(alignment: .firstTextBaseline, spacing: (punto * 0.15).rounded()) {
            if let artikel {
                Text(verbatim: artikel)
                    .font(Tema.Yazi.baslik((punto * 0.7).rounded(), agirlik: 480))
                    .foregroundStyle(Tema.Renk.halkaTonu(halka))
                    .fixedSize()
                    .transition(.opacity)
            }
            Text(verbatim: lemma)
                .font(Tema.Yazi.baslik(punto, agirlik: 700))
                .tracking(-0.02 * punto)
                .foregroundStyle(Tema.Renk.murekkep)
                .lineLimit(1)
                .minimumScaleFactor(0.45)
        }
        .offset(y: -(punto * 0.06).rounded())
        .environment(\.locale, ingilizceYerel)
        .accessibilityElement(children: .combine)
    }
}

/// Kelime (önünde "a", "an" ya da "some"), sesi, okunuşu, anlamı ve açıklaması; içerik gelene dek iskelet, gelmezse not.
private struct AksamKartYazisi: View {
    let k: KartBaglami
    let punto: CGFloat
    let ortala: Bool
    /// Alçak kart: anlam ve açıklama bir boy küçük.
    var sikisik = false

    private var hiza: HorizontalAlignment { ortala ? .center : .leading }

    var body: some View {
        VStack(alignment: hiza, spacing: 6) {
            baslik
            isaretler
            govde
        }
    }

    private var baslik: some View {
        HStack(alignment: .center, spacing: 12) {
            AksamKelimeYazisi(artikel: k.artikel, lemma: k.lemma, halka: k.halka, punto: punto)
                .accessibilityAddTraits(.isHeader)
            KartSesDugmesi(k: k)
                .buttonStyle(AksamDaireBicimi())
        }
        .frame(height: AksamKelimeYazisi.satir(punto))
    }

    /// Okunuş; "a/an" ya da "some" ile söylenmeyen kelimede yanında yazılı işaret ("≠ düzensiz", "a/an · some").
    private var isaretler: some View {
        HStack(spacing: 10) {
            if k.artikel == nil, k.halka != .notr {
                HalkaIsareti(halka: k.halka, boyut: 15)
                    .transition(.opacity)
            }
            KartOkunusu(k: k, boyut: 16, renk: Tema.Renk.soluk, digeri: !ortala)
        }
        .frame(minHeight: 20)
    }

    @ViewBuilder
    private var govde: some View {
        if let anlam = k.anlam {
            Text(verbatim: anlam)
                .font(Tema.Yazi.arayuz(sikisik ? 21 : 23, .semibold))
                .foregroundStyle(AksamTon.sari)
                .multilineTextAlignment(ortala ? .center : .leading)
                .fixedSize(horizontal: false, vertical: true)
                .transition(.opacity)
        }
        if k.kart != nil {
            KartAha(k: k, yazi: Tema.Yazi.arayuz(sikisik ? 15 : 16), vurgu: Tema.Yazi.arayuz(sikisik ? 15 : 16, .semibold))
                .multilineTextAlignment(ortala ? .center : .leading)
                .lineSpacing(4)
                .frame(maxWidth: 440, alignment: ortala ? .center : .leading)
                .transition(.opacity)
        } else if k.yukleniyor {
            iskelet
                .transition(.opacity)
        } else if k.hal == .hata {
            KartHataGorunumu(k: k, hizalama: hiza)
                .padding(.top, 8)
                .transition(.opacity)
        }
    }

    @ViewBuilder
    private var iskelet: some View {
        if ortala {
            VStack(spacing: 12) {
                if k.anlam == nil { cizgi(150, 18) }
                cizgi(330, 12)
                cizgi(240, 12)
            }
            .padding(.top, 6)
            .parilti()
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text("Anlam geliyor"))
        } else {
            KartIskeletSatirlari(anlamli: k.anlam != nil)
        }
    }

    private func cizgi(_ genislik: CGFloat, _ yukseklik: CGFloat) -> some View {
        Capsule()
            .fill(Color.white.opacity(0.10))
            .frame(maxWidth: genislik)
            .frame(height: yukseklik)
    }
}

// MARK: - Kuruluş

/// "rain + coat": parçalar cam kutularda, altında aynı parçaları taşıyan kelimeler. Parçasız kelimede boş.
private struct AksamKartKurulusu: View {
    static let enCokAile = 4
    let k: KartBaglami
    let dar: Bool
    var aralik: CGFloat = 16

    var body: some View {
        if !k.tuglalar.isEmpty || !k.aile.isEmpty {
            VStack(spacing: aralik) {
                if !k.tuglalar.isEmpty { AksamParcalar(k: k, dar: dar) }
                if !k.aile.isEmpty { AksamAile(aile: Array(k.aile.prefix(Self.enCokAile))) }
            }
            .transition(.opacity)
        } else if k.hal == .iskelet && k.kurulusBeklenir {
            HStack(spacing: 38) {
                ForEach(0..<2, id: \.self) { _ in
                    RoundedRectangle(cornerRadius: Tema.Kose.kart, style: .continuous)
                        .fill(Color.white.opacity(0.07))
                        .frame(height: 78)
                }
            }
            .frame(maxWidth: 520)
            .parilti()
            .accessibilityHidden(true)
            .transition(.opacity)
        }
    }
}

private struct AksamParcalar: View {
    let k: KartBaglami
    let dar: Bool

    var body: some View {
        Group {
            if k.tuglalar.count <= 2 {
                HStack(spacing: dar ? 8 : 12) {
                    ForEach(k.tuglalar) { t in
                        if t.id > 0 { arti }
                        AksamParcaKutusu(k: k, tugla: t, dik: false, resim: dar ? 46 : 58)
                    }
                }
                .frame(maxWidth: 520)
            } else {
                // Üç ve daha çok parça: dik kutular, sığmazsa alt satıra.
                SarmaDuzeni(yatay: 8, dikey: 10) {
                    ForEach(k.tuglalar) { t in
                        HStack(spacing: 8) {
                            if t.id > 0 { arti }
                            AksamParcaKutusu(k: k, tugla: t, dik: true, resim: 50)
                                .frame(width: dar ? 92 : 108)
                        }
                    }
                }
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel(Text("Nasıl kurulmuş?"))
    }

    private var arti: some View {
        Text(verbatim: "+")
            .font(Tema.Yazi.arayuz(24, .semibold))
            .foregroundStyle(AksamTon.sari)
            .accessibilityHidden(true)
    }
}

private struct AksamParcaKutusu: View {
    let k: KartBaglami
    let tugla: Tugla
    /// Resim üstte, yazı altta (dar kutu).
    let dik: Bool
    let resim: CGFloat

    var body: some View {
        let duzen = dik ? AnyLayout(VStackLayout(spacing: 6)) : AnyLayout(HStackLayout(spacing: 12))
        duzen {
            KartParcaSimgesi(k: k, tugla: tugla, boyut: resim)
            VStack(alignment: dik ? .center : .leading, spacing: 1) {
                Text(verbatim: tugla.metin)
                    .font(Tema.Yazi.baslik(19, agirlik: 600))
                    .foregroundStyle(Tema.Renk.murekkep)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                    .environment(\.locale, ingilizceYerel)
                Text(verbatim: tugla.anlam)
                    .font(Tema.Yazi.arayuz(14))
                    .foregroundStyle(Tema.Renk.soluk)
                    .multilineTextAlignment(dik ? .center : .leading)
                    .lineLimit(2)
                    .minimumScaleFactor(0.85)
            }
            .frame(maxWidth: .infinity, alignment: dik ? .center : .leading)
        }
        .padding(.vertical, 10)
        .padding(.leading, 10)
        .padding(.trailing, dik ? 10 : 12)
        .background(AksamTon.kutu, in: RoundedRectangle(cornerRadius: Tema.Kose.kart, style: .continuous))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: "\(tugla.metin), \(tugla.anlam)"))
    }
}

/// Aynı parçaları taşıyan kelimeler; anlamı yalnız kartı daha önce açılmışsa bilinir.
private struct AksamAile: View {
    let aile: [KartBaglami.AileOgesi]

    var body: some View {
        SarmaDuzeni(yatay: 8, dikey: 8) {
            ForEach(aile) { oge in cip(oge) }
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel(Text("Aynı parçalar başka yerde"))
    }

    private func cip(_ oge: KartBaglami.AileOgesi) -> some View {
        HStack(spacing: 5) {
            Text(verbatim: oge.kelime)
                .font(Tema.Yazi.arayuz(14, .bold))
                .foregroundStyle(Tema.Renk.murekkep)
                .environment(\.locale, ingilizceYerel)
            if let anlam = oge.anlam {
                Text(verbatim: anlam)
                    .font(Tema.Yazi.arayuz(14))
                    .foregroundStyle(Tema.Renk.ikincil)
            }
        }
        .lineLimit(1)
        .padding(.horizontal, 13)
        .frame(height: 32)
        .background(AksamTon.kutu, in: Capsule())
        .help("Aynı parçalar başka yerde")
        .accessibilityElement(children: .combine)
    }
}

/// Eş ve zıtlar, parça kutularının camında.
private struct AksamCiftler: View {
    let k: KartBaglami

    var body: some View {
        if !k.ciftler.isEmpty {
            KartCiftBolumu(k: k, bicim: KartCiftBicimi(aralik: 10))
                .padding(.vertical, 14)
                .padding(.horizontal, 16)
                .background(AksamTon.kutu, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        }
    }
}

// MARK: - Ayak

/// "Daha fazla", yeniden çizim ve notu; en altta kelimenin kasabadaki yeri.
private struct AksamKartAyagi: View {
    let k: KartBaglami
    @Environment(\.accessibilityReduceMotion) private var hareketiAzalt

    private var dugmeVar: Bool { k.dahaFazlaBasligi != nil || k.yenidenCizGorunur || k.yer == .kipsel }

    var body: some View {
        VStack(spacing: 12) {
            if dugmeVar { dugmeler }
            KartNotSatiri(k: k)
            KartVeriNotu(k: k)
            if k.fazla.wrappedValue, let kart = k.kart {
                DahaFazlaBolumu(kart: kart, dar: k.yer == .yanda)
                    .kartFazlaBasi()
                    .transition(.opacity.combined(with: .offset(y: hareketiAzalt ? 0 : -6)))
            }
            KartKasabaSatiri(k: k)
        }
    }

    private var dugmeler: some View {
        SarmaDuzeni(yatay: 8, dikey: 8) {
            KartDahaFazlaDugmesi(k: k, kisa: "Daha fazla")
                .buttonStyle(bicim)
            KartYenidenCizDugmesi(k: k)
                .buttonStyle(bicim)
            if k.yer == .kipsel {
                Button("Okumaya dön", action: k.kapat)
                    .buttonStyle(AksamKapsulBicimi(yuzey: .sari, yukseklik: 34, yatayPay: 16, yazi: 13))
                    .help("Okumaya dön (Esc)")
            }
        }
    }

    private var bicim: AksamKapsulBicimi {
        AksamKapsulBicimi(yuzey: .acik, yukseklik: 34, yatayPay: 14, yazi: 13)
    }
}
#endif
