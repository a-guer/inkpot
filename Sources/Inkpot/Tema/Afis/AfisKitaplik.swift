#if os(macOS)
import InkpotCore
import SwiftUI

/// Afiş temasının Kitaplık'ı: boşluksuz afiş duvarı. Her metin düz renkli bir kutu (dev yüzde, ilk resmi, başlığı),
/// aralarında "Ne okuyoruz?" kutusu. Metin yoksa o kutu bütün ekrandır. Üstte bölümün sabit başlığı ve sekmeleri, duvarın
/// altında siyah bantta hazır kitaplığın önerileri. Sözleşme: `TemaKabugu.swift` (5. bölüm).
struct AfisKitaplik: View {
    let k: KitaplikBaglami
    @Environment(\.accessibilityReduceMotion) private var hareketiAzalt

    var body: some View {
        GeometryReader { g in
            let bas = KitaplikRafOlculeri.afisBasligi(genislik: g.size.width)
            let gorunen = max(g.size.height - KitaplikRafOlculeri.afisBasBoyu, 0)
            let duvar = afisDuvari(genislik: g.size.width,
                                   ekranYuksekligi: afisDuvarYuksekligi(gorunen: gorunen, rafVar: !k.onerilenler.isEmpty),
                                   metinSayisi: k.ogeler.count)
            VStack(alignment: .leading, spacing: 0) {
                KitaplikBasligi(k: k, punto: KitaplikRafOlculeri.adPuntosu(genislik: g.size.width))
                    .frame(width: bas.width, height: bas.height)
                    .padding(.leading, bas.minX)
                    .padding(.top, bas.minY)
                    .frame(height: KitaplikRafOlculeri.afisBasBoyu, alignment: .top)
                ScrollView {
                    VStack(alignment: .leading, spacing: 0) {
                        duvarGorunumu(duvar)
                            .frame(width: g.size.width, height: duvar.yukseklik, alignment: .topLeading)
                        raf(genislik: g.size.width)
                    }
                }
                .scrollBounceBehavior(.basedOnSize)
            }
        }
        .overlay(alignment: .top) {
            KitaplikAcilisSeridi(k: k)
                .frame(maxWidth: 760)
                .padding(.horizontal, 14)
                .padding(.top, KitaplikRafOlculeri.afisBasBoyu + 14)
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel(Text("Kitaplık"))
    }

    /// Hazır kitaplığın siyah bandı; üst kenarı duvarın ilk ekranının altından görünür.
    @ViewBuilder
    private func raf(genislik: CGFloat) -> some View {
        if !k.onerilenler.isEmpty {
            KitaplikHazirRafi(k: k, genislik: genislik - 56, siyahta: true)
                .padding(EdgeInsets(top: 9, leading: 28, bottom: 30, trailing: 28))
                .background(AfisRengi.siyah)
                .transition(.opacity)
        }
    }

    private func duvarGorunumu(_ duvar: AfisDuvari) -> some View {
        ZStack(alignment: .topLeading) {
            AfisGetirKutusu(k: k, boyut: duvar.getir.size)
                .afisYeri(duvar.getir)
            ForEach(Array(k.ogeler.enumerated()), id: \.element.id) { i, oge in
                if duvar.kutular.indices.contains(i) {
                    AfisMetinKutusu(oge: oge, boyut: duvar.kutular[i].cerceve.size,
                                    renk: AfisRenkleri.kutu(duvar.kutular[i].renkSirasi))
                        .afisYeri(duvar.kutular[i].cerceve)
                        .transition(.opacity)
                }
            }
        }
        .animation(Tema.Hareket.uygun(hareketiAzalt), value: k.ogeler.map(\.id))
    }
}

// MARK: - Metin kutusu

private struct AfisMetinKutusu: View {
    let oge: KitaplikBaglami.Oge
    let boyut: CGSize
    let renk: AfisKutuRengi

    private var yazi: Color { Tema.Renk.cift(renk.yazi) }
    private var zemin: Color { Tema.Renk.cift(renk.zemin) }
    private var yuzde: String? { oge.yuzde.map { "%\($0)" } }

