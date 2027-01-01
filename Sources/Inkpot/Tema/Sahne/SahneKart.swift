#if os(macOS)
import InkpotCore
import SwiftUI

/// Sahne temasının kelime kartı. Dar pencerede kipsel (`kipsel`), geniş pencerede "Ayrıntılar" panelinde (`yanda`). Resim
/// dairede, kelime ve anlam yanında (darda altında), parçalar sahnedeki çiplerle aynı biçimde.
struct SahneKart: View {
    let k: KartBaglami

    var body: some View {
        switch k.yer {
        case .kipsel:
            SahneKartIcerigi(k: k)
        case .yanda:
            let sekil = RoundedRectangle(cornerRadius: Tema.Kose.yuzey, style: .continuous)
            KartKaydirma(k) { SahneKartIcerigi(k: k) }
                .clipShape(sekil)
                .sahneCam(sekil, .panel)
                .overlay(alignment: .topTrailing) {
                    KartKapatDugmesi(k: k, boyut: 34).padding(14)
                }
        }
    }
}

/// Kartın içeriği, zeminsiz ve kaydırmasız.
private struct SahneKartIcerigi: View {
    let k: KartBaglami
    @State private var genislik: CGFloat = 0
    @Environment(\.kartOlcu) private var olcu
    @Environment(\.colorScheme) private var renkDuzeni
    @Environment(\.accessibilityReduceMotion) private var hareketiAzalt

    private var dar: Bool { k.yer == .yanda || (genislik > 0 && genislik < KartOlcu.darGenislik) }

    var body: some View {
        VStack(alignment: .leading, spacing: olcu.bolumAraligi) {
            ust
            parcalar
            if !k.ciftler.isEmpty {
                KartCiftBolumu(k: k, bicim: KartCiftBicimi(soz: Tema.yazi(.onest, 15, [.wght: 600]), sozPayi: 13, sozKosesi: 999))
                    .padding(18)
                    .background(Tema.Renk.kartYuzeyi, in: RoundedRectangle(cornerRadius: Tema.Kose.kart, style: .continuous))
            }
            SahneKartDugmeleri(k: k)
            if k.fazla.wrappedValue, let kart = k.kart {
                DahaFazlaBolumu(kart: kart, dar: dar)
                    .kartFazlaBasi()
                    .transition(.opacity.combined(with: .offset(y: hareketiAzalt ? 0 : -6)))
            }
        }
        .padding(olcu.icPay)
        .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { genislik = $0 }
    }

    private var ust: some View {
        let duzen = dar ? AnyLayout(VStackLayout(alignment: .center, spacing: olcu.ustAralik))
            : AnyLayout(HStackLayout(alignment: .center, spacing: olcu.ustAralik))
        return duzen {
            if k.resimAlani { resim }
            SahneKartYazilari(k: k, ortali: dar)
                .frame(maxWidth: .infinity, alignment: dar ? .center : .leading)
        }
        // Kapatma düğmesine değmesin.
        .padding(.trailing, dar ? 0 : 36)
    }

    /// Halka resmin çevresinde ayrı bir çizgidir: camsı zemin altından halkanın rengi görünmez.
    private var resim: some View {
        let halka: AnyShapeStyle = k.kart == nil ? AnyShapeStyle(Tema.Renk.murekkep.opacity(0.08))
            : Tema.Renk.halkaDolgusu(k.halka)
        return KartResmiGorunumu(k: k, boyut: olcu.resim,
                                 bicim: KartResimBicimi(halka: 0, kagit: SahneRenk.kagit(renkDuzeni), golge: false))
            .padding(olcu.halka)
            .background { Circle().fill(Tema.Renk.kartYuzeyi) }
            .overlay { Circle().strokeBorder(halka, lineWidth: olcu.halka).allowsHitTesting(false) }
    }

