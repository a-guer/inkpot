#if os(macOS)
import InkpotCore
import SwiftUI

/// Akşam yolu temasının Oku'su: limanın üstünde iki koyu cam panel. Solda metin; sağda kelimenin kartı, kart kapalıyken
/// sayfadan bir kelimenin sakin önizlemesi (`AksamOnizleme`), böylece kart açılıp kapanırken metin yerinden oynamaz
/// (`AksamOkuYerlesimi`). Dar pencerede yalnız metin durur, kartı konak kipsel açar. Denetimler pencerenin üst satırında sağda, sayfa çevirme panelin altındadır.
struct AksamOku: TemaOkuDuzeni {
    let o: OkuBaglami

    init(o: OkuBaglami) { self.o = o }

    /// Üst satırın altı: baloncuklar denetimlerin üstüne çıkmaz.
    static var ustSinir: CGFloat { 68 }

    var body: some View {
        GeometryReader { g in
            yerlesim(AksamOkuYerlesimi(boyut: g.size, kartAcik: true))
        }
        // Gece kâğıdı resimleri kısmaz: resimler taslaktaki gibi pencere ışığı kadar parlak.
        .environment(\.okumaResmi, false)
    }

    private func yerlesim(_ y: AksamOkuYerlesimi) -> some View {
        ZStack(alignment: .topLeading) {
            AksamOkuPaneli(o: o, yanBosluk: y.panelYanBoslugu, dar: y.panel.width < 640)
                .frame(width: y.panel.width, height: y.panel.height)
                .offset(x: y.panel.minX, y: y.panel.minY)
            if o.kartYanda {
                OkuKarti(o)
                    .frame(width: y.kartYeri.width, height: y.kartYeri.height)
                    .offset(x: y.kartYeri.minX, y: y.kartYeri.minY)
                    .transition(.opacity)
            } else if o.genis, y.genis {
                AksamOnizleme(o: o, resimCapi: y.kartResimCapi)
                    .frame(width: y.kartYeri.width, height: y.kartYeri.height)
                    .offset(x: y.kartYeri.minX, y: y.kartYeri.minY)
                    .transition(.opacity)
            }
            AksamOkuUstSatiri(o: o)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }
}

// MARK: - Üst satır

/// Adın karşısında: anlayış yüzdesi, Dinle ve Kolaylaştır. Gökyüzünün üstündedir.
private struct AksamOkuUstSatiri: View {
    let o: OkuBaglami
    @Environment(\.accessibilityReduceMotion) private var hareketiAzalt

    var body: some View {
        HStack(spacing: 20) {
            Spacer(minLength: 0)
            OkuAnlayis(o: o, boyut: 15, renk: Tema.Renk.zeminYazi, vurgu: AksamTon.sari)
            OkuDinleDugmesi(o: o)
                .buttonStyle(AksamKapsulBicimi(yuzey: o.dinleme == .okunuyor ? .sari : .cam))
            AksamKolayDenetimi(o: o)
        }
        .kartBulaniklastir(3, saydamlik: 0.5)
        .frame(height: 44)
        .padding(.top, 18)
        .padding(.trailing, 24)
        .animation(Tema.Hareket.uygun(hareketiAzalt), value: o.yuzde)
        .animation(Tema.Hareket.uygun(hareketiAzalt), value: o.yuzdeNotu)
        .animation(Tema.Hareket.uygun(hareketiAzalt), value: o.dinleme)
    }
}

/// Kolaylaştır (⌘K): kapalıyken kapsül, açıkken aynı boyda "Asıl | Kolay". Davranış `KolayDenetimi` ile aynı.
private struct AksamKolayDenetimi: View {
    let o: OkuBaglami
    @Environment(\.accessibilityReduceMotion) private var hareketiAzalt

    var body: some View {
        ZStack {
            if o.kolayModu {
                SurumSecimi(kolay: true, asilYuzde: nil, kolayYuzde: nil, hazirlaniyor: o.kolayHazirlaniyor,
                            bicim: .arac, sec: o.kolayDegistir)
                    .frame(height: 44)
                    .fixedSize(horizontal: true, vertical: false)
                    .aksamCam(Capsule(), .dugme)
                    .transition(.opacity)
            } else {
                Button { o.kolayDegistir(true) } label: {
                    Label("Kolaylaştır", cizgi: .kolay)
                }
                .buttonStyle(AksamKapsulBicimi())
                .help("Sayfayı bildiğin kelimelerle yeniden yaz · ⌘K")
                .transition(.opacity)
            }
        }
        .animation(Tema.Hareket.uygun(hareketiAzalt), value: o.kolayModu)
    }
}

// MARK: - Panel

/// Koyu camdan okuma paneli: başlık ve metin içinde kayar, sayfa çevirme altta sabit durur.
private struct AksamOkuPaneli: View {
    let o: OkuBaglami
    let yanBosluk: CGFloat
    let dar: Bool

