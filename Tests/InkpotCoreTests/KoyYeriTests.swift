import Foundation
import Testing
@testable import InkpotCore

@Suite struct KoyYeriTests {
    @Test func yerKurallari() {
        #expect(koyYeri(tur: .isim, sayilabilirlik: .u) == .hetYakasi)
        #expect(koyYeri(tur: .isim, sayilabilirlik: nil) == .deYakasi)
        #expect(koyYeri(tur: .isim, sayilabilirlik: .c) == .deYakasi)
        #expect(koyYeri(tur: .fiil, sayilabilirlik: nil) == .kanal)
        #expect(koyYeri(tur: .zarf, sayilabilirlik: nil) == .pazar)
        #expect(koyYeri(tur: .sifat, sayilabilirlik: nil) == .pazar)
        #expect(koyYeri(tur: .diger, sayilabilirlik: nil) == .pazar)
        #expect(koyYeri(tur: .islev, sayilabilirlik: nil) == nil)
        #expect(koyYeri(tur: .ozelAd, sayilabilirlik: nil) == nil)
        #expect(koyYeri(tur: .sayi, sayilabilirlik: nil) == nil)
    }

    @Test func kartSatirlari() {
        #expect(kartYeriSatiri(.hetYakasi, cizimVar: true)
            == KartYeriSatiri(onEk: "Köyünde ", vurgu: "het", sonEk: " yakasına yerleşti", simge: "house.fill"))
        #expect(kartYeriSatiri(.deYakasi, cizimVar: true)
            == KartYeriSatiri(onEk: "Köyünde ", vurgu: "de", sonEk: " yakasına yerleşti", simge: "house.fill"))
        #expect(kartYeriSatiri(.kanal, cizimVar: true)
            == KartYeriSatiri(onEk: "Köyünde kanala tekne oldu", vurgu: nil, sonEk: "", simge: "sailboat.fill"))
        #expect(kartYeriSatiri(.pazar, cizimVar: true)
            == KartYeriSatiri(onEk: "Köyünde pazarda tezgâh açtı", vurgu: nil, sonEk: "", simge: "storefront.fill"))
        #expect(kartYeriSatiri(.kanal, cizimVar: false)
            == KartYeriSatiri(onEk: "Resmi gelince köyüne yerleşecek", vurgu: nil, sonEk: "", simge: "house"))
        #expect(kartYeriSatiri(nil, cizimVar: true) == nil)
        #expect(kartYeriSatiri(nil, cizimVar: false) == nil)
    }

    private static func k(_ lemma: String) -> KelimeAnahtari { KelimeAnahtari(lemma: lemma, anlamNo: 1) }

    private static func kayit(_ lemma: String, _ tur: SozcukTuru, sayilabilirlik: Sayilabilirlik? = nil, kart: Bool = true,
                              cizim: Bool = true, turBelli: Bool? = true, saat: Double) -> KelimeKaydi {
        let t = Date(timeIntervalSince1970: 1_800_000_000 + saat * 3600)
        let cizimler = cizim
            ? [CizimKaydi(dosya: "\(lemma)-eski.svg", teknik: "t", sahne: "s", tarih: t),
               CizimKaydi(dosya: "\(lemma).svg", teknik: "t", sahne: "s", tarih: t)]
            : []
        return KelimeKaydi(id: k(lemma), tur: tur, kart: kart ? KartIcerigi(anlam: "a", aha: "b", okunus: "", sayilabilirlik: sayilabilirlik) : nil,
                           cizimler: cizimler, eklenme: t, turBelli: turBelli)
    }

    /// Ev öğrenme durumundan bağımsızdır; yalnız kart, resim ve tür belirler (K9, R2-5).
    @Test func hicbirEvYikilmaz() {
        let kayitlar = [
            Self.kayit("tafel", .isim, sayilabilirlik: .c, saat: 9),
            Self.kayit("huis", .isim, sayilabilirlik: .u, saat: 8),
            Self.kayit("lopen", .fiil, saat: 7),
            Self.kayit("snel", .sifat, saat: 6),
            Self.kayit("ok", .diger, saat: 5),
            Self.kayit("boom", .isim, sayilabilirlik: .c, cizim: false, saat: 4),
            Self.kayit("fiets", .isim, sayilabilirlik: .c, kart: false, saat: 3),
            Self.kayit("en", .islev, saat: 2),
            Self.kayit("dinges", .diger, turBelli: nil, saat: 1),
            Self.kayit("ding", .diger, turBelli: false, saat: 0),
        ]
        let sozluk = Dictionary(uniqueKeysWithValues: kayitlar.map { ($0.id, $0) })
        let koy = koyKelimeleri(sozluk, sonukler: [Self.k("lopen")])

        #expect(koy.map(\.lemma) == ["tafel", "huis", "lopen", "snel", "ok"])
        let tafel = koy[0]
        #expect(tafel.yer == .deYakasi && tafel.sayilabilirlik == .c && tafel.resim == "tafel.svg" && !tafel.sonuk)
        #expect(tafel.anahtar == Self.k("tafel") && tafel.eklenme == sozluk[Self.k("tafel")]!.eklenme)
        #expect(koy[1].yer == .hetYakasi && koy[1].sayilabilirlik == .u)
        #expect(koy[2].yer == .kanal && koy[2].sonuk)
        #expect(koy[3].yer == .pazar)
        #expect(koy[4].yer == .pazar)
    }

    /// Son ziyaretten sonra eklenen evler, en yeni önce, en çok 12; ziyaret yoksa en yeni 12.
    @Test func yeniEvlerSonZiyaretten() {
        let t0 = Date(timeIntervalSince1970: 1_800_000_000)
        let koy = (0..<20).map { i in
            KoyKelimesi(anahtar: Self.k("w\(i)"), lemma: "w\(i)", sayilabilirlik: .c, yer: .deYakasi,
                        eklenme: t0.addingTimeInterval(Double(20 - i) * 60), resim: "w.svg", sonuk: false)
        }
        // koy en yeni önce: w0 en yeni (t0 + 20 dk), w19 en eski (t0 + 1 dk).
        #expect(koyYeniEvleri(koy, sonZiyaret: t0.addingTimeInterval(17 * 60)).map(\.lemma) == ["w0", "w1", "w2"])
        #expect(koyYeniEvleri(koy, sonZiyaret: t0.addingTimeInterval(20 * 60)).isEmpty)
        #expect(koyYeniEvleri(koy, sonZiyaret: t0).count == 12)
        #expect(koyYeniEvleri(koy, sonZiyaret: nil).map(\.lemma) == (0..<12).map { "w\($0)" })
        #expect(koyYeniEvleri([], sonZiyaret: nil).isEmpty)
    }
}
