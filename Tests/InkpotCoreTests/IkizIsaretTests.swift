import Foundation
import Testing
@testable import InkpotCore

@Suite struct IkizIsaretTests {
    private let sozluk = IsaretSozlugu(ikizSinamaSozlugu, dil: IngilizceIsaret())

    private func kayit(_ p: [String]) -> HazirKayit { HazirKayit(id: "x", t: "Title", lvl: "A1", p: p) }

    private func isaretleri(_ k: HazirKayit, _ sayfalar: [String], _ sayfa: Int = 0) -> [String] {
        let b = belirtecle(sayfalar[sayfa]), m = Metin(baslik: "Title", kaynak: .yol, sayfalar: sayfalar)
        return sayfaIsaretleri(k, metin: m, sayfa: sayfa, belirtecler: b).sorted { $0.key < $1.key }.map { sira, im in
            switch im {
            case .cift(let n, let yan): "\(b[sira].metin) \(n)\(yan.rawValue)"
            case .not(let n): "\(b[sira].metin) v\(n)"
            }
        }
    }

    private func otomatik(_ s: String) -> ([Belirtec], SayfaCiftleri) {
        let b = belirtecle(s)
        return (b, otomatikIsaretle(b, sozluk: sozluk))
    }

    // MARK: Hazır işaretler

    @Test func ornekMetin() async throws {
        let k = try await ikizKaydi("own-a1-1"), m = try #require(try await ikizOrnek.metniYap("own-a1-1", simdi: Date()))
        #expect(m.sayfalar.count == 1)
        let b = belirtecle(m.sayfalar[0]), i = sayfaIsaretleri(k, metin: m, sayfa: 0, belirtecler: b)
        #expect(b.count == 176 && i.count == 13)
        #expect(i[20] == .cift(0, .a) && i[30] == .cift(0, .a))
        #expect(i[52] == .cift(0, .b) && i[62] == .cift(0, .b) && i[78] == .cift(1, .a))
    }

    @Test func obekVeIyelik() {
        let k = kayit(["A {hot|0a} day; I {give up|1a}.", "The {dog|v2}'s “{cold|0b}” nose"])
        #expect(isaretleri(k, ["Title\n\nA hot day; I give up.\n\nThe dog's “cold” nose"]) == ["hot 0a", "give 1a", "up 1a", "dog's v2", "cold 0b"])
    }

    @Test func sayfaBolunmesiVeBosluklarKaydirmaz() {
        let k = kayit(["One {big|0a}\n  dog.  Two {small|0b} dogs."]), sayfalar = ["Title\n\nOne big dog.", "Two small dogs."]
        #expect(isaretleri(k, sayfalar, 0) == ["big 0a"] && isaretleri(k, sayfalar, 1) == ["small 0b"])
    }

    @Test func tekBelirteceIkiIsaret() {
        #expect(isaretleri(kayit(["{up|0a}-and-{down|0b}, {fire|v0}-{hot|1a}"]), ["Title\n\nup-and-down, fire-hot"]) == ["up-and-down 0a", "fire-hot 1a"])
    }

    @Test func satirSonuVeBirlesikIm() {
        // \r\n tek `Character`, e + birleşen vurgu tek `Character`'dir: konumlar yine de kaymaz.
        let k = kayit(["Cafe\u{301}\r\n is {hot|0a}.", "{Cold|0b} e\u{301}"])
        #expect(isaretleri(k, ["Title\r\n\r\nCafe\u{301} is hot.\r\n\r\nCold e\u{301}"]) == ["hot 0a", "Cold 0b"])
    }

    @Test func yabanciBelirteclerdeBos() {
        #expect(isaretleri(kayit(["It is {hot|0a}."]), ["Title\n\nThe weather is hot."]).isEmpty)
        #expect(isaretleri(kayit(["It is {hot|0a}."]), [""]).isEmpty)
    }

    @Test func isaretOlmayanParantezKalir() {
        #expect(duzParagraf("a {b} {c|d} {e|0a} {f|v1} {g|1c} {{h|2b}}") == "a {b} {c|d} e f {g|1c} {h}")
    }

    // MARK: Otomatik işaretler

    @Test func ciftlerYakinOnce() {
        let (_, c) = otomatik("The soup was hot. The ice was cold.\n\nHe was happy, she was sad.")
        #expect(c.isaretler == [6: .cift(1, .a), 14: .cift(1, .b), 20: .cift(0, .a), 26: .cift(0, .b)])
        #expect(c.ciftler == [MetinGrubu(a: ["happy"], b: ["sad"], ta: "mutlu", tb: "üzgün"), MetinGrubu(a: ["hot"], b: ["cold"], ta: "sıcak", tb: "soğuk")])
        #expect(c.notlar.isEmpty)
    }

    @Test func cekimVeYalnizEsAnlamlilar() {
        let (b, c) = otomatik("The soup was hot.\n\nHer hands were colder than ice.")
        #expect(c.ciftler == [MetinGrubu(a: ["hot"], b: ["cold"], ta: "sıcak", tb: "soğuk")])
        #expect(c.isaretler.keys.sorted().map { b[$0].metin } == ["hot", "colder"])
        // Yalnız b yanının eş anlamlıları: grubun tek yanı onlardır.
        let (_, es) = otomatik("A small box and a little key.")
        #expect(es.ciftler == [MetinGrubu(a: ["small", "little"], b: [], ta: "küçük", tb: "")])
        #expect(es.isaretler.values.allSatisfy { $0 == .cift(0, .a) } && es.isaretler.count == 2)
    }

