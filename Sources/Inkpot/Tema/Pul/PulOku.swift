#if os(macOS)
import InkpotCore
import SwiftUI

/// Pul temasının Oku'su. Sözleşme: `TemaKabugu.swift` (3. bölüm). Solda beyaz albüm sayfası, sağda pul duvarı; kelime kartı
/// büyük bir pul gibi duvarın ortasında durur. Dar pencerede yalnız sayfa (kartı konak kipsel açar). Ölçüler çekirdekte:
/// `PulOkuDuzeni`.
struct PulOku: TemaOkuDuzeni {
    let o: OkuBaglami
    /// Açık kartın ölçülen boyu.
    @State private var kartBoyu = CGSize.zero

    init(o: OkuBaglami) { self.o = o }

    /// Sayfanın başlık satırının altı (34 + 44 + 6).
    static var ustSinir: CGFloat { 84 }

    var body: some View {
        GeometryReader { g in
            let duzen = PulOkuDuzeni(pencere: g.size, ustPay: 0)
            ZStack(alignment: .topLeading) {
                PulSayfasi(o: o, olcu: PulSayfaOlcusu(duzen))
                    .frame(width: duzen.sayfa.width, height: duzen.sayfa.height)
                    .offset(x: duzen.sayfa.minX, y: duzen.sayfa.minY)
                if let duvar = duzen.duvar {
                    PulDuvarGorunumu(durum: o.durum, alan: duvar.size, acik: o.acikKart,
                                     kart: o.kartYanda ? kartYeri(duzen, duvar) : nil, ac: { o.kartAc($0) })
                        .frame(width: duvar.width, height: duvar.height)
                        .offset(x: duvar.minX, y: duvar.minY)
                    kart(duzen)
                }
            }
            .frame(width: g.size.width, height: g.size.height, alignment: .topLeading)
        }
    }

    /// Kartın durabileceği en büyük yer (duvarın ortası); kart kendi boyunu içeriğinden alır ve burada ortalanır.
    private func kart(_ duzen: PulOkuDuzeni) -> some View {
        let yer = duzen.kart(icerikYuksekligi: 100_000)
        return OkuKarti(o)
            .onGeometryChange(for: CGSize.self) { $0.size } action: { kartBoyu = $0 }
            .frame(width: yer.width, height: yer.height)
            .offset(x: yer.minX, y: yer.minY)
    }

    /// Kartın duvarın koordinatındaki yeri.
    private func kartYeri(_ duzen: PulOkuDuzeni, _ duvar: CGRect) -> CGRect {
        let yer = duzen.kart(icerikYuksekligi: 100_000)
        return CGRect(x: yer.midX - kartBoyu.width / 2 - duvar.minX, y: yer.midY - kartBoyu.height / 2 - duvar.minY,
                      width: kartBoyu.width, height: kartBoyu.height)
    }
}

/// Sayfanın iç ölçüleri (köken sayfanın sol üst köşesi).
struct PulSayfaOlcusu: Equatable {
    /// İki yandaki, üstteki ve alttaki pay.
    let yan: CGFloat
    let ust: CGFloat
    let alt: CGFloat
    /// İçeriğin genişliği.
    let en: CGFloat

    init(_ d: PulOkuDuzeni) {
        yan = max(d.sayfaIci.minX - d.sayfa.minX, 0)
        ust = max(d.sayfaIci.minY - d.sayfa.minY, 0)
        alt = max(d.sayfa.maxY - d.sayfaIci.maxY, 0)
        en = d.sayfaIci.width
    }

    /// Dar sayfada düğmeler simgeye, "Sayfa 1 / 3" "1 / 3"e kısalır.
    var dar: Bool { en < 540 }
}

// MARK: - Sayfa

/// Beyaz sayfa: üstte başlık ve düğmeler, ortada kayan metin, altta anlayış ve sayfa çevirme.
private struct PulSayfasi: View {
    let o: OkuBaglami
    let olcu: PulSayfaOlcusu
    /// Metin yukarı kaydı: başlığın altında solma ancak o zaman görünür, baştayken ilk satırın resmini soldurmasın.
    @State private var kaydi = false

    init(o: OkuBaglami, olcu: PulSayfaOlcusu) {
        self.o = o
        self.olcu = olcu
    }

