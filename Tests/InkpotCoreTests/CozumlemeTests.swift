import Testing
import Foundation
@testable import InkpotCore

/// Sıkı biçim: her sözcük tek dize "i:lemma|kod[|#anlamNo][|>bagli]".
private let gecerli = #"{"s":["0:ayşe|o","1:opbellen|f|>3","2:mother|c","3:opbellen|f"]}"#

private let belirtecler = belirtecle("Ayşe belt moeder op")

@Test func ayrilabilirFiilBaglanir() throws {
    let c = try Cozumleme.ayristir(gecerli, kelimeSayisi: 4)
    #expect(c.anahtar(3) == KelimeAnahtari(lemma: "opbellen", anlamNo: 1))
    #expect(c.anahtar(2) == KelimeAnahtari(lemma: "mother", anlamNo: 1))
    #expect(c.anahtar(9) == nil)
    #expect(c.sozcukler[1].bagli == 3)
    #expect(c.sozcukler[3].bagli == nil)
}

@Test func kodlarAlanlaraCevrilir() throws {
    let j = #"{"s":["0:house|c","1:bank|c|#2","2:walk|f","3:big|s","4:fast|z","5:the|w","6:london|o","7:three|n","8:hmm|x","9:water|u"]}"#
    let c = try Cozumleme.ayristir(j, kelimeSayisi: 10)
    let s = c.sozcukler
    #expect(s.map(\.i) == Array(0..<10))
    #expect(s[0] == SozcukCozumu(i: 0, lemma: "house", tur: .isim, sayilabilirlik: .c, anlamNo: 1, bagli: nil))
    #expect(s[1] == SozcukCozumu(i: 1, lemma: "bank", tur: .isim, sayilabilirlik: .c, anlamNo: 2, bagli: nil))
    #expect(s[2...8].map(\.tur) == [.fiil, .sifat, .zarf, .islev, .ozelAd, .sayi, .diger])
    #expect(s[2...8].allSatisfy { $0.sayilabilirlik == nil })
    #expect(s[9].tur == .isim && s[9].sayilabilirlik == .u)
}

@Test func ingilizceKodlar() throws {
    let j = #"{"s":["0:advice|u","1:child|c","2:coffee|cu","3:go|fd","4:walk|f"]}"#
    let s = try Cozumleme.ayristir(j, kelimeSayisi: 5).sozcukler
    #expect(s.map(\.tur) == [.isim, .isim, .isim, .fiil, .fiil])
    #expect(s.map(\.sayilabilirlik) == [.u, .c, .cu, nil, nil])
    #expect(s.map(\.duzensiz) == [false, false, false, true, false])
    // Tüm kodlar yanıt metninden geri okunur.
    #expect(try Cozumleme.ayristir(Cozumleme.yanitMetni(s), kelimeSayisi: 5).sozcukler == s)
    #expect(Cozumleme.yanitMetni(s).contains("3:go|fd"))
}

@Test func phrasalBagi() throws {
    let j = #"{"s":["0:she|w","1:pick up|f|>4","2:the|w","3:kid|c","4:pick up|f"]}"#
    let c = try Cozumleme.ayristir(j, kelimeSayisi: 5)
    #expect(c.anahtar(4) == KelimeAnahtari(lemma: "pick up", anlamNo: 1))
    #expect(c.anahtar(1) == KelimeAnahtari(lemma: "pick up", anlamNo: 1))
    #expect(KelimeAnahtari(lemma: "pick up", anlamNo: 1).phrasalMi)
    let sayim = SayfaSayimi(c)
    #expect(sayim.icerik[KelimeAnahtari(lemma: "pick up", anlamNo: 1)] == 1)
    #expect(sayim.islev == 2)
}

@Test func eskiHollandacaKodReddedilir() {
    #expect(throws: YZHatasi.bicim) { try Cozumleme.ayristir(#"{"s":["0:huis|het"]}"#, kelimeSayisi: 1) }
    #expect(throws: YZHatasi.bicim) { try Cozumleme.ayristir(#"{"s":["0:huis|de"]}"#, kelimeSayisi: 1) }
    #expect(throws: YZHatasi.bicim) { try Cozumleme.ayristir(#"{"s":["0:huis|i"]}"#, kelimeSayisi: 1) }
}

