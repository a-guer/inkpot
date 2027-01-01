#if os(macOS)
import InkpotCore
import SwiftUI

/// Afiş temasının Oku'su: solda kelimenin dev afişi, sağda düz metin sütunu. Kart açılınca afiş yerinde kalır, anlam ve
/// parçalar belirir. Dar pencerede yalnız metin vardır; kart kipseldir. Sözleşme: `TemaKabugu.swift` (3. bölüm).
struct AfisOku: TemaOkuDuzeni {
    let o: OkuBaglami

    init(o: OkuBaglami) { self.o = o }

    /// Üst düğmelerin altı.
    static var ustSinir: CGFloat { 74 }

    var body: some View {
        GeometryReader { g in
            let y = Self.yerlesim(g.size, genis: o.genis)
            HStack(spacing: 0) {
                if o.genis {
                    AfisOkuAfisi(o: o, boyut: y.afis.size)
                        .frame(width: y.afis.width, height: y.afis.height)
                }
                AfisMetinSutunu(o: o, y: y)
                    .frame(width: y.metin.width, height: y.metin.height)
            }
        }
    }

    /// Yerleşim pencere koordinatındadır; Oku alanı rayın sağında başlar. Kartın yeri konağın kararıdır (`genis`).
    private static func yerlesim(_ alan: CGSize, genis: Bool) -> AfisPencereYerlesimi {
        let en = alan.width + AfisOlcu.ray
        return afisPencereYerlesimi(boyut: CGSize(width: genis ? max(en, 1080) : min(en, 1079), height: alan.height))
    }
}

enum AfisOlcu {
    /// Soldaki gezinme rayının eni (`AfisPencereYerlesimi.ray`).
    static let ray: CGFloat = 92
}

// MARK: - Afiş yarısı

/// Altta öne çıkan kelimenin afişi hep durur; kart onun üstünde belirir. İkisi aynı çerçeveleri kullandığından kelime ve
/// resim kıpırdamaz, yalnız anlam ve parçalar gelir.
private struct AfisOkuAfisi: View {
    let o: OkuBaglami
    let boyut: CGSize

    var body: some View {
        let ozet = o.oneCikan()
        ZStack {
            AfisKapaliPoster(o: o, ozet: ozet, boyut: boyut)
                .allowsHitTesting(!o.kartYanda)
                // Kartın altındaki düğmeler klavyeyle de gezilmez.
                .disabled(o.kartYanda)
                .accessibilityHidden(o.kartYanda)
            if o.kartYanda, let anahtar = o.acikKart {
                YandakiKart(anahtar: anahtar, kapat: o.kartKapat) { k in
                    AfisKart(k: k, on: ozet)
                }
                .id(anahtar)
                .transition(.opacity)
                .zIndex(1)
            }
        }
        .animation(Tema.Hareket.solma, value: o.acikKart)
    }
}

// MARK: - Metin sütunu

private struct AfisMetinSutunu: View {
    let o: OkuBaglami
    let y: AfisPencereYerlesimi

    /// Sütun koordinatında.
    private func yerel(_ r: CGRect) -> CGRect { r.offsetBy(dx: -y.metin.minX, dy: -y.metin.minY) }

    var body: some View {
        let ust: CGFloat = 72
        let alt = yerel(y.altCubuk)
        let boy = max(alt.minY - 16 - ust, 0)
        // Şerit metnin ve "devamı var" okunun üstüne binmez: görünürken sayfa ondan önce biter.
        let seritPayi: CGFloat = o.model.serit == nil ? 0 : 34
        ZStack(alignment: .topLeading) {
            Tema.Renk.sayfa
                .okuBosTiklama(o)
                .accessibilityHidden(true)
            OkuKaydirma(o, solma: 0) {
                AfisSayfa(o: o, en: y.sutun.width)
                    .overlay(alignment: .bottom) { OkuDevami() }
            }
            .okuUstSolmasi()
            .frame(width: y.metin.width, height: max(boy - seritPayi, 0))
            .offset(y: ust)
            OkuSeridi(o: o)
                .frame(width: y.metin.width, height: 28)
                .offset(y: ust + boy - 28)
            AfisUstDugmeler(o: o)
                .afisYeri(yerel(y.ustDugmeler), .trailing)
            AfisAltCubuk(o: o)
                .afisYeri(alt)
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel(Text("Sayfa \(o.sayfa + 1) / \(o.toplam)"))
    }
}

/// Başlık ve metin; birlikte kayar.
private struct AfisSayfa: View {
    let o: OkuBaglami
    let en: CGFloat

    /// Taslaktaki 40 punto; uzun başlık birkaç satıra yayılmasın diye küçülür. Sonraki sayfalarda küçük başlık.
    private var baslikPuntosu: CGFloat {
        guard o.ilkSayfa else { return 24 }
        let satir = AfisYazi.devEni(o.baslik) * 40 / max(en, 1)
        return satir <= 2 ? 40 : (satir <= 4 ? 32 : 26)
    }

