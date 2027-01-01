#if os(macOS)
import InkpotCore
import SwiftUI

// Pul kartının parçaları: duvardaki dik kart ve dar pencerenin yatay kartı aynı parçaları kullanır.

// MARK: - Resim

/// Kelimenin renginde 3 pt çerçeveli kutu; resim ortada, IPA sağ üstte. Çizilmeyen kelimede (işlev sözcüğü, özel ad)
/// kutu alçalır ve boş bir pul yeri gösterir.
struct PulResimKutusu: View {
    let k: KartBaglami
    let boy: CGFloat
    let resim: CGFloat

    private var resimsiz: Bool { k.resim == .resimsiz }
    private var resimli: Bool { k.resimYolu != nil }

    private var cerceve: AnyShapeStyle {
        k.kart == nil ? AnyShapeStyle(Tema.Renk.murekkep.opacity(0.14)) : Tema.Renk.halkaDolgusu(k.halka)
    }

    var body: some View {
        let sekil = RoundedRectangle(cornerRadius: 4, style: .continuous)
        ZStack {
            sekil.fill(PulRenk.kutu(k.halka, resimli: resimli))
            if resimsiz {
                PulBosYerler(kalip: PulKalibi(olcu: CGSize(width: 75, height: 90)), yerler: [.zero],
                             renk: Tema.Renk.murekkep)
                    .frame(width: 75, height: 90)
            } else {
                KartResmiGorunumu(k: k, boyut: resim, bicim: bicim)
            }
        }
        .frame(maxWidth: .infinity)
        .frame(height: resimsiz ? 132 : boy)
        .overlay { sekil.strokeBorder(cerceve, lineWidth: 3) }
        .overlay(alignment: .topTrailing) { okunus }
        .accessibilityElement(children: .contain)
    }

    private var bicim: KartResimBicimi {
        KartResimBicimi(sekil: .serbest, halka: 0, kagit: .clear, golge: false)
    }

    /// Seçili ölçünün IPA'sı; öbür ölçününki kartın altında (`PulBilgiler`).
    @ViewBuilder
    private var okunus: some View {
        if let ipa = k.okunus.ana {
            Text(verbatim: ipa)
                .font(Tema.Yazi.okunus(15, agirlik: .bold))
                .foregroundStyle(resimli ? PulRenk.murekkep : Tema.Renk.murekkep)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .textSelection(.enabled)
                .environment(\.locale, ingilizceYerel)
                .padding(.top, 11)
                .padding(.trailing, 15)
                .padding(.leading, 56)
                .accessibilityLabel(Text("Okunuş"))
                .accessibilityValue(Text(verbatim: ipa))
        }
    }
}

// MARK: - Kelime ve anlam

/// "a raincoat" ve ses düğmesi. Uzun kelime küçülür, düğme yerinde kalır.
struct PulKelimeSatiri: View {
    let k: KartBaglami

    var body: some View {
        HStack(spacing: 10) {
            kelime
                .lineLimit(1)
                .minimumScaleFactor(0.45)
                .foregroundStyle(Tema.Renk.murekkep)
                .environment(\.locale, ingilizceYerel)
                .accessibilityLabel(Text(verbatim: erisim))
                .accessibilityAddTraits(.isHeader)
            KartSesDugmesi(k: k)
                .buttonStyle(PulDugmeBicimi.krem(daire: true))
        }
    }

    private var kelime: Text {
        let lemma = Text(verbatim: k.lemma).font(PulYazi.baslik(40)).tracking(-1.6)
        guard let artikel = k.artikel else { return lemma }
        let on = Text(verbatim: artikel).font(PulYazi.baslik(40, 600)).tracking(-1.6)
            .foregroundStyle(Tema.Renk.halkaTonu(k.halka))
        let ara = Text(verbatim: " ").font(PulYazi.baslik(40))
        return Text("\(on)\(ara)\(lemma)")
    }

    /// "raincoat, sayılabilir": renk tek başına bilgi taşımaz.
    private var erisim: String {
        guard let ad = k.halka.erisimEtiketi else { return k.lemma }
        return "\(k.lemma), \(ad)"
    }
}

/// Anlam ve aha; kart gelene dek iskelet, gelmezse sakin not. Türkçe yalnız burada, kart açılınca görünür.
struct PulAnlam: View {
    let k: KartBaglami
    let orta: Bool