    var body: some View {
        let sekil = RoundedRectangle(cornerRadius: AksamOlcu.panelKosesi, style: .continuous)
        VStack(spacing: 0) {
            OkuKaydirma(o, solma: 0) {
                AksamSayfa(o: o)
                    .padding(.top, 34)
                    .padding(.horizontal, yanBosluk)
                    .padding(.bottom, 24)
                    .background { bosluk }
                    .overlay(alignment: .bottom) { OkuDevami() }
                    .overlay(alignment: .topTrailing) {
                        OkuSeridi(o: o)
                            .padding(.top, 8)
                            .padding(.trailing, 20)
                    }
                    .overlay(alignment: .topLeading) {
                        OkuKolayCipi(o: o)
                            .padding(.top, 10)
                            .padding(.leading, yanBosluk)
                    }
            }
            AksamSayfaAyagi(o: o, dar: dar)
                .padding(.horizontal, yanBosluk - 12)
                .padding(.bottom, 14)
                .kartBulaniklastir()
        }
        .background { bosluk }
        .aksamCam(sekil, .panel)
        .background { AksamGolgesi(kose: AksamOlcu.panelKosesi) }
        .accessibilityElement(children: .contain)
        .accessibilityLabel(Text("Sayfa \(o.sayfa + 1) / \(o.toplam)"))
    }

    /// Boş yere tıklama açık çeviriyi kapatır (kaydırılan sayfada ve ayağın çevresinde).
    private var bosluk: some View {
        Color.clear
            .okuBosTiklama(o)
            .accessibilityHidden(true)
    }
}

/// Başlık (öbür sayfalarda küçük), e-kitapta bölüm satırı ve metin.
private struct AksamSayfa: View {
    let o: OkuBaglami

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(verbatim: o.baslik)
                .font(Tema.Yazi.baslik(o.ilkSayfa ? 30 : 18, agirlik: o.ilkSayfa ? 700 : 600))
                .tracking(o.ilkSayfa ? -0.3 : 0)
                .foregroundStyle(o.ilkSayfa ? Tema.Renk.murekkep : Tema.Renk.soluk)
                .lineLimit(o.ilkSayfa ? 3 : 1)
                .fixedSize(horizontal: false, vertical: true)
                .environment(\.locale, ingilizceYerel)
                .accessibilityAddTraits(.isHeader)
            OkuBolumDugmesi(o: o)
                .padding(.top, 4)
            OkuMetni(o, bicim: Self.bicim)
                .padding(.top, o.ilkSayfa ? 16 : 6)
            MetninSonu(o, ust: 34, bicim: .aksam)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    /// Taslak: 23 pt yazıda 78 pt satır, sözcüğün renginde ince halka, kartı açık sözcük pencere ışığında. Koyu zeminde
    /// açık yazı kalın görünür: ağırlık biraz düşük. Altta yarım satır görünmez.
    private static var bicim: OkuMetniBicimi {
        OkuMetniBicimi(satirKati: 78.0 / 23.0, paragrafKati: 0.17, enGenis: 760, agirlik: 375, renk: AksamTon.metin,
                       resim: .daire(halka: 2.5),
                       secili: OkuMetniBicimi.Secili(zemin: AksamTon.sari.opacity(0.24), kose: 9, pay: 4,
                                                     ust: 3, alt: 3),
                       satirSonu: 16)
    }
}

extension MetninSonuBicimi {
    /// Camın içinde açık tonlu, kenarsız kutular; doğru yanıt pencere ışığında yanar.
    static var aksam: MetninSonuBicimi {
        var b = MetninSonuBicimi()
        b.satirSonu = 16
        b.enGenis = 760
        b.kose = 20
        b.kutu = AksamTon.kutu
        b.siradaki = AksamTon.kutu
        b.siradakiKenari = .clear
        b.onay = Tema.Renk.dugme
        b.alistirma.secenek = AksamTon.kutu
        b.alistirma.secenekKenari = .clear
        b.alistirma.dogru = Tema.Renk.dugme
        b.alistirma.dogruZemin = AksamTon.sari.opacity(0.20)
        b.alistirma.secilen = Color.white.opacity(0.5)
        return b
    }
}

/// Yazı boyutu, eş ve zıt izleri, sayfa ve sayfa çevirme.
private struct AksamSayfaAyagi: View {
    let o: OkuBaglami
    let dar: Bool

    var body: some View {
        HStack(spacing: 10) {
            OkuBoyutDugmesi(o: o, simge: 14)
                .buttonStyle(AksamDaireBicimi(boyut: 36))
            OkuCiftDugmesi(o: o, simge: 17)
                .buttonStyle(AksamDaireBicimi(boyut: 36))
            Text("Sayfa \(o.sayfa + 1) / \(o.toplam)")
                .font(Tema.Yazi.arayuz(14))
                .monospacedDigit()
                .foregroundStyle(Tema.Renk.soluk)
                .contentTransition(.numericText())
                .lineLimit(1)
                .fixedSize()
                .padding(.leading, 4)
            Spacer(minLength: 8)
            OkuOncekiDugmesi(o: o, etiket: dar ? nil : "Önceki")
                .buttonStyle(AksamKapsulBicimi(yuzey: .acik, yukseklik: 36, yatayPay: 14, yazi: 14))
            OkuSonrakiDugmesi(o: o)
                .buttonStyle(AksamKapsulBicimi(yuzey: .acik, yukseklik: 36, yatayPay: 14, yazi: 14))
        }
        .frame(height: 44)
    }
}
#endif
