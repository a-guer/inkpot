#if os(macOS)
import InkpotCore
import SwiftUI

/// Açık kitap temasının Kitaplık'ı: solda "Yeni bir sayfa aç" (metin getirme), sağda kitabın İçindekiler sayfası (metinler,
/// ardından hazır kitaplıktan birkaç satır). Dar pencerede ikisi tek sayfada alt altadır ve birlikte kayar. Bölümün
/// sekmeleri kitabın üstünde, masadadır: öbür iki sekme de onları orada, aynı yerde bulur.
struct KitapKitaplik: View {
    let k: KitaplikBaglami
    @Environment(\.kitapDuzeni) private var duzen

    var body: some View {
        ZStack(alignment: .topLeading) {
            KitaplikSekmeleri(k: k)
                .kitapYeri(KitaplikRafOlculeri.kitapSekmeleri(genislik: duzen.ustSatir.width + 120), .leading)
            if let sag = duzen.sagSayfa {
                solSayfa
                    .kitapYeri(duzen.solSayfa)
                KitapIcindekilerSayfasi(k: k, duzen: duzen)
                    .kitapYeri(sag)
            } else {
                tekSayfa
                    .kitapYeri(duzen.solSayfa)
            }
            if k.birakmaHedefi {
                birakmaCercevesi
                    .transition(.opacity)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    private var solSayfa: some View {
        KitapKaydirma {
            VStack(alignment: .leading, spacing: 0) {
                acilisSeridi
                KitapKapakResmi(durum: k.durum, boyut: duzen.kitaplikResmi)
                KitapYeniSayfa(k: k, punto: (50 * min(max(duzen.olcek, 0.76), 1.15)).rounded(), tekSatir: false)
                    .padding(.top, 28)
            }
            .padding(.top, 44)
            .padding(.horizontal, duzen.kartIci.yan)
            .padding(.bottom, 24)
        }
    }

    private var tekSayfa: some View {
        KitapKaydirma {
            VStack(alignment: .leading, spacing: 0) {
                acilisSeridi
                KitapYeniSayfa(k: k, punto: 38, tekSatir: true)
                KitapIcindekilerBasligi(punto: 32)
                    .padding(.top, 34)
                    .padding(.bottom, 14)
                KitapIcindekilerListesi(k: k, duzen: duzen)
            }
            .padding(.top, 32)
            .padding(.horizontal, duzen.kartIci.yan)
            .padding(.bottom, 24)
        }
        .padding(.bottom, 8)
    }

    /// Geri yüklemenin açılış notu; yoksa yer kaplamaz.
    @ViewBuilder
    private var acilisSeridi: some View {
        if k.acilisNotu != nil {
            KitaplikAcilisSeridi(k: k)
                .padding(.bottom, 18)
        }
    }

    /// Pencerenin üstünde dosya sürüklenirken metnin düşeceği sayfa kesik çizgiyle çevrilir.
    private var birakmaCercevesi: some View {
        RoundedRectangle(cornerRadius: 8)
            .strokeBorder(Tema.Renk.sayilabilir.opacity(0.75), style: StrokeStyle(lineWidth: 2, dash: [8, 6]))
            .padding(14)
            .kitapYeri(duzen.solSayfa)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }
}

/// Sayfanın içinde kayan alan: içerik kâğıdın kenarında kesilmez, devamı olan yönde solar; bütünü görünürken solma yoktur.
private struct KitapKaydirma<Icerik: View>: View {
    let icerik: Icerik
    @State private var kenar = Kenarlar()

    private struct Kenarlar: Equatable {
        var ust = false
        var alt = false
    }

    init(@ViewBuilder icerik: () -> Icerik) { self.icerik = icerik() }

    var body: some View {
        ScrollView { icerik }
            .scrollIndicators(.never)
            .scrollBounceBehavior(.basedOnSize)
            .scrollEdgeEffectHidden(true, for: .all)
            .onScrollGeometryChange(for: Kenarlar.self) { g in
                Kenarlar(ust: g.visibleRect.minY > 2, alt: g.visibleRect.maxY < g.contentSize.height - 2)
            } action: { _, yeni in
                withAnimation(Tema.Hareket.solma) { kenar = yeni }
            }
            .mask {
                VStack(spacing: 0) {
                    LinearGradient(colors: [.black.opacity(0), .black], startPoint: .top, endPoint: .bottom)
                        .frame(height: kenar.ust ? 24 : 0)
                    Rectangle()
                    LinearGradient(colors: [.black, .black.opacity(0)], startPoint: .top, endPoint: .bottom)
                        .frame(height: kenar.alt ? 44 : 0)
                }
            }
    }
}

// MARK: - Yeni bir sayfa aç

/// Başlık, davet, web bağlantısı ve iki düğme. `tekSatir`: dar pencerede bağlantı ve düğmeler yan yana.
private struct KitapYeniSayfa: View {
    let k: KitaplikBaglami
    let punto: CGFloat
    let tekSatir: Bool

    private static let davet =
        "Metni yapıştır, dosyayı buraya bırak ya da bağlantısını ver. Haber, okul mektubu, ders kitabı sayfası, ne olursa."

    /// `KitaplikDurumSatiri` yazıyı temanın arayüz katıyla (1,1) büyütür: 20 pt için 18,2.
    private var davetBoyu: CGFloat { (tekSatir ? 18 : 20) / 1.1 }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            baslik
            KitaplikDurumSatiri(k: k, davet: Self.davet, boyut: davetBoyu, renk: Tema.Renk.ikincil)
                .lineSpacing(4)
                .padding(.top, 12)
            KitaplikNotSatiri(k: k)
                .padding(.top, 10)
            if tekSatir {
                HStack(alignment: .top, spacing: 14) {
                    KitapBaglantiAlani(k: k)
                    dugmeler
                        .padding(.top, 6)
                }
                .padding(.top, 12)
            } else {
                KitapBaglantiAlani(k: k)
                    .padding(.top, 26)
                dugmeler
                    .padding(.top, 20)
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityHint(KitaplikMetni.erisimIpucu)
    }

    private var baslik: some View {
        Text(k.birakmaHedefi ? "Bırak, Kitaplık'a ekleyeyim" : "Yeni bir sayfa aç")
            .font(KitapYazi.serif(punto))
            .tracking(-0.015 * punto)
            .foregroundStyle(k.birakmaHedefi ? Tema.Renk.sayilabilir : Tema.Renk.murekkep)
            .lineLimit(1)
            .minimumScaleFactor(0.6)
            .contentTransition(.opacity)
            .accessibilityAddTraits(.isHeader)
            .padding(.vertical, -(punto * 0.12).rounded())
    }

    private var dugmeler: some View {
        HStack(spacing: 10) {
            KitaplikYapistirDugmesi(k: k)
                .buttonStyle(KitapDugmesi(tur: .dolu, yatayPay: 20))
            KitaplikDosyaDugmesi(k: k)
                .buttonStyle(KitapDugmesi(tur: .cerceve, yatayPay: 20))
        }
        .fixedSize()
    }
}

/// Web bağlantısı: defter satırı gibi yalnız alt çizgisi olan alan; sağında "Getir". ↩ de getirir. İndirilirken "Getir"in
/// yerinde ilerleme döner; örnek kitaplıkta kapalı ve notludur.
private struct KitapBaglantiAlani: View {
    let k: KitaplikBaglami
    @FocusState private var odakta: Bool
    @Environment(\.accessibilityReduceMotion) private var hareketiAzalt

    private var kapali: Bool { k.baglantiKapali }
    private var bos: Bool { k.baglanti.wrappedValue.isEmpty }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            satir
                .opacity(kapali ? 0.5 : 1)
                .animation(Tema.Hareket.uygun(hareketiAzalt), value: odakta)
            if kapali {
                Text(ornekKitaplikNotu)
                    .font(KitapYazi.duz(14))
                    .foregroundStyle(Tema.Renk.soluk)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private var satir: some View {
        let cizgi: Color = odakta && !kapali ? Tema.Renk.sayilabilir : Tema.Renk.murekkep
        return HStack(spacing: 10) {
            CizgiSimge(.baglanti, 20)
                .foregroundStyle(Tema.Renk.murekkep)
            alan
            getir
        }
        .padding(.bottom, 2)
        .frame(height: 52)
        .overlay(alignment: .bottom) {
            Rectangle()
                .fill(cizgi)
                .frame(height: 2)
                .accessibilityHidden(true)
        }
    }

    private var alan: some View {
        TextField("Web bağlantısı", text: k.baglanti, prompt: Text(verbatim: ""))
            .textFieldStyle(.plain)
            .font(KitapYazi.duz(19))
            .foregroundStyle(Tema.Renk.murekkep)
            .textContentType(.URL)
            .autocorrectionDisabled()
            .lineLimit(1)
            .focused($odakta)
            .onSubmit(k.baglantiGonder)
            .disabled(kapali || k.indiriliyor)
            // Yer tutucu ayrı yazılır: sistemin yer tutucusu paketteki yazılarda metinden yukarıda duruyor.
            .background(alignment: .leading) {
                if bos {
                    Text(verbatim: "https://")
                        .font(KitapYazi.duz(19))
                        .foregroundStyle(Tema.Renk.soluk)
                        .accessibilityHidden(true)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityLabel(Text("Web bağlantısı"))
            .help(kapali ? ornekKitaplikNotu : "Bir web sayfasının adresini yapıştır ve ↩'ye bas")
    }

    @ViewBuilder
    private var getir: some View {
        if k.indiriliyor {
            ProgressView()
                .controlSize(.small)
                .frame(width: 60, height: 44)
                .accessibilityLabel(Text("Sayfa indiriliyor"))
        } else {
            // Alan boşken düğme imleci alana götürür.
            Button {
                if bos { odakta = true } else { k.baglantiGonder() }
            } label: {
                Text("Getir").font(KitapYazi.kalin(17))
            }
            .buttonStyle(KitapDugmesi(tur: .sade, renk: KitapRenk.bordo))
            .disabled(kapali)
            .help("Bu adresteki sayfayı Kitaplık'a ekle")
        }
    }
}

// MARK: - İçindekiler

private struct KitapIcindekilerSayfasi: View {
    let k: KitaplikBaglami
    let duzen: KitapDuzeni

    var body: some View {
        let liste = duzen.icindekiler(adet: k.ogeler.count)
        VStack(alignment: .leading, spacing: 0) {
            KitapIcindekilerBasligi(punto: 38)
                .frame(height: liste.listeUstu - 40, alignment: .top)
                .padding(.top, 40)
                .padding(.horizontal, duzen.kartIci.yan)
            // Kaydırma alanı sayfa genişliğindedir: satırın üstüne gelme zemini yanlardan kesilmez.
            KitapKaydirma {
                KitapIcindekilerListesi(k: k, duzen: duzen)
                    .padding(.horizontal, duzen.kartIci.yan)
                    .padding(.bottom, 8)
            }
        }
        .padding(.bottom, 14)
    }
}

private struct KitapIcindekilerBasligi: View {
    let punto: CGFloat

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 12) {
            Text(verbatim: KitapIcindekiler.baslik)
                .font(KitapYazi.serif(punto))
                .foregroundStyle(Tema.Renk.murekkep)
                .accessibilityAddTraits(.isHeader)
            Spacer(minLength: 0)
            Text(verbatim: KitapIcindekiler.yuzdeAciklamasi)
                .font(KitapYazi.duz(17))
                .foregroundStyle(Tema.Renk.soluk)
        }
        .lineLimit(1)
    }
}

/// Metinler alt alta, sonra hazır kitaplıktan birkaçı; metin yokken sakin bir not ve (hazır metin de yoksa) boş satır
/// çizgileri.
private struct KitapIcindekilerListesi: View {
    let k: KitaplikBaglami
    let duzen: KitapDuzeni

    var body: some View {
        let olcu = duzen.icindekiler(adet: k.ogeler.count)
        let hazirlar = k.onerilenler.prefix(KitapIcindekiler.hazirSatir(oneri: k.onerilenler.count))
        LazyVStack(alignment: .leading, spacing: 0) {
            if k.bos {
                bosListe
                    .transition(.opacity)
            }
            ForEach(k.ogeler) { oge in
                KitapSatiri(oge: oge, olcu: olcu)
                    .transition(.opacity)
            }
            if !hazirlar.isEmpty {
                KitapHazirBasligi(k: k)
                    .padding(.top, k.ogeler.isEmpty ? 0 : 30)
                    .padding(.bottom, 8)
                    .transition(.opacity)
                ForEach(hazirlar) { r in
                    KitapHazirSatiri(r: r, yuzde: k.hazirYuzde(r.id), aciliyor: k.acilan == r.id, olcu: olcu) {
                        k.hazirAc(r.id)
                    }
                    .transition(.opacity)
                }
            }
        }
    }

    /// Boş defter satırları iki sayfalı kitapta sayfanın dibine kadar iner; tek sayfada üç satır yeter.
    private var bosSatir: Int {
        guard !duzen.tekSayfa else { return 3 }
        let kalan: CGFloat = duzen.icindekiler(adet: 0).gorunenYukseklik - 130
        return min(max(Int(kalan / 104) + 1, 2), 8)
    }

    private var bosListe: some View {
        VStack(alignment: .leading, spacing: 0) {
            cizgi
            VStack(alignment: .leading, spacing: 6) {
                Text(verbatim: KitapIcindekiler.bosBaslik)
                    .font(KitapYazi.italik(28))
                    .foregroundStyle(Tema.Renk.murekkep)
                Text(verbatim: KitapIcindekiler.bosAciklama)
                    .font(KitapYazi.duz(18))
                    .foregroundStyle(Tema.Renk.soluk)
                    .lineSpacing(3)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(.vertical, 26)
            if k.onerilenler.isEmpty {
                ForEach(0..<bosSatir, id: \.self) { i in
                    cizgi
                        .opacity(0.85 - 0.6 * Double(i) / Double(max(bosSatir - 1, 1)))
                        .padding(.bottom, i == bosSatir - 1 ? 0 : 103)
                }
            }
        }
        .accessibilityElement(children: .contain)
    }

    private var cizgi: some View {
        Rectangle()
            .fill(KitapRenk.cizgi)
            .frame(height: 1)
            .accessibilityHidden(true)
    }
}

/// İçindekiler satırı: resim, başlık ve kaynak, sağda yüzde. Kolay sürümü olan metinde altında "Asıl / Kolay".
private struct KitapSatiri: View {
    let oge: KitaplikBaglami.Oge
    let olcu: KitapIcindekiler

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            KitaplikOgeDugmesi(oge) { satir }
                .buttonStyle(KitapSatirBicimi())
                // Seçim satırın içinde, başlığın altında ayrılan yerde durur (düğmenin içinde değil üstünde): satır öbürleri
                // kadar kalır.
                .overlay(alignment: .bottomLeading) {
                    if oge.kolayVar {
                        KitaplikSurumSecimi(oge: oge)
                            .frame(maxWidth: min(max(olcu.metin.width, 200), 280))
                            .frame(height: Self.secimBoyu)
                            .padding(.leading, olcu.metin.minX)
                            .padding(.bottom, dikeyPay)
                    }
                }
        }
        .overlay(alignment: .top) {
            Rectangle()
                .fill(KitapRenk.cizgi)
                .frame(height: 1)
                .accessibilityHidden(true)
        }
    }

    private static let secimBoyu: CGFloat = 38
    private var dikeyPay: CGFloat { oge.kolayVar ? 9 : 6 }

    private var satir: some View {
        HStack(spacing: 0) {
            KitapSatirResmi(oge: oge, boyut: olcu.resimBoyu)
            yazilar
                .padding(.leading, olcu.metin.minX - olcu.resim.maxX)
                .frame(maxWidth: .infinity, alignment: .leading)
            yuzde
                .frame(width: olcu.yuzde.width, alignment: .trailing)
                .padding(.leading, olcu.yuzde.minX - olcu.metin.maxX)
        }
        .padding(.vertical, dikeyPay)
        .frame(minHeight: olcu.satirYuksekligi)
        .contentShape(Rectangle())
    }

    private var yazilar: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(verbatim: oge.baslik)
                .font(KitapYazi.serif(25))
                .foregroundStyle(Tema.Renk.murekkep)
                .lineLimit(2)
                .multilineTextAlignment(.leading)
                .environment(\.locale, ingilizceYerel)
            Text(verbatim: oge.kaynakSatiri)
                .padding(.top, -2)
                .font(KitapYazi.duz(17))
                .foregroundStyle(Tema.Renk.soluk)
                .lineLimit(1)
            if let not = oge.yuzdeNotu, oge.yuzde != nil {
                Text(verbatim: "Yüzde " + not)
                    .font(KitapYazi.duz(14))
                    .foregroundStyle(Tema.Renk.soluk)
                    .lineLimit(1)
            }
        }
        .padding(.bottom, oge.kolayVar ? Self.secimBoyu + 5 : 0)
        .fixedSize(horizontal: false, vertical: true)
    }

    /// Hiçbir sayfası çözülmemiş metinde çizgi: yüzdesi henüz bilinmiyor.
    private var yuzde: some View {
        let metin: String = oge.yuzde.map { "%\($0)" } ?? "–"
        return Text(verbatim: metin)
            .font(KitapYazi.serif(32, 400))
            .monospacedDigit()
            .foregroundStyle(oge.yuzde == nil ? Tema.Renk.soluk : Tema.Renk.murekkep)
            .lineLimit(1)
            .minimumScaleFactor(0.7)
            .contentTransition(.numericText(value: Double(oge.yuzde ?? 0)))
    }
}

/// "Hazır kitaplıktan": ne için sıralandığı ve "Hepsini gör".
private struct KitapHazirBasligi: View {
    let k: KitaplikBaglami

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 12) {
            Text("Hazır kitaplıktan")
                .font(KitapYazi.italik(25))
                .foregroundStyle(Tema.Renk.murekkep)
                .fixedSize()
                .accessibilityAddTraits(.isHeader)
            Text(verbatim: k.biliniyor ? "sana uygun" : "kolaydan zora")
                .font(KitapYazi.duz(17))
                .foregroundStyle(Tema.Renk.soluk)
                .truncationMode(.tail)
            Spacer(minLength: 0)
            HepsiniGor(k: k, yazi: KitapYazi.kalin(16), renk: KitapRenk.bordo)
        }
        .lineLimit(1)
    }
}

