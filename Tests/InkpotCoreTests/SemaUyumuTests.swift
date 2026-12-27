import Testing
@testable import InkpotCore

/// Anthropic yapılandırılmış çıktı doğrulayıcısı tür dizisini (`"type": ["string", "null"]`) `enum` ile
/// birlikte reddediyor: 400 "Enum value 'c' does not match declared type". Kelime kartı bu yüzden hiç
/// açılmıyordu. Null olabilen alanlar `anyOf: [{…}, {"type": "null"}]` ile yazılır.
@Suite struct SemaUyumuTests {
    static let semalar: [(String, JSONDegeri)] = [
        ("kart", KartIstemi.sema), ("ceviri", CeviriIstemi.sema), ("cozumleme", Cozumleme.sema),
        ("web", WebTemizlemeIstemi.sema), ("kolay", KolayIstemi.sema), ("hikaye", HikayeIstemi.sema),
    ]

    /// Şemanın her düğümünde `type` tek bir dizedir; tür dizisi yoktur.
    @Test(arguments: semalar.map(\.0))
    func turDizisiYok(_ ad: String) throws {
        let sema = try #require(Self.semalar.first { $0.0 == ad }?.1)
        var bulgular: [String] = []
        func gez(_ d: JSONDegeri, _ yol: String) {
            switch d {
            case .nesne(let o):
                if case .dizi = o["type"] { bulgular.append(yol) }
                for (k, v) in o { gez(v, "\(yol)/\(k)") }
            case .dizi(let a):
                for (i, v) in a.enumerated() { gez(v, "\(yol)/\(i)") }
            default: break
            }
        }
        gez(sema, ad)
        #expect(bulgular.isEmpty, "tür dizisi: \(bulgular)")
    }

    /// Kartın null olabilen bütün alanları (istemde "null" denenler) null'a izin verir.
    @Test func kartinBosAlanlariAnyOfIleNullOlabilir() throws {
        guard case .nesne(let kok) = KartIstemi.sema, case .nesne(let p)? = kok["properties"] else {
            Issue.record("şema nesne değil"); return
        }
        #expect(p["sayilabilirlik"] == .nesne(["anyOf": .dizi([
            .nesne(["type": .yazi("string"), "enum": .dizi([.yazi("c"), .yazi("u"), .yazi("cu")])]),
            .nesne(["type": .yazi("null")]),
        ])]))
        let bosOlabilen = p.filter { _, d in
            guard case .nesne(let o) = d, case .dizi(let secenekler)? = o["anyOf"] else { return false }
            return secenekler.count == 2 && secenekler.last == .nesne(["type": .yazi("null")])
        }
        #expect(Set(bosOlabilen.keys) == ["okunus2", "sayilabilirlik", "cogul", "phrasal", "ornek", "yanlisDost"])
    }
}
