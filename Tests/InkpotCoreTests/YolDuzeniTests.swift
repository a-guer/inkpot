import Foundation
import Testing
@testable import InkpotCore

@Suite struct YolDuzeniTests {
    private func esit(_ a: Double, _ b: Double, _ pay: Double = 1e-9) -> Bool { abs(a - b) < pay }

    @Test func lambalarVeDuraklar() async throws {
        let d = YolDuzeni(try await ikizOrnek.yolListesi())
        #expect(d.yerler == [0, 1, 2, 3, 9, 10, 11, 12, 18, 19, 20, 21, 27, 28, 29, 30, 36, 37, 38, 39] && d.boy == 40)
        #expect(d.duraklar.map(\.lvl) == seviyeler && d.duraklar.map(\.satirlar) == [0..<4, 4..<8, 8..<12, 12..<16, 16..<20])
        #expect(d.duraklar.map(\.yer) == [0, 4, 13, 22, 31] && d.duraklar.map(\.ad) == ["İskele", "Balıkçı barınağı", "Çarşı", "Tepe mahallesi", "Deniz feneri"])
        #expect(YolDuzeni([]).boy == 0 && YolDuzeni([]).duraklar.isEmpty)
    }

    @Test func izdusum() {
        let b = YolBakisi(boyut: CGSize(width: 1440, height: 900), sahneEni: 988, ust: 0, alt: 0, sol: 0)
        #expect(b.ufuk == 270 && esit(b.on, 823.5))
        #expect(esit(b.nokta(0).k, 1) && esit(b.nokta(9).k, 0.5) && esit(b.nokta(0).y, b.on))
        // √1 çizelgenin 250. noktasıdır: kıvrımın kendisi.
        #expect(esit(b.nokta(0).x, 0.79 * 988, 1e-6) && esit(b.nokta(0, yan: 1).x - b.nokta(0).x, b.yariEn))
        #expect(esit(b.nokta(1e12).x, 0.735 * 988, 0.1) && esit(b.nokta(1e12).y, b.ufuk, 1e-6))
        // Ölçekten yola: aynı nokta; 0 ufuktaki burun.
        #expect(esit(b.yatay(0.5), b.nokta(9).x, 1e-9) && esit(b.yatay(1), b.nokta(0).x, 1e-9) && esit(b.yatay(0), 0.735 * 988, 1e-9))
        let l = b.lamba(0)
        #expect(l.map { esit($0.taban, b.on) && esit($0.taban - $0.y, 0.62 * b.birim) && $0.y > b.ufuk } == true)
        #expect(b.lamba(-4.3) == nil && b.lamba(-4.2) != nil)
        // Kabuk payı: yol onun sağında, altının üstünde.
        let p = YolBakisi(boyut: CGSize(width: 1440, height: 900), sahneEni: 988, ust: 60, alt: 80, sol: 100)
        #expect(p.ufuk == 288 && p.on < b.on && p.nokta(6).x > b.nokta(6).x)
    }

    /// Kart lambayı örtüyorsa sahne sağa kayar, şekli değişmez; örtmüyorsa yerinde durur.
    @Test func kalinanLambaKartinSaginda() throws {
        let boyut = CGSize(width: 900, height: 666)
        func bakis(_ kay: Double) -> YolBakisi { YolBakisi(boyut: boyut, sahneEni: 468, ust: 36, alt: 0, sol: 0, kay: kay) }
        let b = bakis(0), once = try #require(b.lamba(ondekiYol))
        #expect(yolKaymasi(b, kartSagi: 200, sahneEni: 468) == 0)
        let kay = yolKaymasi(b, kartSagi: 300, sahneEni: 468), sonra = try #require(bakis(kay).lamba(ondekiYol))
        #expect(kay > 0 && esit(sonra.x - once.x, kay) && sonra.y == once.y && sonra.r == once.r)
        #expect(sonra.x - 46 * sonra.k > 300)
        // Listenin altına girmez.
        #expect(once.x + yolKaymasi(b, kartSagi: 460, sahneEni: 468) < 468 - 30)
    }

    @Test func lambaIsabeti() {
        let b = YolBakisi(boyut: CGSize(width: 1440, height: 900), sahneEni: 988, ust: 0, alt: 0, sol: 0), yerler = (0..<40).map(Double.init)
        for i in [0, 3, 8] {
            let l = b.lamba(yerler[i] + ondekiYol)!
            #expect(b.lambaBul(yerler, kamera: -ondekiYol, x: l.x, y: l.y) == i)
            #expect(b.lambaBul(yerler, kamera: -ondekiYol, x: l.x, y: (l.y + l.taban) / 2) != nil)
        }
        #expect(b.lambaBul(yerler, kamera: 0, x: 5, y: 5) == nil && b.lambaBul([], kamera: 0, x: 5, y: 5) == nil)
        // Arkada kalan seçilmez.
        let on = b.lamba(0)!
        #expect(b.lambaBul([0], kamera: 5, x: on.x, y: on.y) == nil)
    }

    @Test func listeVeKamera() async throws {
        let d = YolDuzeni(try await ikizOrnek.yolListesi()), l = YolListeDuzeni(d.duraklar)
        #expect(l.boy == 3348 && l.metinY.count == 20 && l.metinY[0] == 104 && l.metinY[4] == 768 && l.durakY == [0, 664, 1328, 1992, 2656])
        for gorunen in [500.0, 760, 1100] {
            for sira in d.yerler.indices {
                #expect(esit(l.kamera(yerler: d.yerler, kayma: l.kayma(sira: sira, gorunen: gorunen), gorunen: gorunen), d.yerler[sira], 1e-6), "\(gorunen) \(sira)")
            }
            // Kaydıkça kamera geri gitmez.
            let k = stride(from: 0.0, through: l.boy - gorunen, by: 7).map { l.kamera(yerler: d.yerler, kayma: $0, gorunen: gorunen) }
            #expect(zip(k, k.dropFirst()).allSatisfy { $0 <= $1 + 1e-9 })
        }
        #expect(l.durak(kayma: 0) == 0 && l.durak(kayma: 664 - 109) == 0 && l.durak(kayma: 664 - 108) == 1 && l.durak(kayma: 1e6) == 4)
        let bos = YolListeDuzeni([])
        #expect(bos.boy == 0 && bos.durak(kayma: 0) == 0 && bos.kamera(yerler: [], kayma: 0, gorunen: 500) == 0 && bos.kayma(sira: 0, gorunen: 500) == 0)
    }

    @Test func arama() async throws {
        let liste = try await ikizOrnek.yolListesi(), a = YolArama(liste)
        #expect(a.ara("") == nil && a.ara("  ") == nil && a.ara("qqqq") == [])
        for (i, r) in liste.enumerated() {
            #expect(a.ara(r.tt.uppercased())?.contains(i) == true && a.ara("\(r.no)")?.contains(i) == true, "\(r.id)")
            if let k = r.k.first { #expect(a.ara(ciftYanlari(k).a)?.contains(i) == true, "\(r.id)") }
        }
    }

    @Test func panelEni() {
        #expect([1240, 1239, 1000, 800, 799].map(yolPanelEni) == [452, 396, 396, 344, 320])
    }
}
