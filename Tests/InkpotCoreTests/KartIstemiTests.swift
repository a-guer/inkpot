import Testing
import Foundation
@testable import InkpotCore

private let hospital = #"{"anlam":"hastane","aha":"misafirperver yer","okunus":"/ˈhɒspɪtl/","okunus2":"/ˈhɑːspɪtl/","sayilabilirlik":"c","cogul":"hospitals","fiilBicimleri":[],"duzensiz":false,"parcalar":[{"anahtar":"Hospit","metin":"hospit","anlam":"misafir"},{"anahtar":"al","metin":"al","anlam":"ilgili"}],"aile":["hospitable","hospitality"],"ornek":{"en":"She is in hospital.","tr":"Hastanede yatıyor."},"phrasal":null,"yanlisDost":null}"#

private func json(anlam: String = "hastane", aile: [String] = [], kaliplar: [String]? = nil) -> String {
    func dizi(_ a: [String]) -> String { "[" + a.map { "\"\($0)\"" }.joined(separator: ",") + "]" }
    return #"{"anlam":"\#(anlam)","aha":"","okunus":"/x/","sayilabilirlik":null,"cogul":null,"fiilBicimleri":[],"duzensiz":false,"parcalar":[],"aile":\#(dizi(aile)),"ornek":null,"phrasal":\#(kaliplar.map { #"{"ayrilabilir":true,"kaliplar":"# + dizi($0) + "}" } ?? "null")}"#
}

private let anahtar = KelimeAnahtari(lemma: "hospital", anlamNo: 1)

@Test func hospitalAyristirilir() throws {
    let k = try KartIstemi.ayristir(hospital, tur: .isim)
    #expect(k.parcalar.map(\.anahtar) == ["hospit", "al"])
    #expect(k.sayilabilirlik == .c)
    #expect(k.ornek?.en == "She is in hospital.")
}

@Test func anlamKirpilir() throws {
    let k = try KartIstemi.ayristir(json(anlam: String(repeating: "a", count: 60)), tur: .isim)
    #expect(k.anlam == String(repeating: "a", count: 39) + "…")
    #expect(k.anlam.count == 40)
    let kisa = try KartIstemi.ayristir(json(anlam: String(repeating: "b", count: 40)), tur: .isim)
    #expect(kisa.anlam.count == 40 && !kisa.anlam.hasSuffix("…"))
}

@Test func ahaKirpilir() throws {
    let j = json().replacingOccurrences(of: #""aha":"""#, with: #""aha":"\#(String(repeating: "x", count: 50))""#)
    let k = try KartIstemi.ayristir(j, tur: .isim)
    #expect(k.aha.count == 40 && k.aha.hasSuffix("…"))
}

@Test func aileDordeSinirli() throws {
    let k = try KartIstemi.ayristir(json(aile: ["a", "b", "c", "d", "e", "f"]), tur: .isim)
    #expect(k.aile == ["a", "b", "c", "d"])
}

@Test func phrasalKaliplariIkiyeSinirli() throws {
    let k = try KartIstemi.ayristir(json(kaliplar: ["1", "2", "3", "4"]), tur: .fiil)
    #expect(k.phrasal?.kaliplar.count == 2)
    #expect(k.phrasal?.ayrilabilir == true)
    #expect(try KartIstemi.ayristir(json(), tur: .fiil).phrasal == nil)
}

@Test func bozukJSONBicimHatasi() {
    #expect(throws: YZHatasi.bicim) { try KartIstemi.ayristir("not json", tur: .isim) }
    #expect(throws: YZHatasi.bicim) { try KartIstemi.ayristir(#"{"anlam":"x"}"#, tur: .isim) }
}

@Test func kartIstekBicimi() throws {
    let i = KartIstemi.istek(anahtar: anahtar, tur: .isim, cumle: "She is in hospital.", olcun: .gb)
    #expect(i.model == "claude-haiku-5-5")
    #expect(i.dusunme == true)
    #expect(i.efor == "low")
    #expect(i.maxTokens == 8000)
    #expect(i.kullanici.contains("hospital"))
    #expect(i.kullanici.contains("She is in hospital."))
    let s = String(decoding: try JSONEncoder().encode(i), as: UTF8.self)
    #expect(s.contains("json_schema"))
    #expect(s.contains("additionalProperties"))
}

@Test func kartBicimHatasindaBirKezYenidenDener() async throws {
    let g = SahteGonderici([.success("bozuk"), .success(hospital)])
    let k = try await KartIstemi.getir(anahtar: anahtar, tur: .isim, cumle: "x", olcun: .gb, gonderici: g)
    #expect(k.sayilabilirlik == .c)
    #expect(g.cagri == 2)
    let h = SahteGonderici([.success("bozuk"), .success("bozuk"), .success(hospital)])
    await #expect(throws: YZHatasi.bicim) {
        _ = try await KartIstemi.getir(anahtar: anahtar, tur: .isim, cumle: "x", olcun: .gb, gonderici: h)
    }
    #expect(h.cagri == 2)
}

