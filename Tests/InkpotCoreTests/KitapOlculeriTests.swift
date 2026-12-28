#if canImport(CoreGraphics)
import CoreGraphics
#endif
import Foundation
import Testing
@testable import InkpotCore

@Suite struct KitapOlculeriTests {
    private func gereken(_ o: KitapParcaOlcusu, _ adet: Int) -> CGFloat {
        CGFloat(adet) * o.birim + CGFloat(adet - 1) * (o.arti + 2 * o.ara)
    }

    @Test func taslaktaIkiParca104() {
        let o = KitapParcaOlcusu(adet: 2, genislik: KitapDuzeni(pencere: CGSize(width: 1440, height: 900)).kartResmi.width)
        #expect(o.simge == 104)
        #expect(o.tekSatir)
    }

    @Test func parcalarSatiraSigar() {
        for adet in 1...8 {
            for g in stride(from: CGFloat(200), through: 800, by: 25) {
                let o = KitapParcaOlcusu(adet: adet, genislik: g)
                #expect(o.simge >= 52 && o.birim > o.simge)
                if o.tekSatir { #expect(gereken(o, adet) <= g) } else { #expect(o.simge == 52) }
            }
        }
        // Dar sayfada dört parça hâlâ tek satır.
        #expect(KitapParcaOlcusu(adet: 4, genislik: 400).tekSatir)
    }

    @Test func gecersizGirdi() {
        #expect(KitapParcaOlcusu(adet: 0, genislik: 500).simge == 104)
        #expect(!KitapParcaOlcusu(adet: 2, genislik: .nan).tekSatir)
        #expect(!KitapParcaOlcusu(adet: 2, genislik: -5).tekSatir)
    }

    @Test func okumaVeBaslikBoyu() {
        let taslak = KitapDuzeni(pencere: CGSize(width: 1440, height: 900))
        #expect(taslak.okumaYazisi == 25)
        #expect(taslak.baslikBoyu(harf: 14) == 42)
        let dar = KitapDuzeni(pencere: CGSize(width: 1080, height: 700))
        #expect(dar.okumaYazisi == 23)
        let buyuk = KitapDuzeni(pencere: CGSize(width: 2200, height: 1300))
        #expect(buyuk.okumaYazisi > 25 && buyuk.okumaYazisi <= 29)
        // Uzun başlık hiçbir pencerede kısa başlıktan büyük değildir.
        for d in [taslak, dar, buyuk] {
            let boylar = [0, 36, 37, 64, 65, 110, 111, 400].map { d.baslikBoyu(harf: $0) }
            #expect(boylar == boylar.sorted(by: >))
            #expect(boylar.allSatisfy { $0 >= 20 })
        }
    }
}