    @ViewBuilder
    private var parcalar: some View {
        if !k.tuglalar.isEmpty {
            SahneKartParcalari(k: k)
                .transition(.opacity)
        } else if k.hal == .iskelet && k.kurulusBeklenir {
            KartIskeletPaneli()
                .transition(.opacity)
        }
    }
}

/// Kelime, okunuşu, anlamı, aha satırı ve kasabadaki yeri; içerik gelmeden iskelet ya da hata.
private struct SahneKartYazilari: View {
    let k: KartBaglami
    let ortali: Bool
    @Environment(\.kartOlcu) private var olcu

    private var hiza: HorizontalAlignment { ortali ? .center : .leading }

    var body: some View {
        VStack(alignment: hiza, spacing: 10) {
            baslik
            HStack(spacing: 12) {
                KartOkunusu(k: k, boyut: olcu.okunus)
                KartSesDugmesi(k: k)
                    .buttonStyle(SahneDugmesi(tur: .vurgu, yukseklik: 44, daire: true))
            }
            icerik
        }
        .multilineTextAlignment(ortali ? .center : .leading)
    }

    private var baslik: some View {
        // Artikel ve boşluğu üç harf sayılır; yan panelde yazı alanı 344, kipsel kartta en az 440 pt.
        let boy = sigan(k.lemma + (k.artikel == nil ? "" : "an "), enCok: olcu.baslik * 0.86, genislik: ortali ? 330 : 440)
        return HStack(alignment: .firstTextBaseline, spacing: 12) {
            SahneArtikelli(lemma: k.lemma, artikel: k.artikel, halka: k.halka)
                .sahneYazisi(boy, 700, sikilik: -0.035)
                .foregroundStyle(Tema.Renk.murekkep)
                .lineLimit(1)
                .fixedSize()
            if k.artikel == nil, k.halka != .notr {
                HalkaIsareti(halka: k.halka, boyut: olcu.halkaIsareti)
                    .layoutPriority(1)
                    .transition(.opacity)
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
    }

    @ViewBuilder
    private var icerik: some View {
        if let anlam = k.anlam {
            Text(verbatim: anlam)
                .sahneYazisi(olcu.anlam + 2, 600, sikilik: -0.015)
                .foregroundStyle(Tema.Renk.murekkep)
                .fixedSize(horizontal: false, vertical: true)
                .transition(.opacity)
        }
        if let kart = k.kart {
            if !kart.aha.isEmpty {
                KartAha(k: k, yazi: Tema.yazi(.onest, olcu.aha - 1, [.wght: 400]),
                        vurgu: Tema.yazi(.onest, olcu.aha - 1, [.wght: 700]))
                    .lineSpacing(olcu.ahaSatirAraligi)
                    .frame(maxWidth: 440, alignment: ortali ? .center : .leading)
                    .transition(.opacity)
            }
            if k.kasaba != nil {
                KartKasabaSatiri(k: k)
                    .padding(.top, 4)
                    .transition(.opacity)
            }
        } else if k.yukleniyor {
            KartIskeletSatirlari(kasabaSatiri: k.kasabaBeklenir, anlamli: k.anlam != nil)
                .transition(.opacity)
        } else if k.hal == .hata {
            KartHataGorunumu(k: k, hizalama: hiza)
                .transition(.opacity)
        }
    }
}

/// "= rain + coat": sahnedeki parça çiplerinin aynısı; altında aynı parçayı taşıyan kelimeler.
private struct SahneKartParcalari: View {
    let k: KartBaglami

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Nasıl kurulmuş?")
                .sahneYazisi(13, 600)
                .foregroundStyle(Tema.Renk.soluk)
                .accessibilityAddTraits(.isHeader)
            SarmaDuzeni(yatay: 10, dikey: 10) {
                ForEach(k.tuglalar) { t in
                    HStack(spacing: 10) {
                        Text(verbatim: t.id == k.tuglalar.first?.id ? "=" : "+")
                            .sahneYazisi(22, 600)
                            .foregroundStyle(SahneRenk.vurgu)
                            .accessibilityHidden(true)
                        SahneKartParcasi(k: k, tugla: t)
                    }
                }
            }
            if !k.aile.isEmpty { aile }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(18)
        .background(Tema.Renk.kartYuzeyi, in: RoundedRectangle(cornerRadius: Tema.Kose.kart, style: .continuous))
        .accessibilityElement(children: .contain)
        .accessibilityLabel(Text("Nasıl kurulmuş?"))
    }

    private var aile: some View {
        SarmaDuzeni(yatay: 8, dikey: 8) {
            Text("Aynı parçalar başka yerde:")
                .sahneYazisi(13, 400)
                .foregroundStyle(Tema.Renk.soluk)
                .frame(height: 34)
            ForEach(k.aile) { oge in
                Text(verbatim: oge.kelime)
                    .sahneYazisi(14, 600)
                    .foregroundStyle(Tema.Renk.murekkep)
                    .padding(.horizontal, 14)
                    .frame(height: 34)
                    .background(Tema.Renk.secili, in: Capsule(style: .circular))
                    .environment(\.locale, ingilizceYerel)
                    .help(oge.anlam ?? "")
            }
        }
    }
}

/// Karttaki parça çipi: camın içinde cam olmaz, düz dolgulu.
private struct SahneKartParcasi: View {
    let k: KartBaglami
    let tugla: Tugla
    @Environment(\.colorScheme) private var renkDuzeni

