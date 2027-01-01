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

/// Sayfanın görünen altı. Kaydırdıkça değişir; yalnız maskeyi, kenar resimlerinin görünürlüğünü ve "devamı var"
/// işaretini yeniler (metin ve resimlerin yerleri yeniden hesaplanmaz).
@MainActor
@Observable
final class KitapGorus {
    /// Görünen alanın altı, metnin koordinatlarında (pt).
    var alt: CGFloat = .infinity
    /// Metindeki sözcüklerin y ortaları ve satır yüksekliği.
    var satirlar: [CGFloat] = []
    var satirYuksekligi: CGFloat = 44
    /// Metnin altında alıştırma ve "Okudum" var.
    var sonuVar = false

    /// Görünen son bütün satırın altı; bütün satırlar görünüyorsa nil.
    var sonSatir: CGFloat? { kitapGorunenAlt(satirlar: satirlar, satirYuksekligi: satirYuksekligi, gorunen: alt) }
}

private struct KitapMetinSayfasi: View {
    let o: OkuBaglami
    let duzen: KitapDuzeni
    @State private var gorus = KitapGorus()

    /// Metnin göründüğü yer: sayfanın üstünden ayak satırına kadar.
    private var kaydirmaBoyu: CGFloat { max(duzen.solSayfa.height - duzen.metinIci.alt, 120) }