@Test func sistemIstemiIngilizce() {
    #expect(Cozumleme.sistem.contains("İngilizce"))
    #expect(!Cozumleme.sistem.contains("de ya da het"))
    #expect(Cozumleme.sistem.contains("1:pick up|f|>4"))
}

@Test func siraNumarayaGoreDuzelir() throws {
    let j = #"{"s":["1:b|z","0:a|z"]}"#
    let c = try Cozumleme.ayristir(j, kelimeSayisi: 2)
    #expect(c.sozcukler.map(\.lemma) == ["a", "b"])
}

@Test func lemmaKucukHarfeVeBosluklarAtilir() throws {
    let c = try Cozumleme.ayristir(#"{"s":["0: Sanne |o"]}"#, kelimeSayisi: 1)
    #expect(c.sozcukler[0].lemma == "sanne")
}

@Test func parcacikFiilinAnahtarinaBaglanir() throws {
    let j = #"{"s":["0:bellen|f|#2|>1","1:op|z"]}"#
    let c = try Cozumleme.ayristir(j, kelimeSayisi: 2)
    #expect(c.anahtar(1) == KelimeAnahtari(lemma: "bellen", anlamNo: 2))
}

@Test func gecersizBagDusurulurSayfaKalir() throws {
    // Aralık dışı ya da kendine bağ: sayfa düşmez, yalnız bağ atılır.
    let j = #"{"s":["0:a|f|>7","1:b|f|>1","2:c|f|>x"]}"#
    let c = try Cozumleme.ayristir(j, kelimeSayisi: 3)
    #expect(c.sozcukler.allSatisfy { $0.bagli == nil })
}

@Test func sayiTutmazsaBicimHatasi() {
    #expect(throws: YZHatasi.bicim) { try Cozumleme.ayristir(gecerli, kelimeSayisi: 5) }
    #expect(throws: YZHatasi.bicim) { try Cozumleme.ayristir(gecerli, kelimeSayisi: 3) }
}

@Test func yinelenenVeBozukBicimHatasi() {
    #expect(throws: YZHatasi.bicim) { try Cozumleme.ayristir(#"{"s":["0:a|z","0:b|z"]}"#, kelimeSayisi: 2) }
    #expect(throws: YZHatasi.bicim) { try Cozumleme.ayristir("not json", kelimeSayisi: 1) }
    #expect(throws: YZHatasi.bicim) { try Cozumleme.ayristir(#"{"s":["0:a|q"]}"#, kelimeSayisi: 1) }
    #expect(throws: YZHatasi.bicim) { try Cozumleme.ayristir(#"{"s":["0:|z"]}"#, kelimeSayisi: 1) }
    // Öneksiz kayıt sırasındaki numarayı alır (numarasizKayitlarSiraylaOkunur); öneksiz ama bozuk olan yine hata.
    #expect(throws: YZHatasi.bicim) { try Cozumleme.ayristir(#"{"s":["a|q"]}"#, kelimeSayisi: 1) }
    #expect(throws: YZHatasi.bicim) { try Cozumleme.ayristir(#"{"s":["0:a"]}"#, kelimeSayisi: 1) }
    #expect(throws: YZHatasi.bicim) { try Cozumleme.ayristir(#"{"s":["0:a|z|#0"]}"#, kelimeSayisi: 1) }
}

@Test func phrasalBolunmusSayfadaLemmaKorunur() async throws {
    // Tam sayfa bozuk yanıtlanır; yarılar ayrı çözülünce bağ yitse de iki belirteç aynı lemmayla döner.
    let metin = "She picked the kids up. Tom ran to the shop and he bought some milk."
    let b = belirtecle(metin)
    let yari1 = #"{"s":["0:she|w","1:pick up|f","2:the|w","3:kid|c","4:pick up|f"]}"#
    let yari2 = #"{"s":["0:tom|o","1:run|fd","2:to|w","3:the|w","4:shop|c","5:and|w","6:he|w","7:buy|fd","8:some|w","9:milk|u"]}"#
    let g = SahteGonderici([.success("bozuk"), .success("bozuk"), .success(yari1), .success(yari2)])
    let c = try await Cozumleme.coz(belirtecler: b, gonderici: g)
    #expect(c.sozcukler.count == 15)
    #expect(c.sozcukler[1].lemma == "pick up" && c.sozcukler[4].lemma == "pick up")
    #expect(c.anahtar(4) == KelimeAnahtari(lemma: "pick up", anlamNo: 1))
}

@Test func istekBicimi() throws {
    let i = Cozumleme.istek(belirtecler: belirtecle("It rains."))
    #expect(i.model == "claude-haiku-5-5")
    #expect(i.dusunme == true)
    #expect(i.efor == "low")
    #expect(i.maxTokens == 16000)
    #expect(i.zamanAsimi == Cozumleme.zamanAsimi)
    #expect(i.kullanici.contains("0:It 1:rains"))
    #expect(i.kullanici.contains("It rains."))
    let json = String(decoding: try JSONEncoder().encode(i), as: UTF8.self)
    #expect(json.contains("json_schema"))
    #expect(json.contains("additionalProperties"))
    #expect(!json.contains("zamanAsimi"))
}

// MARK: Yanıt boyu

/// Kaba, kötümser bir token tahmini: her noktalama/ayraç 1 token, rakam öbekleri 3 hanede 1, harf
/// öbekleri 3 harfte 1. Gerçek BPE bundan azını harcar (sık Hollandaca sözcükler ve tür adları
/// tek token). Ayar: eski biçimde kelime başına ~25–30 token verir; son incelemenin elle tahminiyle aynı.
private func tokenTahmini(_ s: String) -> Int {
    var n = 0
    var harf = 0, rakam = 0
    func kapat() {
        n += (harf + 2) / 3 + (rakam + 2) / 3
        harf = 0; rakam = 0
    }
    for c in s {
        if c.isLetter { if rakam > 0 { kapat() }; harf += 1 }
        else if c.isNumber { if harf > 0 { kapat() }; rakam += 1 }
        else { kapat(); if !c.isWhitespace { n += 1 } }
    }
    kapat()
    return n
}

/// Ölçüm düzeneğindeki 262 sözcüklük sayfanın sözcükleri, gerçekçi tür ve artikellerle; 264'e
/// tamamlanır (sayfalamanın izin verdiği en büyük sayfa).
private func ornekCozum() -> [SozcukCozumu] {
    let kelimeler = belirtecle(CanliOlcum.ornekMetin).filter(\.kelimeMi).map { $0.metin.lowercased() }
    let islev: Set = ["op", "een", "in", "om", "uit", "haar", "het", "al", "en", "de", "voor", "van", "bij", "ze",
                      "naar", "maar", "hij", "dat", "is", "er", "zijn", "hem", "met", "die", "hun", "ook", "toe", "aan",
                      "dan", "zus", "hoe", "ervoor", "wat", "door", "want", "terwijl", "ondertussen", "volgens"]
    var sonuc: [SozcukCozumu] = []
    for (i, k) in (kelimeler + ["en", "dan"]).prefix(264).enumerated() {
        let tur: SozcukTuru
        let sayilabilirlik: Sayilabilirlik?
        switch i % 5 {
        case _ where islev.contains(k): tur = .islev; sayilabilirlik = nil
        case 0: tur = .isim; sayilabilirlik = .c
        case 1: tur = .fiil; sayilabilirlik = nil
        case 2: tur = .sifat; sayilabilirlik = nil
        default: tur = .zarf; sayilabilirlik = nil
        }
        // Birkaç ayrılabilen fiil bağı ve ikinci anlam.
        let bagli = tur == .fiil && i + 5 < 264 && i % 7 == 1 ? i + 5 : nil
        sonuc.append(SozcukCozumu(i: i, lemma: k + (tur == .fiil ? "en" : ""), tur: tur, sayilabilirlik: sayilabilirlik,
                                  anlamNo: i % 23 == 0 ? 2 : 1, bagli: bagli))
    }
    return sonuc
}

@Test func sikiBicimKelimeBasinaOnIkiTokenAltinda() throws {
    let cozum = ornekCozum()
    #expect(cozum.count == 264)
    let eski = String(decoding: try JSONEncoder().encode(SayfaCozumu(sozcukler: cozum)), as: UTF8.self)
    let yeni = Cozumleme.yanitMetni(cozum)
    let eskiKelimeBasina = Double(tokenTahmini(eski)) / 264
    let yeniKelimeBasina = Double(tokenTahmini(yeni)) / 264
    // Tahmin edici ayarı: eski biçim ~25–30 token/kelime; `sayilabilirlik` + `duzensiz` alanları ~45'e çıkarır.
    #expect(eskiKelimeBasina > 22 && eskiKelimeBasina < 50, "eski \(eskiKelimeBasina)")
    // Hedef: ≤ 12 token/kelime; 264 × 12 ≈ 3200 token, 16000 sınırının beşte biri.
    #expect(yeniKelimeBasina <= 12, "yeni \(yeniKelimeBasina)")
    // Bayt olarak da en az üçte bire iner.
    #expect(Double(yeni.utf8.count) * 3 <= Double(eski.utf8.count), "\(yeni.utf8.count) / \(eski.utf8.count)")
    // Ve geri ayrıştırılınca aynı çözüm çıkar.
    #expect(try Cozumleme.ayristir(yeni, kelimeSayisi: 264).sozcukler == cozum)
}

// MARK: Yeniden deneme ve bölme

@Test func bicimHatasindaBirKezYenidenDener() async throws {
    let g = SahteGonderici([.success("bozuk"), .success(gecerli)])
    let c = try await Cozumleme.coz(belirtecler: belirtecler, gonderici: g)
    #expect(c.sozcukler.count == 4)
    #expect(g.cagri == 2)
}

@Test func istemciBicimHatasiDaYenilenir() async throws {
    let g = SahteGonderici([.failure(YZHatasi.bicim), .success(gecerli)])
    _ = try await Cozumleme.coz(belirtecler: belirtecler, gonderici: g)
    #expect(g.cagri == 2)
}

@Test func kesildiBirKezYenidenDenenir() async throws {
    let g = SahteGonderici([.failure(YZHatasi.kesildi), .success(gecerli)])
    let c = try await Cozumleme.coz(belirtecler: belirtecler, gonderici: g)
    #expect(c.sozcukler.count == 4)
    #expect(g.cagri == 2)
}

@Test func kucukSayfaBolunmezIkiDenemedenSonraVazgecer() async throws {
    let g = SahteGonderici([.failure(YZHatasi.kesildi), .failure(YZHatasi.kesildi), .success(gecerli)])
    await #expect(throws: YZHatasi.kesildi) {
        try await Cozumleme.coz(belirtecler: belirtecler, gonderici: g)
    }
    #expect(g.cagri == 2)
}