    var body: some View {
        if k.hal == .hata {
            KartHataGorunumu(k: k, hizalama: orta ? .center : .leading)
                .padding(.top, 14)
                .transition(.opacity)
        } else if let anlam = k.anlam {
            VStack(alignment: orta ? .center : .leading, spacing: 4) {
                Text(verbatim: anlam)
                    .font(Tema.Yazi.arayuz(21, .semibold))
                    .foregroundStyle(Tema.Renk.murekkep)
                    .fixedSize(horizontal: false, vertical: true)
                // Okunuş resmin köşesindedir; resim alanı yoksa burada yazar.
                if !k.resimAlani, let ipa = k.okunus.ana {
                    Text(verbatim: ipa)
                        .font(Tema.Yazi.okunus(15, agirlik: .bold))
                        .foregroundStyle(Tema.Renk.soluk)
                        .environment(\.locale, ingilizceYerel)
                        .accessibilityLabel(Text("Okunuş"))
                        .accessibilityValue(Text(verbatim: ipa))
                }
                if k.yukleniyor {
                    KartIskeletSatirlari(kasabaSatiri: k.kasabaBeklenir, anlamli: true)
                        .frame(maxWidth: 300)
                }
                // Kart gelmediyse boştur.
                KartAha(k: k, yazi: Tema.Yazi.arayuz(15), vurgu: Tema.Yazi.arayuz(15, .bold), boyut: 15,
                        renk: Tema.Renk.murekkep, vurguRengi: Tema.Renk.murekkep)
                    .lineSpacing(3)
                    .frame(maxWidth: orta ? 310 : 420, alignment: orta ? .center : .leading)
            }
            .multilineTextAlignment(orta ? .center : .leading)
            .transition(.opacity)
        } else if k.yukleniyor {
            KartIskeletSatirlari(kasabaSatiri: k.kasabaBeklenir)
                .frame(maxWidth: 300)
                .padding(.top, 6)
                .transition(.opacity)
        }
    }
}

// MARK: - Parçalar

/// "rain + coat": yuvarlak simgeler, parça ve Türkçesi; sığmayan parça alt satıra iner. Kart gelirken yerini soluk
/// daireler tutar; parçasız kelimede boş.
struct PulParcalar: View {
    let k: KartBaglami

    var body: some View {
        if !k.tuglalar.isEmpty {
            SarmaDuzeni(yatay: 12, dikey: 10) {
                ForEach(k.tuglalar) { tugla in
                    PulParcasi(k: k, tugla: tugla)
                }
            }
            .accessibilityElement(children: .contain)
            .accessibilityLabel(Text("Nasıl kurulmuş?"))
            .transition(.opacity)
        } else if k.hal == .iskelet && k.kurulusBeklenir {
            HStack(spacing: 60) {
                ForEach(0..<2, id: \.self) { _ in
                    Circle().fill(Tema.Renk.murekkep.opacity(0.07)).frame(width: 62, height: 62)
                }
            }
            .parilti()
            .accessibilityHidden(true)
            .transition(.opacity)
        }
    }
}

private struct PulParcasi: View {
    let k: KartBaglami
    let tugla: Tugla

    var body: some View {
        HStack(spacing: 12) {
            if tugla.id > 0 {
                Text(verbatim: "+")
                    .font(PulYazi.baslik(24, 700))
                    .foregroundStyle(k.halka == .notr ? Tema.Renk.ikincil : Tema.Renk.halkaTonu(k.halka))
                    .accessibilityHidden(true)
            }
            HStack(spacing: 10) {
                KartParcaSimgesi(k: k, tugla: tugla, boyut: 62, kagit: PulRenk.parca)
                VStack(alignment: .leading, spacing: 0) {
                    Text(verbatim: tugla.metin)
                        .font(Tema.Yazi.arayuz(18, .bold))
                        .environment(\.locale, ingilizceYerel)
                    Text(verbatim: tugla.anlam)
                        .font(Tema.Yazi.arayuz(14))
                        .lineLimit(2)
                }
                .foregroundStyle(Tema.Renk.murekkep)
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text(verbatim: "\(tugla.metin), \(tugla.anlam)"))
        }
    }
}

// MARK: - Eş ve zıtlar

/// Eş ve zıtlar: kartın kâğıdında, dikişle ayrılmış.
struct PulCiftler: View {
    let k: KartBaglami
    let orta: Bool

    var body: some View {
        if !k.ciftler.isEmpty {
            KartCiftBolumu(k: k, bicim: bicim)
                .padding(.top, orta ? 13 : 16)
                .overlay(alignment: .top) {
                    PulCiftDikisi()
                        .stroke(PulRenk.kagitDikisi, style: StrokeStyle(lineWidth: 1.5, dash: [6, 6]))
                        .frame(height: 1.5)
                        .accessibilityHidden(true)
                }
        }
    }

    private var bicim: KartCiftBicimi {
        var b = KartCiftBicimi()
        b.ortali = orta
        b.aralik = 9
        b.satirAraligi = 7
        b.ayirici = nil
        b.soz = Tema.Yazi.arayuz(15, .semibold)
        b.sozKosesi = 5
        return b
    }
}

