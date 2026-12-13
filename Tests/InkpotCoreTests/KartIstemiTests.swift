import Testing
import Foundation
@testable import InkpotCore

private let ziekenhuis = #"{"anlam":"hastane","aha":"hastalar evi","okunus":"/ˈhɒspɪtl/","sayilabilirlik":"c","cogul":"ziekenhuizen","parcalar":[{"anahtar":"Ziek","metin":"zieken","anlam":"hastalar"},{"anahtar":"huis","metin":"huis","anlam":"ev"}],"aile":["ziek","ziekte"],"ornek":{"en":"Hij ligt in het ziekenhuis.","tr":"Hastanede yatıyor."},"phrasal":null}"#

private func json(anlam: String = "hastane", aile: [String] = [], kaliplar: [String]? = nil) -> String {
    func dizi(_ a: [String]) -> String { "[" + a.map { "\"\($0)\"" }.joined(separator: ",") + "]" }
    return #"{"anlam":"\#(anlam)","aha":"","okunus":"/x/","sayilabilirlik":null,"cogul":null,"parcalar":[],"aile":\#(dizi(aile)),"ornek":null,"phrasal":\#(kaliplar.map { #"{"ayrilabilir":true,"kaliplar":"# + dizi($0) + "}" } ?? "null")}"#
}

private let anahtar = KelimeAnahtari(lemma: "ziekenhuis", anlamNo: 1)

@Test func ziekenhuisAyristirilir() throws {
    let k = try KartIstemi.ayristir(ziekenhuis)
    #expect(k.parcalar.map(\.anahtar) == ["ziek", "huis"])
    #expect(k.sayilabilirlik == .c)
    #expect(k.ornek?.en == "Hij ligt in het ziekenhuis.")
}

@Test func anlamKirpilir() throws {
    let k = try KartIstemi.ayristir(json(anlam: String(repeating: "a", count: 60)))
    #expect(k.anlam == String(repeating: "a", count: 39) + "…")
    #expect(k.anlam.count == 40)
    let kisa = try KartIstemi.ayristir(json(anlam: String(repeating: "b", count: 40)))
    #expect(kisa.anlam.count == 40 && !kisa.anlam.hasSuffix("…"))
}

@Test func ahaKirpilir() throws {
    let j = json().replacingOccurrences(of: #""aha":"""#, with: #""aha":"\#(String(repeating: "x", count: 50))""#)
    let k = try KartIstemi.ayristir(j)
    #expect(k.aha.count == 40 && k.aha.hasSuffix("…"))
}

@Test func aileDordeSinirli() throws {
    let k = try KartIstemi.ayristir(json(aile: ["a", "b", "c", "d", "e", "f"]))
    #expect(k.aile == ["a", "b", "c", "d"])
}

@Test func phrasalKaliplariUceSinirli() throws {
    let k = try KartIstemi.ayristir(json(kaliplar: ["1", "2", "3", "4"]))
    #expect(k.phrasal?.kaliplar.count == 3)
    #expect(k.phrasal?.ayrilabilir == true)
    #expect(try KartIstemi.ayristir(json()).phrasal == nil)
}

@Test func bozukJSONBicimHatasi() {
    #expect(throws: YZHatasi.bicim) { try KartIstemi.ayristir("not json") }
    #expect(throws: YZHatasi.bicim) { try KartIstemi.ayristir(#"{"anlam":"x"}"#) }
}

@Test func kartIstekBicimi() throws {
    let i = KartIstemi.istek(anahtar: anahtar, tur: .isim, cumle: "Hij ligt in het ziekenhuis.")
    #expect(i.model == "claude-haiku-5-5")
    #expect(i.dusunme == true)
    #expect(i.efor == "low")
    #expect(i.maxTokens == 8000)
    #expect(i.kullanici.contains("ziekenhuis"))
    #expect(i.kullanici.contains("Hij ligt in het ziekenhuis."))
    let s = String(decoding: try JSONEncoder().encode(i), as: UTF8.self)
    #expect(s.contains("json_schema"))
    #expect(s.contains("additionalProperties"))
}

@Test func kartBicimHatasindaBirKezYenidenDener() async throws {
    let g = SahteGonderici([.success("bozuk"), .success(ziekenhuis)])
    let k = try await KartIstemi.getir(anahtar: anahtar, tur: .isim, cumle: "x", gonderici: g)
    #expect(k.sayilabilirlik == .c)
    #expect(g.cagri == 2)
    let h = SahteGonderici([.success("bozuk"), .success("bozuk"), .success(ziekenhuis)])
    await #expect(throws: YZHatasi.bicim) {
        _ = try await KartIstemi.getir(anahtar: anahtar, tur: .isim, cumle: "x", gonderici: h)
    }
    #expect(h.cagri == 2)
}

@Test func kartDigerHatalarHemenYayilir() async {
    let g = SahteGonderici([.failure(YZHatasi.kesildi), .success(ziekenhuis)])
    await #expect(throws: YZHatasi.kesildi) {
        _ = try await KartIstemi.getir(anahtar: anahtar, tur: .isim, cumle: "x", gonderici: g)
    }
    #expect(g.cagri == 1)
}
