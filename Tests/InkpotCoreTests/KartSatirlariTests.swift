import Foundation
import Testing
@testable import InkpotCore

/// Kartın "Daha fazla" satırları, halka rengi (§5.3, §5.4) ve öbür ölçünün çipi.
@Suite struct KartSatirlariTests {
    private func kart(cogul: String? = nil, fiilBicimleri: [String] = [], duzensiz: Bool = false,
                      phrasal: PhrasalBilgisi? = nil, ornek: Ornek? = nil, yanlisDost: String? = nil) -> KartIcerigi {
        KartIcerigi(anlam: "x", aha: "y", okunus: "", cogul: cogul, fiilBicimleri: fiilBicimleri,
                    duzensiz: duzensiz, phrasal: phrasal, ornek: ornek, yanlisDost: yanlisDost)
    }

    // MARK: Daha fazla

    @Test func satirlarSirasiVeMetinleri() {
        let k = kart(cogul: "children", fiilBicimleri: ["went", "gone"],
                     phrasal: PhrasalBilgisi(ayrilabilir: false, kaliplar: ["pick it up", "pick up the kids"]),
                     ornek: Ornek(en: "The children went home.", tr: "Çocuklar eve gitti."),
                     yanlisDost: "\"aktüel\" değil, \"aslında\"")
        let s = dahaFazlaSatirlari(k)
        #expect(s.map(\.baslik) == ["Çoğul", "Biçimler", "Kalıplar", "Örnek", "Dikkat"])
        #expect(s.map(\.deger) == ["children", "went · gone", "pick it up · pick up the kids",
                                   "The children went home. — Çocuklar eve gitti.", "\"aktüel\" değil, \"aslında\""])
    }

    @Test func duzensizCogulEtiketli() {
        let s = kartSatirlari(kart(cogul: "children", duzensiz: true))
        #expect(s.map(\.baslik) == ["Çoğul (düzensiz)"])
        #expect(s.first?.ogeler == ["children"])
        #expect(s.first?.duzensiz == true)
        #expect(kartSatirlari(kart(cogul: "books")).first?.duzensiz == false)
    }

    @Test func duzensizFiilBicimleriVurgulu() {
        let s = kartSatirlari(kart(fiilBicimleri: ["went", "gone"], duzensiz: true))
        #expect(s.map(\.baslik) == ["Biçimler"])
        #expect(s.first?.duzensiz == true)
        #expect(s.first?.deger == "went · gone")
        #expect(kartSatirlari(kart(fiilBicimleri: ["walked", "walked"])).first?.duzensiz == false)
    }

    @Test func ayrilabilirKaliplarBasligi() {
        let k = kart(phrasal: PhrasalBilgisi(ayrilabilir: true, kaliplar: ["pick it up", "pick up the kids"]))
        let s = dahaFazlaSatirlari(k)
        #expect(s.map(\.baslik) == ["Kalıplar (ayrılabilir)"])
        #expect(s.map(\.deger) == ["pick it up · pick up the kids"])
    }

    @Test func ornekCevirisiAyri() {
        let s = kartSatirlari(kart(ornek: Ornek(en: "It rained.", tr: "Yağmur yağdı.")))
        #expect(s.first?.tur == .ornek)
        #expect(s.first?.ogeler == ["It rained."])
        #expect(s.first?.ceviri == "Yağmur yağdı.")
        // Türkçesi boşsa yalnız İngilizce cümle.
        #expect(dahaFazlaSatirlari(kart(ornek: Ornek(en: "It rained.", tr: " "))).map(\.deger) == ["It rained."])
    }

    @Test func dilEtiketi() {
        let k = kart(cogul: "children", fiilBicimleri: ["went", "gone"],
                     phrasal: PhrasalBilgisi(ayrilabilir: false, kaliplar: ["pick it up"]),
                     ornek: Ornek(en: "a", tr: "b"), yanlisDost: "dikkat")
        // Dikkat satırı Türkçedir; ötekiler İngilizce (`en` dil etiketi).
        #expect(kartSatirlari(k).map(\.ingilizce) == [true, true, true, true, false])
    }

    @Test func bosAlanlarSatirUretmez() {
        #expect(dahaFazlaSatirlari(kart()).isEmpty)
        let bos = kart(cogul: "  ", fiilBicimleri: ["", " "], phrasal: PhrasalBilgisi(ayrilabilir: true, kaliplar: [" "]),
                       ornek: Ornek(en: " ", tr: "Türkçe"), yanlisDost: "")
        #expect(dahaFazlaSatirlari(bos).isEmpty)
        // Boş kalıp öğeleri atlanır, değerler kırpılır.
        let k = kart(fiilBicimleri: [" went", ""], phrasal: PhrasalBilgisi(ayrilabilir: false, kaliplar: ["", "pick up "]))
        #expect(dahaFazlaSatirlari(k).map(\.deger) == ["went", "pick up"])
    }

    @Test func dugmeBasligi() {
        #expect(dahaFazlaBasligi(kart()) == nil)
        #expect(dahaFazlaBasligi(kart(cogul: "children", ornek: Ornek(en: "a", tr: "b")))
                == "Daha fazla: çoğul, örnek cümle")
        let k = kart(fiilBicimleri: ["went", "gone"], phrasal: PhrasalBilgisi(ayrilabilir: false, kaliplar: ["go out"]),
                     yanlisDost: "dikkat")
        #expect(dahaFazlaBasligi(k) == "Daha fazla: biçimler, kalıplar, yanlış dost")
    }

    // MARK: Halka rengi

    @Test func halkaRengiTablosu() {
        let tablo: [(Sayilabilirlik?, Bool, SozcukTuru?, HalkaRengi)] = [
            (.c, false, .isim, .sayilabilir),
            (.u, false, .isim, .sayilamaz),
            (.cu, false, .isim, .ikili),
            (nil, false, .isim, .notr),
            // Düzensiz çoğul ismin halkası sayılabilirliğinden gelir; mor yalnız fiilde.
            (.c, true, .isim, .sayilabilir),
            (nil, true, .fiil, .duzensiz),
            (nil, false, .fiil, .notr),
            (nil, false, .sifat, .notr),
            (nil, true, .zarf, .notr),
            (nil, false, .islev, .notr),
            // Tür bilinmiyorsa (çözüm yok) eldeki bilgi.
            (.u, false, nil, .sayilamaz),
            (nil, true, nil, .duzensiz),
            (nil, false, nil, .notr),
        ]
        for (s, d, t, beklenen) in tablo {
            #expect(halkaRengi(sayilabilirlik: s, duzensiz: d, tur: t) == beklenen,
                    "\(String(describing: s)) \(d) \(String(describing: t))")
        }
    }

    /// Renk tek başına bilgi taşımaz (renk körlüğü): her renkli halkanın yazılı işareti var.
    @Test func halkaIsaretleri() {
        #expect(HalkaRengi.sayilabilir.isaret == "a/an")
        #expect(HalkaRengi.sayilamaz.isaret == "some")
        #expect(HalkaRengi.ikili.isaret == "a/an · some")
        #expect(HalkaRengi.duzensiz.isaret == "≠")
        #expect(HalkaRengi.notr.isaret == nil)
        #expect(HalkaRengi.sayilabilir.erisimEtiketi == "sayılabilir")
        #expect(HalkaRengi.sayilamaz.erisimEtiketi == "sayılamaz")
        #expect(HalkaRengi.ikili.erisimEtiketi == "hem sayılabilir hem sayılamaz")
        #expect(HalkaRengi.duzensiz.erisimEtiketi == "düzensiz")
        #expect(HalkaRengi.notr.erisimEtiketi == nil)
    }

    // MARK: İskeletteki kuruluş paneli

    /// İçerik gelmeden panelin yeri yalnız parça alabilecek kelimede tutulur. Phrasal verb (çok sözcüklü
    /// lemma) biçimbirim tuğlası almaz: yer tutulursa içerik gelince panel kalkar, kart 601 → 426 kısalır ve
    /// ölçü seçimi (sıkışık → normal) değişip bütün kart yeniden kurulur (Görev 12b, `kart-fiil` boş kart).
    @Test func iskeletPaneliPhrasaldaYok() {
        let ringUp = KelimeAnahtari(lemma: "ring up", anlamNo: 1)
        let bicycle = KelimeAnahtari(lemma: "bicycle", anlamNo: 1)
        #expect(!kurulusPaneliBeklenir(ringUp, cizilir: true))
        #expect(kurulusPaneliBeklenir(bicycle, cizilir: true))
        #expect(!kurulusPaneliBeklenir(bicycle, cizilir: false))
        #expect(!kurulusPaneliBeklenir(ringUp, cizilir: false))
    }

    // MARK: Kartın ölçü seçimi

    /// Ölçü (normal / sıkışık) kart açıkken yalnız alandan ve içerikten bağımsız tahminden seçilir: içerik
    /// gelince dal değişmez, kart yeniden kurulmaz (12b düzeltme turu, chalk'ta kelime kayıyordu).
    @Test func kartOlcusuYalnizAlandan() {
        let tahmin = 760.0, pay = 16.0
        // 677 pt'lik CI penceresi: sıkışık; tam sığan ve geniş alan: normal.
        #expect(kartOlcusuSec(alan: 677, normalYukseklik: tahmin, disPay: pay) == .sikisik)
        #expect(kartOlcusuSec(alan: 792, normalYukseklik: tahmin, disPay: pay) == .normal)
        #expect(kartOlcusuSec(alan: 791.9, normalYukseklik: tahmin, disPay: pay) == .sikisik)
        #expect(kartOlcusuSec(alan: 900, normalYukseklik: tahmin, disPay: pay) == .normal)
        // Alan henüz ölçülmediyse ya da bozuksa güvenli taraf: sıkışık.
        #expect(kartOlcusuSec(alan: 0, normalYukseklik: tahmin, disPay: pay) == .sikisik)
        #expect(kartOlcusuSec(alan: .nan, normalYukseklik: tahmin, disPay: pay) == .sikisik)
        #expect(kartOlcusuSec(alan: -5, normalYukseklik: tahmin, disPay: pay) == .sikisik)
        // Tekdüze: alan büyüdükçe sıkışıktan normale bir kez geçer, geri dönmez.
        var normaleGecti = false
        for alan in stride(from: 300.0, through: 1400, by: 1) {
            let s = kartOlcusuSec(alan: alan, normalYukseklik: tahmin, disPay: pay)
            if normaleGecti { #expect(s == .normal, "\(alan)") }
            if s == .normal { normaleGecti = true }
        }
        #expect(normaleGecti)
    }

    // MARK: Öbür ölçün

    /// `okunus2` öbür ölçünündür: seçili ölçün GB ise çip "US" der, US ise "GB".
    @Test func digerOlcunCipi() {
        #expect(Olcun.gb.kisaAd == "GB")
        #expect(Olcun.us.kisaAd == "US")
        #expect(Olcun.gb.diger == .us)
        #expect(Olcun.us.diger == .gb)
    }

    // MARK: Okunuşlar (I1)

    private func ipali(_ okunus: String, _ okunus2: String?, _ olcun: Olcun) -> KartIcerigi {
        KartIcerigi(anlam: "x", aha: "", okunus: okunus, okunus2: okunus2, okunusOlcun: olcun)
    }

    /// Kart seçili ölçünde yapılmış: `okunus` çipsiz, `okunus2` öbür ölçünün çipiyle.
    @Test func okunuslarAyniOlcun() {
        let k = ipali("/ˈhɒspɪtl/", "/ˈhɑːspɪtl/", .gb)
        #expect(okunuslar(k, olcun: .gb) == KartOkunuslari(ana: "/ˈhɒspɪtl/",
                                                          diger: OlcunluOkunus(ipa: "/ˈhɑːspɪtl/", olcun: .us)))
        let u = ipali("/ˈhɑːspɪtl/", "/ˈhɒspɪtl/", .us)
        #expect(okunuslar(u, olcun: .us) == KartOkunuslari(ana: "/ˈhɑːspɪtl/",
                                                          diger: OlcunluOkunus(ipa: "/ˈhɒspɪtl/", olcun: .gb)))
    }

    /// Ölçün sonradan değişti, iki IPA da var: seçili ölçününki öne, çipsiz; kartın ölçününki çipiyle.
    @Test func okunuslarOlcunDegisti() {
        let k = ipali("/ˈhɒspɪtl/", "/ˈhɑːspɪtl/", .gb)
        #expect(okunuslar(k, olcun: .us) == KartOkunuslari(ana: "/ˈhɑːspɪtl/",
                                                          diger: OlcunluOkunus(ipa: "/ˈhɒspɪtl/", olcun: .gb)))
    }

    /// Seçili ölçünün IPA'sı yok: saklı IPA kendi ölçününün çipiyle gelir, hiçbir zaman çipsiz değil.
    @Test func okunuslarSeciliOlcunYoksaCipli() {
        let k = ipali("/kæt/", nil, .gb)
        #expect(okunuslar(k, olcun: .us) == KartOkunuslari(ana: nil, diger: OlcunluOkunus(ipa: "/kæt/", olcun: .gb)))
        // okunus2 okunus'la aynıysa da yok sayılır.
        #expect(okunuslar(ipali("/kæt/", " /kæt/ ", .us), olcun: .gb)
                == KartOkunuslari(ana: nil, diger: OlcunluOkunus(ipa: "/kæt/", olcun: .us)))
        // Aynı ölçünde okunus2 yoksa yalnız çipsiz ana satır.
        #expect(okunuslar(k, olcun: .gb) == KartOkunuslari(ana: "/kæt/", diger: nil))
    }

    /// Ölçünü kaydedilmemiş (eski) kart İngiliz çözülür; boş IPA satır üretmez.
    @Test func okunuslarEskiKartVeBoslar() throws {
        let eski = try JSONDecoder().decode(KartIcerigi.self, from: Data(
            #"{"anlam":"x","aha":"","okunus":"/ˈhɒspɪtl/","okunus2":"/ˈhɑːspɪtl/"}"#.utf8))
        #expect(okunuslar(eski, olcun: .us) == KartOkunuslari(ana: "/ˈhɑːspɪtl/",
                                                             diger: OlcunluOkunus(ipa: "/ˈhɒspɪtl/", olcun: .gb)))
        #expect(okunuslar(ipali("  ", nil, .gb), olcun: .gb) == KartOkunuslari(ana: nil, diger: nil))
        #expect(okunuslar(ipali("  ", nil, .gb), olcun: .us) == KartOkunuslari(ana: nil, diger: nil))
        // Yalnız okunus2 dolu (okunus boş): seçili ölçün okunus2'ninkiyse çipsiz ana.
        #expect(okunuslar(ipali("", "/x/", .gb), olcun: .us) == KartOkunuslari(ana: "/x/", diger: nil))
        #expect(okunuslar(ipali("", "/x/", .gb), olcun: .gb)
                == KartOkunuslari(ana: nil, diger: OlcunluOkunus(ipa: "/x/", olcun: .us)))
    }

    // MARK: Aile parçası (m4)

    private func p(_ anahtar: String, _ metin: String? = nil) -> Parca {
        Parca(anahtar: anahtar, metin: metin ?? anahtar, anlam: "")
    }

    /// En az 3 harfli parça aile kelimesinin her yerinde eşleşir; en uzun eşleşen kazanır; metin
    /// eşleşmezse anahtar denenir.
    @Test func aileParcasiUzunParcaHerYerde() {
        let parcalar = [p("un"), p("believ", "believ"), p("able")]
        #expect(aileParcasi("believer", parcalar: parcalar)?.anahtar == "believ")
        #expect(aileParcasi("disbelief", parcalar: [p("belief")])?.anahtar == "belief")
        #expect(aileParcasi("comfortable", parcalar: parcalar)?.anahtar == "able")
        #expect(aileParcasi("Spectator", parcalar: [p("spect", "spec")])?.anahtar == "spect")
        #expect(aileParcasi("house", parcalar: parcalar) == nil)
    }

    /// İngilizcede 2 harfli parça önek (un-, re-, bi-) ya da sonek (-ly, -er) olur: kelimenin başında ya da
    /// sonunda eşleşir, ortasında asla.
    @Test func aileParcasiIkiHarfliBastaYaDaSonda() {
        #expect(aileParcasi("unhappy", parcalar: [p("un")])?.anahtar == "un")
        #expect(aileParcasi("Rewrite", parcalar: [p("re")])?.anahtar == "re")
        #expect(aileParcasi("bicycle", parcalar: [p("bi")])?.anahtar == "bi")
        #expect(aileParcasi("quickly", parcalar: [p("ly")])?.anahtar == "ly")
        #expect(aileParcasi("teacher", parcalar: [p("er")])?.anahtar == "er")
        #expect(aileParcasi("un", parcalar: [p("un")])?.anahtar == "un")
        // Ortada değil.
        #expect(aileParcasi("bunch", parcalar: [p("un")]) == nil)
        #expect(aileParcasi("pureness", parcalar: [p("re")]) == nil)
        #expect(aileParcasi("silky", parcalar: [p("ly")]) == nil)
        #expect(aileParcasi("very", parcalar: [p("er")]) == nil)
    }

    /// Model anahtarı kısa çizgiyle verebilir ("un-", "-ly"): çizgi atılır ve yönü söyler (önek başta,
    /// sonek sonda). Tek harfli parça yalnız başta eşleşir (rastgele "-s", "-y" eşleşmesin). Uzun parça
    /// kısadan önce gelir.
    @Test func aileParcasiCizgiVeTekHarf() {
        #expect(aileParcasi("undo", parcalar: [p("un-")])?.anahtar == "un-")
        #expect(aileParcasi("sun", parcalar: [p("un-")]) == nil)
        #expect(aileParcasi("slowly", parcalar: [p("-ly")])?.anahtar == "-ly")
        #expect(aileParcasi("lyric", parcalar: [p("-ly")]) == nil)
        #expect(aileParcasi("cats", parcalar: [p("-s")]) == nil)
        #expect(aileParcasi("asleep", parcalar: [p("a-")])?.anahtar == "a-")
        #expect(aileParcasi("unbelievable", parcalar: [p("un"), p("believ")])?.anahtar == "believ")
        #expect(aileParcasi("x", parcalar: [p(""), p("-")]) == nil)
    }
}