    var body: some View {
        HStack(spacing: 10) {
            KartParcaSimgesi(k: k, tugla: tugla, boyut: 48, kagit: renkDuzeni == .dark ? nil : SahneRenk.simgeZemini)
            VStack(alignment: .leading, spacing: 0) {
                Text(verbatim: tugla.metin)
                    .sahneYazisi(17, 700, sikilik: -0.02)
                    .foregroundStyle(Tema.Renk.murekkep)
                    .environment(\.locale, ingilizceYerel)
                Text(verbatim: tugla.anlam)
                    .sahneYazisi(13, 400)
                    .foregroundStyle(Tema.Renk.ikincil)
                    .lineLimit(2)
            }
        }
        .padding(6)
        .padding(.trailing, 14)
        .background(Tema.Renk.secili, in: Capsule(style: .circular))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: "\(tugla.metin), \(tugla.anlam)"))
    }
}

/// "Daha fazla", "Resmi yeniden çiz", resmin notu; kipsel kartta "Okumaya dön".
private struct SahneKartDugmeleri: View {
    let k: KartBaglami

    var body: some View {
        if k.yer == .yanda {
            KartVeriNotu(k: k)
            if k.dahaFazlaBasligi != nil || k.yenidenCizGorunur {
                SarmaDuzeni(yatay: 6, dikey: 8) {
                    KartDahaFazlaDugmesi(k: k, kisa: "Daha fazla")
                        .buttonStyle(.tema(.cam(), yukseklik: 38, yatayPay: 14, yazi: 13))
                    KartYenidenCizDugmesi(k: k)
                        .buttonStyle(.tema(.sade, yukseklik: 38, yatayPay: 10, yazi: 13))
                    KartNotSatiri(k: k)
                }
            }
        } else {
            HStack(spacing: 10) {
                KartDahaFazlaDugmesi(k: k)
                    .buttonStyle(.tema(.cam()))
                KartYenidenCizDugmesi(k: k)
                    .buttonStyle(.tema(.sade, yatayPay: 12))
                KartNotSatiri(k: k)
                KartVeriNotu(k: k)
                Spacer(minLength: 8)
                Button("Okumaya dön", action: k.kapat)
                    .buttonStyle(.tema(.dolu, yatayPay: 20))
                    .help("Okumaya dön (Esc)")
            }
        }
    }
}
#endif
