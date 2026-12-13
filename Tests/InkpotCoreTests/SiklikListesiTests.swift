import Foundation
import Testing
@testable import InkpotCore

/// Depo kökü: bu dosya Tests/InkpotCoreTests/ altındadır.
private let depoKoku = URL(fileURLWithPath: #filePath)
    .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
private let listeURL = depoKoku.appendingPathComponent("veri/siklik/en-siklik.txt")

private func gercekListe() throws -> SiklikListesi { try SiklikListesi.yukle(listeURL) }

@Test func listeBicimi() throws {
    let liste = try gercekListe()
    #expect(liste.sayi == 20_000)
    #expect(liste.kelime(sira: 1) != nil)
    #expect(liste.kelime(sira: 0) == nil)
    #expect(liste.kelime(sira: 20_001) == nil)
}

/// İngilizce liste (Inkpot §5.7): işlev sözcükleri dışarıda, çekimler lemmaya, İngiliz yazımı Amerikan'a katlanır.
@Test func listeIngilizce() throws {
    let liste = try gercekListe()
    #expect(liste.sira("the") == nil)
    let house = try #require(liste.sira("house"))
    #expect(house <= 1000)
    #expect(liste.sira("went") == nil)
    #expect(liste.sira("go") != nil)
    #expect(liste.sira("colour") == nil)
    #expect(liste.sira("color") != nil)
}

@Test func lemmalasmis() throws {
    let liste = try gercekListe()
    for bicim in ["walked", "cats", "children", "goes", "taken", "stopped", "cities", "bigger", "organise",
                  "travelled", "centre", "theatre"] {
        #expect(liste.sira(bicim) == nil, "\(bicim) katlanmalıydı")
    }
    for lemma in ["walk", "cat", "child", "good", "make", "stop", "city", "big", "organize", "travel", "center",
                  "theater"] {
        #expect(liste.sira(lemma) != nil, "\(lemma) listede olmalı")
    }
    // Kendi başına da kelime olan biçim hem lemmasına hem kendine sayılır (better: good + better; going yalnız go).
    #expect(liste.sira("better") != nil && liste.sira("good") != nil)
    #expect(liste.sira("going") == nil)
    // İşlev sözcükleri, özel adlar ve kaba sözcükler listede yok.
    for gurultu in ["of", "and", "you", "john", "london", "fuck", "shit", "bitch", "asshole"] {
        #expect(liste.sira(gurultu) == nil, "\(gurultu) listeden çıkmalıydı")
    }
}

/// Phrasal verb listede yoktur; sırası fiilinin sırasıdır (get up ≈ get).
@Test func phrasalSirasiFiilden() throws {
    let liste = try gercekListe()
    let pick = try #require(liste.sira("pick"))
    #expect(liste.sira("pick up") == pick)
    #expect(liste.sira(" Pick  Up ") == pick)
    #expect(liste.sira("give up") == liste.sira("give"))
    let kucuk = SiklikListesi(metin: "go\npick\n")
    #expect(kucuk.sira("pick up") == 2)
    #expect(kucuk.sira("look after") == nil)
    #expect(kucuk.sira("go") == 1)
}

/// Büyük harfle yazılan genel kelimeler (Monday, English) küçük harfle eşleşir; liste özgün yazımı bilir.
@Test func buyukHarfliKelimeler() throws {
    let kucuk = SiklikListesi(metin: "# baş\nMonday\nhouse\nT-shirt\n")
    #expect(kucuk.sira("monday") == 1 && kucuk.sira("Monday") == 1)
    #expect(kucuk.kelime(sira: 1) == "monday")
    #expect(kucuk.buyukHarfli(sira: 1) && !kucuk.buyukHarfli(sira: 2) && kucuk.buyukHarfli(sira: 3))
    #expect(!kucuk.buyukHarfli(sira: 4))
    let liste = try gercekListe()
    let english = try #require(liste.sira("english"))
    #expect(liste.buyukHarfli(sira: english))
    #expect(!liste.buyukHarfli(sira: try #require(liste.sira("house"))))
}

@Test func bantlarMakul() throws {
    let liste = try gercekListe()
    // Bu sıra öbür görevlerin eşik testleri için ölçüttür (R2-11).
    let house = try #require(liste.sira("house"))
    #expect(house <= 500)
    let appointment = try #require(liste.sira("appointment"))
    #expect((1001...2000).contains(appointment))
}

@Test func nfcVeKucukHarfleEslesir() {
    let liste = SiklikListesi(metin: "# baş\nE\u{301}e\u{301}n\nCoördinaat\n")
    #expect(liste.sira("één") == 1)
    #expect(liste.sira("coördinaat") == 2)
    #expect(liste.sira("COÖRDINAAT") == 2)
    #expect(liste.sira("e\u{301}e\u{301}n") == 1)
}

@Test func bozukSatirlarAtlanir() {
    let liste = SiklikListesi(metin: "a\n\n123\n  b  \na\n")
    #expect(liste.sayi == 2)
    #expect(liste.sira("b") == 2)
    #expect(liste.sira("a") == 1)
    #expect(liste.sira("123") == nil)
}

@Test func lisansDosyasiVar() throws {
    let metin = try String(contentsOf: depoKoku.appendingPathComponent("veri/siklik/LISANS.md"), encoding: .utf8)
    #expect(metin.contains("CC BY-SA 4.0"))
    #expect(metin.contains("FrequencyWords"))
    #expect(metin.contains("SCOWL"))
    #expect(metin.contains("12dicts"))
    #expect(metin.contains("Copyright 2000-2026 by Kevin Atkinson"))
}

@Test func yuklemeOlmayanDosyadaFirlatir() {
    #expect(throws: (any Error).self) {
        try SiklikListesi.yukle(depoKoku.appendingPathComponent("veri/siklik/yok.txt"))
    }
}
