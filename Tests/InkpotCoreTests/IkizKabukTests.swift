import Foundation
import Testing
@testable import InkpotCore

/// Beş bölümlü kabuk: Yol gelince her temanın gezinmesi bir öğe büyüdü. En dar pencerede de sığmalıdır.
@Suite struct IkizKabukTests {
    private static let dar = CGSize(width: 900, height: 600)
    private static let taslak = CGSize(width: 1440, height: 900)
    private static let bolum = 5

    @Test func aksamRihtimiOrtadaVeIceride() {
        for b in [Self.dar, Self.taslak, CGSize(width: 1000, height: 700), CGSize(width: 2560, height: 1440)] {
            let dock = AksamKabuk(boyut: b).dock
            #expect(dock.width == 592 && dock.height == 64)
            #expect(abs(dock.midX - b.width / 2) < 0.01)
            #expect(dock.minX >= 12 && dock.maxX <= b.width - 12 && dock.maxY <= b.height - 12)
        }
    }

    @Test func sahneKapsuluDardaKuculur() {
        #expect(sahneSekmeleri(pencere: Self.taslak) == CGRect(x: 430, y: 18, width: 580, height: 56))
        #expect(sahneSekmeleri(pencere: Self.dar) == CGRect(x: 200, y: 18, width: 500, height: 56))
        #expect(sahneSekmeleri(pencere: CGSize(width: 999, height: 700)).width == 500)
        #expect(sahneSekmeleri(pencere: CGSize(width: 1000, height: 700)).width == 580)
        // Sağ üstte not ile Ayarlar'a, solda pencere düğmelerine yer kalır.
        for w in stride(from: CGFloat(900), through: 1600, by: 20) {
            let d = sahneDuzeni(pencere: CGSize(width: w, height: 600), karakter: 57)
            #expect(d.sagUst.width >= 150, "\(w)")
            #expect(d.sagUst.minX > d.sekmeler.maxX && d.marka.maxX < d.sekmeler.minX, "\(w)")
            #expect(d.sekmeler.minX >= 88, "\(w)")
        }
    }

    @Test func afisRayiBesOgeyiAdiylaTutar() throws {
        let r = afisRayYerlesimi(yukseklik: 600, ogeSayisi: Self.bolum)
        #expect(r.ogeler.count == Self.bolum && r.ogeler.allSatisfy { $0.height == 68 })
        let ad = try #require(r.ad)
        #expect(try #require(r.ogeler.last).maxY + 12 <= ad.minY)
    }

    @Test func kitapSekmeleriSayfayaSigar() throws {
        for b in [Self.dar, Self.taslak] {
            for secili in 0..<Self.bolum {
                let d = KitapDuzeni(pencere: b, sekmeSayisi: Self.bolum, seciliSekme: secili)
                let sayfa = d.sagSayfa ?? d.solSayfa
                #expect(d.sekmeler.count == Self.bolum)
                for s in d.sekmeler {
                    // Yazı ve rozet için en az 44 pt'lik tıklanır yükseklik.
                    #expect(s.gorunen.height >= 44, "\(b)")
                    #expect(s.cizim.minY >= sayfa.minY && s.cizim.maxY <= sayfa.maxY, "\(b)")
                    #expect(s.cizim.maxX <= b.width, "\(b)")
                }
                for (a, c) in zip(d.sekmeler, d.sekmeler.dropFirst()) { #expect(c.cizim.minY > a.cizim.maxY) }
            }
        }
    }

    /// Kasaba'da sekmeler pencerenin sağ kenarındadır: beşincisi alçak pencerede en öndeki vitrinin çatısına biniyordu.
    @Test func kitapSekmeleriOndekiVitrineInmez() throws {
        for g in [CGFloat(900), 1080, 1280, 1440, 2560] {
            for y in stride(from: CGFloat(600), through: 1440, by: 13) {
                let d = KitapDuzeni(pencere: CGSize(width: g, height: y), sekmeSayisi: Self.bolum, seciliSekme: 2)
                let cati = CGFloat(KasabaDuzeni.onCatiUstu(yukseklik: Double(y)))
                #expect(try #require(d.sekmeler.last).gorunen.maxY + 6 <= cati, "\(g)×\(y)")
                #expect(d.sekmeler.allSatisfy { $0.gorunen.height >= 44 }, "\(g)×\(y)")
                for (a, c) in zip(d.sekmeler, d.sekmeler.dropFirst()) {
                    #expect(c.gorunen.minY - a.gorunen.maxY >= 6, "\(g)×\(y)")
                }
            }
        }
        // Yer varken taslağın aralığı durur.
        let taslak = KitapDuzeni(pencere: Self.taslak, sekmeSayisi: Self.bolum)
        #expect(taslak.sekmeler.map(\.cizim.minY) == [120, 186, 252, 318, 384])
    }
}