/// Hazır metnin satırı: resmin yerinde metnin çifti yazılı küçük kapağı; yüzde bilinmiyorsa seviyesi.
private struct KitapHazirSatiri: View {
    let r: HazirSatir
    let yuzde: Int?
    let aciliyor: Bool
    let olcu: KitapIcindekiler
    let ac: () -> Void

    private var kaynak: String { "\(r.au.isEmpty ? r.src : r.au) · \(r.sozcukSayisi)" }

    var body: some View {
        Button(action: ac) {
            HStack(spacing: 0) {
                // Kapak raftaki boyunda çizilip küçülür: sözcükler raftaki yerinde kalır.
                HazirKapak(id: r.id, k: r.k, kose: 8)
                    .frame(width: 2 * olcu.resimBoyu, height: 132)
                    .scaleEffect(0.5)
                    .frame(width: olcu.resimBoyu, height: olcu.resimBoyu)
                VStack(alignment: .leading, spacing: 0) {
                    Text(verbatim: r.t)
                        .font(KitapYazi.serif(25))
                        .foregroundStyle(Tema.Renk.murekkep)
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)
                        .environment(\.locale, ingilizceYerel)
                    Text(verbatim: kaynak)
                        .padding(.top, -2)
                        .font(KitapYazi.duz(17))
                        .foregroundStyle(Tema.Renk.soluk)
                        .lineLimit(1)
                }
                .fixedSize(horizontal: false, vertical: true)
                .padding(.leading, olcu.metin.minX - olcu.resim.maxX)
                .frame(maxWidth: .infinity, alignment: .leading)
                sag
                    .frame(width: olcu.yuzde.width, alignment: .trailing)
                    .padding(.leading, olcu.yuzde.minX - olcu.metin.maxX)
            }
            .padding(.vertical, 6)
            .frame(minHeight: olcu.satirYuksekligi)
            .contentShape(Rectangle())
        }
        .buttonStyle(KitapSatirBicimi())
        .overlay(alignment: .top) {
            Rectangle()
                .fill(KitapRenk.cizgi)
                .frame(height: 1)
                .accessibilityHidden(true)
        }
        .accessibilityLabel(Text(verbatim: etiket))
        .accessibilityValue(Text(verbatim: aciliyor ? "açılıyor" : ""))
    }

    @ViewBuilder private var sag: some View {
        if aciliyor {
            ProgressView().controlSize(.small)
        } else {
            Text(verbatim: yuzde.map { "%\($0)" } ?? r.lvl)
                .font(KitapYazi.serif(32, 400))
                .monospacedDigit()
                .foregroundStyle(Tema.Renk.murekkep)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
    }

    private var etiket: String {
        let temel = "\(r.t), \(kaynak), \(r.lvl)"
        return yuzde.map { "\(temel), %\($0) anlıyorsun" } ?? temel
    }
}