    var body: some View {
        VStack(spacing: 0) {
            PulSayfaBasi(o: o, dar: olcu.dar)
                .padding(.horizontal, olcu.yan)
                .kartBulaniklastir()
            OkuKaydirma(o, solma: 0) {
                VStack(spacing: 0) {
                    OkuMetni(o, bicim: bicim)
                    MetninSonu(o, ust: 34, bicim: .pul)
                }
                .padding(.top, 28)
                .padding(.bottom, 12)
                .padding(.horizontal, olcu.yan)
                .overlay(alignment: .bottom) { OkuDevami() }
            }
            .onScrollGeometryChange(for: Bool.self) { g in
                g.contentOffset.y + g.contentInsets.top > 2
            } action: { _, yeni in
                kaydi = yeni
            }
            .overlay(alignment: .top) { ustSolma }
            // Kısa metnin altındaki boşluk da kâğıttır (sözcükler kendi tıklamalarını önce alır).
            .okuBosTiklama(o)
            PulSayfaAyagi(o: o, dar: olcu.dar)
                .padding(.top, 10)
                .padding(.horizontal, olcu.yan)
                .kartBulaniklastir()
        }
        .padding(.top, olcu.ust)
        .padding(.bottom, olcu.alt)
        .background {
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(Tema.Renk.sayfa)
                .okuBosTiklama(o)
        }
        .overlay {
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder(PulRenk.kenar, lineWidth: 1)
                .allowsHitTesting(false)
        }
        .overlay(alignment: .top) { isaretler }
        .accessibilityElement(children: .contain)
        .accessibilityLabel(Text("Sayfa \(o.sayfa + 1) / \(o.toplam)"))
    }

    /// Metnin biçimi: 23 pt'de 80 pt satır; sözcüğün üstünde 2 pt renkli çerçeveli pul resmi. Taslakta resim harften
    /// ayrı durur ve tanınan kelimede 44'ten 36'ya, 28'e iner (ortak ölçüden az küçülür). Altta yarım satır görünmez.
    private var bicim: OkuMetniBicimi {
        let halka = o.seciliParca.map { SozcukGorunumu.halka($0) } ?? .notr
        return OkuMetniBicimi(satirKati: 80.0 / 23.0, paragrafKati: 4.0 / 23.0, enGenis: olcu.en, renk: PulRenk.yazi,
                              resim: .kare(kenar: 2, kose: 0), resimKagidi: PulRenk.resimKagidi,
                              resimBoslugu: 5, resimKuculmesi: 0.6,
                              secili: OkuMetniBicimi.Secili(zemin: PulRenk.secili(halka), kose: 7, pay: 4),
                              satirSonu: 14)
    }

    /// Kayan metin başlığın altında sert kesilmesin; baştayken görünmez. Başlığa değen ilk 9 pt düz kâğıttır: yarım harf
    /// başlığa yapışmaz.
    private var ustSolma: some View {
        LinearGradient(stops: [.init(color: Tema.Renk.sayfa, location: 0), .init(color: Tema.Renk.sayfa, location: 0.3),
                               .init(color: Tema.Renk.sayfa.opacity(0), location: 1)], startPoint: .top, endPoint: .bottom)
            .frame(height: 30)
            .opacity(kaydi ? 1 : 0)
            .animation(Tema.Hareket.solma, value: kaydi)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }

    /// Sayfanın üst payında: solda "Kolay metin" çipi, sağda durum şeridi. Metni itmezler.
    private var isaretler: some View {
        HStack(alignment: .center, spacing: 8) {
            OkuKolayCipi(o: o)
            Spacer(minLength: 0)
            OkuSeridi(o: o)
        }
        .frame(height: 28)
        .padding(.horizontal, olcu.yan)
        .padding(.top, 2)
    }
}

extension MetninSonuBicimi {
    /// Araya kâğıdın kenarındaki dikiş girer, kutu krem kâğıttır.
    static var pul: MetninSonuBicimi {
        var b = MetninSonuBicimi()
        b.ayrac = .dikis(PulRenk.kagitDikisi)
        b.aralik = 22
        b.altPay = 14
        b.kose = 12
        b.kutu = PulRenk.krem
        return b
    }
}

// MARK: - Başlık

private struct PulSayfaBasi: View {
    let o: OkuBaglami
    let dar: Bool
    @Environment(\.accessibilityReduceMotion) private var hareketiAzalt

