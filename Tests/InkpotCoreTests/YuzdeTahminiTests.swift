import Foundation
import Testing
@testable import InkpotCore

@Suite struct YuzdeTahminiTests {
    private func anlik(_ esik: Int?, _ kayitlar: [OgrenmeKaydi] = []) -> OgrenmeAnligi {
        OgrenmeAnligi(kayitlar: Dictionary(uniqueKeysWithValues: kayitlar.map { ($0.anahtar, $0) }),
                      tarama: esik.map { TaramaSonucu(tarih: hikayeSimdi, tahmin: $0, esik: $0, bilinenler: [], atlandi: false) },
                      bugun: "2026-12-30", sonukler: [])
    }

    private func kayit(_ lemma: String, bilinen: Bool) -> OgrenmeKaydi {
        OgrenmeKaydi(anahtar: KelimeAnahtari(lemma: lemma, anlamNo: 1),
                     fsrs: FSRSDurumu(stabilite: bilinen ? 30 : 0.2, zorluk: 5, sonTekrar: hikayeSimdi, siradaki: hikayeSimdi),
                     ardisikBasari: bilinen ? 3 : 0)
    }

    @Test func esikleYukselir() async throws {
        let bantlar = try await ikizOrnek.bantlar()
        let y = [0, 500, 1000, 2000, 8000].map { YuzdeTahmini(bantlar: bantlar, anlik: anlik($0), siklik: nil).yuzde("own-a1-1") }
        #expect(y == [46, 93, 96, 99, 100])
        let t = YuzdeTahmini(bantlar: bantlar, anlik: anlik(1000), siklik: nil)
        #expect(t.yuzde("yok") == nil && t.ortalama([]) == nil && t.ortalama(["yok"]) == nil && t.ortalama(["own-a1-1", "yok"]) == 96)
    }

    @Test func ortalamaYuvarlanir() {
        let t = YuzdeTahmini(bantlar: BantTablosu(sinirlar: [10], metinler: ["a": [9, 0, 1], "b": [8, 5, 2, 0], "c": [0, 3, 0]]), anlik: .bos, siklik: nil)
        #expect(t.yuzde("a") == 90 && t.yuzde("b") == 80 && t.yuzde("c") == nil)
        #expect(t.ortalama(["a", "b", "c"]) == 85)
    }

    /// Bant sınırındaki eşikte sonuç, aynı sayımın `anlayis`'ıyla birebir aynıdır; kayıt eşikten önce gelir.
    @Test func anlayisKuraliylaAyni() {
        let sozler = (0..<20).map { "k" + String(UnicodeScalar(UInt8(97 + $0))) }
        let siklik = SiklikListesi(metin: sozler.joined(separator: "\n"))
        let bantlar = BantTablosu(sinirlar: [10, 20], metinler: ["m": [5, 2, 3, 10, 20]])
        /// Her banttaki on lemma eşit geçer.
        var icerik = Dictionary(uniqueKeysWithValues: sozler.enumerated().map { (KelimeAnahtari(lemma: $0.element, anlamNo: 1), $0.offset < 10 ? 1 : 2) })
        icerik[KelimeAnahtari(lemma: "listesiz", anlamNo: 1)] = 3
        let sayim = SayfaSayimi(islev: 5, icerik: icerik)
        let kayitlar: [[OgrenmeKaydi]] = [[], [kayit(sozler[14], bilinen: true)], [kayit(sozler[3], bilinen: false)],
                                         [kayit(sozler[14], bilinen: false), kayit(sozler[3], bilinen: true)]]
        for esik in [nil, 0, 4, 10, 15, 20] { for k in kayitlar {
            let a = anlik(esik, k)
            #expect(YuzdeTahmini(bantlar: bantlar, anlik: a, siklik: siklik).yuzde("m") == anlayis(sayim, anlik: a, siklik: siklik).yuzde, "\(esik ?? -1) \(k.count)")
        } }
        // Phrasal verb fiilini bildirmez.
        let t = [[], [kayit(sozler[14] + " up", bilinen: true)]].map { YuzdeTahmini(bantlar: bantlar, anlik: anlik(10, $0), siklik: siklik).yuzde("m") }
        #expect(t[0] == t[1])
    }

    @Test func seviyeBilinmiyorsaYuzdeSoylenmez() {
        #expect(!yuzdeBilinir(.bos) && !yuzdeBilinir(anlik(0)))
        #expect(yuzdeBilinir(anlik(1)) && yuzdeBilinir(anlik(nil, [kayit("rain", bilinen: false)])))
    }
}
