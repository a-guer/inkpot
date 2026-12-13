import Foundation
import Testing
@testable import InkpotCore

@Suite struct KasabaYeriTests {
    @Test func yerEslemesi() {
        let tablo: [(SozcukTuru, Sayilabilirlik?, KasabaYeri?)] = [
            (.isim, .c, .sayilabilirSira),
            (.isim, .u, .sayilamazSira),
            (.isim, .cu, .koseBasi),
            (.isim, nil, .sayilabilirSira),
            (.fiil, nil, .liman),
            (.sifat, nil, .pazar),
            (.zarf, nil, .pazar),
            (.diger, nil, .pazar),
            (.islev, nil, nil),
            (.ozelAd, nil, nil),
            (.sayi, nil, nil),
        ]
        for (tur, s, beklenen) in tablo {
            #expect(kasabaYeri(tur: tur, sayilabilirlik: s) == beklenen, "\(tur) \(String(describing: s))")
        }
    }

    @Test func parcacik() {
        #expect(KelimeAnahtari(lemma: "pick up", anlamNo: 1).parcacik == "up")
        #expect(KelimeAnahtari(lemma: "get away with", anlamNo: 1).parcacik == "with")
        #expect(KelimeAnahtari(lemma: "walk", anlamNo: 1).parcacik == nil)
    }