    var body: some View {
        HStack(alignment: .top, spacing: 16) {
            VStack(alignment: .leading, spacing: 2) {
                baslik
                    .frame(minHeight: 44, alignment: .leading)
                OkuBolumDugmesi(o: o)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            HStack(spacing: 10) {
                OkuDinleDugmesi(o: o, yalnizSimge: dar)
                    .buttonStyle(PulDugmeBicimi.krem(vurgulu: o.dinleme == .okunuyor, daire: dar,
                                                     cizim: o.dinleme == .durgun ? .ses : nil))
                PulKolayDenetimi(o: o, dar: dar)
            }
            .fixedSize()
        }
        .animation(Tema.Hareket.uygun(hareketiAzalt), value: o.bolumKonumu)
        .animation(Tema.Hareket.uygun(hareketiAzalt), value: o.dinleme)
    }

    /// Tek satıra sığan başlık taslaktaki boyda; uzun başlık iki satırda küçülür.
    private var baslik: some View {
        ViewThatFits(in: .horizontal) {
            satir(32).lineLimit(1).fixedSize()
            satir(26).lineLimit(1).fixedSize()
            satir(20)
                .lineLimit(2)
                .truncationMode(.tail)
                .fixedSize(horizontal: false, vertical: true)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: o.baslik))
        .accessibilityAddTraits(.isHeader)
    }

    private func satir(_ boyut: CGFloat) -> some View {
        Text(verbatim: o.baslik)
            .font(PulYazi.baslik(boyut))
            .tracking(-0.03 * boyut)
            .foregroundStyle(Tema.Renk.murekkep)
            .environment(\.locale, ingilizceYerel)
    }
}

/// Kolaylaştır (⌘K); açıkken aynı yerde "Asıl | Kolay" seçimi.
private struct PulKolayDenetimi: View {
    let o: OkuBaglami
    let dar: Bool
    @Environment(\.accessibilityReduceMotion) private var hareketiAzalt

    var body: some View {
        ZStack {
            if o.kolayModu {
                SurumSecimi(kolay: true, asilYuzde: nil, kolayYuzde: nil, hazirlaniyor: o.kolayHazirlaniyor,
                            bicim: .arac, sec: o.kolayDegistir)
                    .frame(height: 44)
                    .background(PulRenk.krem, in: Capsule())
                    .transition(.opacity)
            } else {
                dugme.transition(.opacity)
            }
        }
        .animation(Tema.Hareket.uygun(hareketiAzalt), value: o.kolayModu)
    }

    private var dugme: some View {
        Button { o.kolayDegistir(true) } label: {
            HStack(spacing: 9) {
                CizgiSimge(.kolay)
                if !dar { Text("Kolaylaştır") }
            }
        }
        .buttonStyle(PulDugmeBicimi.krem(daire: dar))
        .help("Sayfayı bildiğin kelimelerle yeniden yaz · ⌘K")
        .accessibilityLabel(Text("Kolaylaştır"))
    }
}

// MARK: - Ayak

private struct PulSayfaAyagi: View {
    let o: OkuBaglami
    let dar: Bool
    @Environment(\.accessibilityReduceMotion) private var hareketiAzalt

    var body: some View {
        HStack(spacing: dar ? 8 : 14) {
            OkuAnlayis(o: o, boyut: dar ? 14 : 15, renk: Tema.Renk.murekkep, vurgu: Tema.Renk.murekkep,
                       hizalama: .leading)
            Spacer(minLength: 0)
            OkuCiftDugmesi(o: o, simge: 17)
                .buttonStyle(PulDugmeBicimi(zemin: .clear, yazi: Tema.Renk.soluk, yukseklik: 36, daire: true))
            OkuBoyutDugmesi(o: o, simge: 14)
                .buttonStyle(PulDugmeBicimi(zemin: .clear, yazi: Tema.Renk.soluk, yukseklik: 36, daire: true))
            OkuOncekiDugmesi(o: o, etiket: nil)
                .buttonStyle(PulDugmeBicimi(zemin: PulRenk.krem, yazi: Tema.Renk.murekkep, daire: true,
                                            cizim: .sol))
            sayfaNo
            OkuSonrakiDugmesi(o: o, etiket: nil, sonEtiket: false)
                .buttonStyle(PulDugmeBicimi(zemin: Tema.Renk.dugme, yazi: Tema.Renk.dugmeYazi, daire: true,
                                            cizim: o.sonSayfa ? o.donus.simge : .sag))
        }
        .frame(height: 44)
        .animation(Tema.Hareket.uygun(hareketiAzalt), value: o.yuzde)
        .animation(Tema.Hareket.uygun(hareketiAzalt), value: o.yuzdeNotu)
    }

    private var sayfaNo: some View {
        Text(verbatim: dar ? "\(o.sayfa + 1) / \(o.toplam)" : "Sayfa \(o.sayfa + 1) / \(o.toplam)")
            .font(PulYazi.baslik(dar ? 14 : 15, 420))
            .foregroundStyle(Tema.Renk.murekkep)
            .contentTransition(.numericText())
            .lineLimit(1)
            .fixedSize()
            .accessibilityLabel(Text("Sayfa \(o.sayfa + 1) / \(o.toplam)"))
    }
}
#endif
