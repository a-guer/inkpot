import Testing
import Foundation
@testable import InkpotCore

@Suite struct KelimeModeliTests {
    @Test func kartJSONGidisDonus() throws {
        let kart = KartIcerigi(
            anlam: "toplamak", aha: "yukarı al", okunus: "/pɪk ʌp/", okunus2: "/pɪk/", okunusOlcun: .us,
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
        // I1: ölçünü kaydedilmemiş eski kart İngiliz ölçününde yapılmıştı.
        #expect(k.okunusOlcun == .gb)
    }

    @Test func okunusOlcunuKodlanir() throws {
        let k = KartIcerigi(anlam: "x", aha: "", okunus: "/x/", okunusOlcun: .us)
        let json = String(decoding: try JSONEncoder().encode(k), as: UTF8.self)
        #expect(json.contains(#""okunusOlcun":"us""#))
        #expect(try JSONDecoder().decode(KartIcerigi.self, from: Data(json.utf8)).okunusOlcun == .us)
    }

    @Test func phrasalAnahtar() {
        let a = KelimeAnahtari(lemma: "Pick Up", anlamNo: 1)
        #expect(a.lemma == "pick up")
        #expect(a.phrasalMi)
        #expect(!KelimeAnahtari(lemma: "pick", anlamNo: 1).phrasalMi)
    }
}
