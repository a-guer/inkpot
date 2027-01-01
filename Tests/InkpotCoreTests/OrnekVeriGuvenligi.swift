import Foundation
import Testing
@testable import InkpotCore

/// Depoya yalnız bu uygulama için yazılmış metinler girer. Bu sınama CI'da da koşar.
@Suite struct OrnekVeriGuvenligi {
    private func ham(_ ad: String) throws -> Any {
        try JSONSerialization.jsonObject(with: Data(contentsOf: ikizOrnekKlasoru.appendingPathComponent(ad)))
    }

    private func adlar() throws -> [String] { try FileManager.default.contentsOfDirectory(atPath: ikizOrnekKlasoru.path).sorted() }

    /// Metin dosyalarındaki bütün kayıtlar.
    private func kayitlar() throws -> [[String: Any]] {
        try adlar().filter { $0.range(of: #"^(yol|kutuphane|[abc][12]|k\d\d)\.json$"#, options: .regularExpression) != nil }
            .flatMap { try #require(try ham($0) as? [[String: Any]]) }
    }

    private func kendiSozleri() throws -> Set<String> {
        Set(try kayitlar().flatMap { $0["g"] as? [[String: Any]] ?? [] }
            .flatMap { ($0["a"] as? [String] ?? []) + ($0["b"] as? [String] ?? []) })
    }

    @Test func dosyalarTanidik() throws {
        #expect(try adlar() == ["a1.json", "a2.json", "b1.json", "b2.json", "baglantilar.json", "bantlar.json", "c1.json", "k01.json",
                                "kelimeler.json", "kutuphane.json", "sayi.json", "sozluk.txt", "yol.json"])
        let boy = try adlar().reduce(0) { try $0 + Data(contentsOf: ikizOrnekKlasoru.appendingPathComponent($1)).count }
        #expect(boy <= 400_000)
    }

    @Test func herKayitBizim() throws {
        let hepsi = try kayitlar()
        #expect(hepsi.count == 2 * (20 + 12))
        for r in hepsi {
            let id = r["id"] as? String ?? "?"
            #expect(r["own"] as? Int == 1, "\(id)")
            #expect((r["lic"] as? String ?? "").isEmpty && (r["url"] as? String ?? "").isEmpty, "\(id)")
        }
    }

    @Test func ciftlerBantlarVeBaglantilar() throws {
        let kimlikler = Set(try kayitlar().compactMap { $0["id"] as? String }), sozler = try kendiSozleri()
        for c in try #require(try ham("kelimeler.json") as? [[String: Any]]) {
            #expect(Set(c["m"] as? [String] ?? ["?"]).isSubset(of: kimlikler))
            #expect(Set((c["a"] as? [String] ?? ["?"]) + (c["b"] as? [String] ?? ["?"])).isSubset(of: sozler))
        }
        let bantlar = try #require(try ham("bantlar.json") as? [String: Any])
        #expect(Set(try #require(bantlar["metinler"] as? [String: Any]).keys) == kimlikler)
        for b in try #require(try ham("baglantilar.json") as? [[String: Any]]) {
            #expect((b["url"] as? String ?? "").hasPrefix("https://example.com/"))
        }
        #expect(try #require(try ham("sayi.json") as? [String: Any])["ornek"] as? Int == 1)
    }

    @Test func sozlukYalnizKendiGruplarimizdan() throws {
        let sozler = try kendiSozleri()
        let satirlar = try String(contentsOf: ikizOrnekKlasoru.appendingPathComponent("sozluk.txt"), encoding: .utf8)
            .split(separator: "\n").filter { !$0.hasPrefix("#") }
        #expect(!satirlar.isEmpty)
        for s in satirlar {
            let alanlar = s.split(separator: "|", omittingEmptySubsequences: false)
            #expect(alanlar.count == 6)
            for yan in alanlar[2...3] { for w in yan.split(separator: ",") { #expect(sozler.contains(String(w)), "\(w)") } }
        }
    }
}