/// Metnin ilk resmi; resimsiz metinde başlığın italik baş harfi.
private struct KitapSatirResmi: View {
    let oge: KitaplikBaglami.Oge
    let boyut: CGFloat

    var body: some View {
        KitaplikResimleri(oge, enFazla: 1) { yollar in
            ZStack {
                if let yol = yollar?.first {
                    KitapResmi(yol: yol, boyut: boyut)
                        .transition(.opacity)
                } else if yollar != nil {
                    Text(verbatim: String(oge.baslik.prefix(1)).uppercased())
                        .font(KitapYazi.italik(46))
                        .foregroundStyle(Tema.Renk.murekkep.opacity(0.45))
                        .frame(width: 66, height: 66)
                        .background(Rectangle().fill(Tema.Renk.murekkep.opacity(0.06)))
                        .transition(.opacity)
                }
            }
        }
        .frame(width: boyut, height: boyut)
        .accessibilityHidden(true)
    }
}

/// Satırın üstüne gelince ve basılınca hafif zemin; zemin satırın iki yanına taşar, yazıları kaydırmaz.
private struct KitapSatirBicimi: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        KitapSatirGovdesi(etiket: configuration.label, basili: configuration.isPressed)
    }
}

private struct KitapSatirGovdesi<Etiket: View>: View {
    let etiket: Etiket
    let basili: Bool
    @State private var uzerinde = false

    var body: some View {
        let ton: Double = basili ? 0.09 : (uzerinde ? 0.045 : 0)
        etiket
            .background {
                RoundedRectangle(cornerRadius: 6)
                    .fill(Tema.Renk.murekkep.opacity(ton))
                    .padding(.horizontal, -12)
            }
            .onHover { uzerinde = $0 }
            .animation(Tema.Hareket.dokunus, value: uzerinde)
            .animation(Tema.Hareket.dokunus, value: basili)
    }
}
#endif
