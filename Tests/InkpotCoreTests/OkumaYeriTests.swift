import Testing
@testable import InkpotCore

@Suite struct OkumaYeriTests {
    @Test func kaydirmaGidisDonus() {
        let oran = OkumaYeri.oran(konum: 400, icerik: 1600)
        #expect(oran == 0.25)
        // Aynı metin başka düzende daha uzun: yer oranla taşınır.
        #expect(OkumaYeri.konum(oran: oran, icerik: 2000, kap: 700) == 500)
    }

    @Test func sonaTasmazVeSiganSayfaKaymaz() {
        #expect(OkumaYeri.konum(oran: 0.9, icerik: 1000, kap: 700) == 300)
        #expect(OkumaYeri.konum(oran: 0.5, icerik: 600, kap: 700) == nil)
        #expect(OkumaYeri.konum(oran: 0, icerik: 2000, kap: 700) == nil)
        #expect(OkumaYeri.konum(oran: 0.5, icerik: 2000, kap: 0) == nil)
        #expect(OkumaYeri.konum(oran: .nan, icerik: 2000, kap: 700) == nil)
    }

    @Test func olcusuzIcerikVeEsnemeTepedir() {
        #expect(OkumaYeri.oran(konum: 100, icerik: 0) == 0)
        #expect(OkumaYeri.oran(konum: -40, icerik: 1000) == 0)
        #expect(OkumaYeri.oran(konum: 5000, icerik: 1000) == 1)
    }

    @Test func belirtecGidisDonus() {
        for sayi in [1, 3, 7, 49, 263, 1000] {
            for b in 1..<max(sayi, 2) where b < sayi {
                #expect(OkumaYeri.belirtec(oran: OkumaYeri.oran(belirtec: b, sayi: sayi), sayi: sayi) == b)
            }
        }
        #expect(OkumaYeri.belirtec(oran: 0, sayi: 10) == nil)
        #expect(OkumaYeri.belirtec(oran: 1, sayi: 10) == 9)
        #expect(OkumaYeri.belirtec(oran: 0.5, sayi: 0) == nil)
    }
}
