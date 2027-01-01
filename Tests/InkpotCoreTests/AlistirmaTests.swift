import Testing
@testable import InkpotCore

@Suite struct AlistirmaTests {
    @Test func seceneklerinSirasiKararli() async throws {
        let k = try await ikizKaydi("own-a1-1"), s = Alistirma.sorular(k)
        #expect(s.map(\.secenekler) == [["small", "large", "loud"], ["little", "large", "quiet"], ["noisy", "new", "old"], ["little", "loud", "quiet"]])
        #expect(s.map(\.no) == [0, 1, 2, 3] && s == Alistirma.sorular(k))
        for (soru, ham) in zip(s, k.q) { #expect(soru.dogru == ham.secenekler[0] && Set(soru.secenekler) == Set(ham.secenekler)) }
    }

    @Test func denetimVeAciklama() {
        let s = AlistirmaSorusu(no: 0, soru: "?", secenekler: ["big", "small"], dogru: "big", aciklama: "small sözünün karşıtı big.")
        #expect(Alistirma.denetle(s, yanit: "big") == (true, "Doğru. small sözünün karşıtı big."))
        #expect(Alistirma.denetle(s, yanit: "small") == (false, "Doğrusu: big. small sözünün karşıtı big."))
    }

    @Test func yanitlanmayanSayilmaz() async throws {
        let s = Alistirma.sorular(try await ikizKaydi("own-a1-1"))
        #expect(Alistirma.sonuc(s, yanitlar: [:]) == .bos)
        let yanlis = try #require(s[2].secenekler.first { $0 != s[2].dogru })
        #expect(Alistirma.sonuc(s, yanitlar: [0: s[0].dogru, 2: yanlis, 9: "x"]) == AlistirmaSonucu(dogru: 1, cevaplanan: 2))
    }

    @Test func herYolMetnininSorusuVar() async throws {
        for id in try await ikizOrnek.yolListesi().map(\.id) {
            let s = Alistirma.sorular(try await ikizKaydi(id))
            #expect(s.count >= 3 && s.allSatisfy { Set($0.secenekler).count == 3 && !$0.aciklama.isEmpty }, "\(id)")
        }
        let hazir = try #require(try await ikizOrnek.kitaplikListesi().first)
        #expect(Alistirma.sorular(try await ikizKaydi(hazir.id)).isEmpty)
    }
}