private struct PulCiftDikisi: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: rect.minX, y: rect.midY))
        p.addLine(to: CGPoint(x: rect.maxX, y: rect.midY))
        return p
    }
}

// MARK: - Bilgiler

/// Küçük satırlar: iki türlü ve düzensiz kelimenin işareti, öbür ölçünün okunuşu, kasabadaki yeri. Hiçbiri yoksa boş.
struct PulBilgiler: View {
    let k: KartBaglami
    let orta: Bool

    /// "a raincoat"ta tür zaten yazılıdır; "a/an · some" ve "≠ düzensiz" burada durur.
    private var isaret: Bool { k.artikel == nil && k.halka != .notr }

    var body: some View {
        VStack(alignment: orta ? .center : .leading, spacing: 8) {
            if isaret || k.okunus.diger != nil {
                HStack(spacing: 12) {
                    if isaret { HalkaIsareti(halka: k.halka, boyut: 15) }
                    if let diger = k.okunus.diger {
                        OlcunCipi(olcun: diger.olcun, okunus: diger.ipa, boyut: 16)
                            .accessibilityElement(children: .ignore)
                            .accessibilityLabel(Text(verbatim: "\(diger.olcun.ad) okunuşu"))
                            .accessibilityValue(Text(verbatim: diger.ipa))
                    }
                }
            }
            KartKasabaSatiri(k: k)
        }
    }
}

// MARK: - Alt satır

/// "Daha fazla", yeniden çizim ve çizim notu; altında açılan bölüm ve akraba kelimeler.
struct PulKartAlti: View {
    let k: KartBaglami
    let orta: Bool
    @Environment(\.accessibilityReduceMotion) private var hareketiAzalt

    private var fazla: Bool { k.fazla.wrappedValue && k.kart != nil }

    /// Akrabalar bölümle birlikte açılır; bölümü olmayan kelimede hep görünür (yoksa ulaşılamazlardı).
    private var aileGorunur: Bool { !k.aile.isEmpty && (fazla || k.dahaFazlaBasligi == nil) }

    var body: some View {
        VStack(alignment: orta ? .center : .leading, spacing: 14) {
            dugmeler
            if fazla, let kart = k.kart {
                DahaFazlaBolumu(kart: kart, dar: orta)
                    .kartFazlaBasi()
                    .transition(.opacity.combined(with: .offset(y: hareketiAzalt ? 0 : -6)))
            }
            if aileGorunur {
                PulAile(aile: k.aile)
                    .transition(.opacity)
            }
        }
        .padding(.bottom, orta && (fazla || aileGorunur) ? 11 : 0)
        .frame(maxWidth: .infinity, alignment: orta ? .center : .leading)
    }

    private var dugmeler: some View {
        let yukseklik: CGFloat = orta ? 26 : 34
        return SarmaDuzeni(yatay: 4, dikey: 4) {
            KartDahaFazlaDugmesi(k: k, kisa: "Daha fazla")
                .buttonStyle(.tema(.sade, yukseklik: yukseklik, yatayPay: 12, yazi: 13))
            KartYenidenCizDugmesi(k: k)
                .buttonStyle(.tema(.sade, yukseklik: yukseklik, yatayPay: 12, yazi: 13))
            KartNotSatiri(k: k)
            KartVeriNotu(k: k)
                .padding(.leading, orta ? 0 : 12)
        }
        // Yatay kartta ilk düğmenin yazısı resmin sol kenarından başlar.
        .padding(.leading, orta ? 0 : -12)
    }
}

/// "Aynı parçalar başka yerde": parça simgeli küçük çipler.
private struct PulAile: View {
    let aile: [KartBaglami.AileOgesi]

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Aynı parçalar başka yerde")
                .font(Tema.Yazi.arayuz(13, .semibold))
                .foregroundStyle(Tema.Renk.soluk)
                .accessibilityAddTraits(.isHeader)
            SarmaDuzeni(yatay: 8, dikey: 8) {
                ForEach(aile) { oge in cip(oge) }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func cip(_ oge: KartBaglami.AileOgesi) -> some View {
        HStack(spacing: 7) {
            if let simge = oge.simge {
                SVGResmi(simge, boyut: 28, cerceve: false, kagit: PulRenk.pul)
            }
            Text(verbatim: oge.kelime)
                .font(Tema.Yazi.arayuz(14, .semibold))
                .foregroundStyle(Tema.Renk.murekkep)
                .environment(\.locale, ingilizceYerel)
        }
        .padding(.leading, oge.simge == nil ? 14 : 5)
        .padding(.trailing, 14)
        .frame(height: 38)
        .background(PulRenk.krem, in: Capsule())
        .help(oge.anlam ?? "")
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: oge.kelime))
    }
}
#endif