    var body: some View {
        VStack(spacing: 0) {
            // Altta kesik satır ve yarım resim zaten gizlidir (`KitapGorus`); geniş bir solma gerekmez.
            // Metnin sonundaki öğeler satır satır gizlenmez: onlar solarak kesilir.
            OkuKaydirma(o, solma: gorus.sonuVar ? 34 : 8) {
                KitapSayfaIcerigi(o: o, duzen: duzen, gorus: gorus, kaydirmaBoyu: kaydirmaBoyu)
                    .frame(minHeight: kaydirmaBoyu, alignment: .top)
            }
            .frame(height: kaydirmaBoyu)
            .mask { ustSolma }
            .overlay(alignment: .bottom) {
                KitapDevami(gorus: gorus)
                    .offset(y: 9)
            }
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

/// Aşağıda devamı var: ayak satırının üstünde küçük bir ok.
private struct KitapDevami: View {
    let gorus: KitapGorus

    var body: some View {
        let devam: Bool = gorus.sonSatir != nil
        Image(systemName: "chevron.down")
            .font(.system(size: 13, weight: .semibold))
            .foregroundStyle(Tema.Renk.soluk)
            .opacity(devam ? 0.8 : 0)
            .animation(Tema.Hareket.solma, value: devam)
            .kartBulaniklastir(3, saydamlik: 0.5)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }
}

/// Metnin maskesi: görünen son bütün satırda biter.
private struct KitapSatirMaskesi: View {
    let gorus: KitapGorus

    var body: some View {
        let alt: CGFloat? = gorus.sonSatir
        GeometryReader { g in
            Rectangle()
                .frame(height: max(alt ?? g.size.height, 0))
                .animation(Tema.Hareket.dokunus, value: alt)
        }
    }
}

/// Kaydırılan içerik: başlık, bölüm satırı, metin ve kenar resimleri. Resimler içeriğin parçasıdır: satırıyla birlikte
/// kayar, yalnız satırı yer değiştirirse yer değiştirir.
private struct KitapSayfaIcerigi: View {
    let o: OkuBaglami
    let duzen: KitapDuzeni
    let gorus: KitapGorus
    let kaydirmaBoyu: CGFloat
    /// Başlık bloğunun boyu.
    @State private var basBoyu: CGFloat = 0

    /// Kaydırılmamış sayfanın altı, metnin koordinatlarında; resimler ayak satırına değmesin diye biraz yukarıda.
    private var ilkEkran: CGFloat { kaydirmaBoyu - duzen.metinIci.ust - basBoyu - 4 }

    private var bicim: OkuMetniBicimi {
        let yazi: CGFloat = duzen.okumaYazisi
        let halka: HalkaRengi = o.seciliParca.map { SozcukGorunumu.halka($0) } ?? .notr
        // Kutu sözcüğün eş ve zıt izini (iki yana 2 pt taşar) örter.
        let secili = OkuMetniBicimi.Secili(zemin: KitapRenk.sozcukZemini(halka), kose: 0, pay: 3, altCizgi: true)
        return OkuMetniBicimi(katsayi: yazi / OkumaOlculeri.varsayilan, satirKati: 44.0 / 25.0,
                              paragrafKati: 26.0 / 25.0, enGenis: duzen.metinSutunu, resim: .yok, altCizgi: 2.5,
                              secili: secili, butunKonumlar: true)
    }

    var body: some View {
        VStack(spacing: 0) {
            KitapSayfaBasi(o: o, duzen: duzen)
                .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { basBoyu = $0 }
            metin
            MetninSonu(o, ust: 14, bicim: .kitap)
                .padding(.horizontal, duzen.baslikYani)
                .onGeometryChange(for: Bool.self) { $0.size.height > 1 } action: { gorus.sonuVar = $0 }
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
            OkuCiftDugmesi(o: o, simge: 17)
                .buttonStyle(KitapSimgeBicimi(boyut: 32))
            if o.model.serit == nil { OkuKolayCipi(o: o) }
        }
        .padding(.top, max(seritUstu - 2, 2))
        .padding(.leading, 14)
    }

    private var metin: some View {
        let ogeler: [KitapKenarOgesi] = kitapKenarOgeleri(parcalar: Array(o.govde),
                                                          secili: o.kartYanda ? o.acikKart : nil)
        let bicim: OkuMetniBicimi = self.bicim
        let satir: CGFloat = bicim.olcu(o.yaziBoyutu).satirYuksekligi
        let gorus: KitapGorus = self.gorus
        return OkuMetni(o, bicim: bicim)
            .frame(width: duzen.metinSutunu, alignment: .topLeading)
            // Son satırın yanındaki resme yer.
            .padding(.bottom, 20)
            // Bütün sayfanın genişliği ve metne ayrılan yer: kenar resimleri bu çerçevenin içindedir.
            .frame(maxWidth: .infinity, maxHeight: gorus.sonuVar ? nil : .infinity, alignment: .top)
            .mask { KitapSatirMaskesi(gorus: gorus) }
            .onGeometryChange(for: CGFloat.self) { g in
                (g.bounds(of: .scrollView)?.maxY ?? 100_000).rounded()
            } action: { gorus.alt = $0 }
            .okuSozcukKonumlari { yerler, boyut in
                KitapKenarResimleri(o: o, ogeler: ogeler, sozcukler: yerler, boyut: boyut, duzen: duzen, gorus: gorus,
                                    ilkEkran: ilkEkran, satirYuksekligi: satir)
                    .onChange(of: Self.satirlar(yerler), initial: true) { _, yeni in gorus.satirlar = yeni }
                    .onChange(of: satir, initial: true) { _, yeni in gorus.satirYuksekligi = yeni }
            }
    }

    /// Satırların y ortaları: bir sözcük kutusundan az farklı olanlar tek satırdır.
    private static func satirlar(_ yerler: [Int: CGRect]) -> [CGFloat] {
        var sonuc: [CGFloat] = []
        let ortalar: [CGFloat] = yerler.values.map { $0.midY.rounded() }
        for y in ortalar.sorted() {
            if let son = sonuc.last, y - son <= 8 { continue }
            sonuc.append(y)
        }
        return sonuc
    }
}

extension MetninSonuBicimi {
    /// Bölüm sonu gibi: ortada kısa çizgi, altındakiler İçindekiler satırları gibi ince çizgiyle ayrılır; kutu yoktur.
    static var kitap: MetninSonuBicimi {
        var b = MetninSonuBicimi()
        b.ayrac = .kisa(KitapRenk.cizgi)
        b.altPay = 34
        b.satirCizgisi = KitapRenk.cizgi
        b.yaziKati = 1.05
        b.siradakiPunto = 25
        b.alistirma.baslik = 26
        b.alistirma.aciklama = Tema.Yazi.arayuz(15)
        return b
    }
}

// MARK: - Başlık

/// İlk sayfada metnin ortalı başlığı; sonraki sayfalarda kitaplardaki gibi küçük italik sayfa başlığı. E-kitapta altında
/// açık bölüm (bölüm listesini açar).
private struct KitapSayfaBasi: View {
    let o: OkuBaglami
    let duzen: KitapDuzeni

    private var bolumlu: Bool { o.bolumKonumu != nil || o.eskiNotuVar }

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
            if donusAdi {
                yerVeOran
                OkuSonrakiDugmesi(o: o)
                    .buttonStyle(KitapDugmesi(yazi: 16, yatayPay: 10))
            } else {
                // Önceki sayfa ilk sayfada yoktur; yeri durur, yazı ortada kalır.
                OkuOncekiDugmesi(o: o, etiket: nil)
                    .buttonStyle(KitapSimgeBicimi(boyut: 32, simge: 13))
                    .frame(width: 32, height: 44)
                if o.seviyeBilinmiyor { seviyesiz } else { yerVeOran }
                OkuSonrakiDugmesi(o: o, etiket: nil, sonEtiket: false)
                    .buttonStyle(KitapSimgeBicimi(boyut: 32, simge: 13))
                    .frame(width: 32, height: 44)
            }
        }
    }

    /// Tek sayfalı metinde çevrilecek sayfa yoktur: kalan yere dönüşün adı yazılır ("Yola dön").
    private var donusAdi: Bool { o.toplam == 1 && o.sonSayfa && !dar && !o.seviyeBilinmiyor }

    private var yerVeOran: some View {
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
    }

    /// Seviye bilinmiyor: sayfa numarasının altında oranın nasıl görüneceği.
    private var seviyesiz: some View {
        VStack(spacing: 0) {
            if o.toplam > 1 {
                Text(verbatim: konum)
                    .font(KitapYazi.duz(16))
                    .monospacedDigit()
                    .accessibilityLabel(Text(erisim))
            }
            if o.durum.taramaYenilenebilirMi {
                Button { o.durum.taramayiYenidenAc() } label: {
                    Text(verbatim: "Anlama oranın için taramayı aç")
                        .font(KitapYazi.duz(o.toplam > 1 ? 13.5 : 15))
                        .underline()
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .pointerStyle(.link)
                .help("Seviyeni öğrenince burada anlama oranın görünür")
            } else {
                Text(verbatim: "Seviyeni öğrenince oranın burada görünür")
                    .font(KitapYazi.duz(o.toplam > 1 ? 13.5 : 15))
            }
        }
        .foregroundStyle(Tema.Renk.soluk)
        .lineLimit(1)
        .minimumScaleFactor(0.85)
    }

    /// "%85 anlıyorsun · 1 / 2"; tek sayfalı metinde yalnız yüzde, yüzde bilinmiyorken yalnız konum.
    private var konum: String {
        let sayfa: String = o.toplam > 1 ? "\(o.sayfa + 1) / \(o.toplam)" : "\(o.sayfa + 1)"
        guard let y = o.yuzde else { return sayfa }
        if o.toplam == 1 { return "%\(y) anlıyorsun" }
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
                    CizgiSimge(.kolay)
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