/// Sayfayı her istekte sözcük listesinden yanıtlayan sahte: ilk iki istek kesilir.
private final class BolenSahte: MesajGonderici, @unchecked Sendable {
    private let kilit = NSLock()
    private var _istekler: [String] = []
    var istekler: [String] { kilit.withLock { _istekler } }

    func gonder(_ istek: MesajIstegi) async throws -> MesajYaniti {
        let n = kilit.withLock { _istekler.append(istek.kullanici); return _istekler.count }
        if n <= 2 { throw YZHatasi.kesildi }
        // "Sözcükler:\n0:A 1:b …" satırından yanıt kur; fiiller ilk sözcüğe bağlanmaya çalışır.
        let satir = istek.kullanici.split(separator: "\n")[1]
        let ogeler = satir.split(separator: " ").map { s -> String in
            let p = s.split(separator: ":", maxSplits: 1)
            return "\(p[0]):\(p[1].lowercased())|z\(p[0] == "1" ? "|>0" : "")"
        }
        let govde = try JSONEncoder().encode(["s": ogeler])
        return MesajYaniti(metin: String(decoding: govde, as: UTF8.self), girdiToken: 1, ciktiToken: 1)
    }
}

@Test func kesilenSayfaIkiyeBolunur() async throws {
    let metin = "Een twee drie vier. Vijf zes zeven acht. Negen tien elf twaalf. Dertien veertien vijftien zestien."
    let b = belirtecle(metin)
    let g = BolenSahte()
    let c = try await Cozumleme.coz(belirtecler: b, gonderici: g)
    #expect(g.istekler.count == 4)
    // Yarılar cümle sınırında: 8 + 8 sözcük, her yarı kendi metniyle.
    #expect(g.istekler[2].contains("0:Een") && g.istekler[2].contains("7:acht") && !g.istekler[2].contains("Negen"))
    #expect(g.istekler[3].contains("0:Negen") && g.istekler[3].contains("7:zestien"))
    #expect(g.istekler[3].contains("Metin:\nNegen tien"))
    #expect(c.sozcukler.map(\.i) == Array(0..<16))
    #expect(c.sozcukler.map(\.lemma) == b.filter(\.kelimeMi).map { $0.metin.lowercased() })
    // İkinci yarının bağı kaydırılır.
    #expect(c.sozcukler[1].bagli == 0)
    #expect(c.sozcukler[9].bagli == 8)
}