    private var bicim: OkuMetniBicimi {
        let halka: HalkaRengi = o.seciliParca.map { SozcukGorunumu.halka($0) } ?? .sayilabilir
        let renk = AfisRenkleri.renkler(halka)
        var b = OkuMetniBicimi(
            katsayi: 24 / 23, satirKati: 78 / 24, paragrafKati: 4 / 24, enGenis: en, resim: .daire(halka: 3),
            resimKagidi: AfisRengi.beyaz, resimUst: 2, resimGolgesi: false)
        // Kutu, yazı kutusunun 5 pt üstünden başlar ve 5 pt altında biter.
        let olcu = b.olcu(o.yaziBoyutu)
        b.secili = OkuMetniBicimi.Secili(zemin: Tema.Renk.cift(renk.zemin), yazi: Tema.Renk.cift(renk.yazi), kose: 0,
                                         pay: 5, bosluk: 6, ust: olcu.vurguUst + 5, alt: olcu.vurguAlt + 5, resimUst: 6)
        // Altta yarım satır ya da satırsız kalmış resim görünmez.
        b.satirSonu = 14
        return b
    }

    /// Başlığın altındaki boşluk: ilk satırın en büyük resmi başlığın kuyruklu harflerine değmeyecek kadar (taslakta 10,
    /// ilk satırda yalnız küçük resim var). Sabittir: resimler sonradan gelince metin kaymaz.
    private func baslikAltPayi(_ bicim: OkuMetniBicimi) -> CGFloat {
        let olcu = bicim.olcu(o.yaziBoyutu)
        let resim = olcu.resim() + 2 * olcu.cerceve + bicim.resimUst - olcu.resimAltKenari
        return max(10, (resim - olcu.ustPay + 2).rounded(.up))
    }

    var body: some View {
        let bicim = self.bicim
        VStack(alignment: .leading, spacing: 0) {
            Text(verbatim: o.baslik)
                .font(AfisYazi.dev(baslikPuntosu))
                .tracking(AfisYazi.devAralik * baslikPuntosu)
                .foregroundStyle(Tema.Renk.murekkep)
                .lineLimit(o.ilkSayfa ? 5 : 1)
                .fixedSize(horizontal: false, vertical: true)
                .environment(\.locale, ingilizceYerel)
                .accessibilityAddTraits(.isHeader)
                .padding(.top, 13)
            if o.bolumKonumu != nil || o.eskiNotuVar || o.kolayGosteriliyor {
                HStack(spacing: 12) {
                    OkuBolumDugmesi(o: o)
                    OkuKolayCipi(o: o)
                }
                .padding(.top, 10)
            }
            OkuMetni(o, bicim: bicim)
                .padding(.top, baslikAltPayi(bicim))
            MetninSonu(o, ust: 26, bicim: .afis)
        }
        .frame(width: en, alignment: .leading)
        .padding(.bottom, 28)
    }
}

extension MetninSonuBicimi {
    /// Kalın mürekkep çizgisi, köşesiz bloklar, kalın kenarlı sıradaki metin.
    static var afis: MetninSonuBicimi {
        var b = MetninSonuBicimi()
        b.satirSonu = 14
        b.ayrac = .cizgi(Tema.Renk.murekkep, 2)
        b.ustPay = 26
        b.altPay = 14
        b.kose = 0
        b.kutu = AfisRengi.gri
        b.siradakiKenari = Tema.Renk.murekkep
        b.siradakiKalinligi = 3
        b.siradakiPunto = 21
        b.baslikAraligi = -0.035
        b.alistirma.baslik = 24
        b.alistirma.baslikAraligi = -0.035
        return b
    }
}

// MARK: - Denetimler

/// Solda yazı boyutu ile eş ve zıt izleri; sağda, taslaktaki yerlerinde Dinle ve Kolaylaştır.
private struct AfisUstDugmeler: View {
    let o: OkuBaglami
    @Environment(\.accessibilityReduceMotion) private var hareketiAzalt

    private var sade: AfisDugme {
        AfisDugme(zemin: .clear, yazi: Tema.Renk.murekkep, simge: 18, aralik: 6)
    }

    var body: some View {
        HStack(spacing: 0) {
            OkuBoyutDugmesi(o: o, simge: 17)
                .buttonStyle(AfisDugme(zemin: .clear, yazi: Tema.Renk.murekkep, en: 44))
                // Simge sütunun sol kenarına hizalı.
                .padding(.leading, -12)
            OkuCiftDugmesi(o: o, simge: 21, koseli: true)
                .buttonStyle(AfisDugme(zemin: .clear, yazi: Tema.Renk.murekkep, en: 44))
            Spacer(minLength: 0)
            OkuDinleDugmesi(o: o)
                .buttonStyle(sade)
            if o.kolayModu {
                AfisSurumSecimi(kolay: true, hazirlaniyor: o.kolayHazirlaniyor, dolu: Tema.Renk.murekkep,
                                doluYazi: Tema.Renk.sayfa, iz: AfisRengi.gri, sec: o.kolayDegistir)
                    .padding(.trailing, 18)
                    .transition(.opacity)
            } else {
                Button { o.kolayDegistir(true) } label: {
                    Label("Kolaylaştır", cizgi: .kolay).fixedSize()
                }
                .buttonStyle(sade)
                .help("Sayfayı bildiğin kelimelerle yeniden yaz · ⌘K")
                .transition(.opacity)
            }
        }
        .kartBulaniklastir(3, saydamlik: 0.5)
        .animation(Tema.Hareket.uygun(hareketiAzalt), value: o.kolayModu)
        .animation(Tema.Hareket.uygun(hareketiAzalt), value: o.dinleme)
    }
}

/// Altta anlayış yüzdesi, kalın çubuk ve sayfa çevirme.
private struct AfisAltCubuk: View {
    let o: OkuBaglami