@Test func kartDigerHatalarHemenYayilir() async {
    let g = SahteGonderici([.failure(YZHatasi.kesildi), .success(hospital)])
    await #expect(throws: YZHatasi.kesildi) {
        _ = try await KartIstemi.getir(anahtar: anahtar, tur: .isim, cumle: "x", olcun: .gb, gonderici: g)
    }
    #expect(g.cagri == 1)
}

@Test func semaAlanlari() throws {
    guard case .nesne(let o) = KartIstemi.sema, case .dizi(let gerekli)? = o["required"],
          case .nesne(let ozellikler)? = o["properties"] else { Issue.record("şema nesne değil"); return }
    let adlar = gerekli.compactMap { if case .yazi(let s) = $0 { s } else { nil } }
    #expect(adlar == ["anlam", "aha", "okunus", "okunus2", "sayilabilirlik", "cogul", "fiilBicimleri",
                      "duzensiz", "phrasal", "parcalar", "aile", "ornek", "yanlisDost"])
    #expect(Set(ozellikler.keys) == Set(adlar))
    guard case .nesne(let say)? = ozellikler["sayilabilirlik"], case .dizi(let degerler)? = say["enum"] else {
        Issue.record("sayilabilirlik enum yok"); return
    }
    #expect(degerler == [.yazi("c"), .yazi("u"), .yazi("cu"), .bos])
}