@Test func bolunenYariDaBasarisizsaVazgecer() async {
    let metin = "Een twee drie vier. Vijf zes zeven acht. Negen tien elf twaalf. Dertien veertien vijftien zestien."
    let g = SahteGonderici(varsayilan: .failure(YZHatasi.kesildi))
    await #expect(throws: YZHatasi.kesildi) {
        try await Cozumleme.coz(belirtecler: belirtecle(metin), gonderici: g)
    }
    // 2 tüm sayfa + ilk yarıda 2; ikinci yarı denenmez.
    #expect(g.cagri == 4)
}

@Test func cumleSiniriYoksaOrtadanBolunur() {
    let b = belirtecle("een twee drie vier vijf zes zeven acht negen tien")
    let (a, c) = Cozumleme.yariyaBol(b)
    #expect(a.filter(\.kelimeMi).count == 5)
    #expect(c.filter(\.kelimeMi).count == 5)
    #expect((a + c).map(\.metin).joined() == b.map(\.metin).joined())
}

@Test func digerHatalarHemenYayilir() async {
    let g = SahteGonderici([.failure(YZHatasi.kotaDoldu), .success(gecerli)])
    await #expect(throws: YZHatasi.kotaDoldu) {
        try await Cozumleme.coz(belirtecler: belirtecler, gonderici: g)
    }
    #expect(g.cagri == 1)
    let g2 = SahteGonderici([.failure(CancellationError()), .success(gecerli)])
    await #expect(throws: CancellationError.self) {
        try await Cozumleme.coz(belirtecler: belirtecler, gonderici: g2)
    }
    #expect(g2.cagri == 1)
    struct Baska: Error {}
    let g3 = SahteGonderici([.failure(Baska())])
    await #expect(throws: YZHatasi.bicim) {
        try await Cozumleme.coz(belirtecler: belirtecler, gonderici: g3)
    }
}