    @Test func baskaAnlamVeUzakCift() {
        #expect(otomatik("What kind of man is cruel?").1 == .bos)
        #expect(otomatik("He was kind, never cruel.").1.ciftler.count == 1)
        #expect(otomatik("It was hot. \(String(repeating: "word ", count: 50)) It was cold.").1 == .bos)
        #expect(otomatik("").1 == .bos)
    }

    @Test func satirSonuVeBirlesikImOtomatikteKaymaz() {
        let (b, c) = otomatik("Cafe\u{301}\r\n\r\nIt is hot 👨‍👩‍👧.\r\n\r\nIt is cold.")
        #expect(c.isaretler.keys.sorted().map { b[$0].metin } == ["hot", "cold"])
    }

    @Test func onKosudaAyniSonuc() {
        let s = "A big, happy friend met a small, sad enemy. It was hot and cold, warm and cool; the large dog stopped and went."
        let ilk = otomatik(s).1
        #expect(ilk.ciftler.count >= 4)
        for _ in 0..<10 { #expect(otomatikIsaretle(belirtecle(s), sozluk: IsaretSozlugu(ikizSinamaSozlugu, dil: IngilizceIsaret())) == ilk) }
    }

    @Test func cekimler() {
        let c = { (w: String, t: SozlukTuru) in IngilizceIsaret().cekimler(w, tur: t).sorted() }
        #expect(c("big", .a) == ["big", "bigger", "biggest"])
        #expect(c("happy", .a) == ["happier", "happiest", "happy"])
        #expect(c("beautiful", .a) == ["beautiful"])
        #expect(c("child", .n) == ["child", "children"])
        #expect(c("stop", .v) == ["stop", "stopped", "stopping", "stops"])
        #expect(c("go", .v) == ["go", "goes", "going", "gone", "went"])
        #expect(c("die", .v) == ["die", "died", "dies", "dying"])
        #expect(c("grow up", .v) == ["grow up"])
        #expect(c("hot", .x) == ["hot"])
    }

    @Test func sozcugunTuru() {
        #expect(sozluk.tur("cold", komsular: ["hot"]) == .sifat)
        #expect(sozluk.tur("Stop", komsular: ["go"]) == .fiil)
        #expect(sozluk.tur("enemy", komsular: ["friend"]) == .isim)
        #expect(sozluk.tur("cold", komsular: ["big"]) == nil && sozluk.tur("yok", komsular: []) == nil)
    }

    // MARK: Gösterilen sayfa

    @Test func sayfaninCiftleri() async throws {
        let k = try await ikizKaydi("own-a1-1"), m = try #require(try await ikizOrnek.metniYap("own-a1-1", simdi: Date()))
        let b = belirtecle(m.sayfalar[0])
        let asil = sayfaCiftleri(kayit: k, metin: m, sayfa: 0, belirtecler: b, sozluk: nil)
        #expect(asil.isaretler.count == 13 && asil.ciftler == k.g)
        // Veri gelmeden ya da bulunamayınca boş: otomatik işaret hazır metnin yerine geçmez.
        #expect(sayfaCiftleri(kayit: nil, metin: m, sayfa: 0, belirtecler: b, sozluk: sozluk) == .bos)
        // Kolay sayfada ve kendi metninde otomatik konur.
        let kolay = belirtecle("The dog is hot. The cat is cold.")
        #expect(sayfaCiftleri(kayit: k, metin: m, sayfa: 0, belirtecler: kolay, sozluk: sozluk).isaretler.count == 2)
        #expect(sayfaCiftleri(kayit: k, metin: m, sayfa: 0, belirtecler: kolay, sozluk: nil) == .bos)
        let kendi = Metin(baslik: "x", kaynak: .yapistirma, sayfalar: ["hot cold"])
        #expect(sayfaCiftleri(kayit: nil, metin: kendi, sayfa: 0, belirtecler: belirtecle("hot cold"), sozluk: sozluk).ciftler.count == 1)
    }

    @Test func sozcugunIsareti() {
        let g = MetinGrubu(a: ["give up"], b: ["keep on"], ta: "vazgeçmek", tb: "sürdürmek"), n = SozNotu(soz: "hat", turkce: "şapka")
        let b = belirtecle("I give up my hat. Up")   // 0 I, 2 give, 4 up, 6 my, 8 hat, 10 Up
        let c = SayfaCiftleri(isaretler: [2: .cift(0, .a), 4: .cift(0, .a), 8: .not(0), 10: .not(0)], ciftler: [g], notlar: [n])
        #expect(sozcukIsareti(c, belirtecler: b, sira: 2) == .grup(g, .a, obek: "give up"))
        #expect(sozcukIsareti(c, belirtecler: b, sira: 4) == .grup(g, .a, obek: "give up"))
        // Öbek cümle sonunu aşmaz.
        #expect(sozcukIsareti(c, belirtecler: b, sira: 8) == .not(n, obek: nil))
        #expect(sozcukIsareti(c, belirtecler: b, sira: 6) == nil)
    }
}