    var body: some View {
        HStack(spacing: 18) {
            AfisAnlayis(o: o)
            HStack(spacing: 8) {
                OkuOncekiDugmesi(o: o, etiket: nil)
                    .buttonStyle(AfisDugme(zemin: AfisRengi.gri, yazi: Tema.Renk.murekkep, en: 44))
                // Son sayfada asıl eylem metnin sonundaki "Okudum"dur: dönüş gri kalır.
                sonraki
                    .buttonStyle(AfisDugme(zemin: o.sonSayfa ? AfisRengi.gri : Tema.Renk.dugme,
                                           yazi: o.sonSayfa ? Tema.Renk.murekkep : Tema.Renk.dugmeYazi))
            }
        }
        .frame(maxHeight: .infinity)
        .kartBulaniklastir(3, saydamlik: 0.5)
    }

    /// Son sayfada metnin geldiği listeye dönüş; öbürlerinde taslaktaki oklu "Sonraki".
    @ViewBuilder
    private var sonraki: some View {
        if o.sonSayfa {
            OkuSonrakiDugmesi(o: o)
        } else {
            Button { _ = o.cevir(1) } label: {
                HStack(spacing: 9) {
                    Text("Sonraki").fixedSize()
                    CizgiSimge(.sag)
                }
            }
            .help("Sonraki sayfa (sağ ok)")
            .accessibilityLabel(Text("Sonraki sayfa"))
        }
    }
}

/// "%93 anlıyorsun" ve altında 10 pt çubuk; sağda sayfa sayısı. Yüzde bilinmiyorsa çubuk okunan sayfayı gösterir.
private struct AfisAnlayis: View {
    let o: OkuBaglami
    @Environment(\.accessibilityReduceMotion) private var hareketiAzalt

    private var oran: CGFloat {
        if let y = o.yuzde { return CGFloat(min(max(y, 0), 100)) / 100 }
        return CGFloat(o.sayfa + 1) / CGFloat(max(o.toplam, 1))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                if let y = o.yuzde {
                    yuzde(y)
                    Spacer(minLength: 0)
                    if o.toplam > 1 { sayfa("\(o.sayfa + 1) / \(o.toplam)") }
                } else {
                    sayfa("Sayfa \(o.sayfa + 1) / \(o.toplam)")
                    if o.seviyeBilinmiyor {
                        OkuSeviyeNotu(o: o, boyut: 13.5, renk: Tema.Renk.ikincil, vurgu: Tema.Renk.murekkep, satirda: true)
                            .frame(maxWidth: .infinity, alignment: .trailing)
                    }
                }
            }
            GeometryReader { g in
                ZStack(alignment: .leading) {
                    Rectangle().fill(AfisRengi.iz)
                    Rectangle().fill(o.yuzde == nil ? Tema.Renk.soluk : Tema.Renk.murekkep)
                        .frame(width: g.size.width * oran)
                }
            }
            .frame(height: 10)
            .accessibilityHidden(true)
        }
        .animation(Tema.Hareket.uygun(hareketiAzalt), value: oran)
        .accessibilityElement(children: o.seviyeBilinmiyor ? .contain : .combine)
    }

    private func yuzde(_ y: Int) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            Text(verbatim: "%\(y) anlıyorsun")
                .font(AfisYazi.metin(15))
                .monospacedDigit()
                .foregroundStyle(Tema.Renk.murekkep)
                .contentTransition(.numericText(value: Double(y)))
                .fixedSize()
                .help("Bu metnin sözcüklerinin ne kadarını bildiğin (tanınan sayfalara göre)")
            if let not = o.yuzdeNotu {
                // Dar sütunda yarım kalacağına hiç görünmez.
                ViewThatFits(in: .horizontal) {
                    Text(verbatim: not)
                        .font(AfisYazi.metin(13, 450))
                        .foregroundStyle(Tema.Renk.ikincil)
                        .lineLimit(1)
                        .fixedSize()
                    Color.clear.frame(width: 0, height: 0)
                }
            }
        }
    }

    private func sayfa(_ metin: String) -> some View {
        Text(verbatim: metin)
            .font(AfisYazi.metin(15, 500))
            .monospacedDigit()
            .foregroundStyle(Tema.Renk.ikincil)
            .lineLimit(1)
            .fixedSize()
    }
}
#endif