/// Canlıda (2026-12-27, aynı sayfayla 4 denemenin 2'sinde) model "numara:" önekini hiç yazmadı; sayı ve
/// sıra doğruydu. Öneksiz kayıt sırasındaki numarayı alır.
@Test func numarasizKayitlarSiraylaOkunur() throws {
    let j = #"{"s":["she|w","pick up|f|>4","her|w","bag|c","pick up|f"]}"#
    let c = try Cozumleme.ayristir(j, kelimeSayisi: 5)
    #expect(c.sozcukler.map(\.i) == [0, 1, 2, 3, 4])
    #expect(c.sozcukler[1].bagli == 4)
    #expect(c.sozcukler[4].lemma == "pick up")
    #expect(c.sozcukler[3].sayilabilirlik == .c)
    // Karışık: numaralı ve öneksiz kayıtlar birlikte.
    let k = try Cozumleme.ayristir(#"{"s":["0:she|w","pick|f","2:her|w"]}"#, kelimeSayisi: 3)
    #expect(k.sozcukler.map(\.lemma) == ["she", "pick", "her"])
    // Sayı tutmazsa yine biçim hatası.
    #expect(throws: YZHatasi.bicim) { try Cozumleme.ayristir(#"{"s":["she|w","her|w"]}"#, kelimeSayisi: 3) }
}
