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

    // MARK: Öbür ölçün

    /// `okunus2` öbür ölçünündür: seçili ölçün GB ise çip "US" der, US ise "GB".
    @Test func digerOlcunCipi() {
        #expect(Olcun.gb.kisaAd == "GB")
        #expect(Olcun.us.kisaAd == "US")
        #expect(Olcun.gb.diger == .us)
        #expect(Olcun.us.diger == .gb)
    }
}
