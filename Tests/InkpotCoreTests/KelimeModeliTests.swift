import Testing
import Foundation
@testable import InkpotCore

@Suite struct KelimeModeliTests {
    @Test func kartJSONGidisDonus() throws {
        let kart = KartIcerigi(
            anlam: "toplamak", aha: "yukarı al", okunus: "/pɪk ʌp/", okunus2: "/pɪk/",
            sayilabilirlik: .cu, cogul: "pickups", fiilBicimleri: ["pick", "picked", "picked", "picking"],
            duzensiz: true, phrasal: PhrasalBilgisi(ayrilabilir: true, kaliplar: ["pick sth up"]),
            parcalar: [Parca(anahtar: "a", metin: "b", anlam: "c")], aile: ["pickup"],
            ornek: Ornek(en: "Pick it up.", tr: "Al onu."), yanlisDost: "pick")
        let veri = try JSONEncoder().encode(kart)
        #expect(try JSONDecoder().decode(KartIcerigi.self, from: veri) == kart)
    }

    @Test func eksikIstegeBagliAlanlarNilOlur() throws {
        let k = try JSONDecoder().decode(KartIcerigi.self,
            from: Data(#"{"anlam":"x","aha":"","okunus":"/x/"}"#.utf8))
        #expect(k.sayilabilirlik == nil)
        #expect(k.fiilBicimleri == [])
        #expect(k.duzensiz == false)
        #expect(k.phrasal == nil)
        #expect(k.okunus2 == nil)
    }

    @Test func phrasalAnahtar() {
        let a = KelimeAnahtari(lemma: "Pick Up", anlamNo: 1)
        #expect(a.lemma == "pick up")
        #expect(a.phrasalMi)
        #expect(!KelimeAnahtari(lemma: "pick", anlamNo: 1).phrasalMi)
    }
}