    var body: some View {
        let y = afisKutuIci(boyut: boyut, yuzdeEni: AfisYazi.devEni(yuzde ?? "%93"),
                            yaziDairedeOkunur: renk.yaziDairedeOkunur, surumlu: oge.kolayVar)
        ZStack(alignment: .topLeading) {
            KitaplikOgeDugmesi(oge) { icerik(y) }
                .buttonStyle(AfisAlanBicimi())
            if oge.kolayVar {
                // Düğmenin dışında: seçim metni açmaz. Dev yüzde seçili sürümündür.
                AfisSurumSecimi(kolay: oge.kolaySecili, dolu: yazi, doluYazi: zemin, iz: zemin, yukseklik: 28,
                                punto: 12.5, yatayPay: 9, sec: oge.surumSec)
                    .overlay { Rectangle().strokeBorder(yazi, lineWidth: 1.5).allowsHitTesting(false) }
                    .fixedSize()
                    .offset(x: y.kenar, y: yuzde == nil ? y.yuzde.minY : y.yuzde.maxY + 6)
            }
        }
        .frame(width: boyut.width, height: boyut.height, alignment: .topLeading)
        .accessibilityElement(children: .contain)
    }

    private func icerik(_ y: AfisKutuIci) -> some View {
        ZStack(alignment: .topLeading) {
            zemin
            Path(ellipseIn: y.daire).fill(Tema.Renk.cift(renk.daire))
            AfisKutuResmi(oge: oge, boyut: y.resim.width, harfRengi: renk.yaziDairedeOkunur ? yazi : zemin)
                .afisYeri(y.resim, .center)
            if let yuzde {
                Text(verbatim: yuzde)
                    .font(AfisYazi.dev(y.yuzdePuntosu))
                    .tracking(AfisYazi.devAralik * y.yuzdePuntosu)
                    .monospacedDigit()
                    .contentTransition(.numericText())
                    .lineLimit(1)
                    .fixedSize()
                    .afisYeri(y.yuzde, .leading)
            }
            basliklar(y)
                .afisYeri(y.baslik, .bottomLeading)
        }
        .foregroundStyle(yazi)
        .frame(width: boyut.width, height: boyut.height, alignment: .topLeading)
        .clipped()
    }