    @Test func kartSatirlari() {
        func satir(_ yer: KasabaYeri?, cizim: Bool = true, parcacik: String? = nil, duzensiz: Bool = false)
            -> KartYeriSatiri? {
            kartYeriSatiri(yer, cizimVar: cizim, parcacik: parcacik, duzensiz: duzensiz)
        }
        #expect(satir(.sayilabilirSira)
            == KartYeriSatiri(onEk: "Kasabanda ", vurgu: "a/an", sonEk: " sırasına taşındı", simge: "house.fill"))
        #expect(satir(.sayilamazSira)
            == KartYeriSatiri(onEk: "Kasabanda ", vurgu: "some", sonEk: " vitrinine yerleşti", simge: "storefront.fill"))
        #expect(satir(.koseBasi)
            == KartYeriSatiri(onEk: "Kasabanda köşe başına yerleşti (a/an ve some)", vurgu: nil, sonEk: "",
                              simge: "building.2.fill"))
        #expect(satir(.liman, parcacik: "up")
            == KartYeriSatiri(onEk: "Limanda ", vurgu: "up", sonEk: " iskelesine tekne oldu", simge: "sailboat.fill"))
        #expect(satir(.liman, duzensiz: true)
            == KartYeriSatiri(onEk: "Limanda mor yelkenli tekne oldu (düzensiz)", vurgu: nil, sonEk: "",
                              simge: "sailboat.fill"))
        #expect(satir(.liman, parcacik: "up", duzensiz: true)
            == KartYeriSatiri(onEk: "Limanda ", vurgu: "up", sonEk: " iskelesine mor yelkenli tekne oldu (düzensiz)",
                              simge: "sailboat.fill"))
        #expect(satir(.liman)
            == KartYeriSatiri(onEk: "Limanda tekne oldu", vurgu: nil, sonEk: "", simge: "sailboat.fill"))
        #expect(satir(.pazar)
            == KartYeriSatiri(onEk: "Kasabanda pazarda tezgâh açtı", vurgu: nil, sonEk: "", simge: "basket.fill"))
        // Parçacık ve düzensizlik yalnız limanda anlam taşır.
        #expect(satir(.pazar, parcacik: "up", duzensiz: true) == satir(.pazar))
        #expect(satir(.liman, cizim: false)
            == KartYeriSatiri(onEk: "Resmi gelince kasabana yerleşecek", vurgu: nil, sonEk: "", simge: "house"))
        #expect(satir(.koseBasi, cizim: false)?.onEk == "Resmi gelince kasabana yerleşecek")
        #expect(satir(nil) == nil)
        #expect(satir(nil, cizim: false) == nil)
    }

    private static func k(_ lemma: String) -> KelimeAnahtari { KelimeAnahtari(lemma: lemma, anlamNo: 1) }

    private static func kayit(_ lemma: String, _ tur: SozcukTuru, sayilabilirlik: Sayilabilirlik? = nil,
                              duzensiz: Bool = false, kart: Bool = true, cizim: Bool = true, turBelli: Bool? = true,
                              saat: Double) -> KelimeKaydi {
        let t = Date(timeIntervalSince1970: 1_800_000_000 + saat * 3600)
        let cizimler = cizim
            ? [CizimKaydi(dosya: "\(lemma)-eski.svg", teknik: "t", sahne: "s", tarih: t),
               CizimKaydi(dosya: "\(lemma).svg", teknik: "t", sahne: "s", tarih: t)]
            : []
        return KelimeKaydi(id: k(lemma), tur: tur,
                           kart: kart ? KartIcerigi(anlam: "a", aha: "b", okunus: "", sayilabilirlik: sayilabilirlik,
                                                    duzensiz: duzensiz) : nil,
                           cizimler: cizimler, eklenme: t, turBelli: turBelli)
    }

    /// Ev öğrenme durumundan bağımsızdır; yalnız kart, resim ve tür belirler (K9, R2-5).
    @Test func hicbirEvYikilmaz() {
        let kayitlar = [
            Self.kayit("table", .isim, sayilabilirlik: .c, saat: 9),
            Self.kayit("water", .isim, sayilabilirlik: .u, saat: 8),
            Self.kayit("walk", .fiil, saat: 7),
            Self.kayit("quick", .sifat, saat: 6),
            Self.kayit("ok", .diger, saat: 5),
            Self.kayit("tree", .isim, sayilabilirlik: .c, cizim: false, saat: 4),
            Self.kayit("bike", .isim, sayilabilirlik: .c, kart: false, saat: 3),
            Self.kayit("and", .islev, saat: 2),
            Self.kayit("thingy", .diger, turBelli: nil, saat: 1),
            Self.kayit("thing", .diger, turBelli: false, saat: 0),
        ]
        let sozluk = Dictionary(uniqueKeysWithValues: kayitlar.map { ($0.id, $0) })
        let kasaba = kasabaKelimeleri(sozluk, sonukler: [Self.k("walk")])

        #expect(kasaba.map(\.lemma) == ["table", "water", "walk", "quick", "ok"])
        let table = kasaba[0]
        #expect(table.yer == .sayilabilirSira && table.sayilabilirlik == .c && table.resim == "table.svg" && !table.sonuk)
        #expect(table.anahtar == Self.k("table") && table.eklenme == sozluk[Self.k("table")]!.eklenme)
        #expect(kasaba[1].yer == .sayilamazSira && kasaba[1].sayilabilirlik == .u)
        #expect(kasaba[2].yer == .liman && kasaba[2].sonuk)
        #expect(kasaba[3].yer == .pazar)
        #expect(kasaba[4].yer == .pazar)
    }

    /// Dil bilgisi anlama bağlıdır: kalıcı değer kartın sayılabilirliğidir (§5.2).
    @Test func kartSayilabilirligiKazanir() throws {
        let kayit = Self.kayit("coffee", .isim, sayilabilirlik: .cu, saat: 0)
        let kasaba = kasabaKelimeleri([kayit.id: kayit], sonukler: [])
        let coffee = try #require(kasaba.first)
        #expect(coffee.yer == .koseBasi)
        #expect(coffee.sayilabilirlik == .cu)
    }

    /// Fiilde düzensizlik karttan, parçacık phrasal lemmanın son sözcüğünden gelir; yalnız teknede.
    @Test func fiilBilgisiKelimeye() throws {
        let kayitlar = [
            Self.kayit("give up", .fiil, duzensiz: true, saat: 3),
            Self.kayit("walk", .fiil, saat: 2),
            Self.kayit("look", .fiil, saat: 1),
        ]
        let sozluk = Dictionary(uniqueKeysWithValues: kayitlar.map { ($0.id, $0) })
        let kasaba = kasabaKelimeleri(sozluk, sonukler: [])
        #expect(kasaba.map(\.lemma) == ["give up", "walk", "look"])
        #expect(kasaba[0].parcacik == "up" && kasaba[0].duzensiz)
        #expect(kasaba[1].parcacik == nil && !kasaba[1].duzensiz)
    }

    /// Son ziyaretten sonra eklenen evler, en yeni önce, en çok 12; ziyaret yoksa en yeni 12.
    @Test func yeniEvlerSonZiyaretten() {
        let t0 = Date(timeIntervalSince1970: 1_800_000_000)
        let kasaba = (0..<20).map { i in
            KasabaKelimesi(anahtar: Self.k("w\(i)"), lemma: "w\(i)", sayilabilirlik: .c, yer: .sayilabilirSira,
                           eklenme: t0.addingTimeInterval(Double(20 - i) * 60), resim: "w.svg", sonuk: false)
        }
        // kasaba en yeni önce: w0 en yeni (t0 + 20 dk), w19 en eski (t0 + 1 dk).
        #expect(kasabaYeniEvleri(kasaba, sonZiyaret: t0.addingTimeInterval(17 * 60)).map(\.lemma) == ["w0", "w1", "w2"])
        #expect(kasabaYeniEvleri(kasaba, sonZiyaret: t0.addingTimeInterval(20 * 60)).isEmpty)
        #expect(kasabaYeniEvleri(kasaba, sonZiyaret: t0).count == 12)
        #expect(kasabaYeniEvleri(kasaba, sonZiyaret: nil).map(\.lemma) == (0..<12).map { "w\($0)" })
        #expect(kasabaYeniEvleri([], sonZiyaret: nil).isEmpty)
    }
}