@Test func kirpmaKurallari() throws {
    let uzun = String(repeating: "y", count: 50)
    let j = #"{"anlam":"\#(uzun)","aha":"\#(uzun)","okunus":"/x/","okunus2":null,"sayilabilirlik":null,"cogul":null,"fiilBicimleri":["a","b","c","d"],"duzensiz":true,"phrasal":{"ayrilabilir":true,"kaliplar":["1","2","3"]},"parcalar":[],"aile":["a","b","c","d","e"],"ornek":null,"yanlisDost":"\#(uzun)"}"#
    let k = try KartIstemi.ayristir(j, tur: .fiil)
    for s in [k.anlam, k.aha, k.yanlisDost!] { #expect(s.count == 40 && s.hasSuffix("…")) }
    #expect(k.aile.count == 4)
    #expect(k.fiilBicimleri == ["a", "b"])
    #expect(k.phrasal?.kaliplar == ["1", "2"])
    #expect(k.duzensiz == true)
}

@Test func olcunIstegeGirer() {
    let us = KartIstemi.istek(anahtar: anahtar, tur: .isim, cumle: "x", olcun: .us)
    #expect(us.kullanici.contains("Ölçün: Amerikan"))
    let gb = KartIstemi.istek(anahtar: anahtar, tur: .isim, cumle: "x", olcun: .gb)
    #expect(gb.kullanici.contains("Ölçün: İngiliz"))
}

@Test func isimDisiSayilabilirlikAtilir() throws {
    let j = #"{"anlam":"git","aha":"","okunus":"/x/","okunus2":null,"sayilabilirlik":"c","cogul":"goes","fiilBicimleri":["went","gone"],"duzensiz":true,"phrasal":null,"parcalar":[],"aile":[],"ornek":null,"yanlisDost":null}"#
    let fiil = try KartIstemi.ayristir(j, tur: .fiil)
    #expect(fiil.sayilabilirlik == nil)
    #expect(fiil.cogul == nil)
    #expect(fiil.fiilBicimleri == ["went", "gone"] && fiil.duzensiz)
    let isim = try KartIstemi.ayristir(j, tur: .isim)
    #expect(isim.sayilabilirlik == .c && isim.cogul == "goes")
    // İsimde düzensiz, çoğulu olduğu sürece düzensiz çoğuldur ve kalır (I2).
    #expect(isim.fiilBicimleri.isEmpty && isim.duzensiz == true)
    let sifat = try KartIstemi.ayristir(j.replacingOccurrences(of: #""phrasal":null"#, with: #""phrasal":{"ayrilabilir":false,"kaliplar":["x"]}"#), tur: .sifat)
    #expect(sifat.phrasal == nil)
}

/// I2: düzensiz çoğul gerçek kartlara da gelir: istem isimde düzensiz çoğulu işaretletir, ayrıştırma
/// isimde çoğul varken düzensizi korur; çoğulsuz (sayılamaz) isimde ve öteki türlerde atar.
@Test func duzensizCogulIsimdeKalir() throws {
    func j(_ sayilabilirlik: String, _ cogul: String?) -> String {
        #"{"anlam":"çocuk","aha":"","okunus":"/tʃaɪld/","okunus2":null,"sayilabilirlik":"\#(sayilabilirlik)","cogul":\#(cogul.map { "\"\($0)\"" } ?? "null"),"fiilBicimleri":[],"duzensiz":true,"phrasal":null,"parcalar":[],"aile":[],"ornek":null,"yanlisDost":null}"#
    }
    let child = try KartIstemi.ayristir(j("c", "children"), tur: .isim)
    #expect(child.cogul == "children" && child.duzensiz)
    #expect(kartSatirlari(child).first?.baslik == "Çoğul (düzensiz)")
    // Sayılamaz isimde çoğul atılır, düzensiz de.
    let su = try KartIstemi.ayristir(j("u", "waters"), tur: .isim)
    #expect(su.cogul == nil && su.duzensiz == false)
    #expect(try KartIstemi.ayristir(j("c", nil), tur: .isim).duzensiz == false)
    #expect(try KartIstemi.ayristir(j("c", "children"), tur: .sifat).duzensiz == false)
    #expect(KartIstemi.sistem.contains("child → children"))
    #expect(KartIstemi.sistem.contains("düzensiz çoğul"))
}

/// Phrasal verb biçimbirim tuğlası almaz (12b düzeltme turu): model "pick up" için parça döndürse de
/// atılır; istem de bunu söyler. Tek sözcüklü fiilin parçaları kalır.
@Test func phrasalParcalariAtilir() async throws {
    let parcali = hospital.replacingOccurrences(of: #""phrasal":null"#,
                                                with: #""phrasal":{"ayrilabilir":true,"kaliplar":["pick it up"]}"#)
    let g = SahteGonderici([.success(parcali)])
    let pickUp = KelimeAnahtari(lemma: "pick up", anlamNo: 1)
    let k = try await KartIstemi.getir(anahtar: pickUp, tur: .fiil, cumle: "Pick it up.", olcun: .gb, gonderici: g)
    #expect(k.parcalar.isEmpty)
    #expect(k.phrasal?.kaliplar == ["pick it up"])
    let h = SahteGonderici([.success(parcali)])
    let tek = KelimeAnahtari(lemma: "hospitalize", anlamNo: 1)
    let t = try await KartIstemi.getir(anahtar: tek, tur: .fiil, cumle: "x", olcun: .gb, gonderici: h)
    #expect(t.parcalar.map(\.anahtar) == ["hospit", "al"])
    #expect(KartIstemi.sistem.contains("Phrasal verb'lerde parcalar her zaman boş dizi"))
}
