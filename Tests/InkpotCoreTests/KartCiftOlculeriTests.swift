#if canImport(CoreGraphics)
import CoreGraphics
#endif
import Foundation
import Testing
@testable import InkpotCore

@Suite struct KartCiftOlculeriTests {
    @Test(arguments: [
        (800.0, 800.0, 0.0, 1.0),      // tek ekranlık sayfa, metin sonu yok
        (800, 1600, 800, 1),           // metnin altı göründü; metin sonu aşağıda
        (400, 1600, 800, 0.5),
        (1600, 1600, 800, 1),          // metin sonu da görüldü: oran taşmaz
        (0, 0, 0, 0),                  // henüz ölçülmedi
        (300, 400, 400, 0),            // ölçü arası: metne yer kalmamış görünüyor
        (-20, 800, 0, 0),              // içerik esnerken
    ])
    func metninGorulenOrani(alt: Double, icerik: Double, son: Double, oran: Double) {
        #expect(metinOrani(gorulenAlt: alt, icerik: icerik, son: son) == oran)
    }

    @Test func olculmemisBoyOranVermez() {
        #expect(metinOrani(gorulenAlt: .nan, icerik: 800, son: 0) == 0)
        #expect(metinOrani(gorulenAlt: 400, icerik: 800, son: .nan) == 0)
        #expect(metinOrani(gorulenAlt: 400, icerik: .infinity, son: 0) == 0)
    }

    // MARK: Akşam'ın kartındaki resim

    /// Taslağın ölçüsü çift yokken değişmez.
    @Test func ciftsizKartTaslaktakiGibi() throws {
        let kart = try #require(AksamOkuYerlesimi(boyut: CGSize(width: 1440, height: 900), kartAcik: true).kart)
        #expect(aksamKartResmi(kart: kart.size, kurulus: .parcalar, ciftSatiri: 0) == 256)
        #expect(aksamKartResmi(kart: kart.size, kurulus: .yok, ciftSatiri: 0) == 256)
    }

    @Test(arguments: [CGSize(width: 1440, height: 900), CGSize(width: 900, height: 600)], [AksamKurulus.yok, .aile(2), .parcalar])
    func ciftSatiriResmiKucultur(pencere: CGSize, kurulus: AksamKurulus) {
        let kart = AksamOkuYerlesimi(boyut: pencere, kartAcik: true).kartYeri.size
        let caplar = [0, 2, 4].map { aksamKartResmi(kart: kart, kurulus: kurulus, ciftSatiri: $0) }
        #expect(caplar[0] > caplar[1] && caplar[1] >= caplar[2])
        #expect(caplar.allSatisfy { $0 >= 96 && $0 <= kart.width / 2 })
    }

    /// Düğme (kartın ayağı) kaydırmadan görünür: bir eş ve zıt çiftiyle parçalı kelimede bile.
    @Test(arguments: [AksamKurulus.yok, .aile(2), .aile(4), .parcalar])
    func dugmeKartinIcindeKalir(kurulus: AksamKurulus) {
        for pencere in [CGSize(width: 1440, height: 900), CGSize(width: 1728, height: 1117)] {
            let kart = AksamOkuYerlesimi(boyut: pencere, kartAcik: true).kartYeri.size
            let cap = aksamKartResmi(kart: kart, kurulus: kurulus, ciftSatiri: 2)
            #expect(cap + aksamKartYazisi(kart: kart, kurulus: kurulus, ciftSatiri: 2) <= kart.height)
        }
    }

    /// Yalnız ailesi olan kelimede ("bigger", "biggest") parça kutularının yeri boş kalmaz: resim büyür.
    @Test func ailedeResimBuyur() {
        let kart = AksamOkuYerlesimi(boyut: CGSize(width: 1440, height: 900), kartAcik: true).kartYeri.size
        let cap = { aksamKartResmi(kart: kart, kurulus: $0, ciftSatiri: 2) }
        #expect(cap(.aile(2)) >= 190)
        #expect(cap(.parcalar) < cap(.aile(4)) && cap(.aile(4)) < cap(.aile(2)) && cap(.aile(2)) <= cap(.yok))
    }

    /// En küçük pencerede kart kipseldir ve kayar; orada resim en küçüğüne iner, yazıya yer bırakır.
    @Test func enKucukPencerede() {
        let y = AksamOkuYerlesimi(boyut: CGSize(width: 900, height: 600), kartAcik: true)
        #expect(y.kartKatman)
        #expect(aksamKartResmi(kart: y.kartYeri.size, kurulus: .parcalar, ciftSatiri: 2) == 96)
        #expect(aksamKartResmi(kart: y.kartYeri.size, kurulus: .parcalar, ciftSatiri: 0) == 120)
    }

    @Test func satirSayisiAcikGruplardan() {
        func g(_ k: String, _ es: [String], _ zit: [String]) -> KartCiftGrubu { KartCiftGrubu(k: k, yan: .a, es: es, zit: zit) }
        #expect(ciftSatirSayisi([]) == 0)
        #expect(ciftSatirSayisi([g("1", ["big"], ["small"])]) == 2)
        #expect(ciftSatirSayisi([g("1", [], ["small"]), g("2", ["a"], ["b"]), g("3", ["c"], ["d"])]) == 3)
    }

    // MARK: Yürüyüşün çift kartı

    @Test func ciftKartininYazilari() {
        let zit = YuruyusCifti(k: "1", zit: true, on: "big", onTr: "büyük", arka: "small, little", arkaTr: "küçük", not: "Boy için.")
        #expect(zit.arkalar == ["small", "little"])
        #expect(zit.isaret == "↔")
        #expect(zit.turkceSatiri == "büyük ↔ küçük")
        #expect(zit.ingilizceSatiri == "small · little")
        #expect(zit.okunan == "big: zıddı small, little. büyük, küçük. Boy için.")
    }

    /// Eş anlamlıların Türkçesi çoğu zaman aynıdır: bir kez yazılır. Tek karşılık fenerde zaten yazılıdır.
    @Test func esAnlamlininTurkcesiBirKez() {
        let es = YuruyusCifti(k: "1", zit: false, on: "big", onTr: "büyük", arka: "large", arkaTr: "büyük")
        #expect(es.turkceSatiri == "büyük")
        #expect(es.ingilizceSatiri == nil)
        #expect(es.okunan == "big: eş anlamlısı large. büyük")
    }

    /// Türkçesi olmayan çiftte cevap boş kalmaz.
    @Test func turkcesizCift() {
        let c = YuruyusCifti(k: "1", zit: false, on: "big", onTr: "", arka: "large", arkaTr: "")
        #expect(c.turkceSatiri == nil)
        #expect(c.ingilizceSatiri == "large")
        #expect(c.okunan == "big: eş anlamlısı large")
    }
}