    private func basliklar(_ y: AfisKutuIci) -> some View {
        let baslik = AfisYazi.baslik(oge.baslik, punto: y.baslikPuntosu, genislik: y.baslik.width, satir: y.baslikSatiri)
        return VStack(alignment: .leading, spacing: 8) {
            Text(verbatim: baslik.metin)
                .font(AfisYazi.dev(baslik.punto))
                .tracking(AfisYazi.baslikAralik * baslik.punto)
                .lineLimit(y.baslikSatiri)
                .minimumScaleFactor(0.75)
                .multilineTextAlignment(.leading)
                .environment(\.locale, ingilizceYerel)
                .accessibilityLabel(Text(verbatim: oge.baslik))
            // Taslaktaki gibi tarihsiz. E-kitabın bölümleri çözülürken yüzdenin notu da burada; sığmazsa hiç görünmez.
            ViewThatFits(in: .horizontal) {
                if oge.yuzde != nil, let not = oge.yuzdeNotu {
                    kaynak("\(kaynakAdi) · \(not)").fixedSize()
                }
                kaynak(kaynakAdi).minimumScaleFactor(0.8)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var kaynakAdi: String { kaynakSatiri(oge.metin, tarihli: false) }

    private func kaynak(_ metin: String) -> some View {
        Text(verbatim: metin)
            .font(AfisYazi.metin(15, 600))
            .monospacedDigit()
            .lineLimit(1)
    }
}

/// Metnin ilk resmi; resmi olmayan metinde başlığın baş harfi.
private struct AfisKutuResmi: View {
    let oge: KitaplikBaglami.Oge
    let boyut: CGFloat
    let harfRengi: Color

    var body: some View {
        KitaplikResimleri(oge, enFazla: 1) { yollar in
            ZStack {
                if let yol = yollar?.first {
                    AfisResmi(yol: yol, boyut: boyut)
                        .transition(.opacity)
                } else if yollar != nil {
                    AfisHarfi(metin: oge.baslik, boyut: boyut, renk: harfRengi)
                        .transition(.opacity)
                }
            }
            .frame(width: boyut, height: boyut)
        }
        .accessibilityHidden(true)
    }
}

// MARK: - Getirme kutusu

/// "Ne okuyoruz?": bağlantı alanı, Yapıştır ve Dosya seç. Üstüne dosya sürüklenince sarıya döner. Kitaplık boşken bütün
/// ekranı kaplar ve sağında mavi bir afiş durur.
private struct AfisGetirKutusu: View {
    let k: KitaplikBaglami
    let boyut: CGSize
    @Environment(\.colorScheme) private var renkDuzeni
    @Environment(\.accessibilityReduceMotion) private var hareketiAzalt

    /// Metin yok: kutu ekranın tamamı.
    private var tam: Bool { k.ogeler.isEmpty }
    private var afisEni: CGFloat { tam ? (boyut.width * 0.44).rounded() : 0 }
    private var solEn: CGFloat { max(boyut.width - afisEni, 0) }

    var body: some View {
        let hedefte = k.birakmaHedefi
        HStack(spacing: 0) {
            AfisGetirIcerigi(k: k, boyut: CGSize(width: solEn, height: boyut.height), tam: tam)
                .frame(width: solEn, height: boyut.height, alignment: tam ? .leading : .topLeading)
                .background(hedefte ? AfisRengi.sari : Tema.Renk.sayfa)
                .overlay {
                    if hedefte {
                        Rectangle().strokeBorder(AfisRengi.siyah, lineWidth: 6)
                            .allowsHitTesting(false)
                            .transition(.opacity)
                    }
                }
                // Sarı zeminde yazı koyu görünümde de siyah kalır.
                .environment(\.colorScheme, hedefte ? .light : renkDuzeni)
            if tam {
                AfisBosAfis(boyut: CGSize(width: afisEni, height: boyut.height), yazili: k.bos)
            }
        }
        .animation(Tema.Hareket.uygun(hareketiAzalt), value: hedefte)
        .accessibilityElement(children: .contain)
        .accessibilityHint(KitaplikMetni.erisimIpucu)
    }
}

private struct AfisGetirIcerigi: View {
    let k: KitaplikBaglami
    let boyut: CGSize
    let tam: Bool

    private var pay: CGFloat { tam ? 56 : (boyut.width < 440 || boyut.height < 320 ? 24 : 34) }
    private var baslik: String { k.birakmaHedefi ? "Bırak, ekleyeyim" : "Ne okuyoruz?" }
    /// Taslakta 52; dar kutuda başlık tek satıra sığacak kadar küçülür.
    private var punto: CGFloat {
        let sigan = (boyut.width - 2 * pay) / AfisYazi.devEni(baslik)
        return max(min(tam ? 84 : 52, sigan).rounded(.down), 24)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(baslik)
                .font(AfisYazi.dev(punto))
                .tracking(AfisYazi.devAralik * punto)
                .foregroundStyle(Tema.Renk.murekkep)
                // Satırın yeri yazı katı kadar: `minimumScaleFactor` olsa bu yüksekliğe sığmak için yazıyı küçültürdü.
                .fixedSize()
                .frame(height: punto)
                .accessibilityAddTraits(.isHeader)
            durum
                .padding(.top, 12)
            AfisBaglantiAlani(k: k)
                .frame(maxWidth: 560)
                .padding(.top, 20)
            HStack(spacing: 10) {
                KitaplikYapistirDugmesi(k: k)
                    .buttonStyle(AfisDugme(zemin: Tema.Renk.dugme, yazi: Tema.Renk.dugmeYazi, yukseklik: 50))
                KitaplikDosyaDugmesi(k: k)
                    .buttonStyle(AfisDugme(zemin: AfisRengi.gri, yazi: Tema.Renk.murekkep, yukseklik: 50))
            }
            .padding(.top, 14)
            altNot
                .padding(.top, 12)
        }
        .padding(pay)
    }

    /// Davet, süren iş ya da not. Not davetin yerinde durur: alçak pencerede kutunun altında yeri yoktur, kesilirdi.
    @ViewBuilder
    private var durum: some View {
        if k.not != nil, !k.kitapAciliyor, !k.indiriliyor {
            KitaplikNotSatiri(k: k)
                .frame(minHeight: 25, alignment: .topLeading)
        } else {
            davet
        }
    }

    private var davet: some View {
        let metin: String = k.kitapAciliyor ? KitaplikMetni.epubAciliyor
            : (k.indiriliyor ? "Sayfa indiriliyor…" : "Yapıştır, dosya bırak ya da bağlantı ver.")
        return HStack(spacing: 8) {
            if k.kitapAciliyor {
                ProgressView().controlSize(.small).accessibilityHidden(true)
            }
            Text(metin)
                .font(AfisYazi.metin(boyut.width < 440 ? 16 : 18, 500))
                .foregroundStyle(Tema.Renk.murekkep)
                .fixedSize(horizontal: false, vertical: true)
                .contentTransition(.opacity)
        }
        .frame(minHeight: 25)
    }

    @ViewBuilder
    private var altNot: some View {
        if k.baglantiKapali {
            Text("Bağlantı alanı örnek kitaplıkta kapalı.")
                .font(AfisYazi.metin(13, 500))
                .foregroundStyle(Tema.Renk.ikincil)
        }
    }
}

/// Taslaktaki kalın kenarlı bağlantı alanı; davranışı ortak alanla (`KitaplikBaglantiAlani`) aynı: ↩ indirir, indirirken
/// kilitli ve sağında ilerleme, örnek kitaplıkta kapalı.
private struct AfisBaglantiAlani: View {
    let k: KitaplikBaglami
    @FocusState private var odakta: Bool

    var body: some View {
        HStack(spacing: 10) {
            CizgiSimge(.baglanti, 20)
                .foregroundStyle(Tema.Renk.murekkep)
            alan
            if k.indiriliyor {
                ProgressView()
                    .controlSize(.small)
                    .accessibilityLabel("Sayfa indiriliyor")
            }
        }
        .padding(.horizontal, 16)
        .frame(height: 54)
        .overlay {
            Rectangle().strokeBorder(odakta && !k.baglantiKapali ? Tema.Renk.de : Tema.Renk.murekkep, lineWidth: 3)
                .allowsHitTesting(false)
        }
        .contentShape(Rectangle())
        .onTapGesture { odakta = true }
        .opacity(k.baglantiKapali ? 0.45 : 1)
        .animation(Tema.Hareket.dokunus, value: odakta)
        .help(k.baglantiKapali ? ornekKitaplikNotu : "Bir web sayfasının adresini yapıştır ve ↩'ye bas")
    }

    private var alan: some View {
        TextField("Web bağlantısı", text: k.baglanti, prompt: Text(verbatim: ""))
            .textFieldStyle(.plain)
            .font(AfisYazi.metin(17, 500))
            .foregroundStyle(Tema.Renk.murekkep)
            .textContentType(.URL)
            .autocorrectionDisabled()
            .lineLimit(1)
            .focused($odakta)
            .onSubmit(k.baglantiGonder)
            .disabled(k.baglantiKapali || k.indiriliyor)
            // Yer tutucu ayrı yazıdır: sisteminki paketteki yazılarda metinden yukarıda duruyor.
            .background(alignment: .leading) {
                if k.baglanti.wrappedValue.isEmpty {
                    Text(verbatim: "https://")
                        .font(AfisYazi.metin(17, 500))
                        .foregroundStyle(Tema.Renk.soluk)
                        .accessibilityHidden(true)
                }
            }
            .accessibilityLabel("Web bağlantısı")
    }
}

/// Kitaplık boşken sağdaki afiş: duvarın ilk kutusunun yeri.
private struct AfisBosAfis: View {
    let boyut: CGSize
    /// Metinler yüklenirken yazı yok: kitaplığın boş olduğu henüz belli değil.
    let yazili: Bool

    private static let satirlar = ["Rafların", "seni bekliyor"]
    private var punto: CGFloat {
        afisBosPuntosu(genislik: boyut.width, satirEnleri: Self.satirlar.map { AfisYazi.devEni($0) })
    }

    var body: some View {
        let renk = AfisRenkleri.kutu(0)
        let cap = boyut.width * 1.05
        ZStack(alignment: .bottomLeading) {
            Tema.Renk.cift(renk.zemin)
            Path(ellipseIn: CGRect(x: boyut.width * 0.22, y: -cap * 0.12, width: cap, height: cap))
                .fill(Tema.Renk.cift(renk.daire))
            CizgiSimge(.kitaplik, cap * 0.5, kalinlik: 2.2)
                .foregroundStyle(AfisRengi.siyah)
                .position(x: boyut.width * 0.22 + cap * 0.40, y: cap * 0.38)
            if yazili { yazi }
        }
        .frame(width: boyut.width, height: boyut.height)
        .clipped()
    }

    private var yazi: some View {
        let punto = self.punto
        return VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 0) {
                ForEach(Self.satirlar, id: \.self) { satir in
                    Text(verbatim: satir)
                        .font(AfisYazi.dev(punto))
                        .tracking(AfisYazi.devAralik * punto)
                        .fixedSize()
                        .frame(height: punto)
                }
            }
            Text("Getirdiğin her metin burada bir afiş olur ve kaldığın yerden açılır.")
                .font(AfisYazi.metin(16, 550))
                .fixedSize(horizontal: false, vertical: true)
        }
        .foregroundStyle(AfisRengi.beyaz)
        .padding(30)
        .accessibilityElement(children: .combine)
    }
}
#endif
