#if os(macOS)
import InkpotCore
import SwiftUI

/// Açık kitap temasının Oku'su: solda metnin sayfası (resimler sözcüğün satırı hizasında kenar boşluğunda), sağda
/// kelimenin sayfası: açık kart ya da öne çıkan kelime. Dar pencerede yalnız metnin sayfası; kart kipsel açılır.
struct KitapOku: TemaOkuDuzeni {
    let o: OkuBaglami
    @Environment(\.kitapDuzeni) private var duzen

    init(o: OkuBaglami) { self.o = o }

    /// Sayfanın üst kenarı: baloncuklar masaya taşmaz.
    static var ustSinir: CGFloat { 64 }

    var body: some View {
        ZStack(alignment: .topLeading) {
            KitapMetinSayfasi(o: o, duzen: duzen)
                .kitapYeri(duzen.solSayfa)
            if let sag = duzen.sagSayfa {
                karsiSayfa
                    .kitapYeri(sag)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    private var karsiSayfa: some View {
        ZStack {
            if o.kartYanda {
                OkuKarti(o)
                    .transition(.opacity)
            } else {
                KitapOneCikan(o: o, duzen: duzen)
                    .transition(.opacity)
            }
        }
    }
}

// MARK: - Metnin sayfası

private struct KitapMetinSayfasi: View {
    let o: OkuBaglami
    let duzen: KitapDuzeni

    /// Metnin göründüğü yer: sayfanın üstünden ayak satırına kadar.
    private var kaydirmaBoyu: CGFloat { max(duzen.solSayfa.height - duzen.metinIci.alt, 120) }

    var body: some View {
        VStack(spacing: 0) {
            OkuKaydirma(o, solma: 44) {
                KitapSayfaIcerigi(o: o, duzen: duzen)
                    .frame(minHeight: kaydirmaBoyu, alignment: .top)
            }
            .frame(height: kaydirmaBoyu)
            .mask { ustSolma }
            KitapAyak(o: o, genislik: duzen.ayak.width)
                .kartBulaniklastir(3, saydamlik: 0.5)
                .padding(.top, 10)
            Spacer(minLength: 0)
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel(Text("Sayfa \(o.sayfa + 1) / \(o.toplam)"))
    }

    /// Kaydırılan yazı kâğıdın üst kenarında kesilmez, solar.
    private var ustSolma: some View {
        VStack(spacing: 0) {
            LinearGradient(colors: [Color.black.opacity(0), Color.black], startPoint: .top, endPoint: .bottom)
                .frame(height: 14)
            Rectangle()
        }
    }
}

/// Kaydırılan içerik: başlık, bölüm satırı, metin ve kenar resimleri. Resimler içeriğin parçasıdır: satırıyla birlikte
/// kayar, yalnız satırı yer değiştirirse yer değiştirir.
private struct KitapSayfaIcerigi: View {
    let o: OkuBaglami
    let duzen: KitapDuzeni

    private var bicim: OkuMetniBicimi {
        let yazi: CGFloat = duzen.okumaYazisi
        return OkuMetniBicimi(katsayi: yazi / OkumaOlculeri.varsayilan, satirKati: 44.0 / 25.0,
                              paragrafKati: 26.0 / 25.0, enGenis: duzen.metinSutunu, resim: .yok, altCizgi: 2.5)
    }

    var body: some View {
        VStack(spacing: 0) {
            KitapSayfaBasi(o: o, duzen: duzen)
            metin
        }
        .padding(.top, duzen.metinIci.ust)
        .padding(.bottom, 14)
        .frame(maxWidth: .infinity)
        .background { Color.clear.okuBosTiklama(o) }
        .overlay(alignment: .top) {
            OkuSeridi(o: o)
                .padding(.top, seritUstu)
        }
        .overlay(alignment: .topLeading) { solUst }
    }

    /// Şerit başlığın üstündeki boşlukta ortalanır (28 pt yüksek).
    private var seritUstu: CGFloat { max((duzen.metinIci.ust - 30) / 2, 3) }

    /// Yazı boyutu ve hazır kolay sayfanın işareti; şerit görünürken işaret ona yer bırakır.
    private var solUst: some View {
        HStack(spacing: 6) {
            OkuBoyutDugmesi(o: o, simge: 14)
                .buttonStyle(KitapSimgeBicimi(boyut: 32))
            if o.model.serit == nil { OkuKolayCipi(o: o) }
        }
        .padding(.top, max(seritUstu - 2, 2))
        .padding(.leading, 14)
    }

    private var metin: some View {
        let ogeler: [KitapKenarOgesi] = kitapKenarOgeleri(parcalar: Array(o.govde),
                                                          secili: o.kartYanda ? o.acikKart : nil)
        return OkuMetni(o, bicim: bicim)
            .frame(width: duzen.metinSutunu, alignment: .topLeading)
            // Bütün sayfanın genişliği ve metne ayrılan yer: kenar resimleri bu çerçevenin içindedir.
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
            .okuSozcukKonumlari { yerler, boyut in
                KitapKenarResimleri(o: o, ogeler: ogeler, sozcukler: yerler, boyut: boyut, duzen: duzen)
            }
    }
}

// MARK: - Başlık

/// İlk sayfada metnin ortalı başlığı; sonraki sayfalarda kitaplardaki gibi küçük italik sayfa başlığı. E-kitapta altında
/// açık bölüm (bölüm listesini açar).
private struct KitapSayfaBasi: View {
    let o: OkuBaglami
    let duzen: KitapDuzeni

    private var bolumlu: Bool { o.bolumKonumu != nil }

    var body: some View {
        VStack(spacing: 0) {
            if o.ilkSayfa { buyuk } else { kucuk }
            if bolumlu {
                OkuBolumDugmesi(o: o)
                    .padding(.top, 6)
            }
        }
        .padding(.horizontal, duzen.baslikYani)
        .padding(.bottom, bolumlu ? 20 : (o.ilkSayfa ? (29 * duzen.olcek).rounded() : 22))
        .frame(maxWidth: .infinity)
    }

    private var buyuk: some View {
        let punto: CGFloat = duzen.baslikBoyu(harf: o.baslik.count)
        return Text(verbatim: o.baslik)
            .font(KitapYazi.serif(punto))
            .tracking(-0.01 * punto)
            .foregroundStyle(Tema.Renk.murekkep)
            .multilineTextAlignment(.center)
            .fixedSize(horizontal: false, vertical: true)
            .environment(\.locale, ingilizceYerel)
            .accessibilityAddTraits(.isHeader)
            // Garamond'un satır kutusu taslağın 1,1 katlı satırından yüksektir.
            .padding(.top, -(punto * 0.1).rounded())
    }

    private var kucuk: some View {
        Text(verbatim: o.baslik)
            .font(KitapYazi.italik(18))
            .foregroundStyle(Tema.Renk.soluk)
            .lineLimit(1)
            .truncationMode(.tail)
            .environment(\.locale, ingilizceYerel)
            .accessibilityAddTraits(.isHeader)
    }
}

// MARK: - Sayfanın ayağı

/// Dinle, ortada anlayış yüzdesi ve sayfa numarası (iki yanında sayfa okları), sağda Kolaylaştır ya da "Asıl | Kolay".
private struct KitapAyak: View {
    let o: OkuBaglami
    let genislik: CGFloat
    @Environment(\.accessibilityReduceMotion) private var hareketiAzalt

    /// Dar sayfada iki yandaki düğmeler yalnız simgedir.
    private var dar: Bool { genislik < 530 }

    var body: some View {
        HStack(spacing: 0) {
            OkuDinleDugmesi(o: o, yalnizSimge: dar)
                .buttonStyle(KitapDugmesi(tur: o.dinleme == .okunuyor ? .dolu : .sade))
            Spacer(minLength: 4)
            orta
            Spacer(minLength: 4)
            kolay
        }
        .frame(width: genislik, height: 44)
        .animation(Tema.Hareket.uygun(hareketiAzalt), value: o.kolayModu)
        .animation(Tema.Hareket.uygun(hareketiAzalt), value: o.yuzde)
        .animation(Tema.Hareket.uygun(hareketiAzalt), value: o.dinleme)
    }

    private var orta: some View {
        HStack(spacing: 2) {
            // Önceki sayfa ilk sayfada yoktur; yeri durur, yazı ortada kalır.
            OkuOncekiDugmesi(o: o, etiket: nil)
                .buttonStyle(KitapSimgeBicimi(boyut: 32, simge: 13))
                .frame(width: 32, height: 44)
            VStack(spacing: 0) {
                Text(verbatim: konum)
                    .font(KitapYazi.duz(16))
                    .monospacedDigit()
                if let not = o.yuzdeNotu, o.yuzde != nil {
                    Text(not)
                        .font(KitapYazi.duz(12.5))
                }
            }
            .foregroundStyle(Tema.Renk.soluk)
            .lineLimit(1)
            .fixedSize()
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text(erisim))
            .help("Bu metnin sözcüklerinin ne kadarını bildiğin ve açık sayfa")
            OkuSonrakiDugmesi(o: o, etiket: nil, sonEtiket: nil)
                .buttonStyle(KitapSimgeBicimi(boyut: 32, simge: 13))
                .frame(width: 32, height: 44)
        }
    }

    /// "%85 anlıyorsun · 1 / 2"; tek sayfalı metinde yalnız sayfa numarası, yüzde bilinmiyorken yalnız konum.
    private var konum: String {
        let sayfa: String = o.toplam > 1 ? "\(o.sayfa + 1) / \(o.toplam)" : "\(o.sayfa + 1)"
        guard let y = o.yuzde else { return sayfa }
        return "%\(y) anlıyorsun · \(sayfa)"
    }

    private var erisim: String {
        let sayfa: String = "Sayfa \(o.sayfa + 1) / \(o.toplam)"
        guard let y = o.yuzde else { return sayfa }
        let not: String = o.yuzdeNotu.map { ", \($0)" } ?? ""
        return "Bunun yüzde \(y) kadarını anlıyorsun\(not). \(sayfa)"
    }

    @ViewBuilder
    private var kolay: some View {
        if o.kolayModu {
            SurumSecimi(kolay: true, asilYuzde: nil, kolayYuzde: nil, hazirlaniyor: o.kolayHazirlaniyor,
                        bicim: .arac, sec: o.kolayDegistir)
                .frame(height: 38)
                .background(Capsule().fill(Tema.Renk.murekkep.opacity(0.06)))
                .fixedSize(horizontal: true, vertical: false)
                .transition(.opacity)
        } else {
            Button { o.kolayDegistir(true) } label: {
                HStack(spacing: 8) {
                    Image(systemName: "line.3.horizontal.decrease")
                    if !dar { Text("Kolaylaştır").fixedSize() }
                }
            }
            .buttonStyle(KitapDugmesi())
            .help("Sayfayı bildiğin kelimelerle yeniden yaz · ⌘K")
            .accessibilityLabel(Text("Kolaylaştır"))
            .transition(.opacity)
        }
    }
}
#endif
